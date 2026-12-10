"""Full Cycles Lightmap (direct + indirect GI + lantern emission) baker for Seljuk GLBs."""

import math
from pathlib import Path
import sys
import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from seljuk_blender_common import t2b  # noqa: E402

EXCLUDED_LIGHTMAP_MATS = {"MAT_LANTERN_GLASS", "MAT_CLERESTORY", "MAT_SUNBEAM"}


def _linear_to_srgb(v):
    if v <= 0.0:
        return 0.0
    if v >= 1.0:
        return 1.0
    return 12.92 * v if v <= 0.0031308 else 1.055 * (v ** (1.0 / 2.4)) - 0.055


def _ensure_two_uv_layers(obj):
    uvs = obj.data.uv_layers
    if not uvs:
        uvs.new(name="UVMap")
    uvs[0].name = "UVMap"
    uvs[0].active_render = True
    lm = uvs.get("LightmapUV") or uvs.new(name="LightmapUV")
    uvs.active = lm
    return lm


def pack_lightmap_uv2(objs, island_margin=0.014):
    """Creates non-overlapping UV1 (`LightmapUV` / `TEXCOORD_1`) on static bake meshes."""
    targets = []
    for o in objs:
        if o.type != "MESH" or not o.data.polygons:
            continue
        mname = o.data.materials[0].name.split(".")[0] if o.data.materials else ""
        if mname in EXCLUDED_LIGHTMAP_MATS:
            continue
        _ensure_two_uv_layers(o)
        targets.append(o)

    if not targets:
        return []

    bpy.ops.object.select_all(action="DESELECT")
    for o in targets:
        o.select_set(True)
    bpy.context.view_layer.objects.active = targets[0]

    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(
        angle_limit=math.radians(66.0),
        island_margin=island_margin,
        area_weight=0.0,
        correct_aspect=True,
        scale_to_bounds=False,
    )
    bpy.ops.uv.pack_islands(margin=island_margin, rotate=True)
    bpy.ops.object.mode_set(mode="OBJECT")

    min_u, min_v, max_u, max_v = 1e9, 1e9, -1e9, -1e9
    for o in targets:
        lm = o.data.uv_layers["LightmapUV"]
        o.data.uv_layers[0].active = True
        o.data.uv_layers[0].active_render = True
        for d in lm.data:
            u, v = d.uv.x, d.uv.y
            min_u, max_u = min(min_u, u), max(max_u, u)
            min_v, max_v = min(min_v, v), max(max_v, v)

    print(
        f"LIGHTMAP_UV2: packed {len(targets)} meshes, "
        f"u=[{min_u:.4f},{max_u:.4f}] v=[{min_v:.4f},{max_v:.4f}]"
    )
    return targets


def set_bake_world(color_rgb, strength):
    """Sets cool/twilight sky bounce background shader for indirect GI."""
    scene = bpy.context.scene
    world = scene.world or bpy.data.worlds.new("BakeWorld")
    scene.world = world
    world.use_nodes = True
    nt = world.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputWorld")
    bg = nt.nodes.new("ShaderNodeBackground")
    bg.inputs["Color"].default_value = (*color_rgb, 1.0)
    bg.inputs["Strength"].default_value = strength
    nt.links.new(bg.outputs["Background"], out.inputs["Surface"])


def add_point_light(name, pos_t, energy, color, radius=0.16):
    data = bpy.data.lights.new(name=name, type="POINT")
    data.energy = energy
    data.color = color
    data.shadow_soft_size = radius
    obj = bpy.data.objects.new(name, data)
    obj.location = t2b(*pos_t)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def add_area_light(name, pos_t, target_t, size_x, size_y, energy, color, spread_deg=70.0):
    data = bpy.data.lights.new(name=name, type="AREA")
    data.shape = "RECTANGLE"
    data.size = size_x
    data.size_y = size_y
    data.energy = energy
    data.color = color
    data.spread = math.radians(spread_deg)
    obj = bpy.data.objects.new(name, data)
    p = Vector(t2b(*pos_t))
    tgt = Vector(t2b(*target_t))
    obj.location = p
    obj.rotation_euler = (tgt - p).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(obj)
    return obj


def add_sun_light(name, dir_from_t, energy, color, angle_deg=3.0):
    data = bpy.data.lights.new(name=name, type="SUN")
    data.energy = energy
    data.color = color
    data.angle = math.radians(angle_deg)
    obj = bpy.data.objects.new(name, data)
    origin = Vector(t2b(*dir_from_t))
    obj.location = origin
    obj.rotation_euler = (-origin).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(obj)
    return obj


def bake_cycles_lightmap(objs, out_png_path, size=1024, samples=48, exposure=1.0, rolloff=0.32):
    """Bakes direct + multi-bounce indirect irradiance into an HDR-tonemapped PNG."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.adaptive_threshold = 0.02
    scene.cycles.use_denoising = True
    scene.cycles.denoiser = "OPENIMAGEDENOISE"
    scene.cycles.max_bounces = 6
    scene.cycles.diffuse_bounces = 4
    scene.cycles.glossy_bounces = 2

    lm_img = bpy.data.images.new("__BakeAtlasFloat", width=size, height=size, alpha=False, float_buffer=True)
    saved_mats = []
    temp_nodes = []
    seen_mats = set()

    for mat in bpy.data.materials:
        if not mat.use_nodes:
            continue
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if not bsdf:
            continue
        mname = mat.name.split(".")[0]
        state = {
            "mat": mat,
            "metallic": bsdf.inputs["Metallic"].default_value,
            "em_col": tuple(bsdf.inputs["Emission Color"].default_value),
            "em_str": bsdf.inputs["Emission Strength"].default_value,
        }
        saved_mats.append(state)
        if mname == "MAT_LANTERN_GLASS":
            bsdf.inputs["Emission Color"].default_value = (1.0, 0.68, 0.25, 1.0)
            bsdf.inputs["Emission Strength"].default_value = 14.0
        elif mname == "MAT_CLERESTORY":
            bsdf.inputs["Emission Color"].default_value = (1.0, 0.90, 0.68, 1.0)
            bsdf.inputs["Emission Strength"].default_value = 7.0
        else:
            bsdf.inputs["Metallic"].default_value = 0.0

    for obj in objs:
        obj.data.uv_layers["LightmapUV"].active = True
        for mat in obj.data.materials:
            if not mat or not mat.use_nodes or mat.name in seen_mats:
                continue
            seen_mats.add(mat.name)
            nt = mat.node_tree
            uv_node = nt.nodes.new("ShaderNodeUVMap")
            uv_node.uv_map = "LightmapUV"
            tex_node = nt.nodes.new("ShaderNodeTexImage")
            tex_node.image = lm_img
            nt.links.new(uv_node.outputs["UV"], tex_node.inputs["Vector"])
            nt.nodes.active = tex_node
            temp_nodes.append((nt, uv_node, tex_node))

    bake = scene.render.bake
    bake.target = "IMAGE_TEXTURES"
    bake.use_pass_direct = True
    bake.use_pass_indirect = True
    bake.use_pass_color = False
    bake.margin = 10
    bake.margin_type = "EXTEND"
    bake.use_clear = True

    bpy.ops.object.select_all(action="DESELECT")
    for obj in objs:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.bake(type="DIFFUSE")

    raw = list(lm_img.pixels[:])
    srgb_pixels = [1.0] * len(raw)
    vals = []
    for i in range(0, len(raw), 4):
        for c in range(3):
            lin = max(0.0, raw[i + c]) * exposure
            comp = lin / (1.0 + rolloff * lin)
            sv = _linear_to_srgb(comp)
            srgb_pixels[i + c] = sv
            vals.append(sv)
    vals.sort()
    n = max(1, len(vals))
    print(
        f"LIGHTMAP_BAKED: {out_png_path} min={vals[0]:.3f} "
        f"mean={sum(vals)/n:.3f} p95={vals[int(n*0.95)]:.3f} max={vals[-1]:.3f}"
    )

    out_img = bpy.data.images.new("__BakeOut8", width=size, height=size, alpha=False, float_buffer=False)
    out_img.colorspace_settings.name = "Non-Color"
    out_img.pixels.foreach_set(srgb_pixels)
    out_img.filepath_raw = str(out_png_path)
    out_img.file_format = "PNG"
    out_img.save()

    for nt, uv_node, tex_node in temp_nodes:
        nt.nodes.remove(tex_node)
        nt.nodes.remove(uv_node)
    for st in saved_mats:
        bsdf = st["mat"].node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Metallic"].default_value = st["metallic"]
        bsdf.inputs["Emission Color"].default_value = st["em_col"]
        bsdf.inputs["Emission Strength"].default_value = st["em_str"]
    bpy.data.images.remove(out_img)
    bpy.data.images.remove(lm_img)
    for obj in objs:
        obj.data.uv_layers[0].active = True
        obj.data.uv_layers[0].active_render = True
