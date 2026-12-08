"""Sculpted Ottoman turban and gold-trimmed Mandarin collar builder for Halil."""

import math
import bmesh
import bpy
import numpy as np
from mathutils import Vector

from pixar_head_builder import _eval_subsurf_bmesh, _make_swept_tube


def _make_ring_band(z_vals: list[float], r_vals: list[float], cy: float = -0.010, v_notch: float = 0.0) -> bmesh.types.BMesh:
    bm = bmesh.new()
    segs = 36
    rings = []
    for rz, rad in zip(z_vals, r_vals):
        ring = []
        for s in range(segs):
            a = 2.0 * math.pi * s / segs
            x = math.sin(a) * rad
            y = cy - math.cos(a) * rad
            z = rz
            if v_notch > 0.0 and (abs(a) < 0.36 or (2.0 * math.pi - a) < 0.36):
                f_n = max(0.0, 1.0 - min(abs(a), abs(2.0 * math.pi - a)) / 0.34)
                z -= v_notch * f_n
            ring.append(bm.verts.new((x, y, z)))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((rings[i][s], rings[i][sn], rings[i + 1][sn], rings[i + 1][s]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        f.smooth = True
    return bm


def _tapered_radii(base_radii: list[float], min_r: float = 0.008) -> list[float]:
    n = len(base_radii)
    if n < 2:
        return base_radii
    return [
        min_r + (r - min_r) * (math.sin(math.pi * (i / (n - 1))) ** 0.55)
        for i, r in enumerate(base_radii)
    ]


def build_turban_and_collar() -> dict[str, bmesh.types.BMesh]:
    """Builds the compact Ottoman turban + golden crown/forehead takke + Mandarin collar."""
    def _add_part(dst: bmesh.types.BMesh, part: bmesh.types.BMesh):
        me = bpy.data.meshes.new('tmp_tb')
        part.to_mesh(me)
        part.free()
        dst.from_mesh(me)
        bpy.data.meshes.remove(me, do_unlink=True)

    # 1. Golden inner takke peeking cleanly at center forehead crescent & subtle crown apex
    bm_gold = bmesh.new()
    bmesh.ops.create_cube(bm_gold, size=2.0)
    bm_gold = _eval_subsurf_bmesh(bm_gold, levels=2)
    for v in bm_gold.verts:
        n = v.co.normalized()
        v.co = Vector((n.x * 0.086, -0.022 + n.y * 0.118, 1.505 + n.z * 0.068))
    for f in bm_gold.faces:
        f.smooth = True

    bm_crown_gold = bmesh.new()
    bmesh.ops.create_cube(bm_crown_gold, size=2.0)
    bm_crown_gold = _eval_subsurf_bmesh(bm_crown_gold, levels=2)
    for v in bm_crown_gold.verts:
        n = v.co.normalized()
        v.co = Vector((n.x * 0.092, -0.008 + n.y * 0.092, 1.656 + n.z * 0.042))
    _add_part(bm_gold, bm_crown_gold)

    # 2. Compact sleek continuous Ottoman turban dome with lower temple hug (Z=1.425)
    bm_teal = bmesh.new()
    bmesh.ops.create_cube(bm_teal, size=2.0)
    bm_teal = _eval_subsurf_bmesh(bm_teal, levels=3)
    tc_center = Vector((0.0, -0.002, 1.564))
    for v in bm_teal.verts:
        n = v.co.normalized()
        flair = 1.0 + 0.08 * math.exp(-((n.z + 0.25) / 0.55) ** 2)
        p = Vector((tc_center.x + n.x * (0.178 * flair), tc_center.y + n.y * (0.172 * flair), tc_center.z + n.z * 0.128))

        if n.y < 0.12 and n.z < 0.05:
            arch = math.exp(-((n.x / 0.42) ** 2)) * max(0.0, -n.y)
            side_hug = math.exp(-(((abs(n.x) - 0.72) / 0.34) ** 2))
            p.z = max(p.z, 1.438 + 0.042 * arch - 0.015 * side_hug)
            p.z = max(p.z, 1.425)

        ang = math.atan2(n.x, -n.y)
        fold1 = math.sin(n.z * 11.0 - ang * 1.5)
        fold2 = math.sin(n.z * 10.5 + ang * 1.4)
        ridge = 0.0085 * max(-0.7, fold1) + 0.0075 * max(-0.7, fold2)
        p += Vector((n.x, n.y, n.z * 0.35)) * ridge
        v.co = p
    for f in bm_teal.faces:
        f.smooth = True

    # Two tapered diagonal wrap folds blending smoothly into the turban dome (zero side notches)
    a_wrap = np.linspace(-2.25, 2.25, 22)
    wraps = [
        (
            [Vector((math.sin(a) * 0.160, -0.004 - math.cos(a) * 0.155, 1.514 + 0.052 * math.sin(a * 0.90))) for a in a_wrap],
            _tapered_radii([0.026 + 0.005 * math.cos(a * 0.4) for a in a_wrap], 0.008),
        ),
        (
            [Vector((math.sin(a) * 0.160, -0.004 - math.cos(a) * 0.155, 1.536 - 0.050 * math.sin(a * 0.90))) for a in a_wrap],
            _tapered_radii([0.026 + 0.005 * math.cos(a * 0.4) for a in a_wrap], 0.008),
        ),
    ]
    for pts, rads in wraps:
        _add_part(bm_teal, _make_swept_tube(pts, rads, aspect_y=0.68, segs=10, cap=True))

    # 3. Tapered thin golden accent ribbon along front-right fold + rear-only gold back trim (zero temple protrusion)
    a_rib = np.linspace(0.10, 2.05, 16)
    gold_rib = [Vector((math.sin(a) * 0.167, -0.005 - math.cos(a) * 0.161, 1.538 + 0.052 * math.sin(a * 0.90))) for a in a_rib]
    _add_part(bm_gold, _make_swept_tube(gold_rib, _tapered_radii([0.0068] * len(gold_rib), 0.002), aspect_y=0.75, segs=8, cap=True))

    a_back = np.linspace(2.25, 2.0 * math.pi - 2.25, 14)
    gold_back = [Vector((math.sin(a) * 0.148, -0.002 - math.cos(a) * 0.148, 1.452)) for a in a_back]
    _add_part(bm_gold, _make_swept_tube(gold_back, _tapered_radii([0.011] * len(gold_back), 0.003), aspect_y=0.80, segs=8, cap=True))

    # 4. Crisp Mandarin tunic collar + thin gold top trim
    bm_collar = _make_ring_band([1.154, 1.182, 1.206, 1.222], [0.108, 0.088, 0.074, 0.070], cy=-0.010, v_notch=0.015)
    bm_collar_gold = _make_ring_band([1.218, 1.228], [0.072, 0.071], cy=-0.010, v_notch=0.016)
    _add_part(bm_gold, bm_collar_gold)

    return {'turban_teal': bm_teal, 'turban_gold': bm_gold, 'collar_teal': bm_collar}


def build_rear_turban_finish() -> tuple[bmesh.types.BMesh, bmesh.types.BMesh, bmesh.types.BMesh]:
    """Builds the sealed underside baffle, smooth rear emerald-teal cushion wrap,
    and iconic halil_back.jpg golden lower band + diagonal upper V-chevron ribbons.
    """
    bm_baffle = bmesh.new()
    segs = 36
    ring_specs = [
        (0.206, 0.214, 1.532, 1.482),
        (0.148, 0.156, 1.534, 1.486),
        (0.090, 0.094, 1.546, 1.512),
    ]
    rings = []
    for rx, ry, z_front, z_side in ring_specs:
        ring = []
        for s in range(segs):
            a = 2.0 * math.pi * s / segs
            front_w = max(0.0, math.cos(a)) ** 1.3
            z = z_side + (z_front - z_side) * front_w
            rx_a = rx * (1.0 - 0.18 * front_w)
            ry_a = ry * (1.0 - 0.22 * front_w)
            ring.append(bm_baffle.verts.new((math.sin(a) * rx_a, -0.006 - math.cos(a) * ry_a, z)))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for s in range(segs):
            sn = (s + 1) % segs
            bm_baffle.faces.new((rings[i][s], rings[i][sn], rings[i + 1][sn], rings[i + 1][s]))
    bmesh.ops.recalc_face_normals(bm_baffle, faces=bm_baffle.faces)
    for f in bm_baffle.faces:
        f.smooth = True

    def _add_part(dst: bmesh.types.BMesh, part: bmesh.types.BMesh):
        me = bpy.data.meshes.new('tmp_rf')
        part.to_mesh(me)
        part.free()
        dst.from_mesh(me)
        bpy.data.meshes.remove(me, do_unlink=True)

    # Smooth emerald-teal rear wrap cushion cleanly sealing kept rim at Z=1.490 (outer R~0.214)
    a_teal = np.linspace(1.15, 2.0 * math.pi - 1.15, 28)
    pts_teal = [Vector((math.sin(a) * 0.194, -0.004 - math.cos(a) * 0.200, 1.490 + 0.006 * math.cos(a))) for a in a_teal]
    bm_rear_teal = _make_swept_tube(pts_teal, _tapered_radii([0.022] * len(a_teal), 0.008), aspect_y=0.84, segs=12, cap=True)

    # Prominent golden-ochre lower rear band right below teal wrap (outer R~0.208, clearly visible!)
    a_gold = np.linspace(1.38, 2.0 * math.pi - 1.38, 24)
    pts_gold = [Vector((math.sin(a) * 0.186, -0.004 - math.cos(a) * 0.194, 1.464 + 0.006 * math.cos(a))) for a in a_gold]
    bm_rear_gold = _make_swept_tube(pts_gold, _tapered_radii([0.022] * len(a_gold), 0.006), aspect_y=0.82, segs=12, cap=True)

    # Diagonal golden upper-back V-chevron wraps proud OUTSIDE crown surface (0.222 -> 0.188)
    for a_vals in (np.linspace(2.22, 3.08, 12), np.linspace(2.0 * math.pi - 3.08, 2.0 * math.pi - 2.22, 12)):
        pts_chev = []
        for idx, a in enumerate(a_vals):
            t = (len(a_vals) - 1 - idx) / (len(a_vals) - 1) if a_vals[0] > 3.1 else idx / (len(a_vals) - 1)
            rad = 0.222 - 0.034 * t
            pts_chev.append(Vector((math.sin(a) * rad, -0.004 - math.cos(a) * rad, 1.522 + 0.104 * t)))
        _add_part(bm_rear_gold, _make_swept_tube(pts_chev, _tapered_radii([0.012] * len(pts_chev), 0.004), aspect_y=0.78, segs=8, cap=True))

    return bm_baffle, bm_rear_teal, bm_rear_gold
