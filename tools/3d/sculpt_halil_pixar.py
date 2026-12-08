"""Blender 4.2 pipeline: replaces Halil's Hunyuan3D head and hands with
symmetrical 3D Pixar-sculpted geometry (glossy 3D eyeballs, eyelids, brows,
ears, hair, Ottoman turban, gold-trimmed collar, 5-fingered hands), cleans
broken Mixamo hand rotations, and exports assets/runner_3d/models/halil.glb.

Usage:
  blender --background --python tools/3d/sculpt_halil_pixar.py
"""

import os
import sys
import bmesh
import bpy

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, '..', '..'))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from pixar_head_builder import build_pixar_head_assembly  # noqa: E402
from pixar_hand_builder import build_pixar_hands_assembly, clean_hand_and_head_animations  # noqa: E402

DEFAULT_SRC = os.path.join(
    os.path.expanduser('~'),
    '.gemini', 'antigravity', 'brain', '4c91d7ff-08eb-45ec-af5a-1891efb6b04b',
    'scratch', 'halil_orig.glb',
)
DEFAULT_DST = os.path.join(REPO_ROOT, 'assets', 'runner_3d', 'models', 'halil.glb')


def _delete_old_head_and_hands(bm: bmesh.types.BMesh, mesh_obj: bpy.types.Object, arm_obj: bpy.types.Object):
    mw = mesh_obj.matrix_world
    l_fa = arm_obj.matrix_world @ arm_obj.data.bones['mixamorig:LeftForeArm'].head_local
    l_ha = arm_obj.matrix_world @ arm_obj.data.bones['mixamorig:LeftHand'].head_local
    r_fa = arm_obj.matrix_world @ arm_obj.data.bones['mixamorig:RightForeArm'].head_local
    r_ha = arm_obj.matrix_world @ arm_obj.data.bones['mixamorig:RightHand'].head_local

    def _is_old_hand(p) -> bool:
        for fa, ha in ((l_fa, l_ha), (r_fa, r_ha)):
            axis = ha - fa
            dist = axis.length
            d = axis / dist
            rel = p - fa
            if rel.length < 0.65:
                proj = rel.dot(d)
                perp = (rel - d * proj).length
                if proj >= dist * 0.90 and perp < 0.22:
                    return True
        return False

    to_del = []
    for f in bm.faces:
        c = mw @ f.calc_center_median()
        if (c.z > 1.186 and abs(c.x) < 0.145) or (c.z > 1.225 and abs(c.x) < 0.28) or _is_old_hand(c):
            to_del.append(f)

    if to_del:
        bmesh.ops.delete(bm, geom=to_del, context='FACES')
    loose = [v for v in bm.verts if not v.link_faces]
    if loose:
        bmesh.ops.delete(bm, geom=loose, context='VERTS')


def _compute_weights(world_pt, role: str, vg_map: dict[str, int]) -> list[tuple[int, float]]:
    if role == 'head':
        return [(vg_map['mixamorig:Head'], 1.0)]
    if role == 'head_neck':
        if world_pt.z >= 1.275:
            return [(vg_map['mixamorig:Head'], 1.0)]
        t = max(0.0, min(1.0, (world_pt.z - 1.195) / (1.275 - 1.195)))
        return [(vg_map['mixamorig:Head'], t), (vg_map['mixamorig:Neck'], 1.0 - t)]
    if role == 'collar':
        t_neck = max(0.0, min(1.0, (world_pt.z - 1.185) / 0.060)) * 0.45
        return [(vg_map['mixamorig:Neck'], t_neck), (vg_map['mixamorig:Spine2'], 1.0 - t_neck)]
    if role == 'hand_left':
        return [(vg_map['mixamorig:LeftHand'], 1.0)]
    if role == 'hand_right':
        return [(vg_map['mixamorig:RightHand'], 1.0)]
    if role == 'cuff_left':
        return [(vg_map['mixamorig:LeftForeArm'], 1.0)]
    if role == 'cuff_right':
        return [(vg_map['mixamorig:RightForeArm'], 1.0)]
    return [(vg_map['mixamorig:Head'], 1.0)]


def _append_part_to_mesh(
    bm_dst: bmesh.types.BMesh,
    mesh_obj: bpy.types.Object,
    bm_part: bmesh.types.BMesh,
    mat_idx: int,
    role: str,
    vg_map: dict[str, int],
):
    inv_mw = mesh_obj.matrix_world.inverted()
    deform = bm_dst.verts.layers.deform.verify()
    uv_dst = bm_dst.loops.layers.uv.verify()
    uv_src = bm_part.loops.layers.uv.active

    vmap = {}
    for v in bm_part.verts:
        wpt = v.co
        nv = bm_dst.verts.new(inv_mw @ wpt)
        for vg_idx, w in _compute_weights(wpt, role, vg_map):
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


def main():
    src = os.environ.get('CUHELA_HALIL_SRC', DEFAULT_SRC)
    dst = os.environ.get('CUHELA_HALIL_DST', DEFAULT_DST)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)

    # Remove unused stray helper icosphere if present
    for o in list(bpy.context.scene.objects):
        if o.type == 'MESH' and o.name == 'Icosphere':
            bpy.data.objects.remove(o, do_unlink=True)

    arm = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
    mesh_obj = next(o for o in bpy.context.scene.objects if o.type == 'MESH')

    # Reduce existing body albedo slightly in scale/detail? Keep intact 1024x1024, strip roughness map noise
    if mesh_obj.data.materials:
        body_mat = mesh_obj.data.materials[0]
        body_mat.name = 'Halil_Mat_Body'
        if body_mat.use_nodes:
            bsdf = next((n for n in body_mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None)
            if bsdf:
                for inp_name in ('Roughness', 'Metallic'):
                    for lnk in list(bsdf.inputs[inp_name].links):
                        body_mat.node_tree.links.remove(lnk)
                bsdf.inputs['Roughness'].default_value = 0.85
                bsdf.inputs['Metallic'].default_value = 0.0

    vg_map = {vg.name: vg.index for vg in mesh_obj.vertex_groups}

    bm = bmesh.new()
    bm.from_mesh(mesh_obj.data)
    _delete_old_head_and_hands(bm, mesh_obj, arm)

    head_parts = build_pixar_head_assembly()
    hand_parts = build_pixar_hands_assembly(arm)
    all_parts = head_parts + hand_parts

    mat_slot_map: dict[str, int] = {}
    for _, bm_part, mat, role in all_parts:
        if mat.name not in mat_slot_map:
            mesh_obj.data.materials.append(mat)
            mat_slot_map[mat.name] = len(mesh_obj.data.materials) - 1
        _append_part_to_mesh(bm, mesh_obj, bm_part, mat_slot_map[mat.name], role, vg_map)
        bm_part.free()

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
        filepath=dst,
        use_selection=True,
        export_format='GLB',
        export_animations=True,
        export_animation_mode='NLA_TRACKS',
        export_image_format='JPEG',
        export_image_quality=92,
    )
    print(f'EXPORTED {dst}: {os.path.getsize(dst)} bytes, mats={len(mesh_obj.data.materials)}, verts={len(mesh_obj.data.vertices)}')


if __name__ == '__main__':
    main()
