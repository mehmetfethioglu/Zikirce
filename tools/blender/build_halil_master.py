"""Build rigged, PBR-textured Halil master blend with Mixamo animations."""

import math
import os
import bpy
from mathutils import Euler, Matrix, Vector

SRC_DIR = r"C:\Users\theak\OneDrive\Masaüstü\3d"
OUT_DIR = r"C:\Users\theak\source\repos\lugat\tools\blender\out"

ANIM_SOURCES = [
    ("Idle", "Idle.fbx"),
    ("Walk", "Walking.fbx"),
    ("StrutWalk", "Strut Walking.fbx"),
    ("Jump", "Jump.fbx"),
]


def setup_cycles(scene, width=1024, height=768, samples=32):
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.cycles.denoising_input_passes = "RGB_ALBEDO_NORMAL"
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = False
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.view_settings.exposure = 0.0


def clear_unused_images():
    for img in list(bpy.data.images):
        if img.size[0] == 0 and img.packed_file is None:
            bpy.data.images.remove(img)


def load_mixamo_actions(target_arm):
    """Import Mixamo FBX clips and store cleanly named actions."""
    if target_arm.animation_data and target_arm.animation_data.action:
        target_arm.animation_data.action.name = "Run"
        target_arm.animation_data.action.use_fake_user = True

    for action_name, fname in ANIM_SOURCES:
        before_objs = set(bpy.data.objects)
        before_acts = set(bpy.data.actions)
        bpy.ops.import_scene.fbx(filepath=os.path.join(SRC_DIR, fname))
        new_acts = [a for a in bpy.data.actions if a not in before_acts]
        new_objs = [o for o in bpy.data.objects if o not in before_objs]
        if new_acts:
            act = new_acts[0]
            act.name = action_name
            act.use_fake_user = True
        for o in new_objs:
            bpy.data.objects.remove(o, do_unlink=True)


def clear_pose(arm_obj):
    """Reset all pose bone transforms to clean REST pose."""
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="POSE")
    bpy.ops.pose.select_all(action="SELECT")
    bpy.ops.pose.transforms_clear()
    bpy.ops.object.mode_set(mode="OBJECT")


def set_arm_chain_tpose(arm_obj):
    """Fit Mixamo T-pose arm bone positions cleanly to Halil's child proportions."""
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm_obj.data.edit_bones
    inv_mat = arm_obj.matrix_world.inverted()

    for sign, side in [(1.0, "Left"), (-1.0, "Right")]:
        sh = eb.get(f"mixamorig:{side}Shoulder")
        ua = eb.get(f"mixamorig:{side}Arm")
        fa = eb.get(f"mixamorig:{side}ForeArm")
        ha = eb.get(f"mixamorig:{side}Hand")
        if not (sh and ua and fa and ha):
            continue
        pts = [
            inv_mat @ Vector((sign * 0.07, 0.015, 0.36)),
            inv_mat @ Vector((sign * 0.19, 0.015, 0.33)),
            inv_mat @ Vector((sign * 0.37, 0.015, 0.33)),
            inv_mat @ Vector((sign * 0.53, 0.015, 0.33)),
            inv_mat @ Vector((sign * 0.64, 0.015, 0.33)),
        ]
        sh.head, sh.tail = pts[0], pts[1]
        ua.head, ua.tail = pts[1], pts[2]
        fa.head, fa.tail = pts[2], pts[3]
        ha.head, ha.tail = pts[3], pts[4]

    bpy.ops.object.mode_set(mode="OBJECT")


def build_apose_bind_rig(tpose_rig):
    """Duplicate T-pose rig and rotate arms down into A-pose matching halil.glb."""
    bind_rig = tpose_rig.copy()
    bind_rig.data = tpose_rig.data.copy()
    bind_rig.name = "Temp_Bind_Rig"
    bind_rig.animation_data_clear()
    bpy.context.scene.collection.objects.link(bind_rig)

    bpy.context.view_layer.objects.active = bind_rig
    bpy.ops.object.mode_set(mode="EDIT")
    eb = bind_rig.data.edit_bones
    inv_mat = bind_rig.matrix_world.inverted()

    for sign, side in [(1.0, "Left"), (-1.0, "Right")]:
        ua = eb.get(f"mixamorig:{side}Arm")
        fa = eb.get(f"mixamorig:{side}ForeArm")
        ha = eb.get(f"mixamorig:{side}Hand")
        if not (ua and fa and ha):
            continue
        p_sh = inv_mat @ Vector((sign * 0.19, 0.015, 0.33))
        p_el = inv_mat @ Vector((sign * 0.23, 0.010, 0.15))
        p_wr = inv_mat @ Vector((sign * 0.25, -0.005, -0.01))
        p_ht = inv_mat @ Vector((sign * 0.27, -0.010, -0.11))
        ua.head, ua.tail = p_sh, p_el
        fa.head, fa.tail = p_el, p_wr
        ha.head, ha.tail = p_wr, p_ht

    bpy.ops.object.mode_set(mode="OBJECT")
    return bind_rig


def lift_mesh_arms_to_tpose(mesh_obj, bind_rig):
    """Rotate bind_rig arms from A-pose up to horizontal T-pose and bake mesh."""
    bpy.context.view_layer.objects.active = bind_rig
    bpy.ops.object.mode_set(mode="POSE")
    for sign, side in [(1.0, "Left"), (-1.0, "Right")]:
        pb = bind_rig.pose.bones.get(f"mixamorig:{side}Arm")
        if not pb:
            continue
        # Rotate world-space arm vector up around global Y to horizontal +X/-X
        angle_rad = math.radians(-80.0 * sign)
        rot_world = Matrix.Rotation(angle_rad, 4, "Y")
        # Convert world delta rotation into bone local space
        bone_world = bind_rig.matrix_world @ pb.matrix
        delta_local = bone_world.to_3x3().inverted() @ rot_world.to_3x3() @ bone_world.to_3x3()
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = delta_local.to_quaternion()
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.context.view_layer.update()

    bpy.ops.object.select_all(action="DESELECT")
    mesh_obj.select_set(True)
    bpy.context.view_layer.objects.active = mesh_obj
    for mod in list(mesh_obj.modifiers):
        if mod.type == "ARMATURE":
            bpy.ops.object.modifier_apply(modifier=mod.name)
    mesh_obj.parent = None


def import_clean_halil_mesh():
    """Import high-res halil.glb with intact 2048x2048 PBR textures and decimate cleanly."""
    before_objs = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC_DIR, "halil.glb"))
    new_objs = [o for o in bpy.data.objects if o not in before_objs]
    meshes = [o for o in new_objs if o.type == "MESH"]
    halil = meshes[0]
    halil.name = "Halil_Mesh"
    for o in new_objs:
        if o != halil:
            bpy.data.objects.remove(o, do_unlink=True)

    # Apply transforms so origin matches Running.fbx world coordinates (-1..+1 Z)
    bpy.ops.object.select_all(action="DESELECT")
    halil.select_set(True)
    bpy.context.view_layer.objects.active = halil
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # Weld glTF split UV-seam vertices so knees/torso never tear during deformation
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.0005)
    bpy.ops.object.mode_set(mode="OBJECT")

    # Mild decimate (~25% -> ~80k tris) for fast Cycles & smooth joint deformation
    dec = halil.modifiers.new("Decimate", type="DECIMATE")
    dec.ratio = 0.25
    bpy.ops.object.modifier_apply(modifier=dec.name)
    return halil


def clean_arm_and_torso_weights(mesh_obj):
    """Smooth weights and strip torso/leg weight bleed from arm/hand vertices."""
    torso_leg_groups = {
        vg.index
        for vg in mesh_obj.vertex_groups
        if any(k in vg.name for k in ("Hips", "Spine", "UpLeg", "Leg"))
    }
    for v in mesh_obj.data.vertices:
        # In T-pose, arms & hands sit beyond |X| > 0.25 above waist
        if abs(v.co.x) > 0.25 and v.co.z > 0.15:
            for g in list(v.groups):
                if g.group in torso_leg_groups:
                    mesh_obj.vertex_groups[g.group].remove([v.index])

    bpy.ops.object.select_all(action="DESELECT")
    mesh_obj.select_set(True)
    bpy.context.view_layer.objects.active = mesh_obj
    bpy.ops.object.mode_set(mode="WEIGHT_PAINT")
    bpy.ops.object.vertex_group_smooth(group_select_mode="ALL", factor=0.45, repeat=2)
    bpy.ops.object.vertex_group_normalize_all(lock_active=False)
    bpy.ops.object.mode_set(mode="OBJECT")


def create_walk_contact_sheet(scene, halil_rig, halil_mesh):
    """Render 4 frames of Walk side-by-side on a warm sandstone studio stage."""
    world = bpy.data.worlds.new("StudioWorld")
    scene.world = world
    world.use_nodes = True
    sky = world.node_tree.nodes.new("ShaderNodeTexSky")
    sky.sky_type = "NISHITA"
    sky.sun_elevation = math.radians(34)
    sky.sun_rotation = math.radians(38)
    bg = world.node_tree.nodes.get("Background")
    if bg:
        world.node_tree.links.new(sky.outputs["Color"], bg.inputs["Color"])
        bg.inputs["Strength"].default_value = 0.14

    # Warm sandstone floor disc
    bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=8.0, depth=0.2, location=(0, 0, -0.1))
    floor = bpy.context.active_object
    floor.name = "StudioFloor"
    fmat = bpy.data.materials.new("SandstoneFloor")
    fmat.use_nodes = True
    bsdf = fmat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (0.64, 0.50, 0.36, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.90
    floor.data.materials.append(fmat)

    # Place 4 static snapshots at frames 1, 9, 17, 25 along X
    frames = [1, 9, 17, 25]
    x_offsets = [-1.80, -0.60, 0.60, 1.80]
    temp_objs = [floor]

    halil_rig.animation_data_create()
    halil_rig.animation_data.action = bpy.data.actions["Walk"]

    for fnum, xpos in zip(frames, x_offsets):
        scene.frame_set(fnum)
        bpy.context.view_layer.update()
        deps = bpy.context.evaluated_depsgraph_get()
        eval_obj = halil_mesh.evaluated_get(deps)
        snap_mesh = bpy.data.meshes.new_from_object(eval_obj)
        snap_obj = bpy.data.objects.new(f"WalkSnap_{fnum}", snap_mesh)
        scene.collection.objects.link(snap_obj)
        snap_obj.matrix_world = eval_obj.matrix_world.copy()
        bpy.context.view_layer.update()
        # Shift Z so lowest world vertex rests cleanly on Z=0
        world_zs = [(snap_obj.matrix_world @ v.co).z for v in snap_mesh.vertices]
        min_z = min(world_zs, default=0.0)
        snap_obj.location.x += xpos
        snap_obj.location.z -= min_z
        # Turn slightly 3/4 to camera so stride is clearly visible
        snap_obj.rotation_euler = Euler((0.0, 0.0, math.radians(-38.0)), "XYZ")
        temp_objs.append(snap_obj)

    # Hide live rig/mesh only for this contact-sheet render
    halil_mesh.hide_render = True

    cam_d = bpy.data.cameras.new("ContactCam")
    cam_d.lens = 50.0
    cam = bpy.data.objects.new("ContactCam", cam_d)
    scene.collection.objects.link(cam)
    cam.location = Vector((0.0, -7.2, 2.45))
    cam.rotation_euler = (Vector((0.0, 0.0, 0.95)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    temp_objs.append(cam)

    setup_cycles(scene, width=1280, height=720, samples=32)
    out_png = os.path.join(OUT_DIR, "preview_halil_walk.png")
    scene.render.filepath = out_png
    bpy.ops.render.render(write_still=True)

    # Restore clean master state before saving .blend
    halil_mesh.hide_render = False
    for o in temp_objs:
        bpy.data.objects.remove(o, do_unlink=True)
    return out_png


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)

    # 1. Import Running.fbx solely for the 25-bone Mixamo rig and actions
    bpy.ops.import_scene.fbx(filepath=os.path.join(SRC_DIR, "Running.fbx"))
    halil_rig = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
    for o in [o for o in bpy.data.objects if o.type == "MESH"]:
        bpy.data.objects.remove(o, do_unlink=True)
    halil_rig.name = "Halil_Rig"
    load_mixamo_actions(halil_rig)
    halil_rig.animation_data_clear()
    clear_pose(halil_rig)
    set_arm_chain_tpose(halil_rig)

    # 2. Import crisp PBR-textured halil.glb mesh
    halil_mesh = import_clean_halil_mesh()

    # 3. Bind halil.glb in A-pose, lift arms to T-pose, and transfer to Halil_Rig
    bind_rig = build_apose_bind_rig(halil_rig)
    bpy.ops.object.select_all(action="DESELECT")
    halil_mesh.select_set(True)
    bind_rig.select_set(True)
    bpy.context.view_layer.objects.active = bind_rig
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")

    lift_mesh_arms_to_tpose(halil_mesh, bind_rig)
    bpy.data.objects.remove(bind_rig, do_unlink=True)
    clean_arm_and_torso_weights(halil_mesh)

    # 4. Attach clean Halil_Mesh to Halil_Rig
    halil_mesh.parent = halil_rig
    halil_mesh.matrix_parent_inverse = halil_rig.matrix_world.inverted()
    arm_mod = halil_mesh.modifiers.new("Armature", type="ARMATURE")
    arm_mod.object = halil_rig

    clear_unused_images()
    bpy.ops.file.pack_all()

    # 5. Render 4-frame walk cycle preview
    preview_png = create_walk_contact_sheet(bpy.context.scene, halil_rig, halil_mesh)

    # 6. Save master blend with Walk active
    halil_rig.animation_data_create()
    halil_rig.animation_data.action = bpy.data.actions["Walk"]
    bpy.context.scene.frame_set(9)
    master_blend = os.path.join(OUT_DIR, "halil_master.blend")
    bpy.ops.wm.save_as_mainfile(filepath=master_blend)
    print(f"SAVED_MASTER: {master_blend}")
    print(f"RENDERED_WALK_PREVIEW: {preview_png}")


if __name__ == "__main__":
    main()
