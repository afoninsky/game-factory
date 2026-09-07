"""Export retained layered interior artwork for the mobile study.

Pillow and numpy are offline authoring tools under the owner authorization in
export_art.py. Source copies require explicit --source ID PATH arguments; every
later export can run from retained masters without the generation directory.
"""

import argparse
from collections import deque
import json
from pathlib import Path
import shutil

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageOps, __version__ as pillow_version

from export_dungeon_art import alpha_metrics, composite_at, native_cutout
from export_seamless_art import sha256


GAME = Path(__file__).resolve().parents[1]
SOURCE = GAME / "art/production/layered-interiors"
OUT = GAME / "assets/images/seamless_study"
MANIFEST = SOURCE / "export-manifest.json"
PADDING = 8
ASSETS = {
    "conservatory_edge": "edge",
    "archive_edge": "edge",
    "service_edge": "edge",
    "threshold_arch": "portal",
    "conservatory_station": "station",
    "archive_station": "station",
    "service_station": "station",
}
# Widths are review bounds, not a claim about the final renderer placement.
VALIDATION_WIDTHS = (180, 280)
# Initial renderer envelopes, recorded separately from the wider art studies.
RUNTIME_BOUNDS = {
    "conservatory_edge": [(225, 119), (121, 65)],
    "archive_edge": [(225, 119), (121, 65)],
    "service_edge": [(225, 119), (121, 65)],
    "threshold_arch": [(143, 130)],
    "conservatory_station": [(199, 165)],
    "archive_station": [(199, 165)],
    "service_station": [(199, 165)],
}
# Populate only after visual inspection. Points refer to the untrimmed master.
FOCUS_SOURCE_NORMALIZED = {
    "conservatory_station": [{"label": "front-valve-wheel", "point": [0.4332, 0.6611]}],
    "archive_station": [{"label": "open-reference-book", "point": [0.5944, 0.4004]}],
    "service_station": [{"label": "front-service-wheel", "point": [0.4333, 0.6056]}],
}
GEOMETRY_SOURCE_NORMALIZED = {
    "threshold_arch": {
        "postGroundContacts": [[0.1823, 0.9043], [0.8646, 0.8262]],
        "clearThresholdEnds": [[0.266, 0.832], [0.712, 0.777]],
        "clearAperturePolygon": [[0.255, 0.49], [0.30, 0.415], [0.42, 0.373], [0.515, 0.348], [0.60, 0.343], [0.71, 0.355], [0.71, 0.77], [0.27, 0.823]],
    },
    "conservatory_station": {"frontGroundContact": [[0.50, 0.92]]},
    "archive_station": {"frontGroundContact": [[0.60, 0.86]]},
    "service_station": {"frontGroundContact": [[0.45, 0.77]]},
}
EXTRACTION = {
    "conservatory_edge": {"mode": "neutral-light", "allNeutralGaps": True, "seeds": []},
    "archive_edge": {"mode": "neutral-light", "allNeutralGaps": True, "seeds": []},
    "service_edge": {"mode": "neutral-light", "allNeutralGaps": True, "seeds": []},
    "threshold_arch": {"mode": "neutral-light", "seeds": [(0.5, 0.58), (0.54492, 0.18262), (0.48112, 0.18945)]},
    "conservatory_station": {"mode": "neutral-light", "seeds": [(0.25, 0.59), (0.69, 0.71), (0.71, 0.18), (0.70293, 0.11328), (0.74723, 0.70605), (0.73225, 0.13574), (0.24104, 0.76758), (0.67622, 0.69824), (0.23127, 0.58105), (0.69446, 0.26562), (0.67687, 0.90527), (0.30358, 0.64062), (0.28404, 0.5957), (0.47622, 0.20703), (0.69446, 0.07715), (0.21173, 0.75293), (0.6658, 0.08105), (0.68404, 0.29395), (0.73094, 0.08496), (0.62671, 0.08008), (0.54137, 0.81055), (0.65668, 0.69336), (0.4684, 0.22559), (0.79609, 0.28418), (0.29511, 0.77832), (0.68664, 0.10352), (0.29707, 0.67871)]},
    "archive_station": {"mode": "neutral-light", "seeds": [(0.60, 0.72), (0.82, 0.83), (0.70, 0.18), (0.73568, 0.20996), (0.57292, 0.64453)]},
    "service_station": {"mode": "neutral-black", "seeds": [(0.54938, 0.33162), (0.44877, 0.28939), (0.75556, 0.34398), (0.22531, 0.24923), (0.33519, 0.22657)]},
}
# Inspected spaces between roots and the bench, and within lamp scrollwork.
# These source-normalized rectangles only remove near-neutral matte pixels;
# the cloche, lamp light and pale masonry faces are outside the gap regions.
EXTRACTION["conservatory_station"]["gapRegions"] = [
    [0.187050, 0.723394, 0.298389, 0.801886],
    [0.505783, 0.772451, 0.571277, 0.842767],
    [0.646594, 0.875472, 0.752474, 0.949058],
    [0.705537, 0.082375, 0.752474, 0.183761],
    [0.707721, 0.239359, 0.751383, 0.276970],
    [0.705537, 0.945788, 0.787404, 0.986669],
    [0.231804, 0.813332, 0.272191, 0.857484],
]


def relative(path):
    return str(path.relative_to(GAME))


def background_cutout(master, name):
    if master.mode == "RGBA":
        return master, {"method": "native-source-alpha"}
    if master.mode != "RGB":
        raise ValueError(f"Unsupported source mode: {name} / {master.mode}")
    rgb = np.asarray(master).astype(np.int16)
    low, high = rgb.min(axis=2), rgb.max(axis=2)
    settings = EXTRACTION[name]
    if settings["mode"] == "neutral-light":
        eligible = (low >= 230) & ((high - low) <= 12)
    else:
        eligible = (high <= 12) & ((high - low) <= 6)
    height, width = eligible.shape
    background = np.zeros_like(eligible)
    queue = deque()

    def push(x, y):
        if 0 <= x < width and 0 <= y < height and eligible[y, x] and not background[y, x]:
            background[y, x] = True
            queue.append((x, y))

    for x in range(width):
        push(x, 0)
        push(x, height - 1)
    for y in range(height):
        push(0, y)
        push(width - 1, y)
    for x, y in settings["seeds"]:
        push(round(x * width), round(y * height))
    while queue:
        x, y = queue.popleft()
        push(x - 1, y)
        push(x + 1, y)
        push(x, y - 1)
        push(x, y + 1)
    if settings.get("allNeutralGaps"):
        background |= eligible
    gap_gate = (low >= 215) & ((high - low) <= 22)
    for x0, y0, x1, y1 in settings.get("gapRegions", []):
        xs = slice(round(x0 * width), round(x1 * width))
        ys = slice(round(y0 * height), round(y1 * height))
        background[ys, xs] |= gap_gate[ys, xs]
    # Remove only a two-source-pixel band of neutral light contamination beside
    # established background. Colored foliage/metal and interior glints survive.
    fringe_pixels = 0
    if settings["mode"] == "neutral-light":
        fringe_gate = (low >= 185) & ((high - low) <= 26)
        for _ in range(2):
            adjacent = np.asarray(Image.fromarray(background).filter(ImageFilter.MaxFilter(3)))
            fringe = adjacent & ~background & fringe_gate
            fringe_pixels += int(fringe.sum())
            background |= fringe
    alpha = np.where(background, 0, 255).astype(np.uint8)
    output_rgb = np.asarray(master).copy()
    output_rgb[background] = 0
    return Image.fromarray(np.dstack((output_rgb, alpha))), {
        "method": "owner-authorized-neutral-background-extraction",
        "backgroundMode": settings["mode"],
        "colorGate": "minRGB>=230,channelRange<=12" if settings["mode"] == "neutral-light" else "maxRGB<=12,channelRange<=6",
        "topology": "all strict neutral gaps" if settings.get("allNeutralGaps") else "exterior-connected eligible pixels plus visually inspected enclosed-hole seeds and bounded gap regions",
        "sourceNormalizedHoleSeeds": [list(seed) for seed in settings["seeds"]],
        "sourceNormalizedGapRegions": settings.get("gapRegions", []),
        "gapRegionColorGate": "minRGB>=215,channelRange<=22" if settings.get("gapRegions") else None,
        "edgeMatteCleanup": "two source pixels beside established background; minRGB>=185,channelRange<=26" if settings["mode"] == "neutral-light" else None,
        "edgeMattePixelsRemoved": fringe_pixels,
        "backgroundPixelsRemoved": int(background.sum()),
        "sourceHadNativeAlpha": False,
    }


def export_point(point, master, trim, content_size, output):
    source_x, source_y = point[0] * master.width, point[1] * master.height
    export_x = PADDING + (source_x - trim[0]) * content_size[0] / (trim[2] - trim[0])
    export_y = PADDING + (source_y - trim[1]) * content_size[1] / (trim[3] - trim[1])
    if not (0 <= export_x < output.width and 0 <= export_y < output.height):
        raise ValueError("Proposed attachment point outside exported asset")
    return [round(export_x / output.width, 6), round(export_y / output.height, 6)]


def focus_proposals(name, master, trim, content_size, output):
    proposals = []
    for proposal in FOCUS_SOURCE_NORMALIZED.get(name, []):
        proposals.append({
            "label": proposal["label"],
            "sourceNormalized": proposal["point"],
            "exportNormalized": export_point(proposal["point"], master, trim, content_size, output),
            "status": "visual-proposal-not-gameplay-or-hitbox-definition",
        })
    return proposals


def geometry_proposals(name, master, trim, content_size, output):
    return {
        label: {
            "sourceNormalized": points,
            "exportNormalized": [export_point(point, master, trim, content_size, output) for point in points],
        }
        for label, points in GEOMETRY_SOURCE_NORMALIZED.get(name, {}).items()
    }


def validation_sheet(assets):
    if not assets:
        return []
    # Native exports plus two phone-size samples, each on both backgrounds.
    row_height = 816
    sheet = Image.new("RGB", (2560, row_height * len(assets)), "#e5e0cf")
    draw = ImageDraw.Draw(sheet)
    for row, asset in enumerate(assets):
        top = row * row_height
        sprite = Image.open(GAME / asset["path"])
        draw.rectangle((784, top, 1567, top + row_height - 1), fill="#172a2d")
        draw.rectangle((1872, top, 2175, top + row_height - 1), fill="#172a2d")
        for left, color in ((0, "#172a2d"), (784, "#f4ead0")):
            draw.text((left + 8, top + 8), asset["id"] + " / exported pixels", fill=color)
            composite_at(sheet, sprite, (left + (784 - sprite.width) // 2, top + 32))
        for sample_index, width in enumerate(VALIDATION_WIDTHS):
            sample = ImageOps.contain(sprite, (width, 300), Image.Resampling.LANCZOS)
            sample_top = top + 36 + sample_index * 372
            for left, color in ((1568, "#172a2d"), (1872, "#f4ead0")):
                draw.text((left + 8, sample_top - 22), f"Phone bound {width}px / {sample.width} x {sample.height}", fill=color)
                composite_at(sheet, sample, (left + (304 - sample.width) // 2, sample_top))
        cursor = top + 8
        for width, height in RUNTIME_BOUNDS[asset["id"]]:
            sample = ImageOps.contain(sprite, (width, height), Image.Resampling.LANCZOS)
            draw.text((2184, cursor), f"Renderer envelope {width} x {height} / actual {sample.width} x {sample.height}", fill="#172a2d")
            cursor += 22
            composite_at(sheet, sample, (2176 + (384 - sample.width) // 2, cursor))
            cursor += sample.height + 12
            draw.rectangle((2176, cursor, 2559, cursor + sample.height + 15), fill="#172a2d")
            composite_at(sheet, sample, (2176 + (384 - sample.width) // 2, cursor + 8))
            cursor += sample.height + 30
        if cursor > top + row_height:
            raise ValueError("Renderer validation samples exceed their contact-sheet row")
    path = SOURCE / "alpha-validation.png"
    sheet.save(path, optimize=True)
    return [{"path": relative(path), "sha256": sha256(path), "size": list(sheet.size)}]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", nargs=2, action="append", default=[], metavar=("ID", "PATH"))
    args = parser.parse_args()
    previous = json.loads(MANIFEST.read_text()) if MANIFEST.exists() else {}
    previous_sources = {item["id"]: item for item in previous.get("sources", [])}
    supplied = {}
    # Validate all supplied copy operations before mutating the retained set.
    for name, raw_path in args.source:
        if name not in ASSETS or name in supplied:
            parser.error(f"Unknown or repeated source ID: {name}")
        origin = Path(raw_path).expanduser().resolve(strict=True)
        destination = SOURCE / f"{name}-master.png"
        if destination.exists() and sha256(destination) != sha256(origin):
            raise ValueError(f"Refusing to replace a different retained master: {name}")
        supplied[name] = origin
    SOURCE.mkdir(parents=True, exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    for name, origin in supplied.items():
        destination = SOURCE / f"{name}-master.png"
        if not destination.exists():
            shutil.copyfile(origin, destination)

    sources, assets, missing = [], [], []
    for name, role in ASSETS.items():
        path = SOURCE / f"{name}-master.png"
        prior = previous_sources.get(name, {})
        origin = str(supplied[name]) if name in supplied else prior.get("generatedOrigin")
        source_record = {
            "id": name,
            "path": relative(path),
            "generatedOrigin": origin,
            "editedFrom": prior.get("editedFrom"),
            "status": "retained" if path.exists() else "awaiting-master",
        }
        if not path.exists():
            missing.append(name)
            sources.append(source_record)
            continue
        source_sha = sha256(path)
        if prior.get("sha256") not in (None, source_sha):
            raise ValueError(f"Retained master changed since the previous export: {name}")
        master = Image.open(path)
        prepared, extraction = background_cutout(master, name)
        if prepared.getchannel("A").getbbox() is None:
            raise ValueError(f"Source has no visible artwork: {name}")
        source_alpha = alpha_metrics(prepared)
        if source_alpha["transparent"] == 0 or source_alpha["max"] == 0:
            raise ValueError(f"Prepared artwork must have visible and transparent pixels: {name}")
        source_record.update({
            "sha256": source_sha,
            "size": list(master.size),
            "mode": master.mode,
            "nativeAlpha": alpha_metrics(master) if master.mode == "RGBA" else None,
            "preparedAlpha": source_alpha,
            "extraction": extraction,
        })
        output, trim, content_size = native_cutout(prepared)
        output_path = OUT / f"{name}.png"
        output.save(output_path, optimize=True)
        alpha = alpha_metrics(output)
        if not alpha["perimeterTransparent"]:
            raise ValueError(f"Export perimeter must have zero alpha: {name}")
        sources.append(source_record)
        assets.append({
            "id": name,
            "kind": "sprite",
            "role": role,
            "path": relative(output_path),
            "source": relative(path),
            "sha256": sha256(output_path),
            "size": list(output.size),
            "mode": output.mode,
            "decodedBytesRgba8": output.width * output.height * 4,
            "alpha": alpha,
            "sourceTrim": trim,
            "resampledContentSize": content_size,
            "paddingPx": PADDING,
            "pivotNormalized": [0.5, (output.height - PADDING) / output.height],
            "allowedTransforms": ["translate", "uniform-scale"],
            "focusProposals": focus_proposals(name, master, trim, content_size, output),
            "geometryProposals": geometry_proposals(name, master, trim, content_size, output),
            "initialRuntimeBounds": [list(bound) for bound in RUNTIME_BOUNDS[name]],
            "extraction": extraction,
            "sizing": "Full nonzero-alpha bounds; uniform premultiplied Lanczos downsample; eight-pixel transparent padding",
        })
    manifest = {
        "schemaVersion": 1,
        "status": "awaiting-generated-masters" if missing else "exported-awaiting-assembled-review",
        "exporter": relative(Path(__file__)),
        "exporterSha256": sha256(Path(__file__)),
        "sharedNativeAlphaExporter": "tool/export_dungeon_art.py",
        "sharedNativeAlphaExporterSha256": sha256(Path(__file__).with_name("export_dungeon_art.py")),
        "hashHelper": "tool/export_seamless_art.py",
        "hashHelperSha256": sha256(Path(__file__).with_name("export_seamless_art.py")),
        "authoringDependencies": {"Pillow": pillow_version, "numpy": np.__version__},
        "sources": sources,
        "missingMasters": missing,
        "assets": assets,
        "totalDecodedBytesRgba8": sum(asset["decodedBytesRgba8"] for asset in assets),
        "validationImages": validation_sheet(assets),
        "phoneValidationWidthBounds": list(VALIDATION_WIDTHS),
        "limitations": [
            "Native alpha is preserved when supplied; these RGB masters require explicitly documented deterministic background extraction.",
            "Center-bottom pivots are presentation anchors, not wall sockets or collision footprints.",
            "Station focus points are proposals from visible artwork, not accepted hit targets or gameplay bindings.",
            "Visual review and assembled mobile rendering remain required; file metrics do not establish owner acceptance.",
        ],
    }
    MANIFEST.write_text(json.dumps(manifest, indent=2) + "\n")
    print(json.dumps({
        "exported": len(assets), "missingMasters": missing,
        "decodedMiB": round(manifest["totalDecodedBytesRgba8"] / 1048576, 3),
        "sizes": {asset["id"]: asset["size"] for asset in assets},
    }, indent=2))


if __name__ == "__main__":
    main()
