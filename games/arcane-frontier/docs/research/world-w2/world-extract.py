#!/usr/bin/env python3
"""Extract W2 evidence from runner output; never execute the Dart model."""
import argparse
import json
from pathlib import Path

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('log', type=Path)
parser.add_argument('--output', type=Path, default=Path(__file__).parent)
args = parser.parse_args()
markers = {
    'WORLD_REPORT ': 'world-results.json',
    'WORLD_POLICY_REPORT ': 'world-policy-results.json',
    'WORLD_MALFORMED_REPORT ': 'world-malformed-results.json',
    'WORLD_GOLDEN_REPORT ': 'world-golden-traces.json',
    'WORLD_FIXTURE_REPORT ': 'world-fixture-results.json',
}
found = {}
for line in args.log.read_text().splitlines():
    for marker, filename in markers.items():
        if marker in line:
            found[filename] = json.loads(line.split(marker, 1)[1])
if set(found) != set(markers.values()):
    raise SystemExit('Missing expected W2 report markers; no evidence written')
args.output.mkdir(parents=True, exist_ok=True)
for filename, value in found.items():
    (args.output / filename).write_text(json.dumps(value, indent=2) + '\n')
print('Extracted', len(found), 'W2 reports')
