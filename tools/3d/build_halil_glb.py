"""Blender pipeline: retargets Mixamo T-pose Run/Jump/Slide clips onto Halil's A-pose
Breathing_Idle armature using world-space COPY_ROTATION + nla.bake and exports halil.glb.

Environment overrides:
  CUHELA_FBX_DIR: Folder containing Breathing_Idle.fbx, Running.fbx, Jump.fbx, Running_Slide.fbx
  CUHELA_PBR_GLB: Path to clean PBR GLB source for Halil's matte material
  CUHELA_OUT_GLB: Output GLB path (defaults to assets/runner_3d/models/halil.glb)
"""

import os
import bpy

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
fbx_dir = os.environ.get(
    'CUHELA_FBX_DIR',
    os.path.join(REPO_ROOT, 'assets_3d_staging', 'mixamo'),
)
pbr_clean = os.environ.get(
    'CUHELA_PBR_GLB',
    os.path.join(REPO_ROOT, 'assets_3d_staging', 'colab_studio', 'downloaded', 'halil_pbr_clean.glb'),
)
out_halil = os.environ.get(
    'CUHELA_OUT_GLB',
    os.path.join(REPO_ROOT, 'assets', 'runner_3d', 'models', 'halil.glb'),
)

bpy.ops.wm.read_factory_settings(use_empty=True)

bpy.ops.import_scene.gltf(filepath=pbr_clean)
clean_objs = list(bpy.context.scene.objects)
pbr_mat = next((o.data.materials[0] for o in clean_objs if o.type == 'MESH' and o.data.materials), None)
for o in clean_objs:
    bpy.data.objects.remove(o, do_unlink=True)

bpy.ops.import_scene.fbx(filepath=os.path.join(fbx_dir, 'Breathing_Idle.fbx'))
arm = [o for o in bpy.context.scene.objects if o.type == 'ARMATURE'][0]
meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH']

if pbr_mat is not None:
    for m in meshes:
        m.data.materials.clear()
        m.data.materials.append(pbr_mat)
        bpy.context.view_layer.objects.active = m
        m.select_set(True)
        bpy.ops.object.shade_smooth()

for im in bpy.data.images:
    w, _ = im.size
    if w > 1024:
        target = 512 if ('metallic' in im.name.lower() or 'roughness' in im.name.lower()) else 1024
        im.scale(target, target)

idle_action = arm.animation_data.action
idle_action.name = 'Idle'


def reset_armature_pose(arm_obj):
    if arm_obj.animation_data:
        arm_obj.animation_data.action = None
    for pb in arm_obj.pose.bones:
        pb.location = (0.0, 0.0, 0.0)
        pb.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
        pb.rotation_euler = (0.0, 0.0, 0.0)
        pb.scale = (1.0, 1.0, 1.0)
    bpy.context.view_layer.update()


def make_in_place(action):
    for fc in action.fcurves:
        if 'Hips' in fc.data_path and fc.data_path.endswith('.location') and fc.array_index in (0, 2):
            base = fc.keyframe_points[0].co[1] if fc.keyframe_points else 0.0
            for kp in fc.keyframe_points:
                kp.co[1] = base
                kp.handle_left[1] = base
                kp.handle_right[1] = base


make_in_place(idle_action)
actions = [('Idle', idle_action)]

reset_armature_pose(arm)
arm_hips_world_z = (arm.matrix_world @ arm.pose.bones['mixamorig:Hips'].head).z

for clip_name, fbx_name in [('Run', 'Running.fbx'), ('Jump', 'Jump.fbx'), ('Slide', 'Running_Slide.fbx')]:
    reset_armature_pose(arm)
    before = set(bpy.context.scene.objects)
    bpy.ops.import_scene.fbx(filepath=os.path.join(fbx_dir, fbx_name))
    new_objs = [o for o in bpy.context.scene.objects if o not in before]
    new_arm = [o for o in new_objs if o.type == 'ARMATURE'][0]
    src_act = new_arm.animation_data.action
    fstart, fend = src_act.frame_range

    new_arm.matrix_world = arm.matrix_world.copy()
    bpy.context.scene.frame_set(int(fstart))
    bpy.context.view_layer.update()
    src_hips_z0 = (new_arm.matrix_world @ new_arm.pose.bones['mixamorig:Hips'].head).z
    new_arm.location.z += (arm_hips_world_z - src_hips_z0)
    bpy.context.view_layer.update()

    for pb in arm.pose.bones:
        if pb.name in new_arm.pose.bones:
            c_rot = pb.constraints.new('COPY_ROTATION')
            c_rot.target = new_arm
            c_rot.subtarget = pb.name
            c_rot.target_space = 'WORLD'
            c_rot.owner_space = 'WORLD'
            if pb.name == 'mixamorig:Hips':
                c_loc = pb.constraints.new('COPY_LOCATION')
                c_loc.target = new_arm
                c_loc.subtarget = 'mixamorig:Hips'
                c_loc.use_x = False
                c_loc.use_y = False
                c_loc.use_z = True
                c_loc.target_space = 'WORLD'
                c_loc.owner_space = 'WORLD'

    bpy.ops.object.select_all(action='DESELECT')
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='POSE')
    bpy.ops.pose.select_all(action='SELECT')
    bpy.ops.nla.bake(
        frame_start=int(fstart),
        frame_end=int(fend),
        only_selected=False,
        visual_keying=True,
        clear_constraints=True,
        use_current_action=False,
        bake_types={'POSE'},
    )
    bpy.ops.object.mode_set(mode='OBJECT')

    baked_act = arm.animation_data.action
    baked_act.name = clip_name
    make_in_place(baked_act)
    actions.append((clip_name, baked_act))

    arm.animation_data.action = None
    for o in new_objs:
        bpy.data.objects.remove(o, do_unlink=True)
    if src_act and src_act.users == 0:
        bpy.data.actions.remove(src_act)

arm.animation_data.action = None
for clip_name, act in actions:
    track = arm.animation_data.nla_tracks.new()
    track.name = clip_name
    fstart, fend = act.frame_range
    strip = track.strips.new(clip_name, int(fstart), act)
    strip.name = clip_name

bpy.ops.object.select_all(action='DESELECT')
arm.select_set(True)
for m in meshes:
    m.select_set(True)

bpy.ops.export_scene.gltf(
    filepath=out_halil,
    use_selection=True,
    export_format='GLB',
    export_animations=True,
    export_animation_mode='NLA_TRACKS',
    export_image_format='JPEG',
    export_image_quality=85,
)
print(f'EXPORTED {out_halil}: {os.path.getsize(out_halil) // 1024} KB')
