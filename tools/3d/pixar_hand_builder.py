"""Procedural 3D sculpted 5-fingered Pixar hands + Mixamo hand/head bone animation
cleanup for Halil in Blender 4.2.
"""

import math
import bmesh
import bpy
from mathutils import Matrix, Quaternion, Vector

from pixar_head_builder import _eval_subsurf_bmesh, _make_mat, srgb_to_linear


def _make_rounded_capsule(p0: Vector, p1: Vector, r0: float, r1: float, segs: int = 10) -> bmesh.types.BMesh:
    bm = bmesh.new()
    axis = p1 - p0
    length = axis.length
    tang = axis.normalized()
    ref = Vector((0.0, 1.0, 0.0)) if abs(tang.y) < 0.85 else Vector((1.0, 0.0, 0.0))
    b1 = tang.cross(ref).normalized()
    b2 = tang.cross(b1).normalized()

    steps = [
        (0.0, r0 * 0.90),
        (0.18, r0),
        (0.55, 0.5 * (r0 + r1) * 1.03),
        (0.86, r1 * 0.96),
        (1.0, r1 * 0.72),
    ]
    rings = []
    for t, rad in steps:
        c = p0 + tang * (length * t)
        ring = []
        for s in range(segs):
            a = 2.0 * math.pi * s / segs
            ring.append(bm.verts.new(c + b1 * (math.cos(a) * rad) + b2 * (math.sin(a) * rad)))
        rings.append(ring)

    for i in range(len(rings) - 1):
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((rings[i][s], rings[i][sn], rings[i + 1][sn], rings[i + 1][s]))
    tip0 = bm.verts.new(p0 - tang * (r0 * 0.45))
    tip1 = bm.verts.new(p1 + tang * (r1 * 0.55))
    for s in range(segs):
        sn = (s + 1) % segs
        bm.faces.new((rings[0][sn], rings[0][s], tip0))
        bm.faces.new((rings[-1][s], rings[-1][sn], tip1))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _eval_subsurf_bmesh(bm, levels=1)


def _build_single_hand(side_sign: float, wrist_pt: Vector, forearm_dir: Vector) -> tuple[bmesh.types.BMesh, bmesh.types.BMesh]:
    """Builds a plump 5-fingered Pixar hand + seamless cream cuff closure in world space.

    side_sign: +1.0 for Left (+X), -1.0 for Right (-X).
    """
    fwd_arm = forearm_dir.normalized()
    # Angle palm gently ~25 deg outward-inward so fingers & palm silhouette read naturally from front camera
    approx_front = Vector((-0.38 * side_sign, -0.92, 0.0)).normalized()
    palm_in = (approx_front.cross(fwd_arm) * side_sign).normalized()
    if palm_in.x * side_sign > 0:
        palm_in = -palm_in
    thumb_dir = fwd_arm.cross(palm_in).normalized()
    if thumb_dir.y > 0:
        thumb_dir = -thumb_dir

    bm_hand = bmesh.new()

    def _merge(part: bmesh.types.BMesh):
        me = bpy.data.meshes.new('tmp_hp')
        part.to_mesh(me)
        part.free()
        bm_hand.from_mesh(me)
        bpy.data.meshes.remove(me, do_unlink=True)

    # 1. Plump cute Pixar palm + thick wrist stem deep inside cream sleeve cuff
    bm_palm = bmesh.new()
    bmesh.ops.create_cube(bm_palm, size=2.0)
    bm_palm = _eval_subsurf_bmesh(bm_palm, levels=2)
    palm_center = wrist_pt + fwd_arm * 0.036 + palm_in * 0.002
    rot_m = Matrix((thumb_dir, palm_in, fwd_arm)).transposed().to_4x4()
    for v in bm_palm.verts:
        n = v.co.normalized()
        local = Vector((n.x * 0.038, n.y * 0.022, n.z * 0.044))
        v.co = palm_center + (rot_m @ local)
    _merge(bm_palm)

    _merge(_make_rounded_capsule(
        wrist_pt - fwd_arm * 0.032,
        wrist_pt + fwd_arm * 0.018,
        0.033,
        0.034,
        segs=10,
    ))

    # 2. Plump friendly thumb
    th0 = wrist_pt + fwd_arm * 0.022 + thumb_dir * 0.026 + palm_in * 0.006
    th1 = th0 + thumb_dir * 0.028 + fwd_arm * 0.024 + palm_in * 0.008
    th2 = th1 + thumb_dir * 0.014 + fwd_arm * 0.022 + palm_in * 0.010
    _merge(_make_rounded_capsule(th0, th1, 0.0135, 0.0112))
    _merge(_make_rounded_capsule(th1 - (th1 - th0).normalized() * 0.005, th2, 0.0112, 0.0092))

    # Four plump cleanly spaced rounded fingers with soft gentle inward curl
    finger_specs = [
        (+0.024, 0.030, 0.024, 0.0112, 0.20),  # Index
        (+0.007, 0.034, 0.027, 0.0114, 0.26),  # Middle
        (-0.010, 0.030, 0.024, 0.0108, 0.32),  # Ring
        (-0.025, 0.023, 0.019, 0.0098, 0.38),  # Pinky
    ]
    for off_t, l1, l2, rad, curl in finger_specs:
        base = palm_center + fwd_arm * 0.032 + thumb_dir * off_t
        d1 = (fwd_arm + palm_in * curl + thumb_dir * (off_t * 2.0)).normalized()
        mid = base + d1 * l1
        d2 = (fwd_arm + palm_in * (curl * 2.1) + thumb_dir * (off_t * 1.3)).normalized()
        tip = mid + d2 * l2
        _merge(_make_rounded_capsule(base - d1 * 0.008, mid, rad, rad * 0.90))
        _merge(_make_rounded_capsule(mid - d1 * 0.005, tip, rad * 0.90, rad * 0.76))

    for f in bm_hand.faces:
        f.smooth = True

    # Subtle cream inner-cuff cap tucked cleanly INSIDE the kept sleeve edge (frac ~ 0.90)
    bm_cuff = bmesh.new()
    bmesh.ops.create_cone(
        bm_cuff, cap_ends=True, cap_tris=False, segments=18,
        radius1=0.050, radius2=0.044, depth=0.024,
    )
    cuff_pos = wrist_pt - fwd_arm * 0.014
    q_cuff = fwd_arm.to_track_quat('Z', 'Y').to_matrix().to_4x4()
    for v in bm_cuff.verts:
        v.co = cuff_pos + (q_cuff @ v.co)
    for f in bm_cuff.faces:
        f.smooth = True

    return bm_hand, bm_cuff


def build_pixar_hands_assembly(arm_obj: bpy.types.Object) -> list[tuple[str, bmesh.types.BMesh, bpy.types.Material, str]]:
    """Builds symmetrical 5-fingered Pixar hands + sleeve cuff closures for Left & Right arms."""
    mat_hand = _make_mat('Halil_Mat_Hand_Skin', srgb_to_linear(218, 162, 124), roughness=0.78, spec=0.20)
    mat_cuff = _make_mat('Halil_Mat_Cuff_Cream', srgb_to_linear(206, 194, 172), roughness=0.86, spec=0.12)

    parts = []
    for side_tag, sign, fa_name, h_name in (
        ('left', +1.0, 'mixamorig:LeftForeArm', 'mixamorig:LeftHand'),
        ('right', -1.0, 'mixamorig:RightForeArm', 'mixamorig:RightHand'),
    ):
        fa = arm_obj.matrix_world @ arm_obj.data.bones[fa_name].head_local
        ha = arm_obj.matrix_world @ arm_obj.data.bones[h_name].head_local
        bm_hand, bm_cuff = _build_single_hand(sign, ha, ha - fa)
        parts.append((f'hand_{side_tag}', bm_hand, mat_hand, f'hand_{side_tag}'))
        parts.append((f'cuff_{side_tag}', bm_cuff, mat_cuff, f'cuff_{side_tag}'))
    return parts


def _damp_quaternion_angle(q: Quaternion, max_deg: float) -> Quaternion:
    qn = q.normalized()
    if qn.w < 0:
        qn = -qn
    ang = 2.0 * math.acos(min(1.0, max(-1.0, qn.w)))
    max_rad = math.radians(max_deg)
    if ang <= max_rad or ang < 1e-5:
        return qn
    axis = Vector((qn.x, qn.y, qn.z)).normalized()
    return Quaternion(axis, max_rad)


def clean_hand_and_head_animations():
    """Fixes broken HandIndex twists, excessive LeftHand wrist twist, and Idle head wobble."""
    for act in bpy.data.actions:
        is_idle = 'idle' in act.name.lower()
        quat_groups: dict[str, dict[int, bpy.types.FCurve]] = {}
        for fc in act.fcurves:
            if fc.data_path.endswith('.rotation_quaternion'):
                quat_groups.setdefault(fc.data_path, {})[fc.array_index] = fc

        for dp, comps in quat_groups.items():
            if len(comps) != 4:
                continue
            is_finger = 'HandIndex' in dp
            is_wrist = dp.endswith('LeftHand"].rotation_quaternion') or dp.endswith('RightHand"].rotation_quaternion')
            is_head = 'Head"]' in dp

            if not (is_finger or is_wrist or (is_idle and is_head)):
                continue

            n_keys = len(comps[0].keyframe_points)
            for k in range(n_keys):
                if is_finger:
                    target = Quaternion((1.0, 0.0, 0.0, 0.0))
                else:
                    q = Quaternion((
                        comps[0].keyframe_points[k].co[1],
                        comps[1].keyframe_points[k].co[1],
                        comps[2].keyframe_points[k].co[1],
                        comps[3].keyframe_points[k].co[1],
                    ))
                    target = _damp_quaternion_angle(q, 14.0 if is_wrist else 3.5)
                for idx, val in enumerate((target.w, target.x, target.y, target.z)):
                    kp = comps[idx].keyframe_points[k]
                    kp.co[1] = val
                    kp.handle_left[1] = val
                    kp.handle_right[1] = val
