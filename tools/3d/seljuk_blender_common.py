"""Shared Blender 4.2 helpers for beveled, world-UV, Cycles-AO-baked static Seljuk GLBs.

All `add_*` / `make_*` geometry helpers accept Three.js Y-up coordinates:
  tx = right (+X), ty = height (+Y), tz = toward camera (+Z).
Blender glTF export (`export_yup=True`) maps Blender `(X, Y, Z)` -> Three `(X, Z, -Y)`,
so internal conversion is `blender_co = (tx, -tz, ty)`.
"""

import math
import bmesh
import bpy
from mathutils import Euler, Matrix, Vector


CANONICAL_MATERIALS = {
    "MAT_LIMESTONE": (0.88, 0.78, 0.62, 1.0),
    "MAT_TRIM_STONE": (0.85, 0.74, 0.57, 1.0),
    "MAT_STONE_RELIEF": (0.87, 0.76, 0.59, 1.0),
    "MAT_TURQUOISE_TILE": (0.24, 0.56, 0.49, 1.0),
    "MAT_TURQUOISE_DOME": (0.21, 0.58, 0.55, 1.0),
    "MAT_WALNUT": (0.38, 0.24, 0.14, 1.0),
    "MAT_BRASS": (0.90, 0.70, 0.32, 1.0),
    "MAT_IRON": (0.15, 0.16, 0.18, 1.0),
    "MAT_LANTERN_GLASS": (1.0, 0.92, 0.72, 1.0),
    "MAT_AWNING": (0.84, 0.46, 0.24, 1.0),
    "MAT_COPPER": (0.56, 0.31, 0.19, 1.0),
    "MAT_ROAD": (0.86, 0.76, 0.58, 1.0),
    "MAT_HARRAN_DOME": (0.82, 0.71, 0.55, 1.0),
    "MAT_CYPRESS": (0.17, 0.30, 0.26, 1.0),
    "MAT_CARPET": (0.22, 0.46, 0.40, 1.0),
    "MAT_CLERESTORY": (1.0, 0.94, 0.76, 1.0),
    "MAT_SUNBEAM": (1.0, 0.88, 0.60, 1.0),
}


def t2b(tx, ty, tz):
    """Converts Three.js (x, y_up, z_cam) to Blender (x, y_fwd, z_up)."""
    return Vector((tx, -tz, ty))


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0
    return scene


def get_material(name):
    existing = bpy.data.materials.get(name)
    if existing:
        return existing
    rgba = CANONICAL_MATERIALS.get(name, (0.85, 0.75, 0.60, 1.0))
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = 0.88
    return mat


def make_empty(name, location=(0.0, 0.0, 0.0)):
    emp = bpy.data.objects.new(name, None)
    emp.location = t2b(*location)
    bpy.context.scene.collection.objects.link(emp)
    return emp


def _finalize_bmesh(name, bm, mat_name, parent=None, bevel_w=0.0, bevel_seg=1):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(get_material(mat_name))
    if parent is not None:
        obj.parent = parent
    if bevel_w > 0.0:
        add_bevel(obj, width=bevel_w, segments=bevel_seg)
    return obj


def box_obj(name, w, h, d, pos, mat_name, parent=None, bevel=0.025, rot_t=(0, 0, 0)):
    """Creates a beveled box using Three.js size (w=X, h=Y, d=Z) and pos."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    scale_m = Matrix.Diagonal((w, d, h, 1.0))
    rot_m = Euler((rot_t[0], -rot_t[2], rot_t[1]), "XYZ").to_matrix().to_4x4()
    trans_m = Matrix.Translation(t2b(*pos))
    bmesh.ops.transform(bm, matrix=trans_m @ rot_m @ scale_m, verts=bm.verts)
    return _finalize_bmesh(name, bm, mat_name, parent=parent, bevel_w=bevel, bevel_seg=1)


def cyl_obj(name, rt, rb, h, segs, pos, mat_name, parent=None, bevel=0.015, rot_t=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm, cap_ends=True, cap_tris=False, segments=segs, radius1=rb, radius2=rt, depth=h
    )
    rot_m = Euler((rot_t[0], -rot_t[2], rot_t[1]), "XYZ").to_matrix().to_4x4()
    trans_m = Matrix.Translation(t2b(*pos))
    bmesh.ops.transform(bm, matrix=trans_m @ rot_m, verts=bm.verts)
    return _finalize_bmesh(name, bm, mat_name, parent=parent, bevel_w=bevel, bevel_seg=1)


def extrude_profile_obj(name, pts_xy, depth_z, pos, mat_name, parent=None, bevel=0.03, rot_y=0.0):
    """Extrudes a counter-clockwise 2D `(x, y_up)` polygon centered along Three.js `z`."""
    bm = bmesh.new()
    verts = [bm.verts.new(Vector((px, 0.0, py))) for (px, py) in pts_xy]
    face = bm.faces.new(verts)
    res = bmesh.ops.extrude_face_region(bm, geom=[face])
    ext_verts = [e for e in res["geom"] if isinstance(e, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, verts=ext_verts, vec=Vector((0.0, -depth_z, 0.0)))
    bmesh.ops.translate(bm, verts=bm.verts, vec=Vector((0.0, depth_z * 0.5, 0.0)))
    if abs(rot_y) > 1e-5:
        bmesh.ops.rotate(bm, verts=bm.verts, matrix=Matrix.Rotation(rot_y, 3, "Z"))
    bmesh.ops.translate(bm, verts=bm.verts, vec=t2b(*pos))
    return _finalize_bmesh(name, bm, mat_name, parent=parent, bevel_w=bevel, bevel_seg=2)


def pointed_arch_wall_pts(half_w, top_h, arch_hw, spring_y, apex_y, curve_steps=10):
    """Returns 2D `(x, y_up)` polygon points for a wall pierced by a pointed Seljuk arch."""
    pts = [
        (-half_w, 0.0),
        (-half_w, top_h),
        (half_w, top_h),
        (half_w, 0.0),
        (arch_hw, 0.0),
        (arch_hw, spring_y),
    ]
    p0 = (arch_hw, spring_y)
    p1 = (arch_hw * 0.94, apex_y * 0.86)
    p2 = (0.0, apex_y)
    for i in range(1, curve_steps + 1):
        t = i / curve_steps
        mt = 1.0 - t
        x = mt * mt * p0[0] + 2 * mt * t * p1[0] + t * t * p2[0]
        y = mt * mt * p0[1] + 2 * mt * t * p1[1] + t * t * p2[1]
        pts.append((x, y))
    q0 = (0.0, apex_y)
    q1 = (-arch_hw * 0.94, apex_y * 0.86)
    q2 = (-arch_hw, spring_y)
    for i in range(1, curve_steps + 1):
        t = i / curve_steps
        mt = 1.0 - t
        x = mt * mt * q0[0] + 2 * mt * t * q1[0] + t * t * q2[0]
        y = mt * mt * q0[1] + 2 * mt * t * q1[1] + t * t * q2[1]
        pts.append((x, y))
    pts.append((-arch_hw, 0.0))
    return pts


def add_bevel(obj, width=0.025, segments=1):
    mod = obj.modifiers.new(name="Bevel", type="BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = "ANGLE"
    mod.angle_limit = math.radians(32.0)
    mod.harden_normals = False
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)


def apply_world_box_uv(obj, scale=2.4):
    """Assigns clean non-stretched world-scale planar box UVs per face normal."""
    bpy.context.view_layer.update()
    mesh = obj.data
    bm = bmesh.new()
    bm.from_mesh(mesh)
    uv_layer = bm.loops.layers.uv.verify()
    mat_world = obj.matrix_world
    inv_scale = 1.0 / max(0.05, scale)

    for face in bm.faces:
        n = face.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in face.loops:
            co = mat_world @ loop.vert.co
            if az >= ax and az >= ay:
                u, v = co.x * inv_scale, co.y * inv_scale
            elif ax >= ay and ax >= az:
                u, v = co.y * inv_scale, co.z * inv_scale
            else:
                u, v = co.x * inv_scale, co.z * inv_scale
            loop[uv_layer].uv = (u, v)

    bm.to_mesh(mesh)
    bm.free()


def apply_planar_uv(obj, width, height, axis="Y_UP"):
    """Maps 0..1 UVs cleanly across the mesh bounding box (TOP/ROAD in XY, FRONT in XZ)."""
    bpy.context.view_layer.update()
    mesh = obj.data
    bm = bmesh.new()
    bm.from_mesh(mesh)
    uv_layer = bm.loops.layers.uv.verify()
    coords = [obj.matrix_world @ v.co for v in bm.verts]
    xs = [c.x for c in coords]
    ys = [c.y for c in coords]
    zs = [c.z for c in coords]
    min_x, span_x = min(xs), max(1e-4, max(xs) - min(xs))
    min_y, span_y = min(ys), max(1e-4, max(ys) - min(ys))
    min_z, span_z = min(zs), max(1e-4, max(zs) - min(zs))
    repeat_v = 2.0 if axis == "ROAD" else 1.0
    use_front = axis == "FRONT"

    for face in bm.faces:
        for loop in face.loops:
            co = obj.matrix_world @ loop.vert.co
            u = (co.x - min_x) / span_x
            v = ((co.z - min_z) / span_z) if use_front else (((co.y - min_y) / span_y) * repeat_v)
            loop[uv_layer].uv = (u, v)
    bm.to_mesh(mesh)
    bm.free()


def join_group_by_material(objs, parent, prefix):
    """Merges child meshes sharing a material to minimize Three.js draw calls."""
    by_mat = {}
    for o in objs:
        if o.type != "MESH" or not o.data.materials:
            continue
        mname = o.data.materials[0].name
        by_mat.setdefault(mname, []).append(o)

    joined = []
    for mname, group_objs in by_mat.items():
        if len(group_objs) == 1:
            group_objs[0].name = f"{prefix}_{mname}"
            group_objs[0].parent = parent
            joined.append(group_objs[0])
            continue
        bpy.ops.object.select_all(action="DESELECT")
        for g in group_objs:
            g.select_set(True)
        bpy.context.view_layer.objects.active = group_objs[0]
        bpy.ops.object.join()
        merged = bpy.context.active_object
        merged.name = f"{prefix}_{mname}"
        merged.parent = parent
        joined.append(merged)
    return joined


def bake_vertex_ao(objs, samples=12, ao_floor=0.52, distance=2.6):
    """Bakes Cycles ambient occlusion into COLOR_0 and lifts shadow floor warmly."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.render.bake.target = "VERTEX_COLORS"
    if not scene.world:
        scene.world = bpy.data.worlds.new("AOWorld")
    scene.world.light_settings.distance = distance

    mesh_objs = [o for o in objs if o.type == "MESH" and len(o.data.polygons) > 0]
    bpy.ops.object.select_all(action="DESELECT")

    for obj in mesh_objs:
        while obj.data.color_attributes:
            obj.data.color_attributes.remove(obj.data.color_attributes[0])
        col = obj.data.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
        obj.data.color_attributes.active_color = col
        obj.select_set(True)

    if mesh_objs:
        bpy.context.view_layer.objects.active = mesh_objs[0]
        bpy.ops.object.bake(type="AO")

    for obj in mesh_objs:
        attr = obj.data.color_attributes.get("Col")
        if not attr:
            continue
        span = 1.0 - ao_floor
        for item in attr.data:
            c = item.color
            item.color = (
                ao_floor + c[0] * span,
                ao_floor + c[1] * span,
                ao_floor + c[2] * span,
                1.0,
            )


def export_glb(filepath):
    bpy.ops.export_scene.gltf(
        filepath=filepath,
        export_format="GLB",
        use_selection=False,
        export_yup=True,
        export_apply=True,
        export_materials="EXPORT",
        export_vertex_color="ACTIVE",
        export_normals=True,
        export_texcoords=True,
    )
    print(f"EXPORTED_GLB: {filepath}")
