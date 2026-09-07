"""Independently flood-fill final masks exported by the Flutter review route."""
import argparse
from collections import deque
import hashlib
import json
from pathlib import Path

parser = argparse.ArgumentParser()
parser.add_argument('evidence', type=Path)
args = parser.parse_args()

def cell(value):
    return tuple(value)

def cells(values):
    return {cell(value) for value in values}

results = []
for family in ('branching', 'loop', 'spine'):
    path = args.evidence / f'{family}-grid.json'
    data = json.loads(path.read_text())
    walk = cells(data['walk'])
    reserved = cells(data['reserved'])
    collision = cells(data['collision'])
    entry, exit_cell = cell(data['entry']), cell(data['exit'])
    assert entry in walk and exit_cell in walk
    reached, queue = {entry}, deque([entry])
    while queue:
        x, y = queue.popleft()
        for neighbour in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if neighbour in walk and neighbour not in reached:
                reached.add(neighbour)
                queue.append(neighbour)
    assert reached == walk, f'{family}: isolated final walk cells'
    assert reserved <= walk, f'{family}: reserved route blocked'
    assert not collision & walk, f'{family}: collision/walk disagreement'
    assert not data['diagnostics'], f'{family}: model rejected construction'
    infill = cells(data['wallInfill'])
    assert infill <= cells(data['wall']) and not infill & cells(data['floor'])
    if family == 'loop':
        assert infill == {(8, 21), (14, 21)}, 'Rejected corner holes reappeared'
    for fixture in data['fixtures']:
        assert cell(fixture['approach']) in reached
        assert cell(fixture['cell']) in collision
        assert cell(fixture['mount']) in cells(data['wall'])
    for obstacle in data['obstacles']:
        footprint = cells(obstacle['cells'])
        assert footprint <= collision and not footprint & reserved
    results.append({
        'family': family,
        'seed': data['seed'],
        'walkCells': len(walk),
        'floodReached': len(reached),
        'reservedCells': len(reserved),
        'structuralInfillCells': len(infill),
        'reachableApproaches': len(data['fixtures']),
        'doorAssemblies': len(data['doors']),
        'obstacles': len(data['obstacles']),
        'rejectedObstacleProposals': data['rejectedObstacles'],
        'gridSha256': hashlib.sha256(path.read_bytes()).hexdigest(),
    })
report = {'method': 'Independent Python cardinal BFS over exported final walk mask', 'results': results}
(args.evidence / 'independent-flood-fill.json').write_text(json.dumps(report, indent=2) + '\n')
print(json.dumps(report, indent=2))
