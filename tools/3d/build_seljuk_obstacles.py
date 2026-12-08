"""Builds assets/runner_3d/models/seljuk_obstacles_kit.glb matching concept sheet 1:1."""

import math
import sys
from pathlib import Path
import bmesh
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from seljuk_blender_common import (  # noqa: E402
    _finalize_bmesh,
    apply_world_box_uv,
    bake_vertex_ao,
    box_obj,
    cyl_obj,
    export_glb,
    join_group_by_material,
    make_empty,
    reset_scene,
    t2b,
)

OUT_PATH = str(
    Path(__file__).resolve().parents[2] / "assets" / "runner_3d" / "models" / "seljuk_obstacles_kit.glb"
)


def make_brazier(prefix, x, z, parent, iron_raw, copper_raw):
    # Tripod legs
    for i in range(3):
        ang = (i / 3.0) * math.pi * 2.0
        iron_raw.append(
            cyl_obj(
                f"{prefix}Leg{i}",
                0.025,
                0.022,
                0.34,
                6,
                (x + math.cos(ang) * 0.11, 0.16, z + math.sin(ang) * 0.11),
                "MAT_IRON",
                bevel=0.0,
                rot_t=(math.sin(ang) * 0.25, 0, -math.cos(ang) * 0.25),
            )
        )
    # Hammered copper bowl
    copper_raw.append(cyl_obj(f"{prefix}Bowl", 0.21, 0.11, 0.20, 10, (x, 0.34, z), "MAT_COPPER", bevel=0.01))
    copper_raw.append(cyl_obj(f"{prefix}Rim", 0.23, 0.23, 0.04, 10, (x, 0.44, z), "MAT_COPPER", bevel=0.008))


def build_low_barrier():
    root = make_empty("ObstacleLowBarrier")
    stone_raw, trim_raw, turq_raw, iron_raw, copper_raw = [], [], [], [], []

    # Stepped carved balustrade plinth & side piers
    trim_raw.append(box_obj("Base", 1.38, 0.16, 0.48, (0, 0.08, 0), "MAT_TRIM_STONE"))
    for sx in (-0.54, 0.54):
        stone_raw.append(box_obj(f"Pier{sx}", 0.26, 0.62, 0.44, (sx, 0.39, 0), "MAT_LIMESTONE"))
        trim_raw.append(box_obj(f"PierCap{sx}", 0.32, 0.10, 0.50, (sx, 0.74, 0), "MAT_TRIM_STONE"))

    # Lower carved panel + 3 turned stone balusters + top rail (clear jump height <= 0.78m)
    stone_raw.append(box_obj("Panel", 0.90, 0.24, 0.32, (0, 0.28, 0), "MAT_LIMESTONE"))
    turq_raw.append(box_obj("Inlay", 0.76, 0.12, 0.34, (0, 0.28, 0), "MAT_TURQUOISE_TILE", bevel=0.006))
    for bx in (-0.26, 0.0, 0.26):
        stone_raw.append(cyl_obj(f"BalFoot{bx}", 0.085, 0.095, 0.08, 8, (bx, 0.44, 0), "MAT_LIMESTONE"))
        stone_raw.append(cyl_obj(f"BalMid{bx}", 0.055, 0.085, 0.18, 8, (bx, 0.54, 0), "MAT_LIMESTONE"))
    trim_raw.append(box_obj("TopRail", 1.30, 0.13, 0.44, (0, 0.70, 0), "MAT_TRIM_STONE"))

    make_brazier("LeftBraz", -0.76, 0.08, root, iron_raw, copper_raw)
    make_brazier("RightBraz", 0.76, 0.08, root, iron_raw, copper_raw)

    for o in stone_raw + trim_raw + turq_raw:
        apply_world_box_uv(o, scale=1.4)

    parts = []
    for grp in (stone_raw, trim_raw, turq_raw, iron_raw, copper_raw):
        parts.extend(join_group_by_material(grp, root, "LowBar"))
    return parts


def build_tall_pillar():
    root = make_empty("ObstacleTallPillar")
    stone_raw, trim_raw, turq_raw, brass_raw = [], [], [], []

    # 2-step octagonal stone plinth
    trim_raw.append(cyl_obj("Plinth1", 0.62, 0.66, 0.24, 8, (0, 0.12, 0), "MAT_TRIM_STONE"))
    stone_raw.append(cyl_obj("Plinth2", 0.50, 0.56, 0.18, 8, (0, 0.33, 0), "MAT_LIMESTONE"))
    # Beveled octagonal column shaft
    stone_raw.append(cyl_obj("Shaft", 0.37, 0.43, 2.30, 8, (0, 1.56, 0), "MAT_LIMESTONE"))

    # Crisp square-UV turquoise tile collar band + twin studded brass rings
    turq_raw.append(cyl_obj("TurqCollar", 0.415, 0.425, 0.72, 8, (0, 1.62, 0), "MAT_TURQUOISE_TILE", bevel=0.008))
    brass_raw.append(cyl_obj("BrassBot", 0.45, 0.45, 0.08, 8, (0, 1.24, 0), "MAT_BRASS", bevel=0.01))
    brass_raw.append(cyl_obj("BrassTop", 0.45, 0.45, 0.08, 8, (0, 2.00, 0), "MAT_BRASS", bevel=0.01))

    # 3-tier sculpted faceted geometric muqarnas capital + abacus crown
    tiers = [(2.66, 0.30, 6, 0.16), (2.86, 0.37, 8, 0.14), (3.04, 0.42, 10, 0.12)]
    for ti, (ty, trad, count, cell_r) in enumerate(tiers):
        for k in range(count):
            ang = (k / count) * math.pi * 2.0 + (ti * math.pi / count)
            stone_raw.append(
                cyl_obj(
                    f"Muq{ti}_{k}",
                    cell_r * 1.15,
                    cell_r * 0.70,
                    0.26,
                    6,
                    (math.sin(ang) * trad, ty, math.cos(ang) * trad),
                    "MAT_LIMESTONE",
                    bevel=0.01,
                )
            )
    trim_raw.append(cyl_obj("Abacus", 0.62, 0.54, 0.24, 8, (0, 3.24, 0), "MAT_TRIM_STONE"))

    for o in stone_raw + trim_raw + turq_raw:
        apply_world_box_uv(o, scale=1.35)

    parts = []
    for grp in (stone_raw, trim_raw, turq_raw, brass_raw):
        parts.extend(join_group_by_material(grp, root, "Pillar"))
    return parts


def make_swagged_cloth(parent):
    """Creates a smooth curved saffron-terracotta woven swag valance (>= 1.68m height)."""
    bm = bmesh.new()
    segs_x = 12
    segs_y = 4
    grid = []
    for iy in range(segs_y):
        v_frac = iy / (segs_y - 1)
        row = []
        for ix in range(segs_x):
            u_frac = ix / (segs_x - 1)
            x = -0.58 + u_frac * 1.16
            sag = math.sin(u_frac * math.pi) * 0.24 * v_frac
            y = 2.06 - v_frac * 0.20 - sag
            z_bulge = math.sin(u_frac * math.pi) * 0.10 * v_frac
            row.append(bm.verts.new(t2b(x, y, 0.14 + z_bulge)))
        grid.append(row)

    uv_layer = bm.loops.layers.uv.verify()
    for iy in range(segs_y - 1):
        for ix in range(segs_x - 1):
            f = bm.faces.new([grid[iy][ix], grid[iy][ix + 1], grid[iy + 1][ix + 1], grid[iy + 1][ix]])
            uvs = [
                (ix / (segs_x - 1) * 2.0, iy / (segs_y - 1)),
                ((ix + 1) / (segs_x - 1) * 2.0, iy / (segs_y - 1)),
                ((ix + 1) / (segs_x - 1) * 2.0, (iy + 1) / (segs_y - 1)),
                (ix / (segs_x - 1) * 2.0, (iy + 1) / (segs_y - 1)),
            ]
            for loop, uv in zip(f.loops, uvs):
                loop[uv_layer].uv = uv

    # Give valance thickness so both front & back look sculpted
    res = bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.04)
    _ = res
    return _finalize_bmesh("SwagValance", bm, "MAT_AWNING", parent=parent, bevel_w=0.0)


def build_bazaar_awning():
    root = make_empty("ObstacleBazaarAwning")
    stone_raw, trim_raw, walnut_raw, brass_raw, glass_raw, awning_raw = [], [], [], [], [], []

    for side in (-1, 1):
        sx = side * 0.66
        trim_raw.append(box_obj(f"PostBase{side}", 0.36, 0.24, 0.38, (sx, 0.12, 0), "MAT_TRIM_STONE"))
        stone_raw.append(box_obj(f"Post{side}", 0.22, 2.08, 0.24, (sx, 1.24, 0), "MAT_LIMESTONE"))
        trim_raw.append(box_obj(f"PostCap{side}", 0.30, 0.16, 0.30, (sx, 2.34, 0), "MAT_TRIM_STONE"))
        # Diagonal timber corbel bracket tucked at corner
        walnut_raw.append(box_obj(f"Corbel{side}", 0.32, 0.14, 0.18, (sx - side * 0.18, 1.98, 0), "MAT_WALNUT", rot_t=(0, 0, side * 0.62)))
        # Side drape tails
        tail = box_obj(f"SideTail{side}", 0.08, 0.56, 0.28, (side * 0.54, 1.82, 0.08), "MAT_AWNING", bevel=0.01, rot_t=(0, 0, side * -0.14))
        apply_world_box_uv(tail, scale=0.65)
        awning_raw.append(tail)

    # Carved dark walnut crossbeam at y = 2.18m (clean slide clearance y = 0..1.92m preserved!)
    walnut_raw.append(box_obj("LintelBeam", 1.76, 0.24, 0.30, (0, 2.20, 0), "MAT_WALNUT"))
    walnut_raw.append(box_obj("LintelCrest", 1.54, 0.10, 0.34, (0, 2.36, 0), "MAT_WALNUT"))

    swag = make_swagged_cloth(None)
    awning_raw.append(swag)

    # Twin sculpted pierced hanging brass oil lanterns at x = +-0.32m
    for lx in (-0.32, 0.32):
        brass_raw.append(cyl_obj(f"LanCord{lx}", 0.015, 0.015, 0.28, 6, (lx, 1.98, 0), "MAT_BRASS", bevel=0.0))
        brass_raw.append(cyl_obj(f"LanTop{lx}", 0.03, 0.12, 0.09, 6, (lx, 1.84, 0), "MAT_BRASS", bevel=0.008))
        brass_raw.append(cyl_obj(f"LanBot{lx}", 0.08, 0.03, 0.07, 6, (lx, 1.62, 0), "MAT_BRASS", bevel=0.008))
        glass_raw.append(cyl_obj(f"LanGlass{lx}", 0.085, 0.065, 0.18, 6, (lx, 1.73, 0), "MAT_LANTERN_GLASS", bevel=0.0))

    for o in stone_raw + trim_raw + walnut_raw:
        apply_world_box_uv(o, scale=1.4)

    parts = []
    for grp in (stone_raw, trim_raw, walnut_raw, awning_raw, brass_raw, glass_raw):
        parts.extend(join_group_by_material(grp, root, "Awning"))
    return parts


def main():
    reset_scene()
    low_parts = build_low_barrier()
    pillar_parts = build_tall_pillar()
    awning_parts = build_bazaar_awning()
    # Separate obstacles cleanly during Cycles AO bake so they don't shadow each other
    import bpy
    bpy.data.objects["ObstacleLowBarrier"].location.x = -6.0
    bpy.data.objects["ObstacleBazaarAwning"].location.x = 6.0
    bpy.context.view_layer.update()
    bake_vertex_ao(low_parts + pillar_parts + awning_parts, samples=12, ao_floor=0.54, distance=1.8)
    bpy.data.objects["ObstacleLowBarrier"].location.x = 0.0
    bpy.data.objects["ObstacleBazaarAwning"].location.x = 0.0
    export_glb(OUT_PATH)


if __name__ == "__main__":
    main()
