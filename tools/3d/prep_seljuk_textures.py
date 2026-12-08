"""Converts generated texture plates into compact tiled .webp PBR maps + Sobel normal maps."""

from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ART_DIR = Path(r"C:\Users\theak\.gemini\antigravity\brain\4c91d7ff-08eb-45ec-af5a-1891efb6b04b")
OUT_DIR = Path(__file__).resolve().parents[2] / "assets" / "runner_3d" / "textures"

SOURCES = {
    "limestone": "tex_limestone_ashlar_1796755833798.jpg",
    "relief": "tex_stone_relief_1796757331881.jpg",
    "road": "tex_seljuk_road_1796755842709.jpg",
    "tile": "tex_turquoise_tile_1796755850153.jpg",
    "walnut": "tex_carved_walnut_1796755834263.jpg",
    "carpet": "tex_seljuk_carpet_1796755869596.jpg",
    "cloth": "tex_bazaar_cloth_1796755839554.jpg",
}


def make_seamless_blend(arr: np.ndarray, pad: int = 16, horizontal: bool = True, vertical: bool = True) -> np.ndarray:
    """Applies soft cosine cross-fade at borders to eliminate visible tile seams."""
    out = arr.astype(np.float32)
    h, w, _ = out.shape
    if vertical and pad > 0:
        t = (0.5 - 0.5 * np.cos(np.linspace(0, np.pi, pad)))[:, None, None]
        top = out[:pad].copy()
        bot = out[-pad:].copy()
        mid = 0.5 * (top + bot)
        out[:pad] = mid * (1.0 - t) + top * t
        out[-pad:] = bot * (1.0 - t) + mid * t
    if horizontal and pad > 0:
        t = (0.5 - 0.5 * np.cos(np.linspace(0, np.pi, pad)))[None, :, None]
        left = out[:, :pad].copy()
        right = out[:, -pad:].copy()
        mid = 0.5 * (left + right)
        out[:, :pad] = mid * (1.0 - t) + left * t
        out[:, -pad:] = right * (1.0 - t) + mid * t
    return np.clip(out, 0, 255).astype(np.uint8)


def height_to_normal(img: Image.Image, strength: float = 1.6) -> Image.Image:
    """Computes smooth tangent-space RGB normal map from grayscale luminance."""
    gray = np.asarray(img.convert("L").filter(ImageFilter.GaussianBlur(radius=0.8)), dtype=np.float32) / 255.0
    dx = (np.roll(gray, -1, axis=1) - np.roll(gray, 1, axis=1)) * 0.5 * strength
    dy = (np.roll(gray, -1, axis=0) - np.roll(gray, 1, axis=0)) * 0.5 * strength
    nz = np.ones_like(gray)
    length = np.sqrt(dx * dx + dy * dy + nz * nz) + 1e-6
    nx = (-dx / length) * 0.5 + 0.5
    ny = (dy / length) * 0.5 + 0.5
    nz_n = (nz / length) * 0.5 + 0.5
    rgb = np.stack([nx, ny, nz_n], axis=-1)
    return Image.fromarray(np.clip(rgb * 255.0, 0, 255).astype(np.uint8), mode="RGB")


def save_webp(img: Image.Image, filename: str, quality: int = 86):
    path = OUT_DIR / filename
    img.save(path, format="WEBP", quality=quality, method=6)
    print(f"Saved {filename}: {img.size[0]}x{img.size[1]} ({path.stat().st_size // 1024} KB)")


def build_dawn_sky():
    """Equirectangular sky (1024x512) with warm apricot horizon aligned at y = 0.50."""
    w, h = 1024, 512
    y = np.linspace(0.0, 1.0, h)[:, None]
    stops = np.array([0.00, 0.28, 0.36, 0.42, 0.46, 0.495, 0.55, 0.72, 1.00])
    colors = np.array([
        [18, 48, 68],    # Zenith deep indigo-teal
        [28, 72, 92],    # Upper twilight slate-blue
        [46, 102, 120],  # Upper viewport teal-blue
        [116, 152, 152], # Transitional mist band
        [220, 166, 108], # Warm golden band above horizon
        [246, 194, 118], # Glowing apricot-amber sunset horizon (y = 0.495)
        [218, 166, 112], # Valley haze below horizon
        [174, 136, 94],  # Warm valley earth bounce
        [80, 66, 50],    # Nadir under-bridge shadow
    ], dtype=np.float32)

    grad = np.zeros((h, w, 3), dtype=np.float32)
    for ch in range(3):
        grad[:, :, ch] = np.interp(y[:, 0], stops, colors[:, ch])[:, None]

    # Subtle glowing horizontal clouds near elevation 6..18 deg (y = 0.38..0.46)
    rng = np.random.default_rng(4219)
    xs = np.linspace(0.0, 1.0, w)[None, :]
    for _ in range(28):
        cx = rng.uniform(0.0, 1.0)
        cy = rng.uniform(0.32, 0.46)
        rx = rng.uniform(0.06, 0.16)
        ry = rng.uniform(0.015, 0.032)
        dx = np.minimum(np.abs(xs - cx), 1.0 - np.abs(xs - cx)) / rx
        dy = (y - cy) / ry
        alpha = np.exp(-(dx * dx + dy * dy)) * rng.uniform(0.08, 0.18)
        tint = np.array([255, 224, 174], dtype=np.float32)
        grad = grad * (1.0 - alpha[:, :, None]) + tint * alpha[:, :, None]

    img = Image.fromarray(np.clip(grad, 0, 255).astype(np.uint8), mode="RGB")
    draw = ImageDraw.Draw(img, "RGBA")
    # Crisp soft crescent moon top-left/center-right twilight quadrant
    mx, my = int(w * 0.65), int(h * 0.25)
    draw.ellipse((mx - 12, my - 12, mx + 12, my + 12), fill=(252, 236, 196, 220))
    draw.ellipse((mx - 7, my - 14, mx + 17, my + 10), fill=(48, 96, 114, 255))
    save_webp(img, "dawn_sky.webp", quality=90)


def build_clerestory_lattice():
    """256x256 backlit Seljuk geometric star window lattice."""
    size = 256
    img = Image.new("RGB", (size, size), (255, 240, 194))
    draw = ImageDraw.Draw(img)
    stone = (206, 178, 134)
    for gy in range(32, size, 64):
        for gx in range(32, size, 64):
            pts = []
            for i in range(16):
                r = 28 if i % 2 == 0 else 15
                a = i * np.pi / 8.0 - np.pi * 0.5
                pts.append((gx + np.cos(a) * r, gy + np.sin(a) * r))
            draw.polygon(pts, outline=stone, width=7)
    draw.rectangle((4, 4, size - 5, size - 5), outline=stone, width=10)
    save_webp(img, "clerestory_lattice.webp", quality=88)


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Limestone Ashlar + Normal
    stone = Image.open(ART_DIR / SOURCES["limestone"]).convert("RGB").resize((512, 512), Image.Resampling.LANCZOS)
    stone = Image.fromarray(make_seamless_blend(np.asarray(stone), pad=12))
    save_webp(stone, "limestone_ashlar.webp")
    save_webp(height_to_normal(stone, strength=1.8), "limestone_normal.webp", quality=84)

    # 1b. Carved Stone Relief + Normal
    relief = Image.open(ART_DIR / SOURCES["relief"]).convert("RGB").resize((512, 512), Image.Resampling.LANCZOS)
    relief = Image.fromarray(make_seamless_blend(np.asarray(relief), pad=10))
    save_webp(relief, "stone_relief.webp")
    save_webp(height_to_normal(relief, strength=1.9), "stone_relief_normal.webp", quality=84)

    # 2. 3-Lane Seljuk Road + Normal (seamless vertically only!)
    road = Image.open(ART_DIR / SOURCES["road"]).convert("RGB").resize((512, 512), Image.Resampling.LANCZOS)
    road = Image.fromarray(make_seamless_blend(np.asarray(road), pad=14, horizontal=False, vertical=True))
    save_webp(road, "seljuk_road.webp")
    save_webp(height_to_normal(road, strength=1.5), "seljuk_road_normal.webp", quality=84)

    # 3. Turquoise Tile + Normal
    tile = Image.open(ART_DIR / SOURCES["tile"]).convert("RGB").resize((512, 512), Image.Resampling.LANCZOS)
    tile = Image.fromarray(make_seamless_blend(np.asarray(tile), pad=10))
    save_webp(tile, "turquoise_tile.webp")
    save_webp(height_to_normal(tile, strength=1.4), "turquoise_tile_normal.webp", quality=84)

    # 4. Carved Walnut + Normal
    walnut = Image.open(ART_DIR / SOURCES["walnut"]).convert("RGB").resize((512, 512), Image.Resampling.LANCZOS)
    walnut = Image.fromarray(make_seamless_blend(np.asarray(walnut), pad=12))
    save_webp(walnut, "carved_walnut.webp")
    save_webp(height_to_normal(walnut, strength=1.4), "carved_walnut_normal.webp", quality=84)

    # 5. Seljuk Carpet (non-tiling runner rug, center-cropped neatly)
    carpet = Image.open(ART_DIR / SOURCES["carpet"]).convert("RGB").resize((512, 1024), Image.Resampling.LANCZOS)
    save_webp(carpet, "seljuk_carpet.webp")

    # 6. Bazaar Awning Cloth
    cloth = Image.open(ART_DIR / SOURCES["cloth"]).convert("RGB").resize((256, 256), Image.Resampling.LANCZOS)
    cloth = Image.fromarray(make_seamless_blend(np.asarray(cloth), pad=10))
    save_webp(cloth, "bazaar_cloth.webp")

    # 7. Dawn Sky & Clerestory Window
    build_dawn_sky()
    build_clerestory_lattice()


if __name__ == "__main__":
    main()
