#!/usr/bin/env python3
"""Normal player-input smoke after canonical gf device smoke installation.

Never installs, clears data, or writes save state. Uses the shared device lock.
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
OUT = ROOT / (sys.argv[2] if len(sys.argv) > 2 else '.gf/device-play')
OUT.mkdir(parents=True, exist_ok=True)
CONFIG = (ROOT / 'config/test-devices.yaml').read_text()
identity = re.search(r'^  adb_serial: (.+)$', CONFIG, re.M)[1]
common = Path(subprocess.check_output(['git', '-C', str(ROOT), 'rev-parse', '--path-format=absolute', '--git-common-dir'], text=True).strip())
coord = common / 'games-factory/devices' / hashlib.sha256(identity.encode()).hexdigest()
coord.mkdir(parents=True, exist_ok=True)
lock = (coord / 'control.lock').open('a')
fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
assert not (coord / 'state/active-handoff.json').exists(), 'Owner device handoff is active'
assert hashlib.sha256(Path(ADB).read_bytes()).hexdigest() == re.search(r'^  adb_sha256: (.+)$', CONFIG, re.M)[1]


def adb(*args, binary=False):
    return subprocess.check_output([ADB, '-s', SERIAL, *args], text=not binary, timeout=30)


def ui():
    adb('shell', 'uiautomator', 'dump', '/data/local/tmp/knellburrow-smoke.xml')
    raw = adb('exec-out', 'cat', '/data/local/tmp/knellburrow-smoke.xml')
    return ET.fromstring(raw)


def tap_text(label, contains=False):
    for _ in range(4):
        tree = ui()
        for node in tree.iter('node'):
            labels = [node.get('text', ''), node.get('content-desc', '')]
            if any(label in value if contains else label == value for value in labels):
                x1, y1, x2, y2 = map(int, re.findall(r'\d+', node.get('bounds')))
                adb('shell', 'input', 'tap', str((x1+x2)//2), str((y1+y2)//2))
                time.sleep(.25)
                return
        adb('shell', 'input', 'swipe', '540', '2000', '540', '700', '180')
    (OUT / 'missing-control.xml').write_text(ET.tostring(tree, encoding='unicode'))
    raise AssertionError('Missing control: ' + label)


def save():
    raw = adb('exec-out', 'run-as', PACKAGE, 'cat', 'shared_prefs/MainActivity.xml')
    return json.loads(ET.fromstring(raw).find("string[@name='appSave']").text)


def capture(name):
    (OUT / (name+'.png')).write_bytes(adb('exec-out', 'screencap', '-p', binary=True))


def key(code):
    adb('shell', 'input', 'keyevent', str(code))


report = {'kind': 'knellburrow-device-play-smoke', 'device': SERIAL, 'package': PACKAGE, 'scenarios': []}
try:
    assert PACKAGE in adb('shell', 'dumpsys', 'activity', 'activities'), 'Launch with gf device smoke first'
    capture('title')
    tap_text('Follow a chart')
    tree = ui()
    field = next(n for n in tree.iter('node') if n.get('class') == 'android.widget.EditText')
    x1,y1,x2,y2 = map(int,re.findall(r'\d+',field.get('bounds')))
    adb('shell','input','tap',str((x1+x2)//2),str((y1+y2)//2))
    adb('shell','input','text','1')
    key(4)
    tap_text('Begin chart')
    tree = ui()
    if any('Leave and begin' in n.get('content-desc','') or n.get('text') == 'Leave and begin' for n in tree.iter('node')):
        tap_text('Leave and begin')
    if not save()['taught']:
        tap_text('Return')
    assert save()['run']['seed'] == 1 and save()['run']['turn'] == 0
    capture('start')
    report['scenarios'].append('chart-and-onboarding-start-and-touch-directions')
    policy = next(p for p in json.loads((ROOT / '.gf/policy-report.json').read_text())['skilled'] if p['seed'] == 1 and p['status'] == 'won')
    codes = {'move:0,1':20,'move:0,-1':19,'move:1,0':22,'move:-1,0':21,'guard':62,'pulse':45,'heal':36,'interact':33}
    upgrades = {'damage':'Grave Edge','hp':'Deep Breath','pulse':'Clear Tone','guard':'Iron Refrain','healing':'Rich Salve','pressure':'Stillness Room'}
    for index, action in enumerate(policy['actions'], 1):
        if action.startswith('upgrade:'):
            capture('upgrade-' + str(save()['run']['depth']))
            tap_text(upgrades[action.split(':')[1]], contains=True)
        elif index <= 4:
            tap_text({'move:0,1':'Move south','move:1,0':'Move east'}[action])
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
            tap_text('Resume expedition')
            assert save()['run'] == before
            adb('shell','am','force-stop',PACKAGE)
            adb('shell','am','start','-n',PACKAGE+'/.MainActivity')
            time.sleep(1)
            tap_text('Continue · depth 1')
            assert save()['run'] == before
            capture('cold-resumed')
            report['scenarios'].append('background-pause-and-process-death-preserve-exact-run')
        if index % 40 == 0:
            print(json.dumps({'action':index,'turn':save()['run']['turn']}),flush=True)
    victory = save()['run']
    assert victory['status'] == 'won' and victory['turn'] == policy['turns'], victory['status']
    report['victory'] = {'seed':1,'turns':victory['turn'],'stats':victory['stats']}
    capture('victory')
    report['scenarios'].append('normal-input-four-depths-upgrades-bellheart-victory')
    tap_text('Retry this chart')
    assert save()['run']['turn'] == 0
    for count in range(250):
        key(62)
        if count % 10 == 0 and save()['run']['status'] == 'lost':
            break
    assert save()['run']['status'] == 'lost'
    capture('defeat')
    tap_text('Next expedition')
    assert save()['run']['status'] == 'playing' and save()['run']['turn'] == 0
    report['scenarios'].append('pressure-permadeath-same-chart-retry-and-new-expedition')
    tap_text('Pause expedition')
    tap_text('Save and return to title')
    capture('ready-for-owner')
    report['passed'] = True
finally:
    (OUT/'device-play-report.json').write_text(json.dumps(report,indent=2)+'\n')
    fcntl.flock(lock,fcntl.LOCK_UN)
print(json.dumps(report,indent=2))
