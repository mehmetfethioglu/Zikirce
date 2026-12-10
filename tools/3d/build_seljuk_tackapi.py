"""Builds assets/runner_3d/models/seljuk_tackapi_gate.glb matching concept hero gate."""

import math
import sys
from pathlib import Path
import bmesh

sys.path.insert(0, str(Path(__file__).resolve().parent))
from seljuk_blender_common import (  # noqa: E402
    _finalize_bmesh,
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
from seljuk_lightmap_baker import (  # noqa: E402
    add_area_light,
    add_point_light,
    add_sun_light,
    bake_cycles_lightmap,
    pack_lightmap_uv2,
    set_bake_world,
)

OUT_DIR = Path(__file__).resolve().parents[2] / "assets" / "runner_3d"
OUT_PATH = str(OUT_DIR / "models" / "seljuk_tackapi_gate.glb")
LIGHTMAP_PNG = str(OUT_DIR / "textures" / "_tackapi_gate_lightmap.png")


def make_ribbed_dome(name, radius, segs, pos, mat_name, parent):
    """Builds a smooth pointed Seljuk onion-hemisphere dome with subtle vertical ribs."""
    bm = bmesh.new()
    rings = 10
    ring_verts = []
    for r_i in range(1, rings + 1):
        phi = (r_i / rings) * (math.pi * 0.56)
        rr = math.sin(phi) * radius
        yy = math.cos(phi) * radius * 1.06
        row = []
        for s in range(segs):
            ang = (s / segs) * math.pi * 2.0
            rib = 1.0 + (0.04 if s % 2 == 0 else 0.0) * math.sin(phi)
            row.append(
                bm.verts.new(
                    t2b(pos[0] + math.cos(ang) * rr * rib, pos[1] + yy, pos[2] + math.sin(ang) * rr * rib)
                )
            )
        ring_verts.append(row)

    top_vert = bm.verts.new(t2b(pos[0], pos[1] + radius * 1.12, pos[2]))
    for s in range(segs):
        sn = (s + 1) % segs
        bm.faces.new([top_vert, ring_verts[0][sn], ring_verts[0][s]])

    for r_i in range(len(ring_verts) - 1):
        r0, r1 = ring_verts[r_i], ring_verts[r_i + 1]
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new([r0[s], r0[sn], r1[sn], r1[s]])

    return _finalize_bmesh(name, bm, mat_name, parent=parent, bevel_w=0.0)


def build_tackapi_gate():
    root = make_empty("TackapiGate")
    stone_raw, trim_raw, turq_raw, dome_raw, brass_raw, glass_raw, walnut_raw, iron_raw = (
        [], [], [], [], [], [], [], []
    )

    # Tier 1: Outer Pishtaq beveled ashlar portal (9.4m W x 8.5m H x 2.1m D)
    outer_pts = pointed_arch_wall_pts(4.70, 8.50, 2.55, 3.40, 6.65, curve_steps=14)
    stone_raw.append(
        extrude_profile_obj("OuterPishtaq", outer_pts, 2.10, (0, 0, 0), "MAT_LIMESTONE", bevel=0.04)
    )

    # Flanking lower side wings with blind arch reliefs & side ribbed domes
    blind_pts = pointed_arch_wall_pts(2.45, 5.85, 1.15, 2.25, 3.65, curve_steps=10)
    for side in (-1, 1):
        wx = side * 7.05
        stone_raw.append(
            extrude_profile_obj(f"WingWall{side}", blind_pts, 1.95, (wx, 0, -0.45), "MAT_LIMESTONE", bevel=0.03)
        )
        stone_raw.append(box_obj(f"WingBack{side}", 2.6, 4.1, 0.9, (wx, 2.05, -0.90), "MAT_LIMESTONE"))
        trim_raw.append(box_obj(f"WingCornice{side}", 5.3, 0.34, 2.30, (wx, 6.02, -0.45), "MAT_TRIM_STONE"))
        trim_raw.append(box_obj(f"WingBase{side}", 5.4, 0.40, 2.40, (wx, 0.20, -0.45), "MAT_TRIM_STONE"))
        trim_raw.append(cyl_obj(f"WingDrum{side}", 1.38, 1.44, 0.44, 12, (wx, 6.40, -0.45), "MAT_TRIM_STONE"))
        dome_raw.append(make_ribbed_dome(f"WingDome{side}", 1.32, 24, (wx, 6.42, -0.45), "MAT_TURQUOISE_DOME", None))
        brass_raw.append(cyl_obj(f"WingAlem{side}", 0.04, 0.12, 0.50, 8, (wx, 8.02, -0.45), "MAT_BRASS"))

        # Fluted outer corner colonnettes & inner eyvan colonnettes
        stone_raw.append(cyl_obj(f"OuterCol{side}", 0.28, 0.32, 6.85, 12, (side * 4.55, 3.65, 1.06), "MAT_LIMESTONE"))
        trim_raw.append(box_obj(f"OuterColBase{side}", 0.78, 0.50, 0.78, (side * 4.55, 0.25, 1.06), "MAT_TRIM_STONE"))
        trim_raw.append(cyl_obj(f"OuterColCap{side}", 0.42, 0.28, 0.48, 8, (side * 4.55, 7.26, 1.06), "MAT_TRIM_STONE"))

        # Uniform non-stretched square turquoise Seljuk tile border
        turq_raw.append(box_obj(f"TileSide{side}", 0.56, 7.20, 0.16, (side * 3.82, 3.85, 1.08), "MAT_TURQUOISE_TILE", bevel=0.015))
        trim_raw.append(box_obj(f"TileTrim{side}", 0.74, 7.32, 0.12, (side * 3.82, 3.85, 1.03), "MAT_TRIM_STONE"))

        stone_raw.append(cyl_obj(f"InnerCol{side}", 0.20, 0.23, 3.35, 10, (side * 2.38, 1.84, 0.74), "MAT_LIMESTONE"))
        trim_raw.append(box_obj(f"InnerBase{side}", 0.54, 0.32, 0.54, (side * 2.38, 0.16, 0.74), "MAT_TRIM_STONE"))
        trim_raw.append(cyl_obj(f"InnerCap{side}", 0.32, 0.20, 0.34, 8, (side * 2.38, 3.66, 0.74), "MAT_TRIM_STONE"))

        # Flanking wrought-iron wall brackets + pierced brass lanterns
        lx, ly, lz = side * 2.88, 4.25, 1.24
        iron_raw.append(box_obj(f"LanArm{side}", 0.48, 0.07, 0.07, (lx - side * 0.20, ly + 0.26, lz), "MAT_IRON", bevel=0.01))
        brass_raw.append(cyl_obj(f"LanCap{side}", 0.04, 0.22, 0.18, 6, (lx, ly + 0.20, lz), "MAT_BRASS", bevel=0.008))
        brass_raw.append(cyl_obj(f"LanBase{side}", 0.13, 0.05, 0.09, 6, (lx, ly - 0.22, lz), "MAT_BRASS", bevel=0.008))
        glass_raw.append(cyl_obj(f"LanGlass{side}", 0.15, 0.11, 0.32, 6, (lx, ly, lz), "MAT_LANTERN_GLASS", bevel=0.0))

    # Pishtaq top turquoise frieze, cornice & base plinth
    turq_raw.append(box_obj("TileTop", 8.20, 0.56, 0.16, (0, 7.22, 1.08), "MAT_TURQUOISE_TILE", bevel=0.015))
    trim_raw.append(box_obj("CrownCornice", 9.95, 0.42, 2.45, (0, 8.70, 0), "MAT_TRIM_STONE"))
    trim_raw.append(box_obj("ThresholdStep", 4.40, 0.16, 0.85, (0, 0.08, 0.85), "MAT_TRIM_STONE"))

    # Tier 2: Stepped pointed Eyvan arch + tucked 3-step sculpted Muqarnas vault
    inner_pts = pointed_arch_wall_pts(2.85, 6.45, 1.86, 2.95, 5.25, curve_steps=12)
    stone_raw.append(
        extrude_profile_obj("InnerEyvan", inner_pts, 0.96, (0, 0, 0.25), "MAT_LIMESTONE", bevel=0.03)
    )
    muq_tiers = [(4.94, 1.28, 5, 0.27), (4.60, 1.58, 6, 0.23), (4.26, 1.80, 7, 0.20)]
    for ti, (my, span, cnt, rad) in enumerate(muq_tiers):
        for k in range(cnt):
            frac = 0.0 if cnt == 1 else (k / (cnt - 1)) * 2.0 - 1.0
            mx = frac * span * 0.5
            trim_raw.append(cyl_obj(f"Muq_{ti}_{k}", rad * 1.1, rad * 0.65, 0.44, 6, (mx, my, 0.44 - ti * 0.14), "MAT_TRIM_STONE", bevel=0.01))

    # Tier 3: Real recessed stone sanctuary vestibule (3.5m deep) + paneled ajar walnut double doors
    stone_raw.append(box_obj("VestBack", 5.2, 6.2, 0.45, (0, 3.1, -4.15), "MAT_LIMESTONE"))
    stone_raw.append(box_obj("VestL", 0.55, 6.2, 3.3, (-2.55, 3.1, -2.55), "MAT_LIMESTONE"))
    stone_raw.append(box_obj("VestR", 0.55, 6.2, 3.3, (2.55, 3.1, -2.55), "MAT_LIMESTONE"))
    stone_raw.append(box_obj("VestRoof", 5.4, 0.45, 3.3, (0, 6.1, -2.55), "MAT_LIMESTONE"))
    trim_raw.append(box_obj("VestFloor", 4.8, 0.14, 3.6, (0, 0.06, -2.15), "MAT_TRIM_STONE"))

    for side in (-1, 1):
        yaw = side * -0.68
        pivot = make_empty(f"DoorPivot{side}", (side * 1.66, 0.12, -0.45))
        pivot.parent = root
        pivot.rotation_euler = (0.0, 0.0, yaw)
        dx = -side * 0.82
        w_leaf = box_obj(f"DoorLeaf{side}", 1.62, 3.92, 0.13, (dx, 1.96, 0.0), "MAT_WALNUT", bevel=0.015)
        w_frame = box_obj(f"DoorMold{side}", 1.32, 3.36, 0.16, (dx, 1.96, 0.0), "MAT_WALNUT", bevel=0.015)
        b_band = box_obj(f"DoorBand{side}", 1.50, 0.11, 0.18, (dx, 1.32, 0.0), "MAT_BRASS", bevel=0.008)
        b_ring = cyl_obj(f"DoorBoss{side}", 0.11, 0.11, 0.06, 12, (dx - side * 0.45, 1.68, 0.09), "MAT_BRASS", bevel=0.01, rot_t=(math.pi * 0.5, 0, 0))
        apply_world_box_uv(w_leaf, scale=1.4)
        apply_world_box_uv(w_frame, scale=1.4)
        walnut_raw.extend([w_leaf, w_frame])
        brass_door = [b_band, b_ring]
        for sub in (w_leaf, w_frame, b_band, b_ring):
            sub.parent = pivot
        # Join per-pivot so AO bakes cleanly and doors stay under TackapiGate root
        walnut_raw.extend(brass_door)

    # Crown octagonal drum, glowing clerestory slits, ribbed glazed turquoise dome & brass alem
    stone_raw.append(cyl_obj("Drum", 2.38, 2.48, 1.42, 12, (0, 9.52, -0.25), "MAT_LIMESTONE"))
    trim_raw.append(cyl_obj("DrumCornice", 2.55, 2.55, 0.24, 12, (0, 10.22, -0.25), "MAT_TRIM_STONE"))
    for w in range(8):
        ang = (w / 8.0) * math.pi * 2.0
        glass_raw.append(
            box_obj(f"DrumWin{w}", 0.40, 0.66, 0.16, (math.sin(ang) * 2.38, 9.52, -0.25 + math.cos(ang) * 2.38), "MAT_LANTERN_GLASS", bevel=0.01, rot_t=(0, ang, 0))
        )

    dome_raw.append(make_ribbed_dome("MainDome", 2.42, 24, (0, 10.18, -0.25), "MAT_TURQUOISE_DOME", None))
    brass_raw.append(cyl_obj("AlemBase", 0.22, 0.36, 0.24, 10, (0, 12.78, -0.25), "MAT_BRASS"))
    brass_raw.append(cyl_obj("AlemSpire", 0.04, 0.16, 0.96, 10, (0, 13.34, -0.25), "MAT_BRASS"))

    for o in stone_raw + trim_raw:
        apply_world_box_uv(o, scale=2.2)
    for o in turq_raw:
        apply_world_box_uv(o, scale=1.15)

    parts = []
    for grp in (stone_raw, trim_raw, turq_raw, dome_raw, brass_raw, glass_raw, iron_raw):
        parts.extend(join_group_by_material(grp, root, "Gate"))
    parts.extend(walnut_raw)
    return parts


def main():
    reset_scene()
    parts = build_tackapi_gate()
    bake_vertex_ao(parts, samples=12, ao_floor=0.48, distance=2.4)
    bake_objs = pack_lightmap_uv2(parts, island_margin=0.014)

    set_bake_world((0.24, 0.42, 0.54), strength=0.48)
    lights = [
        add_sun_light("SunKey", (16.0, 20.0, -10.0), energy=3.4, color=(1.0, 0.82, 0.52), angle_deg=2.5),
        add_point_light("GateLanternL", (-2.88, 4.25, 1.38), energy=175.0, color=(1.0, 0.60, 0.20), radius=0.20),
        add_point_light("GateLanternR", (2.88, 4.25, 1.38), energy=175.0, color=(1.0, 0.60, 0.20), radius=0.20),
        add_area_light(
            "VestibuleGlow",
            (0.0, 2.85, -3.55),
            (0.0, 2.2, 1.5),
            3.6,
            4.4,
            energy=440.0,
            color=(1.0, 0.76, 0.36),
            spread_deg=85.0,
        ),
        add_point_light("VestibuleSpill", (0.0, 2.8, -1.45), energy=130.0, color=(1.0, 0.72, 0.30), radius=0.45),
    ]
    bake_cycles_lightmap(bake_objs, LIGHTMAP_PNG, size=1024, samples=48, exposure=0.95, rolloff=0.38)
    for lgt in lights:
        import bpy

        bpy.data.objects.remove(lgt, do_unlink=True)
    export_glb(OUT_PATH)


if __name__ == "__main__":
    main()
