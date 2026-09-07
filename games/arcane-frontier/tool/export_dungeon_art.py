"""Export native-alpha dungeon architecture and repeatable surface materials.

Uses the owner's 2026-09-06 offline processing authorization in export_art.py.
Pillow and numpy are authoring tools, not runtime dependencies. Source alpha is
retained: there is no matte key, alpha threshold, recoloring, or edge repair.
"""

import json
from pathlib import Path
import shutil

import numpy as np
from PIL import Image, ImageDraw, ImageOps, __version__ as pillow_version

from export_seamless_art import repeatable, seam_metrics, sha256


GAME = Path(__file__).resolve().parents[1]
SOURCE = GAME / "art/production/dungeon-study"
OUT = GAME / "assets/images/seamless_study"
GENERATED = Path(
    "/home/codex/.codex/generated_images/01a07b24-cf30-7b10-9fe0-c3b33f351ceb"
)
SOURCES = {
    "vault_floor": "exec-fcf37be3-660f-42b3-b551-8eab1e6402d1.png",
    "wall_stone": "exec-f14f58a1-bd8a-4303-95e4-30f13c3c39c3.png",
    "broken_arch": "exec-9b84d011-d4e7-48ac-8f62-b960ee957b77.png",
    "archive_shelves": "exec-968bf4a6-a8fa-4973-9004-8c7cd7ce694a.png",
    "copper_pipe_cluster": "exec-d27f83c8-e700-4c8d-bcdd-f41344bf7c32.png",
}
MATERIALS = ("vault_floor", "wall_stone")
PADDING = 8
MAX_SPRITE_SIZE = 768
# Renderer bounds at a 390px-wide phone, rounded from the 900-unit world.
PHONE_BOUNDS = {
    "broken_arch": (63, 108),
    "archive_shelves": (76, 50),
    "copper_pipe_cluster": (76, 100),
}


def alpha_metrics(image):
    alpha = np.asarray(image.getchannel("A"))
    return {
        "transparent": int(np.sum(alpha == 0)),
        "partial": int(np.sum((alpha > 0) & (alpha < 255))),
        "opaque": int(np.sum(alpha == 255)),
        "min": int(alpha.min()),
        "max": int(alpha.max()),
        "perimeterTransparent": bool(
            np.all(alpha[0] == 0) and np.all(alpha[-1] == 0)
            and np.all(alpha[:, 0] == 0) and np.all(alpha[:, -1] == 0)
        ),
        "visibleBounds": list(image.getchannel("A").getbbox()),
    }


def native_cutout(master):
    if master.mode != "RGBA":
        raise ValueError("Architectural master must supply native RGBA")
    trim = master.getchannel("A").getbbox()
    if trim is None:
        raise ValueError("Empty architectural master")
    sprite = master.crop(trim)
    size_limit = MAX_SPRITE_SIZE - 2 * PADDING
    if max(sprite.size) > size_limit:
        # Premultiplied resampling prevents invisible RGB from bleeding into
        # the silhouette. It does not reconstruct or replace source alpha.
        sprite = ImageOps.contain(
            sprite.convert("RGBa"), (size_limit, size_limit),
            Image.Resampling.LANCZOS,
        ).convert("RGBA")
    padded = Image.new("RGBA", (sprite.width + 2 * PADDING, sprite.height + 2 * PADDING))
    padded.paste(sprite, (PADDING, PADDING))
    alpha = np.asarray(padded.getchannel("A"))
    assert np.all(alpha[:PADDING] == 0) and np.all(alpha[-PADDING:] == 0)
    assert np.all(alpha[:, :PADDING] == 0) and np.all(alpha[:, -PADDING:] == 0)
    assert max(padded.size) <= MAX_SPRITE_SIZE
    return padded, list(trim), list(sprite.size)


def composite_at(sheet, sprite, position):
    left, top = position
    background = sheet.crop((left, top, left + sprite.width, top + sprite.height))
    composite = Image.alpha_composite(background.convert("RGBA"), sprite)
    sheet.paste(composite.convert("RGB"), position)


def validation_sheets(assets):
    sprites = [asset for asset in assets if asset["kind"] == "sprite"]
    row_height = 816
    sheet = Image.new("RGB", (1824, row_height * len(sprites)), "#e5e0cf")
    draw = ImageDraw.Draw(sheet)
    for row, asset in enumerate(sprites):
        top = row * row_height
        draw.rectangle((784, top, 1567, top + row_height - 1), fill="#172a2d")
        draw.rectangle((1696, top, 1823, top + row_height - 1), fill="#172a2d")
        sprite = Image.open(GAME / asset["path"])
        for left, color in ((0, "#172a2d"), (784, "#f4ead0")):
            draw.text((left + 8, top + 8), asset["id"] + " / exported pixels", fill=color)
            composite_at(sheet, sprite, (left + (784 - sprite.width) // 2, top + 32))
        phone = ImageOps.contain(sprite, PHONE_BOUNDS[asset["id"]], Image.Resampling.LANCZOS)
        rear = ImageOps.contain(sprite, (139, 51), Image.Resampling.LANCZOS)
        for left, color in ((1568, "#172a2d"), (1696, "#f4ead0")):
            draw.text((left + 8, top + 8), "Phone / 1x", fill=color)
            draw.text((left + 8, top + 28), f"{phone.width} x {phone.height}", fill=color)
            composite_at(sheet, phone, (left + (128 - phone.width) // 2, top + 56))
            draw.text((left + 8, top + 194), "Rear / 1x", fill=color)
            draw.text((left + 8, top + 214), f"{rear.width} x {rear.height}", fill=color)
            composite_at(sheet, rear, (left + (128 - rear.width) // 2, top + 240))
    alpha_path = SOURCE / "alpha-validation.png"
    sheet.save(alpha_path, optimize=True)

    materials = [asset for asset in assets if asset["kind"] == "material"]
    sheet = Image.new("RGB", (2048, 1072), "#e5e0cf")
    draw = ImageDraw.Draw(sheet)
    for index, asset in enumerate(materials):
        left = index * 1024
        texture = Image.open(GAME / asset["path"]).convert("RGB")
        for y in range(2):
            for x in range(2):
                sheet.paste(texture, (left + x * 512, 48 + y * 512))
        metric = asset["seamsAfter"]
        label = (
            f"{asset['id']} / 2x2 at native 512px / wrap/interior "
            f"{metric['wrapToInteriorRatioX']:.2f}/{metric['wrapToInteriorRatioY']:.2f}"
        )
        draw.text((left + 12, 16), label, fill="#172a2d")
    terrain_path = SOURCE / "terrain-repeat-validation.png"
    sheet.save(terrain_path, optimize=True)
    return [
        {"path": str(path.relative_to(GAME)), "sha256": sha256(path)}
        for path in (alpha_path, terrain_path)
    ]


def main():
    SOURCE.mkdir(parents=True, exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    assets, source_records = [], []
    for name, generated_name in SOURCES.items():
        master_path = SOURCE / f"{name}-master.png"
        origin = GENERATED / generated_name
        if not master_path.exists():
            shutil.copyfile(origin, master_path)
        if origin.exists() and sha256(master_path) != sha256(origin):
            raise ValueError(f"Retained master differs from generated source: {name}")
        master = Image.open(master_path)
        assert master.size == (1254, 1254)
        source = {
            "id": name,
            "path": str(master_path.relative_to(GAME)),
            "generatedOrigin": str(origin),
            "sha256": sha256(master_path),
            "size": list(master.size),
            "mode": master.mode,
        }
        if name in MATERIALS:
            assert master.mode == "RGB"
            prepared = master.resize((512, 512), Image.Resampling.LANCZOS)
            output = repeatable(prepared)
            extra = {
                "seamMethod": "Full master resampled to 512px; shared 64px smoothstep overlap on both axes; 448px result resampled to 512px; no mirroring",
                "seamsMaster": seam_metrics(master),
                "seamsBefore": seam_metrics(prepared),
                "seamsAfter": seam_metrics(output),
            }
            pivot = [0.0, 0.0]
        else:
            source["alpha"] = alpha_metrics(master)
            output, trim, content_size = native_cutout(master)
            extra = {
                "sourceTrim": trim,
                "resampledContentSize": content_size,
                "paddingPx": PADDING,
                "extraction": "Native source alpha retained; alpha-bounds trim; uniform premultiplied Lanczos downsample; transparent padding",
                "phoneValidationBounds": list(PHONE_BOUNDS[name]),
            }
            pivot = [0.5, (output.height - PADDING) / output.height]
        path = OUT / f"{name}.png"
        output.save(path, optimize=True)
        alpha = alpha_metrics(output)
        assert alpha["opaque"] > 0
        if name in MATERIALS:
            assert alpha["min"] == 255
        else:
            assert alpha["perimeterTransparent"]
        assets.append({
            "id": name,
            "kind": "material" if name in MATERIALS else "sprite",
            "path": str(path.relative_to(GAME)),
            "source": source["path"],
            "sha256": sha256(path),
            "size": list(output.size),
            "mode": output.mode,
            "decodedBytesRgba8": output.width * output.height * 4,
            "alpha": alpha,
            "pivotNormalized": pivot,
            "allowedTransforms": ["translate", "uniform-scale"],
            **extra,
        })
        source_records.append(source)
    validation = validation_sheets(assets)
    manifest = {
        "schemaVersion": 1,
        "status": "dungeon-biome-assets-awaiting-assembled-review",
        "exporter": str(Path(__file__).relative_to(GAME)),
        "exporterSha256": sha256(Path(__file__)),
        "sharedSurfaceExporter": "tool/export_seamless_art.py",
        "sharedSurfaceExporterSha256": sha256(Path(__file__).with_name("export_seamless_art.py")),
        "authoringDependencies": {"Pillow": pillow_version, "numpy": np.__version__},
        "sources": source_records,
        "assets": assets,
        "totalDecodedBytesRgba8": sum(asset["decodedBytesRgba8"] for asset in assets),
        "validationImages": validation,
        "limitations": [
            "Native source alpha includes partial transparency and colored silhouette pixels; retained without chroma reconstruction.",
            "Boundary metrics measure seam discontinuity, not subjective repetition or owner acceptance.",
            "Center-bottom pivots are presentation anchors, not collision footprints or modular wall sockets.",
            "Architecture is an unsplit illustration; renderer must prevent it obscuring interaction cues.",
        ],
    }
    (SOURCE / "export-manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(json.dumps({
        "exported": len(assets),
        "decodedMiB": round(manifest["totalDecodedBytesRgba8"] / 1048576, 3),
        "sizes": {asset["id"]: asset["size"] for asset in assets},
        "materialSeamRatios": {
            asset["id"]: [asset["seamsAfter"]["wrapToInteriorRatioX"], asset["seamsAfter"]["wrapToInteriorRatioY"]]
            for asset in assets if asset["kind"] == "material"
        },
    }, indent=2))


if __name__ == "__main__":
    main()
