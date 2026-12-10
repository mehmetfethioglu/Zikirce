"""Builds assets/runner_3d/models/seljuk_medrese_hall.glb matching library concept 1:1."""

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from seljuk_blender_common import (  # noqa: E402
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
)
from seljuk_lightmap_baker import (  # noqa: E402
    add_area_light,
    add_point_light,
    bake_cycles_lightmap,
    pack_lightmap_uv2,
    set_bake_world,
)

OUT_DIR = Path(__file__).resolve().parents[2] / "assets" / "runner_3d"
OUT_PATH = str(OUT_DIR / "models" / "seljuk_medrese_hall.glb")
LIGHTMAP_PNG = str(OUT_DIR / "textures" / "_medrese_hall_lightmap.png")


def build_medrese_hall():
    root = make_empty("MedreseHall")
    stone_raw, trim_raw, relief_raw, walnut_raw, brass_raw, iron_raw, glass_raw, clerestory_raw = (
        [], [], [], [], [], [], [], []
    )

    # 1. Warm Limestone Floor & Woven Seljuk Kilim Runner Rug (y = 0)
    floor = box_obj("HallFloor", 7.2, 0.20, 11.5, (0, -0.10, 0.8), "MAT_LIMESTONE", bevel=0.0)
    apply_world_box_uv(floor, scale=2.2)
    stone_raw.append(floor)

    carpet = box_obj("HallCarpet", 2.15, 0.025, 4.90, (0, 0.012, 1.32), "MAT_CARPET", parent=root, bevel=0.008)
    apply_planar_uv(carpet, 2.15, 4.90)

    # 2. Cozy Narrower Vaulted Stone Hall (x = +-3.18m) & Recessed Back Wall (z = -2.62)
    stone_raw.append(box_obj("BackWall", 7.2, 8.6, 0.45, (0, 4.3, -2.62), "MAT_LIMESTONE"))
    stone_raw.append(box_obj("LeftWall", 0.50, 8.6, 11.5, (-3.28, 4.3, 1.2), "MAT_LIMESTONE"))
    stone_raw.append(box_obj("RightWall", 0.50, 8.6, 11.5, (3.28, 4.3, 1.2), "MAT_LIMESTONE"))
    stone_raw.append(box_obj("Ceiling", 7.2, 0.55, 11.5, (0, 8.2, 1.2), "MAT_LIMESTONE"))

    # Vaulted ceiling transverse ribs visibly framing top corners in 3/4 view
    vault_pts = pointed_arch_wall_pts(3.35, 8.40, 2.95, 4.95, 7.25, curve_steps=14)
    for vz in (-1.35, 0.65, 2.85):
        stone_raw.append(
            extrude_profile_obj(f"VaultRib{vz}", vault_pts, 0.42, (0, 0, vz), "MAT_LIMESTONE", bevel=0.03)
        )
    # Side wall horizontal cornice + baseboard uniting back wall with left/right walls
    for side in (-1, 1):
        trim_raw.append(box_obj(f"SideCornice{side}", 0.24, 0.24, 10.5, (side * 2.98, 5.14, 1.2), "MAT_TRIM_STONE"))
        trim_raw.append(box_obj(f"SideDado{side}", 0.22, 0.34, 10.5, (side * 2.98, 0.17, 1.2), "MAT_TRIM_STONE"))
    trim_raw.append(box_obj("BackCornice", 6.5, 0.26, 0.48, (0, 5.14, -1.72), "MAT_TRIM_STONE"))
    trim_raw.append(box_obj("BackDado", 6.5, 0.34, 0.42, (0, 0.17, -2.35), "MAT_TRIM_STONE"))

    # 3. Grand Recessed Pointed-Arch Stone Alcove (y = 2.88..4.68 completely clear above cabinet!)
    alcove_pts = pointed_arch_wall_pts(3.25, 5.12, 1.78, 2.88, 4.65, curve_steps=14)
    stone_raw.append(
        extrude_profile_obj("AlcoveWall", alcove_pts, 0.68, (0, 0, -1.98), "MAT_LIMESTONE", bevel=0.035)
    )
    # Carved geometric relief arch hood & spandrel frieze
    arch_hood_pts = pointed_arch_wall_pts(2.14, 5.04, 1.76, 2.88, 4.64, curve_steps=14)
    relief_raw.append(
        extrude_profile_obj("ArchReliefFrieze", arch_hood_pts, 0.14, (0, 0, -1.62), "MAT_STONE_RELIEF", bevel=0.025)
    )
    trim_raw.append(box_obj("FriezeTopBar", 4.46, 0.16, 0.24, (0, 5.04, -1.64), "MAT_TRIM_STONE"))

    for side in (-1, 1):
        stone_raw.append(box_obj(f"ArchPier{side}", 0.56, 5.05, 0.64, (side * 2.08, 2.52, -1.74), "MAT_LIMESTONE"))
        trim_raw.append(box_obj(f"PierBase{side}", 0.68, 0.34, 0.74, (side * 2.08, 0.17, -1.74), "MAT_TRIM_STONE"))
        trim_raw.append(box_obj(f"PierImpost{side}", 0.70, 0.20, 0.74, (side * 2.08, 2.88, -1.74), "MAT_TRIM_STONE"))
        trim_raw.append(box_obj(f"PierCap{side}", 0.72, 0.22, 0.74, (side * 2.08, 5.02, -1.74), "MAT_TRIM_STONE"))

        # Twin ornate wrought-iron brackets & pierced brass wall lanterns on front pier faces
        lx, ly, lz = side * 2.04, 3.62, -1.22
        iron_raw.append(box_obj(f"LanArm{side}", 0.06, 0.05, 0.28, (lx, ly + 0.36, lz - 0.14), "MAT_IRON", bevel=0.008))
        iron_raw.append(box_obj(f"LanScroll{side}", 0.04, 0.04, 0.24, (lx, ly + 0.24, lz - 0.14), "MAT_IRON", bevel=0.006, rot_t=(0.58, 0, 0)))
        iron_raw.append(cyl_obj(f"LanChain{side}", 0.014, 0.014, 0.18, 6, (lx, ly + 0.26, lz), "MAT_IRON", bevel=0.0))
        brass_raw.append(cyl_obj(f"LanCap{side}", 0.035, 0.16, 0.12, 8, (lx, ly + 0.14, lz), "MAT_BRASS", bevel=0.008))
        brass_raw.append(cyl_obj(f"LanBase{side}", 0.10, 0.04, 0.07, 8, (lx, ly - 0.16, lz), "MAT_BRASS", bevel=0.008))
        glass_raw.append(cyl_obj(f"LanGlass{side}", 0.11, 0.08, 0.22, 8, (lx, ly, lz), "MAT_LANTERN_GLASS", bevel=0.0))

    # 4. High Pointed-Arch Clerestory Window above cornice (y = 5.45..6.85)
    win_pts = pointed_arch_wall_pts(1.10, 1.75, 0.56, 0.78, 1.38, curve_steps=10)
    trim_raw.append(
        extrude_profile_obj("ClerestoryFrame", win_pts, 0.34, (0, 5.42, -1.80), "MAT_TRIM_STONE", bevel=0.03)
    )
    trim_raw.append(box_obj("ClerestorySill", 1.38, 0.12, 0.42, (0, 5.42, -1.78), "MAT_TRIM_STONE"))
    pane = box_obj("ClerestoryPane", 1.16, 1.44, 0.06, (0, 6.12, -1.94), "MAT_CLERESTORY", bevel=0.0)
    apply_planar_uv(pane, 1.16, 1.44, axis="FRONT")
    clerestory_raw.append(pane)

    # 5. Compact Cozy Dark Walnut Bookcase nested cleanly beneath the arch (y = 0..3.06m, z = -1.68)
    for sx in (-1.64, 1.64):
        walnut_raw.append(box_obj(f"CabSide{sx}", 0.16, 2.76, 0.58, (sx, 1.48, -1.66), "MAT_WALNUT"))
    walnut_raw.append(box_obj("CabBack", 3.24, 2.74, 0.08, (0, 1.48, -1.94), "MAT_WALNUT"))
    walnut_raw.append(box_obj("CabTop", 3.64, 0.22, 0.68, (0, 2.94, -1.64), "MAT_WALNUT"))
    walnut_raw.append(box_obj("CabPlinth", 3.56, 0.24, 0.66, (0, 0.12, -1.64), "MAT_WALNUT"))

    brass_raw.append(box_obj("CabTrimTop", 3.54, 0.05, 0.70, (0, 2.82, -1.63), "MAT_BRASS"))
    for sx in (-1, 1):
        # Top and bottom antique brass L-brackets
        brass_raw.append(box_obj(f"TopBrH{sx}", 0.28, 0.07, 0.08, (sx * 1.56, 2.78, -1.33), "MAT_BRASS", bevel=0.006))
        brass_raw.append(box_obj(f"TopBrV{sx}", 0.07, 0.28, 0.08, (sx * 1.66, 2.67, -1.33), "MAT_BRASS", bevel=0.006))
        brass_raw.append(box_obj(f"BotBrH{sx}", 0.28, 0.07, 0.08, (sx * 1.56, 0.28, -1.33), "MAT_BRASS", bevel=0.006))
        brass_raw.append(box_obj(f"BotBrV{sx}", 0.07, 0.28, 0.08, (sx * 1.66, 0.39, -1.33), "MAT_BRASS", bevel=0.006))

    for o in stone_raw + trim_raw:
        apply_world_box_uv(o, scale=2.1)
    for o in relief_raw:
        apply_world_box_uv(o, scale=1.15)
    for o in walnut_raw:
        apply_world_box_uv(o, scale=1.5)

    parts = [carpet]
    for grp in (stone_raw, trim_raw, relief_raw, walnut_raw, brass_raw, iron_raw, glass_raw, clerestory_raw):
        parts.extend(join_group_by_material(grp, root, "Hall"))
    return parts


def main():
    reset_scene()
    parts = build_medrese_hall()
    bake_vertex_ao(parts, samples=8, ao_floor=0.45, distance=2.6)
    bake_objs = pack_lightmap_uv2(parts, island_margin=0.015)

    set_bake_world((0.14, 0.18, 0.24), strength=0.35)
    lights = [
        add_area_light(
            "ClerestorySunPortal",
            (0.0, 6.08, -1.62),
            (-0.22, 1.35, 1.10),
            1.12,
            1.32,
            energy=260.0,
            color=(1.0, 0.85, 0.56),
            spread_deg=60.0,
        ),
        add_point_light("LanternL", (-2.04, 3.62, -1.10), energy=125.0, color=(1.0, 0.62, 0.22), radius=0.16),
        add_point_light("LanternR", (2.04, 3.62, -1.10), energy=125.0, color=(1.0, 0.62, 0.22), radius=0.16),
        add_area_light(
            "CourtyardBounce",
            (1.6, 3.6, 5.2),
            (0.0, 2.2, -1.6),
            3.2,
            2.8,
            energy=95.0,
            color=(0.86, 0.90, 0.98),
            spread_deg=110.0,
        ),
        add_point_light("AlcoveFill", (0.0, 2.1, -0.65), energy=18.0, color=(1.0, 0.78, 0.48), radius=0.35),
    ]
    bake_cycles_lightmap(bake_objs, LIGHTMAP_PNG, size=1024, samples=48, exposure=1.05, rolloff=0.35)
    for lgt in lights:
        import bpy

        bpy.data.objects.remove(lgt, do_unlink=True)
    export_glb(OUT_PATH)


if __name__ == "__main__":
    main()
