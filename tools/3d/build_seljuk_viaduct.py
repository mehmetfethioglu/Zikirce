"""Builds assets/runner_3d/models/seljuk_viaduct_kit.glb in Blender 4.2."""

import math
import sys
from pathlib import Path
import bmesh
from mathutils import Euler, Matrix

sys.path.insert(0, str(Path(__file__).resolve().parent))
from seljuk_blender_common import (  # noqa: E402
    _finalize_bmesh,
    apply_planar_uv,
    apply_world_box_uv,
    bake_vertex_ao,
    box_obj,
    cyl_obj,
    export_glb,
    extrude_profile_obj,
    join_group_by_material,
    make_empty,
    pointed_arch_wall_pts,
    reset_scene,
    t2b,
)

OUT_PATH = str(
    Path(__file__).resolve().parents[2] / "assets" / "runner_3d" / "models" / "seljuk_viaduct_kit.glb"
)


def make_curved_revolve(name, profile_rz, segs, pos, mat_name, parent):
    """Revolves a (radius, y_up) profile around vertical Y axis to build smooth domes/trees."""
    bm = bmesh.new()
    rings = []
    for r, y in profile_rz:
        if r <= 1e-4:
            v = bm.verts.new(t2b(pos[0], pos[1] + y, pos[2]))
            rings.append([v])
        else:
            ring = []
            for s in range(segs):
                a = (s / segs) * math.pi * 2.0
                ring.append(
                    bm.verts.new(
                        t2b(pos[0] + math.cos(a) * r, pos[1] + y, pos[2] + math.sin(a) * r)
                    )
                )
            rings.append(ring)

    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        if len(r0) == 1 and len(r1) > 1:
            apex = r0[0]
            for s in range(segs):
                bm.faces.new([apex, r1[(s + 1) % segs], r1[s]])
        elif len(r1) == 1 and len(r0) > 1:
            apex = r1[0]
            for s in range(segs):
                bm.faces.new([r0[s], r0[(s + 1) % segs], apex])
        elif len(r0) > 1 and len(r1) > 1:
            for s in range(segs):
                sn = (s + 1) % segs
                bm.faces.new([r0[s], r0[sn], r1[sn], r1[s]])

    return _finalize_bmesh(name, bm, mat_name, parent=parent, bevel_w=0.0)


def make_merlon_obj(name, pos, mat_name, parent):
    """Creates a beveled trapezoidal Anatolian parapet battlement."""
    pts = [(-0.42, 0.0), (-0.42, 0.24), (-0.24, 0.54), (0.24, 0.54), (0.42, 0.24), (0.42, 0.0)]
    return extrude_profile_obj(name, pts, 0.44, pos, mat_name, parent=parent, bevel=0.02, rot_y=math.pi * 0.5)


def build_viaduct_segment():
    root = make_empty("ViaductSeg")
    parts = []

    # 1. Road deck (-3.45..+3.45 X, 10.2m Z) with exact planar 3-lane road UVs
    road = box_obj("Road", 6.90, 0.72, 10.18, (0.0, -0.36, 0.0), "MAT_ROAD", parent=root, bevel=0.0)
    apply_planar_uv(road, 6.90, 10.18, axis="ROAD")
    parts.append(road)

    stone_raw = []
    trim_raw = []
    turq_raw = []
    iron_raw = []
    brass_raw = []
    glass_raw = []

    # Under-viaduct piers & curved support edge slabs
    for side in (-1, 1):
        trim_raw.append(box_obj(f"Curb{side}", 0.34, 0.32, 10.18, (side * 3.56, 0.14, 0.0), "MAT_TRIM_STONE"))
        stone_raw.append(box_obj(f"UnderPier{side}", 0.92, 9.2, 1.55, (side * 3.40, -4.95, 0.0), "MAT_LIMESTONE"))
        stone_raw.append(box_obj(f"UnderBeam{side}", 0.72, 1.10, 10.18, (side * 3.40, -0.88, 0.0), "MAT_LIMESTONE"))

    # Left Seljuk Pointed-Arch Arcade (two 5m bays per 10m segment!)
    bay_pts = pointed_arch_wall_pts(2.54, 5.25, 1.66, 2.15, 4.35, curve_steps=10)
    for bz in (-2.50, 2.50):
        bay = extrude_profile_obj(
            f"LeftBay{bz}", bay_pts, 0.86, (-3.96, 0.0, bz), "MAT_LIMESTONE", bevel=0.03, rot_y=math.pi * 0.5
        )
        stone_raw.append(bay)
        # Carved rosette star medallion on arcade spandrel
        med = cyl_obj(f"Rosette{bz}", 0.34, 0.34, 0.14, 8, (-3.48, 4.62, bz), "MAT_TURQUOISE_TILE", rot_t=(0, 0, math.pi * 0.5))
        turq_raw.append(med)
        # Inner bevel pier plinth & impost capital
        for pz in (bz - 2.10, bz + 2.10):
            trim_raw.append(box_obj(f"Plinth{pz}", 1.04, 0.42, 0.88, (-3.92, 0.21, pz), "MAT_TRIM_STONE"))
            trim_raw.append(box_obj(f"Cap{pz}", 1.04, 0.24, 0.86, (-3.92, 2.18, pz), "MAT_TRIM_STONE"))

    # Arcade roof cornice + stepped dentil blocks + low coping
    trim_raw.append(box_obj("LeftCornice", 1.12, 0.32, 10.18, (-3.90, 5.38, 0.0), "MAT_TRIM_STONE"))
    stone_raw.append(box_obj("LeftAttic", 0.96, 0.44, 10.18, (-3.92, 5.76, 0.0), "MAT_LIMESTONE"))
    for mz in (-4.0, -2.0, 0.0, 2.0, 4.0):
        trim_raw.append(box_obj(f"LeftMerlon{mz}", 0.46, 0.30, 0.78, (-3.72, 6.12, mz), "MAT_TRIM_STONE"))

    # Sculpted wrought-iron bracket + hexagonal brass hanging lantern at z = 0 pier
    iron_raw.append(box_obj("ArmH", 0.56, 0.06, 0.06, (-3.28, 2.94, 0.0), "MAT_IRON", bevel=0.01))
    iron_raw.append(box_obj("ArmBrace", 0.44, 0.05, 0.05, (-3.36, 2.78, 0.0), "MAT_IRON", bevel=0.01, rot_t=(0, 0, 0.58)))
    iron_raw.append(cyl_obj("Chain", 0.02, 0.02, 0.26, 6, (-3.04, 2.81, 0.0), "MAT_IRON", bevel=0.0))
    brass_raw.append(cyl_obj("LanCap", 0.04, 0.23, 0.18, 6, (-3.04, 2.66, 0.0), "MAT_BRASS", bevel=0.01))
    brass_raw.append(cyl_obj("LanBase", 0.14, 0.06, 0.10, 6, (-3.04, 2.24, 0.0), "MAT_BRASS", bevel=0.01))
    glass_raw.append(cyl_obj("LanGlass", 0.16, 0.12, 0.32, 6, (-3.04, 2.44, 0.0), "MAT_LANTERN_GLASS", bevel=0.0))

    # Right low limestone parapet + sculpted trapezoidal battlements
    stone_raw.append(box_obj("RightWall", 0.52, 0.72, 10.18, (3.62, 0.36, 0.0), "MAT_LIMESTONE"))
    trim_raw.append(box_obj("RightCap", 0.62, 0.14, 10.18, (3.62, 0.78, 0.0), "MAT_TRIM_STONE"))
    for mz in (-4.1, -2.5, -0.9, 0.9, 2.5, 4.1):
        trim_raw.append(make_merlon_obj(f"RightMerlon{mz}", (3.62, 0.84, mz), "MAT_TRIM_STONE", None))

    for o in stone_raw + trim_raw + turq_raw:
        apply_world_box_uv(o, scale=2.4)

    parts.extend(join_group_by_material(stone_raw, root, "Viaduct"))
    parts.extend(join_group_by_material(trim_raw, root, "Viaduct"))
    parts.extend(join_group_by_material(turq_raw, root, "Viaduct"))
    parts.extend(join_group_by_material(iron_raw, root, "Viaduct"))
    parts.extend(join_group_by_material(brass_raw, root, "Viaduct"))
    parts.extend(join_group_by_material(glass_raw, root, "Viaduct"))
    return parts


def build_harran_backdrop():
    root = make_empty("HarranBackdrop")
    dome_raw = []
    cypress_raw = []

    # Curved Harran beehive domes atop chamfered mudbrick courtyard houses (y = -2.6 floor)
    beehive_profile = [
        (0.0, 4.6),
        (0.55, 4.1),
        (1.05, 3.1),
        (1.48, 1.8),
        (1.72, 0.5),
        (1.75, 0.0),
    ]
    harran_clusters = [
        (19.5, -2.6, -2.2, 1.0),
        (23.0, -2.6, 1.4, 1.25),
        (16.8, -2.6, 2.6, 0.85),
        (26.5, -2.6, -1.0, 1.40),
        (-22.0, -2.6, 0.5, 1.35),
    ]
    for idx, (cx, cy, cz, sc) in enumerate(harran_clusters):
        house = box_obj(f"House{idx}", 3.9 * sc, 2.1 * sc, 3.6 * sc, (cx, cy + 1.05 * sc, cz), "MAT_HARRAN_DOME", bevel=0.08)
        scaled_prof = [(r * sc, y * sc) for (r, y) in beehive_profile]
        dome = make_curved_revolve(f"Beehive{idx}", scaled_prof, 10, (cx, cy + 2.05 * sc, cz), "MAT_HARRAN_DOME", None)
        dome_raw.extend([house, dome])

    # Soft rounded teardrop cypress silhouettes (no spiky triangles!)
    cypress_profile = [
        (0.0, 6.2),
        (0.28, 5.1),
        (0.56, 3.6),
        (0.68, 2.1),
        (0.52, 0.9),
        (0.20, 0.3),
        (0.18, 0.0),
    ]
    tree_spots = [
        (13.2, -2.6, -3.2, 1.05),
        (15.4, -2.6, 3.4, 1.25),
        (20.8, -2.6, 4.0, 0.95),
        (-16.5, -2.6, -1.8, 1.15),
    ]
    for idx, (tx, ty, tz, sc) in enumerate(tree_spots):
        scaled_tree = [(r * sc, y * sc) for (r, y) in cypress_profile]
        cypress_raw.append(make_curved_revolve(f"Cypress{idx}", scaled_tree, 8, (tx, ty, tz), "MAT_CYPRESS", None))

    for o in dome_raw:
        apply_world_box_uv(o, scale=2.6)

    parts = []
    parts.extend(join_group_by_material(dome_raw, root, "Harran"))
    parts.extend(join_group_by_material(cypress_raw, root, "Harran"))
    return parts


def main():
    reset_scene()
    viaduct_parts = build_viaduct_segment()
    harran_parts = build_harran_backdrop()
    bake_vertex_ao(viaduct_parts, samples=12, ao_floor=0.60, distance=1.8)
    bake_vertex_ao(harran_parts, samples=8, ao_floor=0.64, distance=2.2)
    export_glb(OUT_PATH)


if __name__ == "__main__":
    main()
