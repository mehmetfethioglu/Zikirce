#!/usr/bin/env python3
"""Generate Android, iOS, Web and asset icons for Cühela from a 1024x1024 master PNG."""

import argparse
import os
import sys
from PIL import Image


def save_resized_rgb(img: Image.Image, size: tuple[int, int], out_path: str) -> None:
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    resized = img.resize(size, Image.Resampling.LANCZOS)
    rgb = Image.new("RGB", size, (28, 31, 38))
    rgb.paste(resized, mask=resized.split()[3] if resized.mode == "RGBA" else None)
    rgb.save(out_path, format="PNG", optimize=True)


def save_maskable_web(img: Image.Image, target_px: int, out_path: str) -> None:
    canvas = Image.new("RGBA", (target_px, target_px), (28, 31, 38, 255))
    inner = int(round(target_px * 0.80))
    scaled = img.resize((inner, inner), Image.Resampling.LANCZOS)
    offset = (target_px - inner) // 2
    canvas.paste(scaled, (offset, offset), scaled)
    canvas.save(out_path, format="PNG", optimize=True)


def update_apple_icons(img: Image.Image, appicon_dir: str) -> int:
    if not os.path.isdir(appicon_dir):
        return 0
    count = 0
    for name in sorted(os.listdir(appicon_dir)):
        if not name.lower().endswith(".png"):
            continue
        path = os.path.join(appicon_dir, name)
        with Image.open(path) as existing:
            size = existing.size
        save_resized_rgb(img, size, path)
        count += 1
    return count


def update_windows_icon(img: Image.Image, repo_root: str) -> None:
    ico_path = os.path.join(repo_root, "windows", "runner", "resources", "app_icon.ico")
    if not os.path.isdir(os.path.dirname(ico_path)):
        return
    rgb = Image.new("RGBA", img.size, (28, 31, 38, 255))
    rgb.paste(img, (0, 0), img if img.mode == "RGBA" else None)
    rgb.save(
        ico_path,
        format="ICO",
        sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
    )


def update_android_and_web(img: Image.Image, repo_root: str) -> None:
    save_resized_rgb(img, (1024, 1024), os.path.join(repo_root, "assets", "icon", "app_icon.png"))

    mipmaps = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    res_dir = os.path.join(repo_root, "android", "app", "src", "main", "res")
    for folder, px in mipmaps.items():
        save_resized_rgb(img, (px, px), os.path.join(res_dir, folder, "ic_launcher.png"))

    web_dir = os.path.join(repo_root, "web")
    save_resized_rgb(img, (32, 32), os.path.join(web_dir, "favicon.png"))
    save_resized_rgb(img, (192, 192), os.path.join(web_dir, "icons", "Icon-192.png"))
    save_resized_rgb(img, (512, 512), os.path.join(web_dir, "icons", "Icon-512.png"))
    save_maskable_web(img, 192, os.path.join(web_dir, "icons", "Icon-maskable-192.png"))
    save_maskable_web(img, 512, os.path.join(web_dir, "icons", "Icon-maskable-512.png"))


def main() -> int:
    parser = argparse.ArgumentParser(description="Apply Cühela master icon across platforms")
    parser.add_argument("source", help="Path to 1024x1024 source PNG")
    args = parser.parse_args()

    if not os.path.exists(args.source):
        print(f"ERROR: Source image not found: {args.source}", file=sys.stderr)
        return 1

    repo_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    with Image.open(args.source) as src:
        rgba = src.convert("RGBA")
        update_android_and_web(rgba, repo_root)
        ios_dir = os.path.join(
            repo_root, "ios", "Runner", "Assets.xcassets", "AppIcon.appiconset"
        )
        macos_dir = os.path.join(
            repo_root, "macos", "Runner", "Assets.xcassets", "AppIcon.appiconset"
        )
        ios_count = update_apple_icons(rgba, ios_dir)
        macos_count = update_apple_icons(rgba, macos_dir)
        update_windows_icon(rgba, repo_root)

    print(
        f"Applied Cühela icons cleanly (assets, 5 Android mipmaps, 5 Web icons, "
        f"{ios_count} iOS icons, {macos_count} macOS icons, Windows ICO)."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
