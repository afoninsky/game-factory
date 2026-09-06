#!/usr/bin/env python3
"""Extract JSON evidence from runner output; never execute the game model."""
import argparse
import json
from pathlib import Path

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('log', type=Path)
parser.add_argument('--output', type=Path, default=Path(__file__).parent)
args = parser.parse_args()
markers = {
    'PRICING_REPORT ': 'pricing-results.json',
    'MAGIC_REPORT ': 'policy-results.json',
    'ARCHIVE_REPORT ': 'archive-results.json',
}
found = {}
for line in args.log.read_text().splitlines():
    for marker, filename in markers.items():
        if marker in line:
            found[filename] = json.loads(line.split(marker, 1)[1])
if set(found) != set(markers.values()):
    raise SystemExit('Missing expected report markers; no evidence written')
args.output.mkdir(parents=True, exist_ok=True)
for filename, value in found.items():
    (args.output / filename).write_text(json.dumps(value, indent=2) + '\n')
print('Extracted', len(found), 'reports')
