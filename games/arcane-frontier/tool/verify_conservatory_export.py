"""Verify exported construction; optionally pin the owner-accepted source art.

Standard-library only. Normal mode allows new artwork that obeys the current
golden-slice contracts. --verify-accepted-baseline additionally verifies the
immutable receipt; do not rewrite that receipt to make a future revision pass.
"""
import argparse
from collections import deque
import hashlib
import json
from pathlib import Path
import struct

DIRECTIONS = {'north': (0, -1, 'south', 1), 'east': (1, 0, 'west', 2),
              'south': (0, 1, 'north', 4), 'west': (-1, 0, 'east', 8)}
GLAZING_SECTIONS = {('conservatory-glazing-rail', .05, .1875),
                    ('conservatory-glazing-rail', .05, .8125),
                    ('conservatory-glass', .625, .5)}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def sha256(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def port_key(port):
    return port['direction'], port['profile'], port['width'], port['edgeOffset']


def verify_glazing(data):
    wall = set(map(tuple, data['grid']['wall']))
    protected = set(map(tuple, data['layers']['protectedCells']))
    planting = [tile for tile in data['layers']['planting'] if tile['kind'] == 'wallTrellis']
    tiles = {tuple(tile['cell']): tile for tile in planting}
    require(len(tiles) == len(planting) == 50, 'Expected fifty unique wall supports')
    atlas = {tile['id']: tile for tile in data['atlasManifest']['tiles']}
    count = 0
    for (x, y), tile in tiles.items():
        require(tuple(tile['supportCell']) == (x, y) and (x, y) in wall and (x, y) not in protected,
                f'Unsupported glazing: {tile["id"]}')
        expected = {(direction, profile, width, offset)
                    for direction, (_, _, _, bit) in DIRECTIONS.items() if tile['mask'] & bit
                    for profile, width, offset in GLAZING_SECTIONS}
        ports = tile['glazingPorts']
        require(len(ports) == len(expected) and {port_key(port) for port in ports} == expected,
                f'Missing, duplicate or undeclared glazing profile: {tile["id"]}')
        central = {(direction, 'conservatory-trellis', .1, .5)
                   for direction, (_, _, _, bit) in DIRECTIONS.items() if tile['mask'] & bit}
        atlas_id = f'trellis/{tile["mask"]}/{tile["variant"]}'
        rendered_ports = atlas[atlas_id]['ports']
        require(len(rendered_ports) == len(expected | central)
                and {port_key(port) for port in rendered_ports} == expected | central,
                f'Atlas/socket disagreement: {atlas_id}')
        for port in ports:
            dx, dy, opposite, _ = DIRECTIONS[port['direction']]
            neighbour = tiles.get((x + dx, y + dy))
            require(neighbour is not None and neighbour['runId'] == tile['runId'],
                    f'Glazing port has no connected bay: {tile["id"]}')
            require(sum(candidate == dict(port, direction=opposite)
                        for candidate in neighbour['glazingPorts']) == 1,
                    f'Nonreciprocal glazing endpoint: {tile["id"]} {port}')
            count += 1
    return {'method': 'Independent reciprocal profile/width/offset and atlas-contract matching on exported glazing sockets',
            'wallCells': len(tiles), 'matchedDirectedPorts': count,
            'allSupportedByAcceptedWalls': True, 'atlasPortContractsMatch': True}


def verify_accepted_baseline(evidence, game_root, receipt_path):
    receipt = json.loads(receipt_path.read_text())
    require(receipt['kind'] == 'owner-visual-structural-acceptance'
            and receipt['game'] == 'arcane-frontier' and receipt['outcome'] == 'ACCEPT',
            'Receipt is not an Arcane Frontier owner acceptance')
    require(receipt['scope']['family'] == 'branching' and receipt['scope']['seed'] == 41,
            'Receipt does not cover the current golden slice')
    repo_root = game_root.parent.parent
    for key in ('verification', 'typedFeedback'):
        linked = receipt[key]
        path = repo_root / linked['path']
        require(not Path(linked['path']).is_absolute()
                and path.resolve().is_relative_to(game_root.resolve())
                and not path.is_symlink(), f'Invalid linked receipt path: {key}')
        require(path.is_file() and sha256(path) == linked['sha256'],
                f'Linked acceptance receipt hash mismatch: {key}')
    assets = {f'assets/images/conservatory_tiles/{name}.png'
              for name in ('floor-material', 'wall-material', 'plant-rosette', 'workstation')}
    source = {f'lib/location_framework/{name}.dart'
              for name in ('grid_location', 'conservatory_layers', 'conservatory_tiles',
                           'conservatory_renderer', 'conservatory_screen')}
    exports = {f'docs/evidence/buried-conservatory/{name}'
               for name in ('generation-record.json', 'tile-manifest.json', 'tile-atlas.png')}
    hashes = receipt['acceptedFiles']
    require(assets | source | exports <= hashes.keys(), 'Receipt omits required art/source/export hashes')
    for relative, expected in hashes.items():
        path = game_root / relative
        require(not Path(relative).is_absolute() and path.resolve().is_relative_to(game_root.resolve())
                and not path.is_symlink(), f'Invalid accepted file path: {relative}')
        require(path.is_file() and sha256(path) == expected, f'Accepted file hash mismatch: {relative}')
    for relative in exports:
        path = evidence / Path(relative).name
        require(sha256(path) == hashes[relative], f'Export differs from accepted baseline: {path.name}')
    for name in ('tile-atlas.png', 'tile-manifest.json'):
        retained = game_root / 'art/production/conservatory-tiles' / name
        expected = hashes[f'docs/evidence/buried-conservatory/{name}']
        require(sha256(retained) == expected, f'Retained production kit differs from accepted export: {name}')
    require(sha256(evidence / 'tile-atlas.png') == receipt['atlasSha256'], 'Atlas differs from owner acceptance')
    return {'receiptSha256': sha256(receipt_path), 'acceptedFilesChecked': len(hashes),
            'sourceAssetsChecked': len(assets), 'retainedKitCopiesChecked': 2,
            'linkedReceiptsChecked': 2, 'exactAcceptedArt': True}

parser = argparse.ArgumentParser()
parser.add_argument('evidence', type=Path)
parser.add_argument('--output-dir', type=Path, help='Report destination; defaults to the evidence directory')
parser.add_argument('--verify-accepted-baseline', action='store_true',
                    help='Also require byte-exact art/source/export hashes from the owner receipt')
parser.add_argument('--acceptance-receipt', type=Path)
args = parser.parse_args()
base = Path(__file__).resolve().parents[1]
record_path = args.evidence / 'generation-record.json'
record = json.loads(record_path.read_text())
accepted = json.loads((base / 'docs/evidence/neutral-grid/branching-grid.json').read_text())
grid = record['grid']
require(grid == accepted, 'Rendered gameplay grid differs from accepted neutral branching41')
walk = set(map(tuple, grid['walk']))
reserved = set(map(tuple, grid['reserved']))
collision = set(map(tuple, grid['collision']))
entry = tuple(grid['entry'])
require(entry in walk, 'Entry is not walkable')
reached, queue = {entry}, deque([entry])
while queue:
    x, y = queue.popleft()
    for neighbor in ((x+1,y), (x-1,y), (x,y+1), (x,y-1)):
        if neighbor in walk and neighbor not in reached:
            reached.add(neighbor)
            queue.append(neighbor)
require(reached == walk and reserved <= walk and not walk & collision, 'Walk/reserved/collision masks disagree')
require(tuple(grid['exit']) in reached and all(tuple(f['approach']) in reached for f in grid['fixtures']),
        'Exit or fixture approach is unreachable')
require(not grid['diagnostics'] and not record['layers']['diagnostics'], 'Export contains rejected diagnostics')
manifest = record['atlasManifest']
require(json.loads((args.evidence / 'tile-manifest.json').read_text()) == manifest,
        'Exported manifest differs from generation record')
header = (args.evidence / 'tile-atlas.png').read_bytes()[:33]
require(len(header) == 33 and header[:8] == b'\x89PNG\r\n\x1a\n' and header[12:16] == b'IHDR',
        'Invalid atlas PNG header')
width, height, depth, color_type = struct.unpack('>IIBB', header[16:26])
require(depth == 8 and color_type == 6 and manifest['atlasPixels'] == [width, height],
        'Atlas must be an 8-bit RGBA PNG matching manifest dimensions')
require(len(manifest['tiles']) == len({t['id'] for t in manifest['tiles']}) == 328,
        'Expected 328 distinct single-cell tiles')
rectangles = set()
for tile in manifest['tiles']:
    x, y, w, h = tile['rect']
    require(tile['footprint'] == [1, 1] and [w, h] == [64, 64]
            and x >= 0 and y >= 0 and x + w <= width and y + h <= height,
            f'Invalid cell rectangle: {tile["id"]}')
    require(all(x + w <= ax or ax + aw <= x or y + h <= ay or ay + ah <= y
                for ax, ay, aw, ah in rectangles), f'Overlapping cell rectangle: {tile["id"]}')
    rectangles.add((x, y, w, h))
glazing = verify_glazing(record)
report = {
    'method': 'Independent cardinal BFS, complete accepted neutral branching seed41 equality, and atlas/glazing contract verification',
    'exactAcceptedGrid': True,
    'walkCells': len(walk), 'floodReached': len(reached),
    'reservedCells': len(reserved), 'reachableApproaches': len(grid['fixtures']),
    'obstacles': len(grid['obstacles']), 'doorAssemblies': len(grid['doors']),
    'singleCellTiles': len(manifest['tiles']),
    'recordSha256': hashlib.sha256(record_path.read_bytes()).hexdigest(),
    'atlasSha256': hashlib.sha256((args.evidence/'tile-atlas.png').read_bytes()).hexdigest(),
    'matchedDirectedGlazingPorts': glazing['matchedDirectedPorts'],
}
if args.verify_accepted_baseline:
    receipt = args.acceptance_receipt or base / 'docs/evidence/buried-conservatory/owner-acceptance.json'
    report['acceptedBaseline'] = verify_accepted_baseline(args.evidence, base, receipt)
output = args.output_dir or args.evidence
output.mkdir(parents=True, exist_ok=True)
(output / 'independent-verification.json').write_text(json.dumps(report, indent=2)+'\n')
(output / 'independent-glazing-ports.json').write_text(json.dumps(glazing, indent=2)+'\n')
print(json.dumps(report, indent=2))
