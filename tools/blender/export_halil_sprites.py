"""Export 5-direction Halil Walk (8 frames) and Idle (4 frames) sprite sheets from halil_master.blend."""

import json
import math
import os

import bpy
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Euler, Vector

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.join(SCRIPT_DIR, "out")
MASTER_HALIL = os.path.join(OUT_DIR, "halil_master.blend")
SPRITE_TMP_DIR = os.path.join(OUT_DIR, "sprites_tmp")

SPRITE_SIZE = 160
WALK_FRAMES = [1, 5, 9, 13, 17, 21, 25, 29]
IDLE_FRAMES = [1, 31, 61, 91]
# 5 cardinal/diagonal directions: S, SE (+X,-Y), E (+X), NE (+X,+Y), N (+Y)
DIRECTIONS_DEG = [0.0, 45.0, 90.0, 135.0, 180.0]


def setup_world_and_render(scene):
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.use_denoising = True
    scene.cycles.denoising_input_passes = "RGB_ALBEDO_NORMAL"
    scene.cycles.samples = 24
    scene.render.resolution_x = SPRITE_SIZE
    scene.render.resolution_y = SPRITE_SIZE
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"

    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.view_settings.exposure = 0.0

    world = scene.world or bpy.data.worlds.new("AnatolianSky")
    scene.world = world
    world.use_nodes = True
    nt = world.node_tree
    nt.nodes.clear()
    bg = nt.nodes.new("ShaderNodeBackground")
    sky = nt.nodes.new("ShaderNodeTexSky")
    sky.sky_type = "NISHITA"
    sky.sun_elevation = math.radians(31.0)
    sky.sun_rotation = math.radians(46.0)
    sky.air_density = 1.2
    sky.dust_density = 1.15
    out = nt.nodes.new("ShaderNodeOutputWorld")
    nt.links.new(sky.outputs["Color"], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = 0.14
    nt.links.new(bg.outputs["Background"], out.inputs["Surface"])


def setup_sprite_camera(scene):
    cam_data = bpy.data.cameras.new("CamSpriteOrtho")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 1.65
    cam = bpy.data.objects.new("CamSpriteOrtho", cam_data)
    scene.collection.objects.link(cam)
    cam.location = Vector((0.0, -4.0, 2.91))
    cam.rotation_euler = (Vector((0.0, 0.0, 0.56)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    return cam


def compute_ground_offset(scene, rig, mesh):
    rig.animation_data_create()
    rig.animation_data.action = bpy.data.actions["Idle"]
    rig.scale = Vector((0.0052, 0.0052, 0.0052))
    rig.rotation_euler = Euler((math.radians(90.0), 0.0, 0.0), "XYZ")
    rig.location = Vector((0.0, 0.0, 0.0))
    scene.frame_set(1)
    bpy.context.view_layer.update()
    deps = bpy.context.evaluated_depsgraph_get()
    eval_mesh = mesh.evaluated_get(deps)
    zs = [(eval_mesh.matrix_world @ v.co).z for v in eval_mesh.data.vertices]
    return -min(zs, default=0.0)


def render_clip(scene, rig, action_name, frames, prefix, z_ground):
    rig.animation_data.action = bpy.data.actions[action_name]
    for row_idx, deg in enumerate(DIRECTIONS_DEG):
        rig.rotation_euler = Euler((math.radians(90.0), 0.0, math.radians(deg)), "XYZ")
        rig.location = Vector((0.0, 0.0, z_ground))
        for col_idx, frame in enumerate(frames):
            scene.frame_set(frame)
            bpy.context.view_layer.update()
            out_path = os.path.join(SPRITE_TMP_DIR, f"{prefix}_r{row_idx}_f{col_idx}.png")
            scene.render.filepath = out_path
            bpy.ops.render.render(write_still=True)


def main():
    os.makedirs(SPRITE_TMP_DIR, exist_ok=True)
    bpy.ops.wm.open_mainfile(filepath=MASTER_HALIL)
    scene = bpy.context.scene

    for obj in list(bpy.data.objects):
        if obj.name not in ("Halil_Rig", "Halil_Mesh"):
            obj.hide_render = True
            if obj.type == "CAMERA":
                bpy.data.objects.remove(obj, do_unlink=True)

    setup_world_and_render(scene)
    cam = setup_sprite_camera(scene)

    rig = bpy.data.objects["Halil_Rig"]
    mesh = bpy.data.objects["Halil_Mesh"]
    rig.hide_render = False
    mesh.hide_render = False

    z_ground = compute_ground_offset(scene, rig, mesh)
    anchor_co = world_to_camera_view(scene, cam, Vector((0.0, 0.0, 0.0)))
    anchor_y = round(float(1.0 - anchor_co.y), 5)

    render_clip(scene, rig, "Walk", WALK_FRAMES, "walk", z_ground)
    render_clip(scene, rig, "Idle", IDLE_FRAMES, "idle", z_ground)

    meta_path = os.path.join(OUT_DIR, "halil_meta_raw.json")
    with open(meta_path, "w", encoding="utf-8") as f:
        json.dump(
            {
                "frameWidth": SPRITE_SIZE,
                "frameHeight": SPRITE_SIZE,
                "walkFrames": len(WALK_FRAMES),
                "idleFrames": len(IDLE_FRAMES),
                "directions": len(DIRECTIONS_DEG),
                "anchorX": 0.5,
                "anchorY": anchor_y,
            },
            f,
            indent=2,
        )

    print(f"EXPORT_HALIL_SPRITES_OK: {SPRITE_TMP_DIR}")


if __name__ == "__main__":
    main()
