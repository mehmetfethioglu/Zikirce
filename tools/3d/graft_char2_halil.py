"""Blender 4.2 pipeline: grafts Sketchfab Character 2's artist-sculpted Pixar head
(face, brown eyes, eyelids, brows, ears) and 5-fingered hands onto Halil's Mixamo-rigged
kaftan body and original sculpted Ottoman turban, keeping all 4 animations.

Usage:
  blender --background --python tools/3d/graft_char2_halil.py
"""

import math
import os
import sys
import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, '..', '..'))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from pixar_hand_builder import clean_hand_and_head_animations  # noqa: E402
from pixar_head_builder import _make_mat, srgb_to_linear  # noqa: E402
from pixar_turban_builder import _make_ring_band, build_rear_turban_finish  # noqa: E402

DEFAULT_HALIL_SRC = os.path.join(os.path.expanduser('~'), '.gemini', 'antigravity', 'brain', '4c91d7ff-08eb-45ec-af5a-1891efb6b04b', 'scratch', 'halil_orig.glb')
DEFAULT_CHAR2_SRC = os.path.join(REPO_ROOT, 'assets_3d_staging', 'set_of_cartoon_characters', 'characters.glb')
DEFAULT_DST = os.path.join(REPO_ROOT, 'assets', 'runner_3d', 'models', 'halil.glb')


def _build_warm_skin_image(src_img: bpy.types.Image) -> np.ndarray:
    w, h = src_img.size
    arr = np.array(src_img.pixels[:], dtype=np.float32).reshape(h, w, 4)[:, :, :3]
    if w >= 2048 and h >= 2048:
        arr = arr.reshape(h // 2, 2, w // 2, 2, 3).mean(axis=(1, 3))
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    is_skin = (
        np.clip((lum - 0.08) / 0.12, 0.0, 1.0)
        * np.clip((0.76 - lum) / 0.14, 0.0, 1.0)
        * np.clip((r - b - 0.04) / 0.10, 0.0, 1.0)
    )[..., None]
    lifted = np.power(np.clip(arr, 1e-4, 1.0), 0.70)
    lifted[:, :, 0] = np.clip(lifted[:, :, 0] * 1.10 + 0.05, 0.0, 1.0)
    lifted[:, :, 1] = np.clip(lifted[:, :, 1] * 1.18 + 0.04, 0.0, 1.0)
    lifted[:, :, 2] = np.clip(lifted[:, :, 2] * 1.32 + 0.05, 0.0, 1.0)
    return np.clip(arr * (1.0 - is_skin) + lifted * is_skin, 0.0, 1.0)


def _pack_srgb_image(name: str, rgb_float: np.ndarray) -> bpy.types.Image:
    h, w, _ = rgb_float.shape
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[:, :, :3] = rgb_float
    img = bpy.data.images.new(name, width=w, height=h, alpha=False)
    img.colorspace_settings.name = 'sRGB'
    img.pixels.foreach_set(rgba.ravel())
    img.pack()
    return img


def _delete_faces(bm: bmesh.types.BMesh, faces: list[bmesh.types.BMFace]):
    if faces:
        bmesh.ops.delete(bm, geom=faces, context='FACES')
    loose = [v for v in bm.verts if not v.link_faces]
    if loose:
        bmesh.ops.delete(bm, geom=loose, context='VERTS')


def _extract_bm_subset(obj: bpy.types.Object, pred) -> bmesh.types.BMesh:
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    mw = obj.matrix_world
    for v in bm.verts:
        v.co = mw @ v.co
    _delete_faces(bm, [f for f in bm.faces if not pred(f.calc_center_median())])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def _basis_from_arm(arm_dir: Vector) -> Matrix:
    col2 = arm_dir.normalized()
    fwd = Vector((0.0, -1.0, 0.0))
    col1 = (fwd - col2 * fwd.dot(col2)).normalized()
    col0 = col1.cross(col2).normalized()
    return Matrix((col0, col1, col2)).transposed().to_4x4()


def _extract_char2_parts(char2_glb: str) -> tuple[bmesh.types.BMesh, bmesh.types.BMesh, bmesh.types.BMesh, np.ndarray]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=char2_glb)

    o17 = bpy.data.objects['Object_17']
    skin_rgb = _build_warm_skin_image(bpy.data.images['Image_12'])
    im = bpy.data.images['Image_12']
    iw, ih = im.size
    raw_px = np.array(im.pixels[:], dtype=np.float32).reshape(ih, iw, 4)[:, :, :3]

    bm_head = _extract_bm_subset(o17, lambda c: c.z > 17.0)
    bm_head.verts.ensure_lookup_table()
    uv_h = bm_head.loops.layers.uv.active

    # Remove hair-cap shell ONLY in front of ears (c.y < -11.4), keeping temple/nape hair cleanly;
    # also flatten any stray forelock dark smudge UV on upper face skin (Z > 24.15) to clean skin.
    visited, hair_verts, face_verts = set(), set(), set()
    for v in bm_head.verts:
        if v.index in visited:
            continue
        st, comp_v = [v], {v}
        visited.add(v.index)
        while st:
            cur = st.pop()
            for e in cur.link_edges:
                nb = e.other_vert(cur)
                if nb.index not in visited:
                    visited.add(nb.index)
                    comp_v.add(nb)
                    st.append(nb)
        if len(comp_v) > 300 and uv_h is not None:
            cfs = [f for f in bm_head.faces if f.verts[0] in comp_v]
            uvs = [sum((l[uv_h].uv for l in f.loops), Vector((0, 0))) / len(f.loops) for f in cfs[::max(1, len(cfs) // 40)]]
            samples = [raw_px[int(min(ih - 1, max(0, u.y * (ih - 1)))), int(min(iw - 1, max(0, u.x * (iw - 1))))].mean() for u in uvs]
            if samples:
                (hair_verts if float(np.median(samples)) < 0.25 else face_verts).update(comp_v)

    _delete_faces(bm_head, [f for f in bm_head.faces if f.verts[0] in hair_verts and (f.calc_center_median().y < -11.4 or f.calc_center_median().z > 24.5)])
    if uv_h is not None:
        for f in bm_head.faces:
            if f.verts[0] in face_verts and f.calc_center_median().z > 23.6:
                uv_c = sum((l[uv_h].uv for l in f.loops), Vector((0, 0))) / len(f.loops)
                if uv_c.x > 0.40 and raw_px[int(min(ih - 1, max(0, uv_c.y * (ih - 1)))), int(min(iw - 1, max(0, uv_c.x * (iw - 1))))].mean() < 0.30:
                    for l in f.loops:
                        l[uv_h].uv = (0.25, 0.69)

    pts_h = [v.co for v in bm_head.verts]
    ears_l = [p for p in pts_h if p.x > 4.6 and 21.0 < p.z < 23.3]
    ears_r = [p for p in pts_h if p.x < -1.0 and 21.0 < p.z < 23.3]
    le, re = sum(ears_l, Vector()) / len(ears_l), sum(ears_r, Vector()) / len(ears_r)

    ex = (le - re).normalized()
    ey = Vector((0.0, 0.0, 1.0)).cross(ex).normalized()
    ez = ex.cross(ey).normalized()
    rot_head = Matrix((ex, ey, ez)).transposed().to_4x4().inverted()

    mid_ears_src = 0.5 * (le + re)
    target_ear_mid = Vector((0.0, -0.008, 1.380))
    for v in bm_head.verts:
        p = (rot_head @ (v.co - mid_ears_src)) * 0.0415 + target_ear_mid
        if p.z > 1.482:
            t_tuck = min(1.0, (p.z - 1.482) / 0.065)
            p.x *= 1.0 - 0.18 * t_tuck
            p.y = -0.004 + (p.y + 0.004) * (1.0 - 0.18 * t_tuck)
            p.z = min(p.z, 1.575)
        v.co = p

    bm_l = _extract_bm_subset(o17, lambda c: 5.0 < c.z < 12.5 and c.x > 3.0)
    bm_r = _extract_bm_subset(o17, lambda c: 5.0 < c.z < 12.5 and c.x < 1.0)
    for bm_hand in (bm_l, bm_r):
        pts = [v.co for v in bm_hand.verts]
        zmax, zmin = max(p.z for p in pts), min(p.z for p in pts)
        wrist = sum((p for p in pts if p.z > zmax - 0.8), Vector()) / len([p for p in pts if p.z > zmax - 0.8])
        tip = sum((p for p in pts if p.z < zmin + 0.8), Vector()) / len([p for p in pts if p.z < zmin + 0.8])
        r_src = _basis_from_arm(tip - wrist).inverted()
        for v in bm_hand.verts:
            v.co = r_src @ (v.co - wrist)

    return bm_head, bm_l, bm_r, skin_rgb


def _sample_poly_rgb(poly, uv_lay, px: np.ndarray) -> tuple[float, float, float]:
    uv = sum((uv_lay[li].uv for li in poly.loop_indices), Vector((0.0, 0.0))) / len(poly.loop_indices)
    h, w, _ = px.shape
    return tuple(float(c) for c in px[int(min(h - 1, max(0, uv.y * (h - 1)))), int(min(w - 1, max(0, uv.x * (w - 1))))])


def _is_turban_face(c: Vector, min_z: float, rgb: tuple[float, float, float]) -> bool:
    if (c.y > -0.02 and min_z < 1.482) or (c.z < 1.448) or abs(c.x) > 0.28:
        return False
    if c.z > 1.520:
        return True
    r, g, b = rgb
    is_teal = (b > r * 1.06) and (g > r * 1.04) and (r < 0.36)
    is_gold = (c.z > 1.498) and (abs(c.x) < 0.048) and (r > 0.38) and (g > 0.26) and (b < 0.22)
    return is_teal or is_gold


def _trim_halil_preserve_collar(bm: bmesh.types.BMesh, mesh_obj: bpy.types.Object, arm_obj: bpy.types.Object) -> tuple[tuple, tuple]:
    mw = mesh_obj.matrix_world
    inv_mw = mw.inverted()
    img = bpy.data.images[0]
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[:, :, :3]
    uv_lay = mesh_obj.data.uv_layers.active.data

    turb_indices, turb_samples, collar_samples, skin_neck_indices = set(), [], [], set()
    for poly in mesh_obj.data.polygons:
        c = mw @ poly.center
        min_z = min((mw @ mesh_obj.data.vertices[vi].co).z for vi in poly.vertices)
        rgb = _sample_poly_rgb(poly, uv_lay, px)
        r, g, b = rgb
        is_teal = (b > r * 0.85) and (g > r * 0.85) and (r < 0.45)
        if _is_turban_face(c, min_z, rgb):
            turb_indices.add(poly.index)
            if c.z > 1.54 and (b > r * 1.05) and (r < 0.35):
                turb_samples.append(rgb)
        elif 1.165 < c.z <= 1.242:
            if is_teal and 1.18 < c.z < 1.225:
                collar_samples.append(rgb)
            elif (not is_teal) and (math.hypot(c.x, c.y + 0.015) < 0.076 or (c.z > 1.190 and c.y < -0.108)):
                skin_neck_indices.add(poly.index)

    l_fa = arm_obj.matrix_world @ arm_obj.data.bones['mixamorig:LeftForeArm'].head_local
    l_ha = arm_obj.matrix_world @ arm_obj.data.bones['mixamorig:LeftHand'].head_local
    r_fa = arm_obj.matrix_world @ arm_obj.data.bones['mixamorig:RightForeArm'].head_local
    r_ha = arm_obj.matrix_world @ arm_obj.data.bones['mixamorig:RightHand'].head_local

    def _is_old_hand(p: Vector) -> bool:
        for fa, ha in ((l_fa, l_ha), (r_fa, r_ha)):
            axis = ha - fa
            dist = axis.length
            d = axis / dist
            rel = p - fa
            if rel.length < 0.65 and rel.dot(d) >= dist * 0.90 and (rel - d * rel.dot(d)).length < 0.22:
                return True
        return False

    bm.faces.ensure_lookup_table()
    kept_turb_faces = {f for f in bm.faces if f.index in turb_indices}

    to_del = []
    for _ in range(2):
        edge_use: dict[bmesh.types.BMEdge, int] = {}
        for f in kept_turb_faces:
            for e in f.edges:
                edge_use[e] = edge_use.get(e, 0) + 1
        dangling = [
            f for f in kept_turb_faces
            if (mw @ f.calc_center_median()).z < 1.500 and sum(1 for e in f.edges if edge_use[e] == 1) >= 2
        ]
        if not dangling:
            break
        kept_turb_faces.difference_update(dangling)
        to_del.extend(dangling)

    for f in bm.faces:
        if f in kept_turb_faces or f in to_del:
            continue
        c = mw @ f.calc_center_median()
        if c.z > 1.242 or f.index in skin_neck_indices or _is_old_hand(c):
            to_del.append(f)

    # Scale kept turban cleanly (~0.86x), seat above brows, and tuck rear bottom inward into wrap band
    kept_turb_verts = {v for f in kept_turb_faces for v in f.verts}
    turb_pivot = Vector((0.0, -0.004, 1.560))
    for v in kept_turb_verts:
        wp = mw @ v.co
        rel = wp - turb_pivot
        nx = turb_pivot.x + rel.x * 0.86
        ny = turb_pivot.y + rel.y * 0.86
        nz = turb_pivot.z + rel.z * 0.88 + 0.002
        if ny > 0.0 and nz < 1.510:
            w_pull = max(0.0, min(1.0, (1.510 - nz) / 0.035)) * min(1.0, ny / 0.08)
            nx *= 1.0 - 0.06 * w_pull
            ny *= 1.0 - 0.06 * w_pull
        v.co = inv_mw @ Vector((nx, ny, nz))

    _delete_faces(bm, to_del)

    trgb = np.median(turb_samples, axis=0) if turb_samples else np.array([0.024, 0.298, 0.294])
    crgb = np.median(collar_samples, axis=0) if collar_samples else np.array([0.03, 0.16, 0.17])
    # Convert sampled sRGB bytes -> true Linear RGB so Principled BSDF matches halil_pbr cleanly
    return (
        srgb_to_linear(int(trgb[0] * 255), int(trgb[1] * 255), int(trgb[2] * 255)),
        srgb_to_linear(int(crgb[0] * 255), int(crgb[1] * 255), int(crgb[2] * 255)),
    )


def _append_part(bm_dst: bmesh.types.BMesh, mesh_obj: bpy.types.Object, bm_part: bmesh.types.BMesh, mat_idx: int, weight_fn):
    inv_mw = mesh_obj.matrix_world.inverted()
    deform = bm_dst.verts.layers.deform.verify()
    uv_dst = bm_dst.loops.layers.uv.verify()
    uv_src = bm_part.loops.layers.uv.active

    vmap = {}
    for v in bm_part.verts:
        nv = bm_dst.verts.new(inv_mw @ v.co)
        for vg_idx, w in weight_fn(v.co):
            if w > 0.001:
                nv[deform][vg_idx] = w
        vmap[v] = nv

    for f in bm_part.faces:
        try:
            nf = bm_dst.faces.new([vmap[v] for v in f.verts])
        except ValueError:
            continue
        nf.material_index = mat_idx
        nf.smooth = True
        for l_src, l_dst in zip(f.loops, nf.loops):
            l_dst[uv_dst].uv = l_src[uv_src].uv if uv_src is not None else (0.5, 0.5)


def _orient_hand_to_arm(bm_hand: bmesh.types.BMesh, fa_pos: Vector, hand_pos: Vector):
    arm_dir = (hand_pos - fa_pos).normalized()
    rot_tgt = _basis_from_arm(arm_dir)
    wrist_anchor = hand_pos - arm_dir * 0.018
    for v in bm_hand.verts:
        v.co = wrist_anchor + (rot_tgt @ (v.co * 0.0325))


def _build_cuff_cap(fa_pos: Vector, hand_pos: Vector) -> bmesh.types.BMesh:
    arm_dir = (hand_pos - fa_pos).normalized()
    bm_cuff = bmesh.new()
    bmesh.ops.create_cone(bm_cuff, cap_ends=True, cap_tris=False, segments=18, radius1=0.050, radius2=0.044, depth=0.024)
    cuff_pos = hand_pos - arm_dir * 0.014
    q_cuff = arm_dir.to_track_quat('Z', 'Y').to_matrix().to_4x4()
    for v in bm_cuff.verts:
        v.co = cuff_pos + (q_cuff @ v.co)
    for f in bm_cuff.faces:
        f.smooth = True
    return bm_cuff


def main():
    halil_src = os.environ.get('CUHELA_HALIL_SRC', DEFAULT_HALIL_SRC)
    char2_src = os.environ.get('CUHELA_CHAR2_SRC', DEFAULT_CHAR2_SRC)
    dst = os.environ.get('CUHELA_HALIL_DST', DEFAULT_DST)

    bm_head, bm_hand_l, bm_hand_r, skin_rgb = _extract_char2_parts(char2_src)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=halil_src)
    for o in list(bpy.context.scene.objects):
        if o.type == 'MESH' and o.name == 'Icosphere':
            bpy.data.objects.remove(o, do_unlink=True)

    arm = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
    mesh_obj = next(o for o in bpy.context.scene.objects if o.type == 'MESH')
    mesh_obj.data.materials[0].name = 'Halil_Mat_Body'
    vg = {g.name: g.index for g in mesh_obj.vertex_groups}

    bm = bmesh.new()
    bm.from_mesh(mesh_obj.data)
    turb_rgba, collar_rgba = _trim_halil_preserve_collar(bm, mesh_obj, arm)

    l_fa = arm.matrix_world @ arm.data.bones['mixamorig:LeftForeArm'].head_local
    l_ha = arm.matrix_world @ arm.data.bones['mixamorig:LeftHand'].head_local
    r_fa = arm.matrix_world @ arm.data.bones['mixamorig:RightForeArm'].head_local
    r_ha = arm.matrix_world @ arm.data.bones['mixamorig:RightHand'].head_local
    _orient_hand_to_arm(bm_hand_l, l_fa, l_ha)
    _orient_hand_to_arm(bm_hand_r, r_fa, r_ha)
    bm_cuff_l, bm_cuff_r = _build_cuff_cap(l_fa, l_ha), _build_cuff_cap(r_fa, r_ha)

    # Recessed inner dark-teal collar-well liner sized OUTSIDE Char 2's 0.052m neck (no throat Z-fighting)
    bm_collar_liner = _make_ring_band([1.166, 1.188, 1.206], [0.069, 0.067, 0.065], cy=-0.014, v_notch=0.0)
    bm_baffle, bm_rear_teal, bm_rear_gold = build_rear_turban_finish()
    skin_img = _pack_srgb_image('halil_char2_skin', skin_rgb)
    mat_skin = _make_mat('Halil_Mat_Char2_Skin', (1.0, 1.0, 1.0, 1.0), roughness=0.72, spec=0.25, image=skin_img)
    mat_turb_rim = _make_mat('Halil_Mat_Turban_Rim', turb_rgba, roughness=0.84, spec=0.14)
    mat_turb_gold = _make_mat('Halil_Mat_Turban_Gold', srgb_to_linear(213, 165, 91), roughness=0.44, metallic=0.12, spec=0.45)
    mat_collar_liner = _make_mat('Halil_Mat_Collar_Liner', collar_rgba, roughness=0.86, spec=0.12)
    mat_cuff = _make_mat('Halil_Mat_Cuff_Cream', srgb_to_linear(206, 194, 172), roughness=0.86, spec=0.12)
    for mat in (mat_skin, mat_turb_rim, mat_turb_gold, mat_collar_liner, mat_cuff):
        mesh_obj.data.materials.append(mat)
    slot = {m.name: i for i, m in enumerate(mesh_obj.data.materials)}
    w_head = lambda p: [(vg['mixamorig:Head'], 1.0)] if p.z >= 1.265 else [(vg['mixamorig:Head'], max(0.0, min(1.0, (p.z - 1.185) / 0.080))), (vg['mixamorig:Neck'], 1.0 - max(0.0, min(1.0, (p.z - 1.185) / 0.080)))]
    w_liner = lambda p: [(vg['mixamorig:Neck'], max(0.0, min(1.0, (p.z - 1.175) / 0.050)) * 0.45), (vg['mixamorig:Spine2'], 1.0 - max(0.0, min(1.0, (p.z - 1.175) / 0.050)) * 0.45)]
    parts = [
        (bm_head, 'Halil_Mat_Char2_Skin', w_head), (bm_hand_l, 'Halil_Mat_Char2_Skin', lambda _: [(vg['mixamorig:LeftHand'], 1.0)]),
        (bm_hand_r, 'Halil_Mat_Char2_Skin', lambda _: [(vg['mixamorig:RightHand'], 1.0)]), (bm_cuff_l, 'Halil_Mat_Cuff_Cream', lambda _: [(vg['mixamorig:LeftForeArm'], 1.0)]),
        (bm_cuff_r, 'Halil_Mat_Cuff_Cream', lambda _: [(vg['mixamorig:RightForeArm'], 1.0)]), (bm_collar_liner, 'Halil_Mat_Collar_Liner', w_liner),
        (bm_baffle, 'Halil_Mat_Turban_Rim', lambda _: [(vg['mixamorig:Head'], 1.0)]), (bm_rear_teal, 'Halil_Mat_Turban_Rim', lambda _: [(vg['mixamorig:Head'], 1.0)]),
        (bm_rear_gold, 'Halil_Mat_Turban_Gold', lambda _: [(vg['mixamorig:Head'], 1.0)]),
    ]
    for part, mat_k, wfn in parts:
        _append_part(bm, mesh_obj, part, slot[mat_k], wfn)
        part.free()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh_obj.data)
    bm.free()
    mesh_obj.data.update()
    clean_hand_and_head_animations()
    bpy.ops.object.select_all(action='DESELECT')
    arm.select_set(True)
    mesh_obj.select_set(True)
    bpy.context.view_layer.objects.active = arm
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=dst, use_selection=True, export_format='GLB',
        export_animations=True, export_animation_mode='NLA_TRACKS',
        export_image_format='JPEG', export_image_quality=92,
    )
    print(f'EXPORTED {dst}: {os.path.getsize(dst)} bytes, mats={len(mesh_obj.data.materials)}, verts={len(mesh_obj.data.vertices)}')


if __name__ == '__main__':
    main()
