"""Procedural 3D Pixar head, eyes, eyelids, eyebrows, ears, hair, Ottoman turban,
and gold-trimmed Mandarin collar builder for Halil in Blender 4.2.
"""

import math
import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector


def srgb_to_linear(r: int, g: int, b: int) -> tuple[float, float, float, float]:
    def _conv(c: float) -> float:
        x = c / 255.0
        return x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4

    return (_conv(r), _conv(g), _conv(b), 1.0)


def _make_mat(name: str, rgba: tuple[float, float, float, float], roughness=0.78, metallic=0.0, spec=0.22, image=None):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    bsdf.inputs['Roughness'].default_value = roughness
    bsdf.inputs['Metallic'].default_value = metallic
    if 'Specular IOR Level' in bsdf.inputs:
        bsdf.inputs['Specular IOR Level'].default_value = spec
    if image is not None:
        tex = nt.nodes.new('ShaderNodeTexImage')
        tex.image = image
        nt.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    else:
        bsdf.inputs['Base Color'].default_value = rgba
    return mat


def _rgba_to_blender_image(name: str, rgb_uint8: np.ndarray) -> bpy.types.Image:
    h, w, _ = rgb_uint8.shape
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[:, :, :3] = rgb_uint8.astype(np.float32) / 255.0
    img = bpy.data.images.new(name, width=w, height=h, alpha=False)
    img.colorspace_settings.name = 'sRGB'
    img.pixels.foreach_set(rgba.ravel())
    img.pack()
    return img


def create_pixar_skin_image() -> bpy.types.Image:
    """Builds a 512x512 warm golden-peach Pixar skin texture for cylindrical UV."""
    sz = 512
    u = np.linspace(0.0, 1.0, sz, dtype=np.float32)[None, :]
    v = np.linspace(0.0, 1.0, sz, dtype=np.float32)[:, None]

    base = np.array([218.0, 162.0, 124.0], dtype=np.float32)
    img = np.broadcast_to(base, (sz, sz, 3)).copy()

    def _tint(color, mask, strength):
        m = np.clip(mask * strength, 0.0, 1.0)[..., None]
        img[:] = img * (1.0 - m) + np.array(color, dtype=np.float32) * m

    for uc in (0.405, 0.595):
        d2 = ((u - uc) / 0.068) ** 2 + ((v - 0.415) / 0.068) ** 2
        _tint([196.0, 118.0, 92.0], np.exp(-d2 * 1.8), 0.48)

    d_nose = ((u - 0.500) / 0.032) ** 2 + ((v - 0.455) / 0.036) ** 2
    _tint([204.0, 134.0, 100.0], np.exp(-d_nose * 1.9), 0.38)

    du = np.abs(u - 0.500)
    smile_v = 0.344 + 0.015 * np.clip(du / 0.046, 0.0, 1.2) ** 2
    dv = v - smile_v
    in_mouth = np.exp(-((du / 0.046) ** 4))
    lip_soft = np.exp(-((dv / 0.015) ** 2)) * in_mouth
    _tint([192.0, 120.0, 94.0], lip_soft, 0.45)
    lip_line = np.exp(-((dv / 0.0046) ** 2)) * np.exp(-((du / 0.042) ** 4))
    _tint([150.0, 80.0, 60.0], lip_line, 0.80)
    for uc in (0.457, 0.543):
        dc = ((u - uc) / 0.010) ** 2 + ((v - 0.359) / 0.010) ** 2
        _tint([170.0, 104.0, 80.0], np.exp(-dc * 2.0), 0.34)

    for uc in (0.436, 0.564):
        de = ((u - uc) / 0.058) ** 2 + ((v - 0.555) / 0.054) ** 2
        _tint([188.0, 132.0, 100.0], np.exp(-de * 2.0), 0.32)

    _tint([182.0, 126.0, 94.0], np.clip((0.23 - v) / 0.13, 0.0, 1.0), 0.38)
    _tint([188.0, 134.0, 100.0], np.clip((v - 0.67) / 0.09, 0.0, 1.0), 0.36)

    return _rgba_to_blender_image('halil_pixar_skin', np.clip(img, 0, 255).astype(np.uint8))


def create_pixar_eye_image() -> bpy.types.Image:
    """Builds a 512x512 Pixar eyeball texture with big expressive chestnut-honey iris."""
    sz = 512
    u = np.linspace(0.0, 1.0, sz, dtype=np.float32)[None, :]
    v = np.linspace(0.0, 1.0, sz, dtype=np.float32)[:, None]
    dx = u - 0.5
    dy = v - 0.5
    r = np.hypot(dx, dy)
    ang = np.arctan2(dy, dx)

    sclera = np.array([247.0, 242.0, 238.0], dtype=np.float32)
    img = np.broadcast_to(sclera, (sz, sz, 3)).copy()
    top_ao = np.clip((v - 0.64) / 0.24, 0.0, 1.0)[..., None]
    img = img * (1.0 - 0.18 * top_ao) + np.array([200.0, 188.0, 182.0], dtype=np.float32) * (0.18 * top_ao)

    # Larger lovable Pixar iris filling most of eye opening
    r_iris = 0.305
    r_pupil = 0.145
    fibers = 0.5 + 0.5 * np.sin(ang * 40.0 + 0.6 * np.sin(ang * 13.0))

    iris_rgb = np.zeros_like(img)
    lower_glow = np.clip((0.52 - v) / 0.24, 0.0, 1.0)
    chestnut = np.array([114.0, 56.0, 24.0], dtype=np.float32)
    honey = np.array([198.0, 120.0, 50.0], dtype=np.float32)
    t_honey = np.clip(0.24 + 0.58 * lower_glow + 0.18 * fibers, 0.0, 1.0)[..., None]
    iris_rgb[:] = chestnut * (1.0 - t_honey) + honey * t_honey

    limbal = np.clip((r - 0.245) / 0.060, 0.0, 1.0)[..., None]
    iris_rgb = iris_rgb * (1.0 - 0.80 * limbal) + np.array([34.0, 18.0, 10.0], dtype=np.float32) * (0.80 * limbal)

    iris_mask = np.clip((r_iris - r) / 0.012, 0.0, 1.0)[..., None]
    img = img * (1.0 - iris_mask) + iris_rgb * iris_mask

    pupil_mask = np.clip((r_pupil - r) / 0.008, 0.0, 1.0)[..., None]
    img = img * (1.0 - pupil_mask) + np.array([12.0, 8.0, 7.0], dtype=np.float32) * pupil_mask

    for cx, cy, cr, alpha in ((0.400, 0.600, 0.048, 0.96), (0.585, 0.420, 0.022, 0.86)):
        d_hl = np.hypot(u - cx, v - cy)
        hl = np.clip((cr - d_hl) / 0.008, 0.0, 1.0)[..., None] * alpha
        img = img * (1.0 - hl) + 255.0 * hl

    return _rgba_to_blender_image('halil_pixar_eye', np.clip(img, 0, 255).astype(np.uint8))


def _merge_bmesh(dst: bmesh.types.BMesh, src: bmesh.types.BMesh):
    me = bpy.data.meshes.new('tmp_merge')
    src.to_mesh(me)
    src.free()
    dst.from_mesh(me)
    bpy.data.meshes.remove(me, do_unlink=True)


def _eval_subsurf_bmesh(bm_cage: bmesh.types.BMesh, levels: int = 2) -> bmesh.types.BMesh:
    me = bpy.data.meshes.new('tmp_pixar_cage')
    bm_cage.to_mesh(me)
    bm_cage.free()
    obj = bpy.data.objects.new('tmp_pixar_obj', me)
    bpy.context.collection.objects.link(obj)
    if levels > 0:
        mod = obj.modifiers.new('Subsurf', 'SUBSURF')
        mod.levels = levels
        mod.render_levels = levels
    deps = bpy.context.evaluated_depsgraph_get()
    me_eval = obj.evaluated_get(deps).to_mesh()
    out = bmesh.new()
    out.from_mesh(me_eval)
    obj.evaluated_get(deps).to_mesh_clear()
    bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.meshes.remove(me, do_unlink=True)
    return out


def _apply_cylindrical_head_uv(bm: bmesh.types.BMesh):
    uv_lay = bm.loops.layers.uv.verify()
    for f in bm.faces:
        f.smooth = True
        for l in f.loops:
            p = l.vert.co
            ang = math.atan2(p.x, -p.y + 0.008)
            u = max(0.01, min(0.99, 0.5 + ang / (2.0 * math.pi)))
            v = max(0.01, min(0.99, (p.z - 1.165) / 0.390))
            l[uv_lay].uv = (u, v)


def _sculpt_head_and_neck() -> bmesh.types.BMesh:
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=2.0)
    bm = _eval_subsurf_bmesh(bm, levels=3)
    c = Vector((0.0, -0.006, 1.385))
    for v in bm.verts:
        n = v.co.normalized()
        rx = 0.132 * (max(0.80, 1.0 + 0.17 * n.z) if n.z < 0.0 else 1.0)
        p = Vector((c.x + n.x * rx, c.y + n.y * 0.124, c.z + n.z * 0.132))
        if p.y < -0.02:
            for sx in (-0.064, 0.064):
                w = math.exp(-(((p.x - sx) / 0.052) ** 2 + ((p.z - 1.334) / 0.044) ** 2) * 1.7)
                p.y -= 0.014 * w
                p.x += (0.009 if sx > 0 else -0.009) * w
            p.y -= 0.009 * math.exp(-((p.x / 0.044) ** 2 + ((p.z - 1.263) / 0.024) ** 2) * 1.8)
        if p.y < -0.04:
            for ex in (-0.048, 0.048):
                p.y += 0.024 * math.exp(-(((p.x - ex) / 0.042) ** 2 + ((p.z - 1.384) / 0.034) ** 2) * 2.1)
        if p.y < -0.05:
            p.y -= 0.030 * math.exp(-((p.x / 0.020) ** 2 + ((p.z - 1.343) / 0.019) ** 2) * 1.7) + 0.010 * math.exp(-((p.x / 0.013) ** 2 + ((p.z - 1.370) / 0.022) ** 2) * 1.9)
            if abs(p.x) < 0.048:
                p.y -= 0.007 * math.exp(-((p.x / 0.032) ** 2 + ((p.z - 1.300) / 0.018) ** 2) * 2.0)
                smile_z = 1.298 + 0.005 * ((p.x / 0.028) ** 2)
                p.y += 0.003 * math.exp(-(((p.z - smile_z) / 0.0044) ** 2 + (p.x / 0.026) ** 4) * 2.4)
        v.co = p
    bm_neck = bmesh.new()
    bmesh.ops.create_cone(
        bm_neck, cap_ends=True, cap_tris=False, segments=24,
        radius1=0.056, radius2=0.052, depth=0.145, matrix=Matrix.Translation((0.0, -0.008, 1.225)),
    )
    _merge_bmesh(bm, bm_neck)
    _apply_cylindrical_head_uv(bm)
    return bm


def _make_swept_tube(points: list[Vector], radii: list[float], aspect_y: float = 1.0, segs: int = 10, cap: bool = True) -> bmesh.types.BMesh:
    bm = bmesh.new()
    rings = []
    n_pts = len(points)
    for i, pt in enumerate(points):
        tang = (points[min(n_pts - 1, i + 1)] - points[max(0, i - 1)]).normalized()
        up = Vector((0.0, -1.0, 0.0)) if abs(tang.y) < 0.85 else Vector((0.0, 0.0, 1.0))
        side = tang.cross(up).normalized()
        up2 = side.cross(tang).normalized()
        r = radii[i]
        ring = []
        for s in range(segs):
            a = 2.0 * math.pi * s / segs
            offset = side * (math.cos(a) * r) + up2 * (math.sin(a) * r * aspect_y)
            ring.append(bm.verts.new(pt + offset))
        rings.append(ring)

    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((r0[s], r0[sn], r1[sn], r1[s]))
    if cap:
        for end_ring, flip in ((rings[0], True), (rings[-1], False)):
            c_pt = sum((v.co for v in end_ring), Vector()) / len(end_ring)
            tang = (points[1] - points[0]).normalized() if flip else (points[-1] - points[-2]).normalized()
            tip = bm.verts.new(c_pt + tang * (-0.008 if flip else 0.008))
            for s in range(segs):
                sn = (s + 1) % segs
                bm.faces.new((end_ring[sn], end_ring[s], tip) if flip else (end_ring[s], end_ring[sn], tip))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm = _eval_subsurf_bmesh(bm, levels=1)
    for f in bm.faces:
        f.smooth = True
    return bm


def _make_eyeballs() -> bmesh.types.BMesh:
    bm_all = bmesh.new()
    rad = 0.0345
    for sign in (-1.0, 1.0):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=2.0)
        bm = _eval_subsurf_bmesh(bm, levels=2)
        center = Vector((sign * 0.048, -0.096, 1.384))
        conv = -sign * math.radians(1.0)
        rot = Matrix.Rotation(conv, 4, 'Z')
        for v in bm.verts:
            p = v.co.normalized() * rad
            p.x *= 1.00
            p.z *= 0.98
            v.co = center + (rot @ p)
        uv_lay = bm.loops.layers.uv.verify()
        inv_rot = rot.inverted()
        for f in bm.faces:
            f.smooth = True
            for l in f.loops:
                local = inv_rot @ (l.vert.co - center)
                if local.y < 0.004:
                    u = 0.5 + (local.x / (rad * 1.00)) * 0.45
                    v = 0.5 + (local.z / (rad * 0.98)) * 0.45
                else:
                    u, v = 0.08, 0.50
                l[uv_lay].uv = (max(0.02, min(0.98, u)), max(0.02, min(0.98, v)))
        _merge_bmesh(bm_all, bm)
    return bm_all


def _make_eyelids_and_lashes() -> tuple[bmesh.types.BMesh, bmesh.types.BMesh]:
    bm_lids, bm_lashes = bmesh.new(), bmesh.new()
    n = 11

    def _lid_arc(ex: float, ey: float, ez: float, sign: float, sph_r: float, z_amp: float, z_off: float, r_base: float, r_arc: float):
        pts, rads = [], []
        for i in range(n):
            t = (i / (n - 1)) * 2.0 - 1.0
            lx = sign * (t * 0.029)
            arc = math.sqrt(max(0.0, 1.0 - (t * 0.90) ** 2))
            lz = z_amp * arc
            ly = -math.sqrt(max(0.0001, sph_r ** 2 - (lx * 0.85) ** 2 - (lz * 0.82) ** 2))
            pts.append(Vector((ex + lx, ey + ly, ez + lz + z_off)))
            rads.append(r_base + r_arc * arc)
        return _make_swept_tube(pts, rads, 0.80, 8)

    for sign in (-1.0, 1.0):
        ex, ey, ez = sign * 0.048, -0.096, 1.384
        _merge_bmesh(bm_lids, _lid_arc(ex, ey, ez, sign, 0.0372, 0.0245, 0.004, 0.0052, 0.0014))
        _merge_bmesh(bm_lids, _lid_arc(ex, ey, ez, sign, 0.0366, -0.0195, 0.0, 0.0042, 0.0010))
        _merge_bmesh(bm_lashes, _lid_arc(ex, ey, ez, sign, 0.0360, 0.0225, 0.0, 0.0028, 0.0014))
    _apply_cylindrical_head_uv(bm_lids)
    return bm_lids, bm_lashes


def _make_eyebrows() -> bmesh.types.BMesh:
    bm_all = bmesh.new()
    for sign in (-1.0, 1.0):
        pts, rads = [], []
        for i in range(9):
            t = i / 8.0
            x = sign * (0.015 + t * 0.056)
            arch = math.sin(t * math.pi * 0.88)
            z = 1.426 + 0.007 * arch - 0.004 * t
            y = -0.118 + 0.025 * (t ** 1.7)
            pts.append(Vector((x, y, z)))
            rads.append(0.0108 + 0.0010 * math.sin(t * math.pi * 0.75) - 0.0042 * (t ** 2.2))
        _merge_bmesh(bm_all, _make_swept_tube(pts, rads, aspect_y=0.65, segs=10))
    return bm_all


def _make_ears_and_hair() -> tuple[bmesh.types.BMesh, bmesh.types.BMesh]:
    bm_ears = bmesh.new()
    for sign in (-1.0, 1.0):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=2.0)
        bm = _eval_subsurf_bmesh(bm, levels=2)
        center = Vector((sign * 0.126, 0.006, 1.370))
        tilt = Matrix.Rotation(sign * math.radians(-18.0), 4, 'Z')
        for v in bm.verts:
            p = v.co.normalized()
            if p.y < 0.0 and abs(p.z) < 0.65:
                p.y *= 0.52
            p = Vector((p.x * 0.016, p.y * 0.024, p.z * 0.036))
            v.co = center + (tilt @ p)
        _merge_bmesh(bm_ears, bm)
    _apply_cylindrical_head_uv(bm_ears)

    bm_hair = bmesh.new()
    bmesh.ops.create_cube(bm_hair, size=2.0)
    bm_hair = _eval_subsurf_bmesh(bm_hair, levels=2)
    hc = Vector((0.0, 0.024, 1.384))
    for v in bm_hair.verts:
        n = v.co.normalized()
        n.y = max(0.05, n.y)
        v.co = Vector((hc.x + n.x * 0.120, hc.y + n.y * 0.112, hc.z + n.z * 0.095))
    for f in bm_hair.faces:
        f.smooth = True
    return bm_ears, bm_hair


def build_pixar_head_assembly() -> list[tuple[str, bmesh.types.BMesh, bpy.types.Material, str]]:
    """Builds all Pixar head components in Blender world space."""
    from pixar_turban_builder import build_turban_and_collar

    skin_img = create_pixar_skin_image()
    eye_img = create_pixar_eye_image()

    mat_skin = _make_mat('Halil_Mat_Skin', srgb_to_linear(218, 162, 124), roughness=0.78, spec=0.20, image=skin_img)
    mat_eye = _make_mat('Halil_Mat_Eye', (1.0, 1.0, 1.0, 1.0), roughness=0.04, spec=0.92, image=eye_img)
    mat_lash = _make_mat('Halil_Mat_Lash', srgb_to_linear(40, 22, 14), roughness=0.60, spec=0.18)
    mat_brow = _make_mat('Halil_Mat_Brow', srgb_to_linear(76, 42, 29), roughness=0.78, spec=0.14)
    mat_hair = _make_mat('Halil_Mat_Hair', srgb_to_linear(46, 26, 18), roughness=0.80, spec=0.14)
    mat_turban_teal = _make_mat('Halil_Mat_Turban_Teal', srgb_to_linear(36, 84, 94), roughness=0.82, spec=0.15)
    mat_turban_gold = _make_mat('Halil_Mat_Turban_Gold', srgb_to_linear(213, 165, 91), roughness=0.44, metallic=0.12, spec=0.45)
    mat_collar_teal = _make_mat('Halil_Mat_Collar_Teal', srgb_to_linear(31, 74, 82), roughness=0.82, spec=0.15)

    bm_head = _sculpt_head_and_neck()
    bm_eyes = _make_eyeballs()
    bm_lids, bm_lashes = _make_eyelids_and_lashes()
    bm_brows = _make_eyebrows()
    bm_ears, bm_hair = _make_ears_and_hair()
    tc = build_turban_and_collar()

    return [
        ('head_skin', bm_head, mat_skin, 'head_neck'),
        ('eyeballs', bm_eyes, mat_eye, 'head'),
        ('eyelids', bm_lids, mat_skin, 'head'),
        ('eyelashes', bm_lashes, mat_lash, 'head'),
        ('eyebrows', bm_brows, mat_brow, 'head'),
        ('ears', bm_ears, mat_skin, 'head'),
        ('hair', bm_hair, mat_hair, 'head'),
        ('turban_teal', tc['turban_teal'], mat_turban_teal, 'head'),
        ('turban_gold', tc['turban_gold'], mat_turban_gold, 'head'),
        ('collar_teal', tc['collar_teal'], mat_collar_teal, 'collar'),
    ]
