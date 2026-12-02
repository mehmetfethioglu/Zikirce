"""Build Cühela historic Şanlıurfa/Harran town 3D world with central Balıklıgöl/Cami and Harran street."""

import math
import os
import sys
import bpy
from mathutils import Euler, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from town_layout import ALL_ROADS, BUILDINGS, MAIN_ROAD, sample_polyline  # noqa: E402
from world_environment import (  # noqa: E402
    BUILDING_EMBED_Z,
    build_anatolian_foliage,
    build_anatolian_valley_terrain,
    build_building_terraces_and_spurs,
)

SRC_DIR = r"C:\Users\theak\OneDrive\Masaüstü\3d"
OUT_DIR = r"C:\Users\theak\source\repos\lugat\tools\blender\out"
MASTER_HALIL = os.path.join(OUT_DIR, "halil_master.blend")
ROAD_TILE_YAW_OFFSET_DEG = 45.0


def setup_world_and_cycles(scene):
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.use_denoising = True
    scene.cycles.denoising_input_passes = "RGB_ALBEDO_NORMAL"
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 960
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = False
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.view_settings.exposure = 0.0

    world = bpy.data.worlds.new("AnatolianSky")
    scene.world = world
    world.use_nodes = True
    nt = world.node_tree
    sky = nt.nodes.new("ShaderNodeTexSky")
    sky.sky_type = "NISHITA"
    sky.sun_elevation = math.radians(31.0)
    sky.sun_rotation = math.radians(46.0)
    sky.air_density = 1.2
    sky.dust_density = 1.15
    bg = nt.nodes.get("Background")
    nt.links.new(sky.outputs["Color"], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = 0.14


def build_cobblestone_road(scene):
    """Extract Mesh_0.002 cobblestone tile from zemin1.glb and tile across all town road branches."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC_DIR, "zemin1.glb"))
    imported = [o for o in bpy.data.objects if o not in before]
    road_proto = None
    for o in imported:
        if o.name == "Mesh_0.002":
            road_proto = o
        else:
            bpy.data.objects.remove(o, do_unlink=True)

    bpy.ops.object.select_all(action="DESELECT")
    road_proto.select_set(True)
    bpy.context.view_layer.objects.active = road_proto
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    dec = road_proto.modifiers.new("Decimate", type="DECIMATE")
    dec.ratio = 0.25
    bpy.ops.object.modifier_apply(modifier=dec.name)

    verts = road_proto.data.vertices
    xs = [v.co.x for v in verts]
    ys = [v.co.y for v in verts]
    cx, cy = (min(xs) + max(xs)) * 0.5, (min(ys) + max(ys)) * 0.5
    center_zs = [v.co.z for v in verts if abs(v.co.x - cx) < 0.12 and abs(v.co.y - cy) < 0.12]
    cobble_top_z = max(center_zs) if center_zs else -0.09
    z_shift = -cobble_top_z + 0.015
    for v in verts:
        v.co.x -= cx
        v.co.y -= cy
        v.co.z += z_shift
    road_proto.data.update()

    tile_scale = 5.4
    tile_z_scale = 3.1
    road_col = bpy.data.collections.new("CobblestoneRoad")
    scene.collection.children.link(road_col)

    tile_idx = 0
    for r_idx, road_pts in enumerate(ALL_ROADS):
        for px, py, yaw in sample_polyline(road_pts, step=1.15):
            seg = bpy.data.objects.new(f"RoadTile_{r_idx}_{tile_idx:03d}", road_proto.data)
            seg.location = Vector((px, py, 0.0))
            jitter = math.radians(4.0 * math.sin(tile_idx * 1.7))
            seg.rotation_euler = Euler((0.0, 0.0, yaw + math.radians(ROAD_TILE_YAW_OFFSET_DEG) + jitter), "XYZ")
            seg.scale = Vector((tile_scale, tile_scale, tile_z_scale))
            road_col.objects.link(seg)
            tile_idx += 1

    bpy.data.objects.remove(road_proto, do_unlink=True)
    return 0.015 * tile_z_scale


def _load_normalized_building_meshes(fname):
    """Import a .glb building once, normalize origin/base to Z=0, and return mesh datablocks."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC_DIR, fname))
    new_objs = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    meshes = []
    for o in new_objs:
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        coords = [Vector(b) for b in o.bound_box]
        cx = sum(c.x for c in coords) / 8.0
        cy = sum(c.y for c in coords) / 8.0
        min_z = min(c.z for c in coords)
        for v in o.data.vertices:
            v.co.x -= cx
            v.co.y -= cy
            v.co.z -= min_z
        o.data.update()
        meshes.append(o.data)
        bpy.data.objects.remove(o, do_unlink=True)
    return meshes


def import_buildings(scene):
    """Instantiate all town buildings (reusing mesh data for the 5 Harran Kümbet houses)."""
    bld_col = bpy.data.collections.new("HistoricalBuildings")
    scene.collection.children.link(bld_col)
    mesh_cache = {}

    for bid, fname, (px, py, pz_off), scl, yaw_deg, _, _ in BUILDINGS:
        if fname not in mesh_cache:
            mesh_cache[fname] = _load_normalized_building_meshes(fname)
        for m_idx, mesh_data in enumerate(mesh_cache[fname]):
            inst = bpy.data.objects.new(f"{bid}_{m_idx}", mesh_data)
            inst.scale = Vector((scl, scl, scl))
            inst.rotation_euler = Euler((0.0, 0.0, math.radians(yaw_deg)), "XYZ")
            inst.location = Vector((px, py, BUILDING_EMBED_Z + pz_off))
            bld_col.objects.link(inst)


def append_walking_halil(scene, road_top_z):
    """Append rigged, textured Halil (~1.05m) walking north along the Harran neighborhood street."""
    with bpy.data.libraries.load(MASTER_HALIL, link=False) as (_, data_to):
        data_to.objects = ["Halil_Rig", "Halil_Mesh"]
        data_to.actions = ["Walk"]

    rig = bpy.data.objects["Halil_Rig"]
    mesh = bpy.data.objects["Halil_Mesh"]
    for obj in (rig, mesh):
        scene.collection.objects.link(obj)

    rig.animation_data_create()
    rig.animation_data.action = bpy.data.actions["Walk"]

    # Place Halil around (-0.2, -32.0) along MAIN_ROAD walking north
    samples = sample_polyline(MAIN_ROAD, step=0.5)
    hx, hy, yaw = min(samples, key=lambda s: abs(s[1] - (-32.0)))
    rig.rotation_euler = Euler((math.radians(90.0), 0.0, yaw + math.pi), "XYZ")
    rig.scale = Vector((0.0052, 0.0052, 0.0052))
    rig.location = Vector((hx + 0.2, hy, 0.0))

    scene.frame_set(9)
    bpy.context.view_layer.update()
    deps = bpy.context.evaluated_depsgraph_get()
    eval_mesh = mesh.evaluated_get(deps)
    world_zs = [(eval_mesh.matrix_world @ v.co).z for v in eval_mesh.data.vertices]
    min_z = min(world_zs, default=0.0)
    rig.location.z += (road_top_z - min_z)
    bpy.context.view_layer.update()
    return rig, Vector((hx + 0.2, hy, road_top_z + 0.55))


def render_view(scene, name, loc, target, lens, samples, out_file):
    cam_d = bpy.data.cameras.new(name)
    cam_d.lens = lens
    cam = bpy.data.objects.new(name, cam_d)
    scene.collection.objects.link(cam)
    cam.location = Vector(loc)
    cam.rotation_euler = (Vector(target) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    scene.cycles.samples = samples
    scene.render.filepath = out_file
    bpy.ops.render.render(write_still=True)
    return cam


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    setup_world_and_cycles(scene)

    build_anatolian_valley_terrain(scene)
    build_building_terraces_and_spurs(scene)
    road_top_z = build_cobblestone_road(scene)
    import_buildings(scene)
    build_anatolian_foliage(scene)
    _, halil_focus = append_walking_halil(scene, road_top_z)

    bpy.ops.file.pack_all()
    blend_out = os.path.join(OUT_DIR, "cuhela_world.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend_out)

    if "--previews" in sys.argv:
        overview_png = os.path.join(OUT_DIR, "preview_world_overview.png")
        render_view(scene, "CamOverview", (0.0, -44.0, 29.5), (0.0, 1.5, 1.5), 34.0, 36, overview_png)

        # Elevated street-level 3/4 view down Harran neighborhood street toward Balıklıgöl pool & Cami
        closeup_png = os.path.join(OUT_DIR, "preview_world_closeup.png")
        render_view(
            scene,
            "CamCloseup",
            (1.8, -20.4, 4.4),
            (-0.3, 1.5, 1.9),
            35.0,
            40,
            closeup_png,
        )
        print(f"RENDERED_OVERVIEW: {overview_png}")
        print(f"RENDERED_CLOSEUP: {closeup_png}")

    bpy.ops.wm.save_as_mainfile(filepath=blend_out)
    print(f"SAVED_WORLD: {blend_out}")


if __name__ == "__main__":
    main()
