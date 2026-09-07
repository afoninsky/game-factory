"""Export repeatable materials and chroma-keyed sprites for the art study.

Uses the owner's 2026-09-06 offline image-processing authorization recorded in
export_art.py. Pillow and numpy are authoring tools, not game dependencies.
"""

from collections import deque
import hashlib
import json
from pathlib import Path
import shutil

import numpy as np
from PIL import Image, ImageDraw, ImageFilter


GAME = Path(__file__).resolve().parents[1]
SOURCE = GAME / "art/production/seamless-study"
OUT = GAME / "assets/images/seamless_study"
GENERATED = Path(
    "/home/codex/.codex/generated_images/01a07b24-cf30-7b10-9fe0-c3b33f351ceb"
)
MATTES = {
    "vegetation-matte.png": "exec-c493d8a4-ad8d-4d26-b3c8-f31f555ff054.png",
    "interactables-matte.png": "exec-02abade3-eb0d-41ec-bb69-1fe853489ee9.png",
}
GROUPS = {
    "vegetation-matte.png": (
        "fern", "ivy", "reeds", "stump", "fallen_column", "boulders"
    ),
    "interactables-matte.png": (
        "valve", "specimen", "lectern", "lantern", "sentinel", "instrument"
    ),
}
MATERIALS = ("limestone_dust", "earth", "moss", "water", "ash", "limestone")
PADDING = 8
# Measured inter-object gutters differ slightly from the nominal 512px cells.
# In particular, retain the sentinel's complete head and the boulders' left ivy.
CROPS = {
    "fern": [0, 0, 512, 496],
    "ivy": [512, 0, 1000, 496],
    "reeds": [1000, 0, 1536, 496],
    "stump": [0, 496, 528, 1024],
    "fallen_column": [528, 496, 984, 1024],
    "boulders": [984, 496, 1536, 1024],
    "valve": [0, 0, 512, 480],
    "specimen": [512, 0, 1024, 480],
    "lectern": [1024, 0, 1536, 480],
    "lantern": [0, 480, 512, 1024],
    "sentinel": [512, 480, 1024, 1024],
    "instrument": [1024, 480, 1536, 1024],
}


def sha256(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def exterior_connected(eligible):
    height, width = eligible.shape
    outside = np.zeros_like(eligible)
    queue = deque()

    def push(x, y):
        if 0 <= x < width and 0 <= y < height and eligible[y, x] and not outside[y, x]:
            outside[y, x] = True
            queue.append((x, y))

    for x in range(width):
        push(x, 0)
        push(x, height - 1)
    for y in range(height):
        push(0, y)
        push(width - 1, y)
    while queue:
        x, y = queue.popleft()
        push(x - 1, y)
        push(x + 1, y)
        push(x, y - 1)
        push(x, y + 1)
    return outside


def cutout(image, name, crop):
    rgb = np.asarray(image.convert("RGB"), dtype=np.float64)
    red, green, blue = rgb.transpose(2, 0, 1)
    chroma = np.minimum(red, blue) - green
    balanced = np.abs(red - blue)
    # The wider key is allowed only when connected to the crop exterior.
    # The enclosed-hole gate is specific to the observed magenta/pink matte.
    eligible = (red > 140) & (blue > 140) & (green < 90) & (chroma > 95) & (balanced < 70)
    # The generator shades some enclosed matte gaps pink rather than #ff00ff.
    # Magenta excess identifies these without touching pale glass/ceramic.
    gap_key = (red > 120) & (blue > 110) & (chroma > 38) & (balanced < 95)
    protected = np.zeros(red.shape, dtype=bool)
    if name == "instrument":
        yy, xx = np.indices(red.shape)
        protected = ((xx + crop[0] - 1218) / 27) ** 2 + ((yy + crop[1] - 729) / 30) ** 2 <= 1
    eligible &= ~protected
    gap_key &= ~protected
    background = exterior_connected(eligible) | gap_key
    adjacent = np.asarray(
        Image.fromarray((background * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(13))
    ) > 0
    alpha = np.ones(red.shape, dtype=np.float64)
    edge = adjacent & ~background & ~protected & (chroma > 8)
    key_color = np.median(rgb[background], axis=0)
    key_chroma = max(1.0, min(key_color[0], key_color[2]) - key_color[1])
    alpha[edge] = np.clip(1.0 - chroma[edge] / key_chroma, 0.0, 1.0)
    # Undo magenta compositing only at keyed silhouette boundaries.
    rgb[edge] = np.clip(
        (rgb[edge] - key_color * (1.0 - alpha[edge, None]))
        / np.maximum(alpha[edge, None], 0.01),
        0.0, 255.0,
    )
    alpha[background] = 0.0
    alpha_u8 = np.rint(alpha * 255).astype(np.uint8)
    alpha_u8[alpha_u8 < 6] = 0
    rgb[alpha_u8 == 0] = 0
    result = Image.fromarray(np.dstack((np.rint(rgb).astype(np.uint8), alpha_u8)))
    trim = result.getbbox()
    if trim is None:
        raise ValueError("Chroma extraction produced an empty sprite")
    sprite = result.crop(trim)
    padded = Image.new("RGBA", (sprite.width + PADDING * 2, sprite.height + PADDING * 2))
    padded.alpha_composite(sprite, (PADDING, PADDING))
    return padded, list(trim), key_color.round(2).tolist()


def seam_metrics(image):
    rgb = np.asarray(image.convert("RGB"), dtype=np.float64)
    horizontal = np.abs(rgb[:, 1:] - rgb[:, :-1]).mean()
    vertical = np.abs(rgb[1:] - rgb[:-1]).mean()
    edge_x = np.abs(rgb[:, 0] - rgb[:, -1]).mean()
    edge_y = np.abs(rgb[0] - rgb[-1]).mean()
    return {
        "meanInteriorAdjacentRgbDeltaX": round(float(horizontal), 4),
        "meanInteriorAdjacentRgbDeltaY": round(float(vertical), 4),
        "meanWrapRgbDeltaX": round(float(edge_x), 4),
        "meanWrapRgbDeltaY": round(float(edge_y), 4),
        "wrapToInteriorRatioX": round(float(edge_x / max(horizontal, 0.001)), 4),
        "wrapToInteriorRatioY": round(float(edge_y / max(vertical, 0.001)), 4),
    }


def wrap_crossfade(rgb, axis, overlap=64):
    values = np.moveaxis(rgb, axis, 0)
    length = len(values) - overlap
    result = values[:length].copy()
    weight = np.linspace(0.0, 1.0, overlap)
    weight = (weight * weight * (3.0 - 2.0 * weight))[:, None, None]
    # Across the resulting wrap, source pixels length-1 and length are adjacent.
    # The original left/right discontinuity is hidden inside a smooth overlap.
    result[:overlap] = values[length:] * (1.0 - weight) + values[:overlap] * weight
    return np.moveaxis(result, 0, axis)


def repeatable(image):
    rgb = np.asarray(image.convert("RGB"), dtype=np.float64)
    rgb = wrap_crossfade(wrap_crossfade(rgb, 1), 0)
    return Image.fromarray(np.rint(rgb).astype(np.uint8)).resize(
        (512, 512), Image.Resampling.LANCZOS
    ).convert("RGBA")


def export_record(name, image, source_name, source_crop, kind, extra=None):
    path = OUT / f"{name}.png"
    image.save(path, optimize=True)
    alpha = np.asarray(image.getchannel("A"))
    if kind == "sprite":
        assert np.all(alpha[0] == 0) and np.all(alpha[-1] == 0)
        assert np.all(alpha[:, 0] == 0) and np.all(alpha[:, -1] == 0)
        assert np.any(alpha == 255)
    else:
        assert np.all(alpha == 255)
    record = {
        "id": name,
        "kind": kind,
        "path": str(path.relative_to(GAME)),
        "source": source_name,
        "sourceCrop": source_crop,
        "sha256": sha256(path),
        "size": list(image.size),
        "mode": image.mode,
        "decodedBytesRgba8": image.width * image.height * 4,
        "alpha": {
            "transparent": int(np.sum(alpha == 0)),
            "partial": int(np.sum((alpha > 0) & (alpha < 255))),
            "opaque": int(np.sum(alpha == 255)),
            "perimeterTransparent": bool(
                np.all(alpha[0] == 0) and np.all(alpha[-1] == 0)
                and np.all(alpha[:, 0] == 0) and np.all(alpha[:, -1] == 0)
            ),
        },
        "pivotNormalized": [0.5, (image.height - PADDING) / image.height]
        if kind == "sprite" else [0.0, 0.0],
        "allowedTransforms": ["translate", "uniform-scale"]
        if kind == "sprite" else ["translate", "uniform-scale", "rotate"],
    }
    if extra:
        record.update(extra)
    return record


def validation_sheets(assets):
    sprites = [asset for asset in assets if asset["kind"] == "sprite"]
    sheet = Image.new("RGB", (1200, len(sprites) * 218), "#d9d7cd")
    draw = ImageDraw.Draw(sheet)
    for row, asset in enumerate(sprites):
        top = row * 218
        draw.rectangle((600, top, 1199, top + 217), fill="#172a2d")
        sprite = Image.open(GAME / asset["path"])
        sprite.thumbnail((410, 182), Image.Resampling.LANCZOS)
        for col, label_color in ((0, "#172a2d"), (600, "#f4ead0")):
            sheet.paste(sprite, (col + 70 + (410 - sprite.width) // 2, top + 25), sprite)
            draw.text((col + 14, top + 6), asset["id"], fill=label_color)
    alpha_path = SOURCE / "alpha-validation.png"
    sheet.save(alpha_path, optimize=True)

    sheet = Image.new("RGB", (1536, 1104), "#f4ead0")
    draw = ImageDraw.Draw(sheet)
    for index, asset in enumerate(a for a in assets if a["kind"] == "material"):
        left, top = (index % 3) * 512, (index // 3) * 552
        tile = Image.open(GAME / asset["path"]).convert("RGB").resize((256, 256))
        for y in range(2):
            for x in range(2):
                sheet.paste(tile, (left + x * 256, top + 32 + y * 256))
        metric = asset["seamsAfter"]
        label = f"{asset['id']}  wrap/interior {metric['wrapToInteriorRatioX']:.2f}/{metric['wrapToInteriorRatioY']:.2f}"
        draw.text((left + 8, top + 10), label, fill="#172a2d")
    terrain_path = SOURCE / "terrain-repeat-validation.png"
    sheet.save(terrain_path, optimize=True)
    return [
        {"path": str(path.relative_to(GAME)), "sha256": sha256(path)}
        for path in (alpha_path, terrain_path)
    ]


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for destination, generated_name in MATTES.items():
        path = SOURCE / destination
        if not path.exists():
            shutil.copyfile(GENERATED / generated_name, path)

    assets = []
    for source_name, names in GROUPS.items():
        master = Image.open(SOURCE / source_name)
        assert master.size == (1536, 1024)
        for name in names:
            crop = CROPS[name]
            image, trim, key_color = cutout(master.crop(crop), name, crop)
            assets.append(export_record(name, image, source_name, crop, "sprite", {
                "trimInsideCrop": trim,
                "paddingPx": PADDING,
                "sampledMatteRgb": key_color,
                "extraction": "hue-gated exterior key plus source-specific magenta/pink enclosed gaps; local edge uncompositing",
                "protectedSourceEllipse": [1218, 729, 27, 30] if name == "instrument" else None,
            }))

    master = Image.open(SOURCE / "materials-master.png")
    assert master.size == (1536, 1024)
    for index, name in enumerate(MATERIALS):
        x, y = index % 3, index // 3
        crop = [x * 512, y * 512, (x + 1) * 512, (y + 1) * 512]
        raw = master.crop(crop)
        image = repeatable(raw)
        assets.append(export_record(name, image, "materials-master.png", crop, "material", {
            "seamMethod": "64px smoothstep wrap overlap on each axis; 448px result resampled to 512px; no mirroring",
            "seamsBefore": seam_metrics(raw),
            "seamsAfter": seam_metrics(image),
        }))

    validation = validation_sheets(assets)
    source_names = [
        "materials-master.png", "vegetation-master.png", "interactables-master.png",
        *GROUPS.keys(),
    ]
    sources = [
        {
            "path": str((SOURCE / name).relative_to(GAME)),
            "sha256": sha256(SOURCE / name),
            "size": list(Image.open(SOURCE / name).size),
            "generatedOrigin": str(GENERATED / MATTES[name]) if name in MATTES else None,
            "editedFrom": name.replace("-matte", "-master") if name in MATTES else None,
        }
        for name in source_names
    ]
    manifest = {
        "schemaVersion": 1,
        "status": "assembled-art-study-awaiting-owner-acceptance",
        "exporter": "tool/export_seamless_art.py",
        "exporterSha256": sha256(Path(__file__)),
        "visualReference": {
            "path": "assets/images/training_menu.webp",
            "sha256": sha256(GAME / "assets/images/training_menu.webp"),
        },
        "sources": sources,
        "assets": assets,
        "totalDecodedBytesRgba8": sum(asset["decodedBytesRgba8"] for asset in assets),
        "validationImages": validation,
        "limitations": [
            "Seam metrics measure boundary discontinuity, not subjective repetition or scene acceptance.",
            "Sprite collision footprints and gameplay bindings remain integration work.",
            "Matte removal preserves opaque illustrated glass; it does not reconstruct physically transparent glass.",
        ],
    }
    (SOURCE / "export-manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(json.dumps({
        "exported": len(assets),
        "decodedMiB": round(manifest["totalDecodedBytesRgba8"] / 1048576, 2),
        "materialSeamRatios": {
            asset["id"]: [asset["seamsAfter"]["wrapToInteriorRatioX"], asset["seamsAfter"]["wrapToInteriorRatioY"]]
            for asset in assets if asset["kind"] == "material"
        },
    }, indent=2))


if __name__ == "__main__":
    main()
