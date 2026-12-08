"""3D-space UV-exact texture enhancer for halil.glb.

Transforms Halil's unlit/stern opening face texture into a warm, friendly,
bright-eyed expression without altering his skeleton or animations.

Usage:
  python tools/3d/warm_halil_face.py --src <glb> --inspect-out <dir>
  python tools/3d/warm_halil_face.py --src <orig_glb> --apply --dst <out_glb>
"""

import argparse
import io
import json
import os
import struct
import numpy as np
from PIL import Image, ImageDraw

# Calibrated 3D face landmarks from front_face_grid.png (meters, model space)
EYE_LEFT = (-0.074, 1.416)   # Screen-left iris center
EYE_RIGHT = (0.064, 1.409)   # Screen-right iris center
CHEEK_LEFT = (-0.090, 1.344)
CHEEK_RIGHT = (0.090, 1.344)
NOSE_TIP = (0.000, 1.358)
MOUTH_Y = 1.300


def load_glb(path: str) -> tuple[dict, bytearray]:
    raw = open(path, 'rb').read()
    magic, version, _ = struct.unpack('<III', raw[:12])
    if magic != 0x46546C67 or version != 2:
        raise ValueError(f'Not a valid GLB 2.0 file: {path}')
    jlen, jtype = struct.unpack('<II', raw[12:20])
    if jtype != 0x4E4F534A:
        raise ValueError('Missing JSON chunk in GLB')
    gltf = json.loads(raw[20:20 + jlen].decode('utf-8'))
    boff = 20 + jlen
    blen, btype = struct.unpack('<II', raw[boff:boff + 8])
    if btype != 0x004E4942:
        raise ValueError('Missing BIN chunk in GLB')
    return gltf, bytearray(raw[boff + 8:boff + 8 + blen])


def save_glb_with_replaced_bv(
    gltf: dict,
    bin_data: bytearray,
    bv_idx: int,
    new_bytes: bytes,
    dst_path: str,
) -> None:
    gltf = json.loads(json.dumps(gltf))
    bvs = gltf['bufferViews']
    target_bv = bvs[bv_idx]
    old_off = target_bv.get('byteOffset', 0)
    old_len = target_bv['byteLength']

    padded_new = new_bytes + b'\x00' * ((-len(new_bytes)) % 4)
    old_padded_end = old_off + old_len + ((-old_len) % 4)
    old_block_len = min(len(bin_data), old_padded_end) - old_off
    delta = len(padded_new) - old_block_len

    new_bin = bytearray(bin_data[:old_off]) + padded_new + bytearray(bin_data[old_off + old_block_len:])
    target_bv['byteLength'] = len(new_bytes)
    for i, bv in enumerate(bvs):
        if i != bv_idx and bv.get('byteOffset', 0) > old_off:
            bv['byteOffset'] += delta

    # Remove exaggerated specular 2.0 extension if present for gentle matte skin
    mat = gltf['materials'][0]
    if 'extensions' in mat and 'KHR_materials_specular' in mat['extensions']:
        del mat['extensions']['KHR_materials_specular']
        if not mat['extensions']:
            del mat['extensions']
    if 'extensionsUsed' in gltf and 'KHR_materials_specular' in gltf['extensionsUsed']:
        gltf['extensionsUsed'] = [e for e in gltf['extensionsUsed'] if e != 'KHR_materials_specular']
        if not gltf['extensionsUsed']:
            del gltf['extensionsUsed']

    while len(new_bin) % 4 != 0:
        new_bin.append(0)
    gltf['buffers'][0]['byteLength'] = len(new_bin)

    jbytes = json.dumps(gltf, separators=(',', ':'), ensure_ascii=False).encode('utf-8')
    jpad = (-len(jbytes)) % 4
    jbytes += b' ' * jpad

    total_len = 12 + 8 + len(jbytes) + 8 + len(new_bin)
    out = bytearray()
    out += struct.pack('<III', 0x46546C67, 2, total_len)
    out += struct.pack('<II', len(jbytes), 0x4E4F534A)
    out += jbytes
    out += struct.pack('<II', len(new_bin), 0x004E4942)
    out += new_bin

    with open(dst_path, 'wb') as f:
        f.write(out)


def read_accessor(gltf: dict, bin_data: bytearray, acc_idx: int) -> np.ndarray:
    acc = gltf['accessors'][acc_idx]
    bv = gltf['bufferViews'][acc['bufferView']]
    offset = bv.get('byteOffset', 0) + acc.get('byteOffset', 0)
    count = acc['count']
    ctype_map = {5120: 'i1', 5121: 'u1', 5122: 'i2', 5123: 'u2', 5125: 'u4', 5126: 'f4'}
    comp_map = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
    dt = np.dtype('<' + ctype_map[acc['componentType']])
    ncomp = comp_map[acc['type']]
    stride = bv.get('byteStride', 0)
    if stride and stride != ncomp * dt.itemsize:
        out = np.empty((count, ncomp), dtype=dt)
        for i in range(count):
            out[i] = np.frombuffer(bin_data, dtype=dt, count=ncomp, offset=offset + i * stride)
        return out
    arr = np.frombuffer(bin_data, dtype=dt, count=count * ncomp, offset=offset)
    return arr.reshape((count, ncomp)) if ncomp > 1 else arr


def extract_albedo_image(gltf: dict, bin_data: bytearray) -> tuple[Image.Image, int]:
    tex_idx = gltf['materials'][0]['pbrMetallicRoughness']['baseColorTexture']['index']
    img_idx = gltf['textures'][tex_idx]['source']
    bv_idx = gltf['images'][img_idx]['bufferView']
    bv = gltf['bufferViews'][bv_idx]
    off = bv.get('byteOffset', 0)
    raw_img = bytes(bin_data[off:off + bv['byteLength']])
    return Image.open(io.BytesIO(raw_img)).convert('RGB'), bv_idx


def extract_mesh_arrays(gltf: dict, bin_data: bytearray):
    prim = gltf['meshes'][0]['primitives'][0]
    pos = read_accessor(gltf, bin_data, prim['attributes']['POSITION']).astype(np.float32)
    nrm = read_accessor(gltf, bin_data, prim['attributes']['NORMAL']).astype(np.float32)
    uv = read_accessor(gltf, bin_data, prim['attributes']['TEXCOORD_0']).astype(np.float32)
    idx = read_accessor(gltf, bin_data, prim['indices']).astype(np.int32).reshape(-1, 3)
    return pos, nrm, uv, idx


def build_uv_face_map(pos, nrm, uv, idx, h: int, w: int) -> tuple[np.ndarray, np.ndarray]:
    """Rasterizes head triangles into UV space returning (h,w,3) 3D pos and front mask."""
    pos_map = np.zeros((h, w, 3), dtype=np.float32)
    front_mask = np.zeros((h, w), dtype=bool)

    tri_pos = pos[idx]
    tri_nrm = nrm[idx]
    tri_uv = uv[idx]
    is_front_head = (
        (tri_pos[:, :, 1].max(1) > 1.21)
        & (tri_pos[:, :, 1].min(1) < 1.54)
        & (np.abs(tri_pos[:, :, 0]).min(1) < 0.16)
        & (tri_pos[:, :, 2].max(1) > 0.04)
        & (tri_nrm[:, :, 2].mean(1) > -0.15)
    )

    for k in np.where(is_front_head)[0]:
        u = tri_uv[k]
        p = tri_pos[k]
        ux = u[:, 0] * (w - 1)
        vy = u[:, 1] * (h - 1)
        bx0, bx1 = max(0, int(np.floor(ux.min()))), min(w - 1, int(np.ceil(ux.max())))
        by0, by1 = max(0, int(np.floor(vy.min()))), min(h - 1, int(np.ceil(vy.max())))
        if bx1 < bx0 or by1 < by0:
            continue
        denom = (vy[1] - vy[2]) * (ux[0] - ux[2]) + (ux[2] - ux[1]) * (vy[0] - vy[2])
        if abs(denom) < 1e-6:
            continue
        gx, gy = np.meshgrid(np.arange(bx0, bx1 + 1), np.arange(by0, by1 + 1))
        w0 = ((vy[1] - vy[2]) * (gx - ux[2]) + (ux[2] - ux[1]) * (gy - vy[2])) / denom
        w1 = ((vy[2] - vy[0]) * (gx - ux[2]) + (ux[0] - ux[2]) * (gy - vy[2])) / denom
        w2 = 1.0 - w0 - w1
        inside = (w0 >= -0.02) & (w1 >= -0.02) & (w2 >= -0.02)
        if not np.any(inside):
            continue
        interp_p = (
            w0[..., None] * p[0]
            + w1[..., None] * p[1]
            + w2[..., None] * p[2]
        )
        sub_mask = front_mask[by0:by1 + 1, bx0:bx1 + 1]
        sub_pos = pos_map[by0:by1 + 1, bx0:bx1 + 1]
        sub_mask[inside] = True
        sub_pos[inside] = interp_p[inside]

    # 2px UV seam dilation so linear texture filtering never samples stale edges
    for _ in range(2):
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            shifted_m = np.roll(front_mask, (dy, dx), axis=(0, 1))
            shifted_p = np.roll(pos_map, (dy, dx), axis=(0, 1))
            fill = (~front_mask) & shifted_m
            front_mask[fill] = True
            pos_map[fill] = shifted_p[fill]

    return pos_map, front_mask


def paint_warm_expression(tex_arr: np.ndarray, pos_map: np.ndarray, mask: np.ndarray) -> np.ndarray:
    out = tex_arr.astype(np.float32).copy()
    x = pos_map[:, :, 0]
    y = pos_map[:, :, 1]
    z = pos_map[:, :, 2]

    # 1. Lift dark lower-face/eye-socket shadows gently & keep skin bright/warm
    face_zone = mask & (z > 0.085) & (y > 1.24) & (y < 1.50) & (np.abs(x) < 0.13)
    luma = out.mean(axis=2)
    skin_like = (out[:, :, 0] > out[:, :, 2] * 1.08) & (luma > 55) & (luma < 175)
    lift_w = np.clip((175.0 - luma) / 110.0, 0.0, 1.0) * face_zone * skin_like
    lift_w *= np.clip(1.0 - np.hypot(x / 0.125, (y - 1.37) / 0.125), 0.0, 1.0)
    target_skin = np.array([224.0, 174.0, 136.0], dtype=np.float32)
    out += (target_skin - out) * (lift_w[..., None] * 0.42)

    # Clear dark forehead crease right below turban edge so upper face reads clean & open
    forehead_band = mask & (np.abs(x) < 0.115) & (y >= 1.488) & (y <= 1.526) & (z > 0.08)
    fh_dark = forehead_band & (luma < 155.0)
    fh_w = np.clip((155.0 - luma) / 110.0, 0.0, 1.0) * fh_dark
    out += (target_skin - out) * (fh_w[..., None] * 0.72)

    # 2. Harmonize & soften both eyebrows to friendly warm chestnut (lift inner frown)
    brow_zone = mask & (np.abs(x) > 0.015) & (np.abs(x) < 0.125) & (y > 1.448) & (y < 1.498)
    dark_brow = (luma < 105.0) & brow_zone
    warm_brow = np.array([92.0, 62.0, 40.0], dtype=np.float32)
    out[dark_brow] = out[dark_brow] * 0.45 + warm_brow * 0.55

    brow_pinch = mask & (np.abs(x) < 0.052) & (y > 1.448) & (y < 1.480)
    pinch_dark = (luma < 120.0) & brow_pinch
    inner_fade = np.clip((0.052 - np.abs(x)) / 0.036, 0.0, 1.0)
    out[pinch_dark] = out[pinch_dark] * (1.0 - 0.65 * inner_fade[pinch_dark, None]) + (
        np.array([185.0, 136.0, 102.0], dtype=np.float32) * (0.65 * inner_fade[pinch_dark, None])
    )

    # Lighten dark shadow bags right under the eyes so gaze looks refreshed & cheerful
    for ex, ey in (EYE_LEFT, EYE_RIGHT):
        bag = np.hypot((x - ex) / 0.044, (y - (ey - 0.034)) / 0.016)
        bw = np.clip(1.0 - bag, 0.0, 1.0) ** 1.4 * mask
        out = out * (1.0 - bw[..., None] * 0.36) + np.array([216.0, 166.0, 130.0], dtype=np.float32) * (bw[..., None] * 0.36)

    # 3. Soft warm rosy cheeks below both eyes
    for cx, cy in (CHEEK_LEFT, CHEEK_RIGHT):
        d = np.hypot((x - cx) / 0.044, (y - cy) / 0.030)
        w = np.clip(1.0 - d, 0.0, 1.0) ** 1.6 * mask
        blush = np.array([240.0, 148.0, 128.0], dtype=np.float32)
        out = out * (1.0 - w[..., None] * 0.36) + blush * (w[..., None] * 0.36)

    # 4. Gentle warm nose-tip highlight
    nd = np.hypot((x - NOSE_TIP[0]) / 0.022, (y - NOSE_TIP[1]) / 0.024)
    nw = np.clip(1.0 - nd, 0.0, 1.0) ** 1.8 * mask
    out += np.array([28.0, 20.0, 14.0], dtype=np.float32) * nw[..., None]

    # 5. Live bright eyes: lift dark sclera shadow, warm lower iris + symmetric crisp white catchlights
    sclera_r = np.hypot((x - 0.042) / 0.015, (y - 1.410) / 0.014)
    sw = (np.clip(1.0 - sclera_r, 0.0, 1.0) ** 1.4) * (mask & (luma < 190.0))
    out = out * (1.0 - sw[..., None] * 0.45) + np.array([218.0, 214.0, 208.0], dtype=np.float32) * (sw[..., None] * 0.45)

    for ex, ey in (EYE_LEFT, EYE_RIGHT):
        iris_d = np.hypot((x - ex) / 0.020, (y - ey) / 0.020)
        lower_iris = (y < ey - 0.002) & (iris_d > 0.32) & (iris_d < 0.94) & mask
        iw = np.clip(1.0 - np.abs(iris_d - 0.65) / 0.35, 0.0, 1.0) * lower_iris
        amber_iris = np.array([138.0, 94.0, 56.0], dtype=np.float32)
        out = out * (1.0 - iw[..., None] * 0.52) + amber_iris * (iw[..., None] * 0.52)

        # Primary upper-left catchlight sparkle + tiny lower-right secondary catchlight
        c1 = np.hypot((x - (ex - 0.0070)) / 0.0068, (y - (ey + 0.0075)) / 0.0068)
        w1 = np.clip(1.0 - c1, 0.0, 1.0) ** 1.2 * mask
        c2 = np.hypot((x - (ex + 0.0065)) / 0.0040, (y - (ey - 0.0060)) / 0.0040)
        w2 = np.clip(1.0 - c2, 0.0, 1.0) ** 1.2 * mask
        sparkle = np.clip(w1 * 0.96 + w2 * 0.78, 0.0, 1.0)[..., None]
        out = out * (1.0 - sparkle) + np.array([255.0, 253.0, 248.0], dtype=np.float32) * sparkle

    # Lift dark chin-crease shadow directly beneath the mouth so lip doesn't look pouty
    chin_crease = np.hypot(x / 0.042, (y - 1.282) / 0.014)
    cw = np.clip(1.0 - chin_crease, 0.0, 1.0) ** 1.3 * mask * (luma < 185.0)
    out += (target_skin - out) * (cw[..., None] * 0.62)

    # 6. Symmetric warm upturned smile at MOUTH_Y
    in_mouth_x = np.abs(x) <= 0.040
    curve_y = (MOUTH_Y + 0.002) + 10.5 * (x ** 2)
    corner_taper = np.clip(1.0 - (np.abs(x) / 0.040) ** 2.2, 0.0, 1.0)
    lip_dist = np.abs(y - curve_y) / (0.0056 * (0.45 + 0.55 * corner_taper))
    smile_w = np.clip(1.0 - lip_dist, 0.0, 1.0) ** 1.3 * in_mouth_x * corner_taper * mask
    lip_color = np.array([136.0, 62.0, 58.0], dtype=np.float32)
    out = out * (1.0 - smile_w[..., None] * 0.84) + lip_color * (smile_w[..., None] * 0.84)

    # Soft lower-lip fullness right below the smile
    low_lip = np.hypot(x / 0.024, (y - (MOUTH_Y - 0.0065)) / 0.0055)
    lw = np.clip(1.0 - low_lip, 0.0, 1.0) ** 1.5 * mask
    out = out * (1.0 - lw[..., None] * 0.38) + np.array([224.0, 152.0, 132.0], dtype=np.float32) * (lw[..., None] * 0.38)

    return np.clip(out, 0, 255).astype(np.uint8)


def rasterize_front_projection(pos, nrm, uv, idx, tex_arr: np.ndarray, size: int = 512) -> Image.Image:
    x_min, x_max, y_min, y_max = -0.22, 0.22, 1.12, 1.56
    zbuf = np.full((size, size), -1e9, dtype=np.float32)
    img_out = np.full((size, size, 3), (16, 36, 44), dtype=np.uint8)

    th, tw, _ = tex_arr.shape
    tri_pos, tri_nrm, tri_uv = pos[idx], nrm[idx], uv[idx]
    front_tri = (tri_pos[:, :, 1].max(1) > y_min) & (tri_pos[:, :, 1].min(1) < y_max) & (tri_nrm[:, :, 2].mean(1) > -0.1)

    for k in np.where(front_tri)[0]:
        p, u = tri_pos[k], tri_uv[k]
        sx = (p[:, 0] - x_min) / (x_max - x_min) * (size - 1)
        sy = (1.0 - (p[:, 1] - y_min) / (y_max - y_min)) * (size - 1)
        bx0, bx1 = max(0, int(np.floor(sx.min()))), min(size - 1, int(np.ceil(sx.max())))
        by0, by1 = max(0, int(np.floor(sy.min()))), min(size - 1, int(np.ceil(sy.max())))
        if bx1 < bx0 or by1 < by0:
            continue
        denom = (sy[1] - sy[2]) * (sx[0] - sx[2]) + (ux := sx[2] - sx[1]) * (sy[0] - sy[2])
        if abs(denom) < 1e-6:
            continue
        gx, gy = np.meshgrid(np.arange(bx0, bx1 + 1), np.arange(by0, by1 + 1))
        w0 = ((sy[1] - sy[2]) * (gx - sx[2]) + ux * (gy - sy[2])) / denom
        w1 = ((sy[2] - sy[0]) * (gx - sx[2]) + (sx[0] - sx[2]) * (gy - sy[2])) / denom
        w2 = 1.0 - w0 - w1
        inside = (w0 >= -0.01) & (w1 >= -0.01) & (w2 >= -0.01)
        if not np.any(inside):
            continue
        zz = w0 * p[0, 2] + w1 * p[1, 2] + w2 * p[2, 2]
        hit = inside & (zz > zbuf[by0:by1 + 1, bx0:bx1 + 1])
        if not np.any(hit):
            continue
        zbuf[by0:by1 + 1, bx0:bx1 + 1][hit] = zz[hit]
        uu = np.clip((w0 * u[0, 0] + w1 * u[1, 0] + w2 * u[2, 0]) * (tw - 1), 0, tw - 1).astype(np.int32)
        vv = np.clip((w0 * u[0, 1] + w1 * u[1, 1] + w2 * u[2, 1]) * (th - 1), 0, th - 1).astype(np.int32)
        img_out[by0:by1 + 1, bx0:bx1 + 1][hit] = tex_arr[vv[hit], uu[hit]]

    pil = Image.fromarray(img_out)
    draw = ImageDraw.Draw(pil)
    for xv in np.arange(-0.18, 0.19, 0.04):
        px = int((xv - x_min) / (x_max - x_min) * (size - 1))
        draw.line([(px, 0), (px, size - 1)], fill=(90, 210, 230), width=1)
        draw.text((px + 2, 4), f'{xv:+.2f}', fill=(255, 235, 130))
    for yv in np.arange(1.14, 1.55, 0.04):
        py = int((1.0 - (yv - y_min) / (y_max - y_min)) * (size - 1))
        draw.line([(0, py), (size - 1, py)], fill=(90, 210, 230), width=1)
        draw.text((4, py + 2), f'{yv:.2f}', fill=(255, 235, 130))
    return pil


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--src', required=True)
    parser.add_argument('--inspect-out', default='')
    parser.add_argument('--apply', action='store_true')
    parser.add_argument('--dst', default='')
    args = parser.parse_args()

    gltf, bin_data = load_glb(args.src)
    albedo, bv_idx = extract_albedo_image(gltf, bin_data)
    tex_arr = np.array(albedo, dtype=np.uint8)
    pos, nrm, uv, idx = extract_mesh_arrays(gltf, bin_data)

    if args.apply:
        if not args.dst:
            raise ValueError('--dst is required when --apply is set')
        pos_map, mask = build_uv_face_map(pos, nrm, uv, idx, tex_arr.shape[0], tex_arr.shape[1])
        tex_arr = paint_warm_expression(tex_arr, pos_map, mask)
        buf = io.BytesIO()
        Image.fromarray(tex_arr).save(buf, format='JPEG', quality=92, subsampling=0)
        save_glb_with_replaced_bv(gltf, bin_data, bv_idx, buf.getvalue(), args.dst)
        print(f'Saved warmed halil GLB to {args.dst} ({os.path.getsize(args.dst)} bytes)')

    if args.inspect_out:
        os.makedirs(args.inspect_out, exist_ok=True)
        Image.fromarray(tex_arr).save(os.path.join(args.inspect_out, 'albedo_cur.png'))
        rasterize_front_projection(pos, nrm, uv, idx, tex_arr).save(
            os.path.join(args.inspect_out, 'front_face_grid.png'),
        )
        print(f'Inspect artifacts saved to {args.inspect_out}')


if __name__ == '__main__':
    main()
