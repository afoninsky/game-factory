#!/usr/bin/env python3
"""Physical Pixel smoke using only ordinary touch/key input.

Run after canonical gf device smoke installation, with a fresh chart 1 saved.
--quick accepts any fresh chart and exercises play/lifecycle/loss/retry.
--from-game starts on the playing surface instead of the title.
Geometry is qualified for the configured 1080x2400 Pixel at 420 dpi, font scale 1.15.
Android 17's null UIAutomator root is avoided; save state is read, never written.
"""
import fcntl
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
import time
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[3]
ADB = '/opt/android-sdk/platform-tools/adb'
PACKAGE = 'com.polarthread.vault_expedition'
SERIAL = sys.argv[1]
QUICK = '--quick' in sys.argv
OUT = ROOT / ('.gf/device-quick' if QUICK else '.gf/device-play')
OUT.mkdir(parents=True, exist_ok=True)
CONFIG = (ROOT / 'config/test-devices.yaml').read_text()
identity = re.search(r'^  adb_serial: (.+)$', CONFIG, re.M)[1]
common = Path(subprocess.check_output(['git', '-C', str(ROOT), 'rev-parse', '--path-format=absolute', '--git-common-dir'], text=True).strip())
coord = common / 'games-factory/devices' / hashlib.sha256(identity.encode()).hexdigest()
lock = (coord / 'control.lock').open('a')
fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
assert not (coord / 'state/active-handoff.json').exists(), 'Owner device handoff is active'
assert hashlib.sha256(Path(ADB).read_bytes()).hexdigest() == re.search(r'^  adb_sha256: (.+)$', CONFIG, re.M)[1]


def adb(*args, binary=False):
    return subprocess.check_output([ADB, '-s', SERIAL, *args], text=not binary, timeout=30)


def save():
    raw = adb('exec-out', 'run-as', PACKAGE, 'cat', 'shared_prefs/MainActivity.xml')
    return json.loads(ET.fromstring(raw).find("string[@name='appSave']").text)


def capture(name):
    (OUT / (name+'.png')).write_bytes(adb('exec-out', 'screencap', '-p', binary=True))


def key(code):
    adb('shell', 'input', 'keyevent', str(code))


def tap(x, y):
    adb('shell', 'input', 'tap', str(x), str(y))
    time.sleep(.15)


report = {'kind': 'knellburrow-device-play-smoke', 'date':time.strftime('%Y-%m-%dT%H:%M:%SZ',time.gmtime()), 'device': SERIAL, 'package': PACKAGE, 'scenarios': []}
try:
    assert '1080x2400' in adb('shell','wm','size')
    assert '420' in adb('shell','wm','density')
    assert float(adb('shell','settings','get','system','font_scale')) == 1.15
    initial = save()['run']
    assert initial['status'] == 'playing' and initial['turn'] == 0, 'Prepare a fresh chart through the game UI'
    assert QUICK or initial['seed'] == 1, 'Full replay requires chart 1'
    if '--from-game' not in sys.argv:
        capture('title')
        tap(540,1534)  # Continue, verified native title geometry.
    capture('start')
    # WASD avoids Android's first injected D-pad navigation entering focus mode.
    codes = {'move:0,1':47,'move:0,-1':51,'move:1,0':32,'move:-1,0':29,'guard':62,'pulse':45,'heal':36,'interact':33}
    if QUICK:
        actions = ['guard']*8+['pulse']+['guard']*36
    else:
        policy = next(p for p in json.loads((ROOT / '.gf/policy-report.json').read_text())['skilled'] if p['seed'] == 1 and p['status'] == 'won')
        actions = policy['actions']
    for index, action in enumerate(actions, 1):
        if action.startswith('upgrade:'):
            state = save()['run']
            capture('upgrade-' + str(state['depth']))
            choice = state['upgradeOffers'].index(action.split(':')[1])
            tap(540,[1170,1390,1605][choice])
            assert save()['run']['status'] == 'playing'
        elif index <= 4 and not QUICK:
            tap(*( (230,2217) if action == 'move:0,1' else (353,2095) ))
        elif index == 1 and QUICK:
            tap(760,1950)  # Guard's native touch target.
        else:
            key(codes[action])
        if index == 30:
            capture('combat')
        if index == 45:
            before = save()['run']
            key(3)
            time.sleep(.3)
            adb('shell','am','start','-n',PACKAGE+'/.MainActivity')
            time.sleep(.4)
            capture('background-paused')
            key(111)  # Escape resumes the ordinary pause screen.
            assert save()['run'] == before
            adb('shell','am','force-stop',PACKAGE)
            adb('shell','am','start','-n',PACKAGE+'/.MainActivity')
            time.sleep(1.5)
            tap(540,1534)
            assert save()['run'] == before
            capture('cold-resumed')
            report['scenarios'].append('background-pause-and-process-death-preserve-exact-run')
        if index % 40 == 0:
            print(json.dumps({'action':index,'turn':save()['run']['turn']}),flush=True)
    report['scenarios'].append('native-touch-and-keyboard-tactical-play')
    if not QUICK:
        victory = save()['run']
        assert victory['status'] == 'won' and victory['turn'] == policy['turns']
        report['victory'] = {'seed':1,'turns':victory['turn'],'stats':victory['stats']}
        capture('victory')
        report['scenarios'].append('four-depths-three-upgrades-bellheart-victory')
        tap(540,1870)  # Retry this chart on the victory result.
        assert save()['run']['turn'] == 0
    for count in range(250):
        if save()['run']['status'] == 'lost':
            break
        key(62)
    assert save()['run']['status'] == 'lost'
    capture('defeat')
    report['defeat'] = {'turns':save()['run']['turn'],'cause':save()['run']['defeatCause']}
    # Result remains visible for screenshot review; retry is the final step below.
    tap(540,1730)
    assert save()['run']['status'] == 'playing' and save()['run']['turn'] == 0
    report['scenarios'].append('pressure-permadeath-and-result-retry')
    capture('retried')
    key(111)
    adb('shell','am','force-stop',PACKAGE)
    adb('shell','am','start','-n',PACKAGE+'/.MainActivity')
    time.sleep(1.5)
    capture('ready-for-owner')
    pid = adb('shell','pidof',PACKAGE).strip()
    logs = adb('logcat','--pid='+pid,'-d','-v','brief')
    assert not re.search(r'FATAL EXCEPTION|Fatal signal|E/flutter|Dart Error',logs)
    report['passed'] = True
finally:
    (OUT/'device-play-report.json').write_text(json.dumps(report,indent=2)+'\n')
    fcntl.flock(lock,fcntl.LOCK_UN)
print(json.dumps(report,indent=2))
