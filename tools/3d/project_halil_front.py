"""Projects the canonical halil_front.jpg reference onto halil_orig.glb's 3D head
and smooths lumpy AI front-face normals without touching body geometry or Mixamo clips.

Usage:
  python tools/3d/project_halil_front.py --calibrate-out <dir>
  python tools/3d/project_halil_front.py --apply --dst assets/runner_3d/models/halil.glb --preview-out <dir>
"""

import argparse
import io
import os
import sys
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from warm_halil_face import (
    extract_albedo_image,
    extract_mesh_arrays,
    load_glb,
    rasterize_front_projection,
    save_glb_with_replaced_bv,
)

# Piecewise vertical anchor calibration matching 3D head Y (m) -> halil_front.jpg Y (px)
# Anchors verified directly from front_face_grid.png & halil_ref_head_grid.png
CAL_X_CENTER_PX = 448.0
CAL_X_SCALE = 594.0   # px per meter (eye sep: 82px / 0.138m = 594.2 px/m)
CAL_3D_X_OFFSET = -0.002

# 3D Y anchors: chin 1.245 -> 381px, eyes 1.413 -> 276px, turban top 1.750 -> 90px
ANCHORS_Y_3D = np.array([1.210, 1.245, 1.413, 1.750], dtype=np.float32)
ANCHORS_Y_PX = np.array([403.0, 381.0, 276.0, 90.0], dtype=np.float32)


def smoothstep(edge0, edge1, val):
    t = np.clip((val - edge0) / (edge1 - edge0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def map_3d_to_ref_px(x3d: np.ndarray, y3d: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    px = CAL_X_CENTER_PX + (x3d - CAL_3D_X_OFFSET) * CAL_X_SCALE
    py = np.interp(y3d, ANCHORS_Y_3D, ANCHORS_Y_PX)
    return px, py


def compute_ref_fg_mask(ref_arr: np.ndarray) -> np.ndarray:
    bg = ref_arr[12, 12].astype(np.float32)
    dist = np.linalg.norm(ref_arr.astype(np.float32) - bg, axis=2)
    fg = smoothstep(38.0, 64.0, dist)
    # 3px inward erosion so zero light-grey studio anti-alias fringe bleeds onto jawline
    for _ in range(3):
        fg = np.minimum.reduce([
            fg,
            np.roll(fg, 1, axis=0),
            np.roll(fg, -1, axis=0),
            np.roll(fg, 1, axis=1),
            np.roll(fg, -1, axis=1),
        ])
    return fg


def sample_bilinear(arr: np.ndarray, px: np.ndarray, py: np.ndarray) -> np.ndarray:
    h, w = arr.shape[:2]
    x = np.clip(px, 0.0, w - 1.001)
    y = np.clip(py, 0.0, h - 1.001)
    x0 = np.floor(x).astype(np.int32)
    y0 = np.floor(y).astype(np.int32)
    x1 = np.minimum(x0 + 1, w - 1)
    y1 = np.minimum(y0 + 1, h - 1)
    fx = (x - x0)[..., None] if arr.ndim == 3 else (x - x0)
    fy = (y - y0)[..., None] if arr.ndim == 3 else (y - y0)

    c00 = arr[y0, x0]
    c10 = arr[y0, x1]
    c01 = arr[y1, x0]
    c11 = arr[y1, x1]
    return (
        c00 * (1.0 - fx) * (1.0 - fy)
        + c10 * fx * (1.0 - fy)
        + c01 * (1.0 - fx) * fy
        + c11 * fx * fy
    )


def build_uv_head_buffers(pos, nrm, uv, idx, h: int, w: int):
    pos_map = np.zeros((h, w, 3), dtype=np.float32)
    nrm_map = np.zeros((h, w, 3), dtype=np.float32)
    head_mask = np.zeros((h, w), dtype=bool)

    tri_pos, tri_nrm, tri_uv = pos[idx], nrm[idx], uv[idx]
    is_head = (tri_pos[:, :, 1].max(1) > 1.21) & (np.abs(tri_pos[:, :, 0]).min(1) < 0.24)

    for k in np.where(is_head)[0]:
        u, p, n = tri_uv[k], tri_pos[k], tri_nrm[k]
        ux, vy = u[:, 0] * (w - 1), u[:, 1] * (h - 1)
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
        ip = w0[..., None] * p[0] + w1[..., None] * p[1] + w2[..., None] * p[2]
        inrm = w0[..., None] * n[0] + w1[..., None] * n[1] + w2[..., None] * n[2]
        front_prev = nrm_map[by0:by1 + 1, bx0:bx1 + 1, 2]
        existing = head_mask[by0:by1 + 1, bx0:bx1 + 1]
        # Prefer front-facing normals on any edge-border texel overlap
        write = inside & ((~existing) | (inrm[:, :, 2] > front_prev))
        if np.any(write):
            existing[write] = True
            pos_map[by0:by1 + 1, bx0:bx1 + 1][write] = ip[write]
            nrm_map[by0:by1 + 1, bx0:bx1 + 1][write] = inrm[write]

    # 2px UV seam bleed dilation
    for _ in range(2):
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            sm = np.roll(head_mask, (dy, dx), axis=(0, 1))
            sp = np.roll(pos_map, (dy, dx), axis=(0, 1))
            sn = np.roll(nrm_map, (dy, dx), axis=(0, 1))
            fill = (~head_mask) & sm
            head_mask[fill] = True
            pos_map[fill] = sp[fill]
            nrm_map[fill] = sn[fill]

    return pos_map, nrm_map, head_mask


def project_front_texture(
    tex_arr: np.ndarray,
    ref_arr: np.ndarray,
    pos_map: np.ndarray,
    nrm_map: np.ndarray,
    head_mask: np.ndarray,
) -> np.ndarray:
    out = tex_arr.astype(np.float32).copy()
    ref_f = ref_arr.astype(np.float32)
    fg_alpha = compute_ref_fg_mask(ref_arr)

    px, py = map_3d_to_ref_px(pos_map[:, :, 0], pos_map[:, :, 1])
    sampled_rgb = sample_bilinear(ref_f, px, py)
    sampled_fg = sample_bilinear(fg_alpha, px, py)

    nz = nrm_map[:, :, 2]
    y = pos_map[:, :, 1]
    y_fade = smoothstep(1.225, 1.255, y)
    # Use strong projection across face/front turban, gentle feather around side profile
    blend = head_mask * smoothstep(0.06, 0.42, nz) * sampled_fg * y_fade

    # Match lower collar lighting cleanly while keeping exact Pixar face clarity
    out = out * (1.0 - blend[..., None]) + sampled_rgb * blend[..., None]
    return np.clip(out, 0, 255).astype(np.uint8)


def smooth_front_face_normals(pos: np.ndarray, nrm: np.ndarray) -> np.ndarray:
    """Blends front skin vertex normals toward a clean stylized ellipsoid normal
    to eliminate lumpy AI surface shadows while preserving 3D lighting response.
    """
    out = nrm.copy()
    x, y, z = pos[:, 0], pos[:, 1], pos[:, 2]
    nz = nrm[:, 2]
    face_v = (y >= 1.255) & (y <= 1.500) & (np.abs(x) < 0.140) & (z > 0.065) & (nz > 0.12)

    cx, cy, cz = 0.0, 1.385, 0.035
    rx, ry, rz = 0.145, 0.155, 0.135
    ex = (x - cx) / (rx * rx)
    ey = (y - cy) / (ry * ry)
    ez = np.maximum(0.01, z - cz) / (rz * rz)
    ell = np.stack([ex, ey, ez], axis=1)
    ell_norm = ell / np.maximum(1e-6, np.linalg.norm(ell, axis=1, keepdims=True))

    blend = (smoothstep(0.12, 0.45, nz) * (1.0 - smoothstep(0.11, 0.14, np.abs(x))))[face_v, None] * 0.72
    mixed = out[face_v] * (1.0 - blend) + ell_norm[face_v] * blend
    out[face_v] = mixed / np.maximum(1e-6, np.linalg.norm(mixed, axis=1, keepdims=True))
    return out.astype('<f4')


def write_alignment_overlay(pos, nrm, uv, idx, tex_arr, ref_arr, out_dir: str) -> None:
    os.makedirs(out_dir, exist_ok=True)
    proj3d = rasterize_front_projection(pos, nrm, uv, idx, tex_arr, size=512)
    # Build matching ref projection at exact 512x512 grid bounds (-0.22..0.22, 1.12..1.56 -> expanded to full head)
    x_vals = np.linspace(-0.22, 0.22, 512, dtype=np.float32)
    y_vals = np.linspace(1.76, 1.20, 512, dtype=np.float32)
    gx, gy = np.meshgrid(x_vals, y_vals)
    px, py = map_3d_to_ref_px(gx, gy)
    ref_proj = np.clip(sample_bilinear(ref_arr.astype(np.float32), px, py), 0, 255).astype(np.uint8)
    Image.fromarray(ref_proj).save(os.path.join(out_dir, 'ref_mapped_full_head.png'))
    proj3d.save(os.path.join(out_dir, 'mesh_front_grid.png'))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        '--src',
        default=os.path.join(
            os.path.expanduser('~'),
            '.gemini', 'antigravity', 'brain', '4c91d7ff-08eb-45ec-af5a-1891efb6b04b',
            'scratch', 'halil_orig.glb',
        ),
    )
    parser.add_argument(
        '--ref',
        default=os.path.join('assets_3d_staging', 'colab_studio', 'inputs', 'halil_front.jpg'),
    )
    parser.add_argument('--dst', default=os.path.join('assets', 'runner_3d', 'models', 'halil.glb'))
    parser.add_argument('--calibrate-out', default='')
    parser.add_argument('--preview-out', default='')
    parser.add_argument('--apply', action='store_true')
    args = parser.parse_args()

    gltf, bin_data = load_glb(args.src)
    albedo, tex_bv_idx = extract_albedo_image(gltf, bin_data)
    tex_arr = np.array(albedo, dtype=np.uint8)
    ref_arr = np.array(Image.open(args.ref).convert('RGB'), dtype=np.uint8)
    pos, nrm, uv, idx = extract_mesh_arrays(gltf, bin_data)

    if args.calibrate_out:
        write_alignment_overlay(pos, nrm, uv, idx, tex_arr, ref_arr, args.calibrate_out)
        print(f'Calibration images written to {args.calibrate_out}')

    if args.apply:
        pos_map, nrm_map, head_mask = build_uv_head_buffers(pos, nrm, uv, idx, tex_arr.shape[0], tex_arr.shape[1])
        new_tex = project_front_texture(tex_arr, ref_arr, pos_map, nrm_map, head_mask)
        new_nrm = smooth_front_face_normals(pos, nrm)

        # Write smoothed normals in-place into NORMAL bufferView
        nrm_acc_idx = gltf['meshes'][0]['primitives'][0]['attributes']['NORMAL']
        nrm_acc = gltf['accessors'][nrm_acc_idx]
        nrm_bv = gltf['bufferViews'][nrm_acc['bufferView']]
        nrm_off = nrm_bv.get('byteOffset', 0) + nrm_acc.get('byteOffset', 0)
        nrm_bytes = new_nrm.tobytes()
        bin_data[nrm_off:nrm_off + len(nrm_bytes)] = nrm_bytes

        buf = io.BytesIO()
        Image.fromarray(new_tex).save(buf, format='JPEG', quality=94, subsampling=0)
        save_glb_with_replaced_bv(gltf, bin_data, tex_bv_idx, buf.getvalue(), args.dst)
        print(f'Saved photo-projected halil GLB to {args.dst} ({os.path.getsize(args.dst)} bytes)')

        if args.preview_out:
            os.makedirs(args.preview_out, exist_ok=True)
            Image.fromarray(new_tex).save(os.path.join(args.preview_out, 'albedo_projected.png'))
            rasterize_front_projection(pos, new_nrm, uv, idx, new_tex, size=512).save(
                os.path.join(args.preview_out, 'projected_face_preview.png'),
            )
            print(f'Preview written to {args.preview_out}')


if __name__ == '__main__':
    main()
