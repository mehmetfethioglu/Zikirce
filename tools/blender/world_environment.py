"""Valley terrain, central plaza, stone terraces, mahalle walls, and instanced pistachio/olive/cypress flora."""

import math
import os
import sys
import bpy
from mathutils import Euler, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from town_layout import (  # noqa: E402
    BUILDINGS,
    CYPRESS_SPOTS,
    MAHALLE_WALLS,
    OLIVE_SPOTS,
    PISTACHIO_GROVE,
    dist_point_to_segment,
    min_dist_to_roads,
)

TERRACE_TOP_Z = 0.18
BUILDING_EMBED_Z = 0.10


def _mix_rgba(nt, fac_sock, col_a_sock, col_b_sock):
    node = nt.nodes.new("ShaderNodeMix")
    node.data_type = "RGBA"
    node.clamp_factor = True
    nt.links.new(fac_sock, node.inputs[0])
    for idx, src in ((6, col_a_sock), (7, col_b_sock)):
        if hasattr(src, "node"):
            nt.links.new(src, node.inputs[idx])
        else:
            node.inputs[idx].default_value = src
    return node.outputs[2]


def _make_noise_mat(name, scale, col_a, col_b, rough=0.84, bump_strength=0.32):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    tc = nt.nodes.new("ShaderNodeTexCoord")
    ns = nt.nodes.new("ShaderNodeTexNoise")
    ns.inputs["Scale"].default_value = scale
    ns.inputs["Detail"].default_value = 7.0
    nt.links.new(tc.outputs["Object"], ns.inputs["Vector"])
    rmp = nt.nodes.new("ShaderNodeValToRGB")
    rmp.color_ramp.elements[0].position = 0.25
    rmp.color_ramp.elements[0].color = col_a
    rmp.color_ramp.elements[1].position = 0.78
    rmp.color_ramp.elements[1].color = col_b
    nt.links.new(ns.outputs["Fac"], rmp.inputs["Fac"])
    nt.links.new(rmp.outputs["Color"], bsdf.inputs["Base Color"])
    if bump_strength > 0:
        bmp = nt.nodes.new("ShaderNodeBump")
        bmp.inputs["Strength"].default_value = bump_strength
        nt.links.new(ns.outputs["Fac"], bmp.inputs["Height"])
        nt.links.new(bmp.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = rough
    return mat


def _create_limestone_material(name="LimestoneCourtyardMat"):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    tc = nt.nodes.new("ShaderNodeTexCoord")

    brick = nt.nodes.new("ShaderNodeTexBrick")
    brick.offset = 0.5
    brick.inputs["Scale"].default_value = 3.0
    brick.inputs["Mortar Size"].default_value = 0.025
    brick.inputs["Mortar Smooth"].default_value = 0.25
    brick.inputs["Brick Width"].default_value = 0.55
    brick.inputs["Row Height"].default_value = 0.35
    brick.inputs["Color1"].default_value = (0.55, 0.47, 0.35, 1.0)
    brick.inputs["Color2"].default_value = (0.44, 0.37, 0.28, 1.0)
    brick.inputs["Mortar"].default_value = (0.24, 0.19, 0.14, 1.0)
    nt.links.new(tc.outputs["Object"], brick.inputs["Vector"])

    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.28
    bump.inputs["Distance"].default_value = 0.04
    nt.links.new(brick.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(brick.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = 0.86
    return mat


def _build_park_ground_material():
    mat = bpy.data.materials.new("AnatolianParkGroundMat")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    tc = nt.nodes.new("ShaderNodeTexCoord")

    attr = nt.nodes.new("ShaderNodeAttribute")
    attr.attribute_name = "BiomeMask"
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(attr.outputs["Color"], sep.inputs["Color"])

    n_macro = nt.nodes.new("ShaderNodeTexNoise")
    n_macro.inputs["Scale"].default_value = 0.10
    n_macro.inputs["Detail"].default_value = 5.0
    nt.links.new(tc.outputs["Object"], n_macro.inputs["Vector"])

    n_grass = nt.nodes.new("ShaderNodeTexNoise")
    n_grass.inputs["Scale"].default_value = 14.0
    n_grass.inputs["Detail"].default_value = 10.0
    nt.links.new(tc.outputs["Object"], n_grass.inputs["Vector"])

    grass_ramp = nt.nodes.new("ShaderNodeValToRGB")
    grass_ramp.color_ramp.elements[0].position = 0.25
    grass_ramp.color_ramp.elements[0].color = (0.045, 0.125, 0.028, 1.0)
    grass_ramp.color_ramp.elements[1].position = 0.78
    grass_ramp.color_ramp.elements[1].color = (0.115, 0.215, 0.048, 1.0)
    nt.links.new(n_macro.outputs["Fac"], grass_ramp.inputs["Fac"])

    soil_ramp = nt.nodes.new("ShaderNodeValToRGB")
    soil_ramp.color_ramp.elements[0].position = 0.25
    soil_ramp.color_ramp.elements[0].color = (0.27, 0.20, 0.12, 1.0)
    soil_ramp.color_ramp.elements[1].position = 0.78
    soil_ramp.color_ramp.elements[1].color = (0.39, 0.30, 0.19, 1.0)
    nt.links.new(n_macro.outputs["Fac"], soil_ramp.inputs["Fac"])

    brick = nt.nodes.new("ShaderNodeTexBrick")
    brick.offset = 0.5
    brick.inputs["Scale"].default_value = 0.90
    brick.inputs["Mortar Size"].default_value = 0.025
    brick.inputs["Color1"].default_value = (0.56, 0.48, 0.36, 1.0)
    brick.inputs["Color2"].default_value = (0.46, 0.39, 0.29, 1.0)
    brick.inputs["Mortar"].default_value = (0.25, 0.20, 0.14, 1.0)
    nt.links.new(tc.outputs["Object"], brick.inputs["Vector"])

    c_gs = _mix_rgba(nt, sep.outputs["Green"], grass_ramp.outputs["Color"], soil_ramp.outputs["Color"])
    c_fin = _mix_rgba(nt, sep.outputs["Red"], c_gs, brick.outputs["Color"])
    nt.links.new(c_fin, bsdf.inputs["Base Color"])

    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.36
    bump.inputs["Distance"].default_value = 0.08
    nt.links.new(n_grass.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = 0.89
    return mat


_GOBEK_POS = next(b[2] for b in BUILDINGS if b[0] == "gobeklitepe")


def build_anatolian_valley_terrain(scene):
    """Create 175m portrait green valley with outer hills, Göbeklitepe mound, and BiomeMask."""
    bpy.ops.mesh.primitive_grid_add(x_subdivisions=160, y_subdivisions=190, size=175.0, location=(0, 0, 0))
    terrain = bpy.context.active_object
    terrain.name = "AnatolianValleyTerrain"
    mesh = terrain.data
    color_attr = mesh.color_attributes.new(name="BiomeMask", type="BYTE_COLOR", domain="POINT")

    for idx, v in enumerate(mesh.vertices):
        x, y = v.co.x, v.co.y
        d_road = min_dist_to_roads(x, y)

        # Gentle raised sanctuary mound under Göbeklitepe
        d_gobek = math.hypot(x - _GOBEK_POS[0], y - _GOBEK_POS[1])
        mound_z = 0.35 * max(0.0, 1.0 - (d_gobek / 9.0) ** 2) if d_gobek < 9.0 else 0.0

        # Rolling green valley hills framing left/right edges & northern horizon
        hill_z = 0.0
        ell = math.hypot(x / 17.5, y / 52.0)
        if ell > 1.0:
            b = min(1.0, (ell - 1.0) / 0.85)
            wave = 0.55 + 0.45 * math.sin(x * 0.075 + 0.4) * math.cos(y * 0.065)
            ridge = 0.5 + 0.5 * math.sin(x * 0.035 - y * 0.04)
            hill_z = (3.4 * wave + 5.0 * ridge) * (b * b)

        v.co.z = max(hill_z, mound_z)
        if v.co.z == 0.0 and d_road > 3.6:
            v.co.z = 0.035 * math.sin(x * 0.45) * math.cos(y * 0.42)

        # R = Limestone plaza (individual building plazas + spurs)
        r_mask = 0.0
        for _, _, pos, _, _, pr, conn in BUILDINGS:
            d_plaza = math.hypot(x - pos[0], y - pos[1])
            plaza_m = max(0.0, min(1.0, (pr + 1.0 - d_plaza) / 1.4))
            d_spur = dist_point_to_segment(x, y, pos[0], pos[1], conn[0], conn[1])
            spur_m = max(0.0, min(1.0, (2.2 - d_spur) / 1.1))
            r_mask = max(r_mask, plaza_m, spur_m)

        g_mask = max(0.0, min(1.0, (4.0 - d_road) / 1.5))
        color_attr.data[idx].color = (r_mask, g_mask, 0.0, 1.0)

    bpy.ops.object.shade_smooth()
    mesh.materials.append(_build_park_ground_material())
    return terrain


def _link_to_col(obj, col):
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    col.objects.link(obj)


def build_building_terraces_and_spurs(scene):
    """Build building terraces, continuous walkways, and mahalle walls."""
    col = bpy.data.collections.new("CourtyardTerraces")
    scene.collection.children.link(col)
    stone_mat = _create_limestone_material("TerraceStoneMat")

    for idx, (bid, _, pos, _, yaw_deg, plaza_r, conn) in enumerate(BUILDINGS):
        z_off = pos[2]
        bpy.ops.mesh.primitive_cylinder_add(
            vertices=12,
            radius=plaza_r * 0.90,
            depth=TERRACE_TOP_Z + 0.22,
            location=(pos[0], pos[1], z_off + (TERRACE_TOP_Z - 0.22) * 0.5),
        )
        pad = bpy.context.active_object
        pad.name = f"TerracePad_{idx}_{bid}"
        pad.rotation_euler = Euler((0.0, 0.0, math.radians(yaw_deg + 15.0)), "XYZ")
        bev = pad.modifiers.new("Bevel", type="BEVEL")
        bev.width = 0.14
        bev.segments = 2
        bpy.ops.object.modifier_apply(modifier=bev.name)
        pad.data.materials.append(stone_mat)
        _link_to_col(pad, col)

        # Single continuous stone threshold walkway stopping 1.45m short of road centerline
        dx, dy = conn[0] - pos[0], conn[1] - pos[1]
        dist = math.hypot(dx, dy)
        if dist > plaza_r * 0.65:
            ux, uy = dx / dist, dy / dist
            start_d = plaza_r * 0.72
            end_d = max(start_d + 0.5, dist - 1.45)
            mid_d = (start_d + end_d) * 0.5
            span = (end_d - start_d) + 0.5
            bpy.ops.mesh.primitive_cube_add(
                size=1.0,
                location=(pos[0] + ux * mid_d, pos[1] + uy * mid_d, z_off * 0.4 + 0.015),
            )
            walk = bpy.context.active_object
            walk.name = f"SpurWalk_{idx}_{bid}"
            walk.scale = Vector((span, 1.85, 0.09))
            walk.rotation_euler = Euler((0.0, 0.0, math.atan2(uy, ux)), "XYZ")
            wb = walk.modifiers.new("Bevel", type="BEVEL")
            wb.width = 0.04
            wb.segments = 2
            bpy.ops.object.modifier_apply(modifier=wb.name)
            walk.data.materials.append(stone_mat)
            _link_to_col(walk, col)

    # Low rustic Harran neighborhood stone garden walls along the street
    for i, ((ax, ay), (bx, by)) in enumerate(MAHALLE_WALLS):
        mx, my = (ax + bx) * 0.5, (ay + by) * 0.5
        length = math.hypot(bx - ax, by - ay)
        ang = math.atan2(by - ay, bx - ax)
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(mx, my, 0.24))
        wall = bpy.context.active_object
        wall.name = f"MahalleWall_{i}"
        wall.scale = Vector((length, 0.34, 0.56))
        wall.rotation_euler = Euler((0.0, 0.0, ang), "XYZ")
        wb = wall.modifiers.new("Bevel", type="BEVEL")
        wb.width = 0.05
        wb.segments = 2
        bpy.ops.object.modifier_apply(modifier=wb.name)
        wall.data.materials.append(stone_mat)
        _link_to_col(wall, col)


def _join_prototype(parts, name):
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    proto = bpy.context.active_object
    proto.name = name
    return proto


def _build_pistachio_prototype(bark_mat, pist_leaf_mat, nut_mat):
    """Şanlıurfa Pistachio tree: gnarled multi-limb trunk, wide sunlit dome canopy, and nut clusters."""
    parts = []
    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.17, depth=1.15, location=(0, 0, 0.55))
    tr = bpy.context.active_object
    tr.data.materials.append(bark_mat)
    parts.append(tr)

    # 3 spreading limbs
    for ang_deg in (0.0, 120.0, 240.0):
        ang = math.radians(ang_deg)
        lx, ly = 0.42 * math.cos(ang), 0.42 * math.sin(ang)
        bpy.ops.mesh.primitive_cylinder_add(vertices=7, radius=0.09, depth=1.1, location=(lx, ly, 1.32))
        br = bpy.context.active_object
        br.rotation_euler = (Vector((lx, ly, 0.7)) - Vector((0, 0, 0))).to_track_quat("Z", "Y").to_euler()
        br.data.materials.append(bark_mat)
        parts.append(br)

    # Wide, low dome canopy (typical Pistacia vera silhouette)
    canopy_puffs = [
        (0.0, 0.0, 2.05, 1.15), (-0.85, 0.45, 1.80, 0.85), (0.88, -0.35, 1.82, 0.88),
        (0.35, 0.85, 1.85, 0.82), (-0.40, -0.82, 1.78, 0.80), (0.0, 0.0, 2.55, 0.85),
    ]
    for j, (ox, oy, oz, r) in enumerate(canopy_puffs):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=r, location=(ox, oy, oz))
        lf = bpy.context.active_object
        for v in lf.data.vertices:
            d = 0.84 + 0.22 * math.sin(v.co.x * 5.0 + j) * math.cos(v.co.y * 5.0 - j)
            v.co.x *= d * 1.12
            v.co.y *= d * 1.12
            v.co.z *= d * 0.70
        bpy.ops.object.shade_smooth()
        lf.data.materials.append(pist_leaf_mat)
        parts.append(lf)

    # Tiny reddish-cream pistachio nut clusters along outer lower crown
    for k in range(10):
        a = k * (2.0 * math.pi / 10.0) + 0.3
        nx, ny, nz = 1.28 * math.cos(a), 1.28 * math.sin(a), 1.48 + 0.14 * math.sin(k * 2.0)
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.14, location=(nx, ny, nz))
        nut = bpy.context.active_object
        nut.scale = Vector((0.85, 0.85, 1.4))
        nut.data.materials.append(nut_mat)
        parts.append(nut)

    return _join_prototype(parts, "PistachioProto")


def _build_olive_prototype(bark_mat, olive_mat):
    parts = []
    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.18, depth=1.6, location=(0, 0, 0.75))
    tr = bpy.context.active_object
    tr.data.materials.append(bark_mat)
    parts.append(tr)
    puffs = [
        (0.0, 0.0, 2.15, 0.92), (-0.55, 0.32, 1.85, 0.72), (0.58, -0.28, 1.90, 0.75),
        (0.25, 0.56, 1.95, 0.68), (-0.30, -0.52, 1.80, 0.66), (0.08, -0.08, 2.65, 0.65),
    ]
    for j, (ox, oy, oz, r) in enumerate(puffs):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=r, location=(ox, oy, oz))
        lf = bpy.context.active_object
        for v in lf.data.vertices:
            d = 0.82 + 0.26 * math.sin(v.co.x * 5.0 + j) * math.cos(v.co.y * 5.0 - j)
            v.co.x *= d
            v.co.y *= d
            v.co.z *= 0.76 * d
        bpy.ops.object.shade_smooth()
        lf.data.materials.append(olive_mat)
        parts.append(lf)
    return _join_prototype(parts, "OliveProto")


def _build_cypress_prototype(bark_mat, olive_mat):
    parts = []
    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.13, depth=1.1, location=(0, 0, 0.55))
    tr = bpy.context.active_object
    tr.data.materials.append(bark_mat)
    parts.append(tr)
    for j, (ox, oy, oz, r) in enumerate([(0, 0, 1.4, 0.55), (0.06, -0.05, 2.05, 0.48), (-0.05, 0.05, 2.75, 0.40), (0.03, 0.02, 3.35, 0.28), (0, 0, 3.85, 0.18)]):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=r, location=(ox, oy, oz))
        lf = bpy.context.active_object
        for v in lf.data.vertices:
            d = 0.82 + 0.24 * math.sin(v.co.x * 7.0 + j) * math.cos(v.co.z * 6.0)
            v.co.x *= d
            v.co.y *= d
            v.co.z *= 1.35 * d
        bpy.ops.object.shade_smooth()
        lf.data.materials.append(olive_mat)
        parts.append(lf)
    return _join_prototype(parts, "CypressProto")


def build_anatolian_foliage(scene):
    """Instantiate Urfa pistachio orchards, olive trees, and cypresses across the valley."""
    col = bpy.data.collections.new("AnatolianFoliage")
    scene.collection.children.link(col)

    bark_mat = _make_noise_mat("TreeBarkMat", 12.0, (0.14, 0.09, 0.05, 1), (0.28, 0.19, 0.12, 1), 0.92, 0.2)
    olive_mat = _make_noise_mat("OliveCanopyMat", 6.5, (0.035, 0.095, 0.022, 1), (0.105, 0.205, 0.048, 1), 0.82, 0.38)
    pist_mat = _make_noise_mat("PistachioCanopyMat", 7.5, (0.08, 0.185, 0.032, 1), (0.195, 0.305, 0.062, 1), 0.80, 0.36)
    nut_mat = _make_noise_mat("PistachioNutMat", 18.0, (0.78, 0.22, 0.16, 1), (0.86, 0.70, 0.45, 1), 0.60, 0.1)

    pist_proto = _build_pistachio_prototype(bark_mat, pist_mat, nut_mat)
    olive_proto = _build_olive_prototype(bark_mat, olive_mat)
    cypress_proto = _build_cypress_prototype(bark_mat, olive_mat)

    for proto, spots, prefix in (
        (pist_proto, PISTACHIO_GROVE, "Pistachio"),
        (olive_proto, OLIVE_SPOTS, "Olive"),
        (cypress_proto, CYPRESS_SPOTS, "Cypress"),
    ):
        for i, (tx, ty, ts, yaw_deg) in enumerate(spots):
            inst = bpy.data.objects.new(f"{prefix}_{i:02d}", proto.data)
            inst.location = Vector((tx, ty, 0.0))
            inst.scale = Vector((ts, ts, ts))
            inst.rotation_euler = Euler((0.0, 0.0, math.radians(yaw_deg)), "XYZ")
            col.objects.link(inst)
        bpy.data.objects.remove(proto, do_unlink=True)
