"""Independently verify multi-family location-authoring browser exports."""

import argparse
from collections import deque
import hashlib
import json
from pathlib import Path
import struct


DIRECTIONS = {
    "north": (0, -1, "south", 1),
    "east": (1, 0, "west", 2),
    "south": (0, 1, "north", 4),
    "west": (-1, 0, "east", 8),
}
FAMILIES = ("branching", "loop", "spine")


def require(condition, message):
    if not condition:
        raise ValueError(message)


def sha256_bytes(value):
    return hashlib.sha256(value).hexdigest()


def edge_id(a, b):
    return "--".join(sorted((a, b)))


def flood(cells, start):
    if start not in cells:
        return set()
    reached = {start}
    pending = deque((start,))
    while pending:
        x, y = pending.popleft()
        for dx, dy, _, _ in DIRECTIONS.values():
            neighbor = (x + dx, y + dy)
            if neighbor in cells and neighbor not in reached:
                reached.add(neighbor)
                pending.append(neighbor)
    return reached


def png_dimensions(path):
    header = path.read_bytes()[:26]
    require(
        len(header) == 26
        and header[:8] == b"\x89PNG\r\n\x1a\n"
        and header[12:16] == b"IHDR",
        f"Invalid PNG: {path}",
    )
    return struct.unpack(">II", header[16:24])


def verify_graph(grid, context):
    graph = grid["graph"]
    require(len(grid["modules"]) == len(graph["nodes"]), f"{context}: module count")
    require(len(grid["doors"]) == len(graph["edges"]), f"{context}: door count")
    expected_rank = 1 if grid["family"] == "loop" else 0
    require(graph["cycleRank"] == expected_rank, f"{context}: cycle rank")
    if grid["family"] == "spine":
        require(len(graph["backbone"]) == 4, f"{context}: spine backbone")
    owner = {}
    modules = {}
    for module in grid["modules"]:
        modules[module["id"]] = module
        for cell in map(tuple, module["floorCells"]):
            require(cell not in owner, f"{context}: overlapping modules at {cell}")
            owner[cell] = module["id"]
    observed = set()
    for (x, y), module_id in owner.items():
        for dx, dy, _, _ in DIRECTIONS.values():
            other = owner.get((x + dx, y + dy))
            if other and other != module_id:
                observed.add(edge_id(module_id, other))
    planned = {edge_id(edge["a"], edge["b"]) for edge in graph["edges"]}
    require(observed == planned, f"{context}: realized adjacency differs from graph")

    for door in grid["doors"]:
        dx, dy, opposite, _ = DIRECTIONS[door["direction"]]
        a = modules[door["a"]]
        b = modules[door["b"]]
        socket_a = next(
            socket for socket in a["sockets"] if socket["direction"] == door["direction"]
        )
        socket_b = next(
            socket for socket in b["sockets"] if socket["direction"] == opposite
        )
        cells_a = list(map(tuple, door["cellsA"]))
        cells_b = list(map(tuple, door["cellsB"]))
        require(
            len(set(cells_a)) == len(set(cells_b)) == 3
            and cells_a == list(map(tuple, socket_a["cells"]))
            and cells_b == list(map(tuple, socket_b["cells"])),
            f"{context}: socket/door mismatch {door['id']}",
        )
        require(
            {(x + dx, y + dy) for x, y in cells_a} == set(cells_b),
            f"{context}: displaced passage {door['id']}",
        )


def verify_system(grid, name, context):
    system = grid[name]
    cells = {tuple(tile["cell"]) for tile in system}
    require(len(cells) == len(system) and flood(cells, next(iter(cells))) == cells,
            f"{context}: disconnected {name}")
    require(sum(tile["endpoint"] == "source" for tile in system) == 1,
            f"{context}: {name} source count")
    fixtures = {tuple(item["mount"]): item for item in grid["fixtures"]}
    for tile in system:
        cell = tuple(tile["cell"])
        internal_mask = 0
        for _, (dx, dy, _, bit) in DIRECTIONS.items():
            if (cell[0] + dx, cell[1] + dy) in cells:
                internal_mask |= bit
        fixture = fixtures.get(cell) if name == "pipes" else None
        expected_mask = internal_mask
        if fixture:
            expected_mask |= DIRECTIONS[fixture["direction"]][3]
        require(tile["mask"] == expected_mask, f"{context}: unmatched {name} port {cell}")
        require(tuple(tile["cell"]) in set(map(tuple, grid["wall"])),
                f"{context}: unsupported {name} tile {cell}")
        if tile["endpoint"] == "fixture":
            require(fixture is not None and tile.get("fixtureId") == fixture["id"],
                    f"{context}: unmatched fixture endpoint {cell}")
    return len(cells)


def verify_layers(record, context):
    grid = record["grid"]
    layers = record["layers"]
    wall = set(map(tuple, grid["wall"]))
    walk = set(map(tuple, grid["walk"]))
    collision = set(map(tuple, grid["collision"]))
    protected = set(map(tuple, layers["protectedCells"]))
    planting = layers["planting"]
    by_cell = {tuple(tile["cell"]): tile for tile in planting}
    require(len(by_cell) == len(planting), f"{context}: overlapping planting")
    obstacle_cells = {
        tuple(cell) for obstacle in grid["obstacles"] for cell in obstacle["cells"]
    }
    planters = {
        tuple(tile["cell"]) for tile in planting if tile["kind"] == "floorPlanter"
    }
    require(planters == obstacle_cells, f"{context}: planter footprints differ")
    trellises = {
        tuple(tile["cell"]): tile for tile in planting if tile["kind"] == "wallTrellis"
    }
    require(len(trellises) >= 2, f"{context}: no connected glazing architecture")
    matched_glazing = 0
    for cell, tile in trellises.items():
        require(
            tuple(tile["supportCell"]) == cell
            and cell in wall
            and cell in collision
            and cell not in walk
            and cell not in protected,
            f"{context}: unsupported trellis {tile['id']}",
        )
        neighbors = set()
        for direction, (dx, dy, opposite, bit) in DIRECTIONS.items():
            if not tile["mask"] & bit:
                continue
            neighbor_cell = (cell[0] + dx, cell[1] + dy)
            neighbor = trellises.get(neighbor_cell)
            require(neighbor is not None and neighbor.get("runId") == tile.get("runId"),
                    f"{context}: detached trellis {tile['id']}")
            require(neighbor["mask"] & DIRECTIONS[opposite][3],
                    f"{context}: nonreciprocal trellis {tile['id']}")
            neighbors.add(neighbor_cell)
        declared = {tuple(cell) for cell in tile.get("childCells", [])}
        if tile.get("parentCell") is not None:
            declared.add(tuple(tile["parentCell"]))
        require(neighbors == declared, f"{context}: trellis tree mismatch {tile['id']}")
        for port in tile["glazingPorts"]:
            dx, dy, opposite, _ = DIRECTIONS[port["direction"]]
            neighbor = trellises.get((cell[0] + dx, cell[1] + dy))
            mate = dict(port)
            mate["direction"] = opposite
            require(neighbor is not None and neighbor["glazingPorts"].count(mate) == 1,
                    f"{context}: unmatched glazing port {tile['id']}")
            matched_glazing += 1
    for run_id in {tile.get("runId") for tile in trellises.values()}:
        run = {cell for cell, tile in trellises.items() if tile.get("runId") == run_id}
        require(flood(run, next(iter(run))) == run, f"{context}: glazing run disconnected")
        require(sum(trellises[cell].get("anchor") is True for cell in run) == 1,
                f"{context}: glazing run anchor count")
    require(not grid["diagnostics"] and not layers["diagnostics"],
            f"{context}: rejected diagnostics exported")
    return {"plantingCells": len(planting), "trellisCells": len(trellises),
            "matchedDirectedGlazingPorts": matched_glazing}


def verify_record(record, family):
    grid = record["grid"]
    context = f"{family}/41"
    require(grid["family"] == family and grid["seed"] == 41, f"{context}: identity")
    floor = set(map(tuple, grid["floor"]))
    wall = set(map(tuple, grid["wall"]))
    walk = set(map(tuple, grid["walk"]))
    collision = set(map(tuple, grid["collision"]))
    reserved = set(map(tuple, grid["reserved"]))
    entry = tuple(grid["entry"])
    exit_cell = tuple(grid["exit"])
    reached = flood(walk, entry)
    require(reached == walk and exit_cell in reached, f"{context}: walk connectivity")
    require(reserved <= walk and not walk & collision, f"{context}: movement masks")
    require(collision == wall | (floor - walk), f"{context}: collision derivation")
    require(not floor & wall, f"{context}: floor/wall overlap")
    approaches = {tuple(item["approach"]) for item in grid["fixtures"]}
    require(approaches <= reached, f"{context}: unreachable fixture")
    obstacle_cells = set()
    for obstacle in grid["obstacles"]:
        cells = set(map(tuple, obstacle["cells"]))
        require(cells and cells <= floor - walk and not cells & reserved and not cells & approaches,
                f"{context}: invalid obstacle {obstacle['id']}")
        require(not cells & obstacle_cells, f"{context}: overlapping obstacles")
        obstacle_cells |= cells
    verify_graph(grid, context)
    pipe_cells = verify_system(grid, "pipes", context)
    root_cells = verify_system(grid, "roots", context)
    layer_counts = verify_layers(record, context)
    manifest = record["atlasManifest"]
    require(
        len(manifest["tiles"]) == len({tile["id"] for tile in manifest["tiles"]}) == 328
        and all(tile["footprint"] == [1, 1] for tile in manifest["tiles"]),
        f"{context}: atlas is not a reusable one-cell kit",
    )
    return {
        "family": family,
        "modules": len(grid["modules"]),
        "graphEdges": len(grid["graph"]["edges"]),
        "cycleRank": grid["graph"]["cycleRank"],
        "walkCells": len(walk),
        "floodReached": len(reached),
        "collisionCells": len(collision),
        "obstacles": len(grid["obstacles"]),
        "fixtures": len(grid["fixtures"]),
        "doors": len(grid["doors"]),
        "pipeCells": pipe_cells,
        "rootCells": root_cells,
        **layer_counts,
    }


parser = argparse.ArgumentParser()
parser.add_argument("evidence", type=Path)
parser.add_argument("--output", type=Path)
args = parser.parse_args()
base = Path(__file__).resolve().parents[1]
browser_path = args.evidence / "browser-check.json"
browser = json.loads(browser_path.read_text())
require(browser["families"] == list(FAMILIES), "Browser proof omits a topology family")
require(not browser["runtimeErrors"], "Browser runtime errors were recorded")

records = {}
summaries = []
manifest_hashes = set()
graph_signatures = set()
walk_signatures = set()
for family in FAMILIES:
    directory = args.evidence / family
    record_path = directory / "generation-record.json"
    record = json.loads(record_path.read_text())
    records[family] = record
    summaries.append(verify_record(record, family))
    manifest_hashes.add(sha256_bytes(json.dumps(record["atlasManifest"], sort_keys=True).encode()))
    graph_signatures.add(sha256_bytes(json.dumps(record["grid"]["graph"], sort_keys=True).encode()))
    walk_signatures.add(sha256_bytes(json.dumps(record["grid"]["walk"], sort_keys=True).encode()))
    for name in ("structure", "environment", "finalView", "phone", "phone-detail"):
        image = directory / f"{name}.png"
        width, height = png_dimensions(image)
        expected = (360, 800) if name.startswith("phone") else (720, 1120)
        require((width, height) == expected, f"Wrong capture size: {image}")

accepted = json.loads((base / "docs/evidence/neutral-grid/branching-grid.json").read_text())
require(records["branching"]["grid"] == accepted,
        "Accepted branching seed-41 gameplay construction changed")
require(len(manifest_hashes) == 1, "Families do not share one atlas contract")
require(len(graph_signatures) == len(walk_signatures) == 3,
        "Demonstrations are not meaningfully different constructions")

expected_cases = {
    f"{family}-{name}"
    for family in FAMILIES
    for name in ("structure", "environment", "finalView", "phone", "phone-detail")
}
results = {item["name"]: item for item in browser["results"]}
require(set(results) == expected_cases, "Browser proof case set differs")
for item in results.values():
    if item["view"] != "finalView":
        continue
    checks = item["checks"]
    require(checks["family"] == item["family"] and checks["seed"] == 41,
            f"Wrong runtime location: {item['name']}")
    if item.get("detail"):
        continue
    require(len(checks["fixtureTargets"]) == len(checks["inspect"]) == 2,
            f"Missing touch targets: {item['name']}")
    require(all(target["width"] >= 47.9 and target["height"] >= 47.9
                for target in checks["fixtureTargets"]),
            f"Undersized fixture target: {item['name']}")
    require(all(check["passed"] for check in checks["inspect"])
            and checks["navigate"]["passed"], f"Interaction failed: {item['name']}")
    if item["width"] >= 720:
        require(checks["floorInput"]["passed"], f"Movement input failed: {item['name']}")

report = {
    "schemaVersion": 1,
    "kind": "location-authoring-independent-verification",
    "method": (
        "Independent JSON graph/socket reconstruction, cardinal flood fill, collision and "
        "obstacle derivation, typed system/glazing matching, shared single-cell atlas checks, "
        "accepted-branching equality, PNG inspection and browser interaction readback"
    ),
    "families": summaries,
    "acceptedBranchingPreserved": True,
    "sharedAtlasAcrossFamilies": True,
    "distinctGraphAndWalkSignatures": True,
    "browserCases": len(results),
    "runtimeErrors": 0,
    "recordSha256": {
        family: sha256_bytes(
            (args.evidence / family / "generation-record.json").read_bytes()
        )
        for family in FAMILIES
    },
    "browserCheckSha256": sha256_bytes(browser_path.read_bytes()),
}
output = args.output or args.evidence / "independent-verification.json"
output.parent.mkdir(parents=True, exist_ok=True)
output.write_text(json.dumps(report, indent=2) + "\n")
print(json.dumps(report, indent=2))
