#!/usr/bin/env bash
set -euo pipefail
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
python3 - "$repo_root" <<'PY'
import json
import re
import sys
from pathlib import Path

root = Path(sys.argv[1])
scenario = json.loads((root / 'config/runtime-16k-scenarios.json').read_text())['scenarios']['cascade-dispatch']
ui = (root / 'games/cascade-dispatch/lib/ui/dispatch_screen.dart').read_text()
rules = (root / 'games/cascade-dispatch/lib/game/dispatch_rules.dart').read_text()
steps = {step['id']: step for step in scenario['steps']}

def check_interface(screen):
    welcome = re.search(r"label: const Text\('([^']+)'\)", screen).group(1)
    assert steps['start-first-shift']['value'] == welcome
    messages = re.search(r'const tutorialMessages = \[(.*?)\];', screen, re.S).group(1)
    messages = re.findall(r"'([^']+)'", messages)
    for step, message in zip(['start-first-shift', 'guided-dispatch-a', 'guided-hold-c'], messages):
        assert message.startswith(steps[step]['waitFor'])

check_interface(ui)
try:
    check_interface(ui.replace("label: const Text('Play first shift')", "label: const Text('Renamed welcome action')"))
except AssertionError:
    pass
else:
    raise AssertionError('runtime contract failed to detect welcome action drift')

intro = rules.split('static final introduction =', 1)[1]
parcels = re.findall(r'Parcel\((\d+), (\d+), (\d+), Direction\.(\w+), Destination\.(\w+)\)', intro)
labels = {int(i): f'Suitcase {dest.upper()}, row {int(row)+1}, column {int(col)+1}, arrow {direction}'
          for i, row, col, direction, dest in parcels}
actions = scenario['steps'][2:10]
assert [step['value'] for step in actions] == [labels[i] for i in [0, 1, 4, 2, 7, 5, 3, 6]]
assert steps['guided-cascade-a-c']['waitFor'] == 'Delivery order: B, B, C, A, B'
assert len(parcels) == 8
assert steps['clear-first-shift']['waitFor'] == f'{len(parcels)} suitcases made the flight.'
assert "${session.puzzle.orders.length} suitcases made the flight." in ui
# The rendered header, also observed in the retained Android replay dump, is
# independent of DispatchSession.shiftLabel.
header = re.search(r"'([^']*\$\{session.shift \+ 1\}[^']*)'", ui).group(1)
assert steps['start-next-shift']['waitFor'] == header.replace('${session.shift + 1}', '2')
assert "label: 'Next shift'" in ui and steps['start-next-shift']['value'] == 'Next shift'
assert {step['phase'] for step in scenario['steps']} == {'launch', 'play', 'result', 'replay'}
print('Cascade runtime scenario matches welcome, tutorial, complete puzzle and replay semantics')
PY
