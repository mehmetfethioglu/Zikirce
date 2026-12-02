"""Pack rendered 2.5D town map, occluders, sprite sheets, and JSON into assets/world_25d/."""

import json
import os
import shutil

from PIL import Image, ImageDraw

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", ".."))
OUT_DIR = os.path.join(SCRIPT_DIR, "out")
SPRITE_TMP_DIR = os.path.join(OUT_DIR, "sprites_tmp")
ASSETS_DIR = os.path.join(REPO_ROOT, "assets", "world_25d")


def stitch_sheet(prefix, rows, cols, fw, fh):
    sheet = Image.new("RGBA", (cols * fw, rows * fh), (0, 0, 0, 0))
    for r in range(rows):
        for c in range(cols):
            fpath = os.path.join(SPRITE_TMP_DIR, f"{prefix}_r{r}_f{c}.png")
            with Image.open(fpath) as tile:
                rgba = tile.convert("RGBA")
                sheet.paste(rgba, (c * fw, r * fh))
    return sheet


def make_checker_preview(sheet, out_png):
    w, h = sheet.size
    bg = Image.new("RGBA", (w, h), (225, 228, 222, 255))
    draw = ImageDraw.Draw(bg)
    step = 20
    for y in range(0, h, step):
        for x in range(0, w, step):
            if ((x // step) + (y // step)) % 2 == 0:
                draw.rectangle([x, y, x + step - 1, y + step - 1], fill=(204, 209, 201, 255))
    composed = Image.alpha_composite(bg, sheet)
    composed.save(out_png, format="PNG")


def main():
    os.makedirs(ASSETS_DIR, exist_ok=True)

    with open(os.path.join(OUT_DIR, "town_map_meta_raw.json"), "r", encoding="utf-8") as f:
        town_meta = json.load(f)

    halil_meta_path = os.path.join(OUT_DIR, "halil_meta_raw.json")
    if os.path.isfile(halil_meta_path):
        with open(halil_meta_path, "r", encoding="utf-8") as f:
            halil_meta = json.load(f)
    else:
        with open(os.path.join(ASSETS_DIR, "town_map_data.json"), "r", encoding="utf-8") as f:
            existing_data = json.load(f)
        halil_meta = {
            k: v for k, v in existing_data["halil"].items()
            if k not in ("walkAsset", "idleAsset")
        }

    # 1. Town background map
    map_out = os.path.join(ASSETS_DIR, "town_map.webp")
    with Image.open(os.path.join(OUT_DIR, "town_map_raw.png")) as img:
        img.convert("RGB").save(map_out, format="WEBP", quality=86, method=6)

    # 2. Foreground occluders
    for occ in town_meta["occluders"]:
        bid = occ["id"]
        src_png = os.path.join(OUT_DIR, f"occluder_{bid}.png")
        dst_webp = os.path.join(ASSETS_DIR, f"occluder_{bid}.webp")
        with Image.open(src_png) as img:
            img.convert("RGBA").save(dst_webp, format="WEBP", quality=88, method=6)

    # 3. Halil Walk & Idle sheets (only re-pack when fresh sprite frames exist)
    if os.path.isdir(SPRITE_TMP_DIR):
        fw = halil_meta["frameWidth"]
        fh = halil_meta["frameHeight"]
        rows = halil_meta["directions"]

        walk_sheet = stitch_sheet("walk", rows, halil_meta["walkFrames"], fw, fh)
        walk_out = os.path.join(ASSETS_DIR, "halil_walk_sheet.webp")
        walk_sheet.save(walk_out, format="WEBP", quality=90, method=6)
        make_checker_preview(walk_sheet, os.path.join(OUT_DIR, "preview_halil_walk_sheet.png"))

        idle_sheet = stitch_sheet("idle", rows, halil_meta["idleFrames"], fw, fh)
        idle_out = os.path.join(ASSETS_DIR, "halil_idle_sheet.webp")
        idle_sheet.save(idle_out, format="WEBP", quality=90, method=6)

    # 4. Combined JSON metadata
    merged = {
        "mapAsset": "assets/world_25d/town_map.webp",
        "mapWidth": town_meta["mapWidth"],
        "mapHeight": town_meta["mapHeight"],
        "halilHeightNorm": town_meta["halilHeightNorm"],
        "halil": {
            "walkAsset": "assets/world_25d/halil_walk_sheet.webp",
            "idleAsset": "assets/world_25d/halil_idle_sheet.webp",
            **halil_meta,
        },
        "occluders": town_meta["occluders"],
        "nodes": town_meta["nodes"],
        "edges": town_meta["edges"],
        "buildings": town_meta["buildings"],
    }
    json_out = os.path.join(ASSETS_DIR, "town_map_data.json")
    with open(json_out, "w", encoding="utf-8") as f:
        json.dump(merged, f, indent=2, ensure_ascii=False)

    # 5. Cleanup raw sprite frames
    if os.path.isdir(SPRITE_TMP_DIR):
        shutil.rmtree(SPRITE_TMP_DIR, ignore_errors=True)

    total_bytes = 0
    for name in sorted(os.listdir(ASSETS_DIR)):
        p = os.path.join(ASSETS_DIR, name)
        sz = os.path.getsize(p)
        total_bytes += sz
        print(f"ASSET: {name} -> {sz / 1024:.1f} KB")
    print(f"TOTAL_WORLD_25D_KB: {total_bytes / 1024:.1f} KB")
    print("PACK_WORLD_25D_OK")


if __name__ == "__main__":
    main()
