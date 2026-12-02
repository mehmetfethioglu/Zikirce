"""Export portrait orthographic 2.5D town map, foreground occluders, and 25-landmark road graph."""

import json
import math
import os
import sys

import bpy
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Vector

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, SCRIPT_DIR)
from town_layout import BUILDINGS, MAIN_ROAD  # noqa: E402
from world_environment import BUILDING_EMBED_Z  # noqa: E402

OUT_DIR = os.path.join(SCRIPT_DIR, "out")
WORLD_BLEND = os.path.join(OUT_DIR, "cuhela_world.blend")

OCCLUDER_IDS = ["kumbet_l1", "kumbet_l2", "kumbet_r1", "kumbet_r2", "balikligol"]
LANDMARK_BUILDING_ORDER = [
    "kumbet_l1",
    "kumbet_r1",
    "kumbet_l2",
    "kumbet_r2",
    "kumbet_r3",
    "cami",
    "harrankulliye",
    "rasathane",
    "balikligol",
    "gobeklitepe",
]
MAP_W = 1080
MAP_H = 2160


def setup_ortho_camera(scene):
    """Create and activate portrait orthographic 2.5D camera framing the full S-curve valley."""
    cam_data = bpy.data.cameras.new("CamOrtho25D")
    cam_data.type = "ORTHO"
    cam_data.sensor_fit = "HORIZONTAL"
    cam_data.ortho_scale = 38.0
    cam_data.clip_start = 0.1
    cam_data.clip_end = 300.0

    cam = bpy.data.objects.new("CamOrtho25D", cam_data)
    scene.collection.objects.link(cam)
    cam.location = Vector((0.0, -76.0, 58.0))
    cam.rotation_euler = (Vector((0.0, 0.0, 0.0)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam

    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.use_denoising = True
    scene.cycles.denoising_input_passes = "RGB_ALBEDO_NORMAL"
    scene.render.resolution_x = MAP_W
    scene.render.resolution_y = MAP_H
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    return cam


def proj_flutter(scene, cam, x, y, z=0.05):
    """Project 3D world point to Flutter top-left normalized (u, v) in [0, 1]."""
    co = world_to_camera_view(scene, cam, Vector((x, y, z)))
    return round(float(co.x), 5), round(float(1.0 - co.y), 5)


def collect_building_meshes(bid):
    prefix = f"{bid}_"
    return [obj for obj in bpy.data.objects if obj.type == "MESH" and obj.name.startswith(prefix)]


def world_vertices(objs):
    pts = []
    for obj in objs:
        mw = obj.matrix_world
        for v in obj.data.vertices:
            pts.append(mw @ v.co)
    return pts


def export_occluders(scene, cam):
    """Render cropped transparent occluder cutouts for foreground buildings."""
    prev_hidden = {obj.name: obj.hide_render for obj in bpy.data.objects}
    occluders = []
    building_map = {b[0]: b for b in BUILDINGS}

    try:
        for bid in OCCLUDER_IDS:
            meshes = collect_building_meshes(bid)
            if not meshes:
                raise RuntimeError(f"Missing meshes for occluder '{bid}'")

            min_x, max_x, min_y, max_y = 1.0, 0.0, 1.0, 0.0
            for obj in meshes:
                for corner in obj.bound_box:
                    wc = obj.matrix_world @ Vector(corner)
                    co = world_to_camera_view(scene, cam, wc)
                    min_x = min(min_x, float(co.x))
                    max_x = max(max_x, float(co.x))
                    min_y = min(min_y, float(co.y))
                    max_y = max(max_y, float(co.y))

            pad = 0.008
            min_x = max(0.0, min_x - pad)
            max_x = min(1.0, max_x + pad)
            min_y = max(0.0, min_y - pad)
            max_y = min(1.0, max_y + pad)

            target_set = set(meshes)
            for obj in bpy.data.objects:
                obj.hide_render = obj not in target_set

            scene.render.film_transparent = True
            scene.render.use_border = True
            scene.render.use_crop_to_border = True
            scene.render.border_min_x = min_x
            scene.render.border_max_x = max_x
            scene.render.border_min_y = min_y
            scene.render.border_max_y = max_y
            scene.cycles.samples = 24
            out_png = os.path.join(OUT_DIR, f"occluder_{bid}.png")
            scene.render.filepath = out_png
            bpy.ops.render.render(write_still=True)

            _, _, (px, py, pz_off), _, _, _, _ = building_map[bid]
            _, sort_v = proj_flutter(scene, cam, px, py, BUILDING_EMBED_Z + pz_off)
            occluders.append(
                {
                    "id": bid,
                    "asset": f"assets/world_25d/occluder_{bid}.webp",
                    "u0": round(min_x, 5),
                    "v0": round(1.0 - max_y, 5),
                    "u1": round(max_x, 5),
                    "v1": round(1.0 - min_y, 5),
                    "sortV": sort_v,
                }
            )
    finally:
        for obj in bpy.data.objects:
            if obj.name in prev_hidden:
                obj.hide_render = prev_hidden[obj.name]
        scene.render.use_border = False
        scene.render.use_crop_to_border = False
        scene.render.film_transparent = False

    return occluders


def _kumbet_dome_anchors(scene, cam, bid, px, py, pz_off, yaw_deg, meshes):
    """Compute 4 distinct (baseU, baseV) dome centroids for a Kümbet cluster."""
    verts = world_vertices(meshes)
    zs = [v.z for v in verts]
    min_z = min(zs) if zs else (BUILDING_EMBED_Z + pz_off)
    max_z = max(zs) if zs else (min_z + 2.8)
    thresh_z = min_z + 0.52 * (max_z - min_z)

    quads = [[], [], [], []]  # SE, SW, NW, NE
    for v in verts:
        if v.z < thresh_z:
            continue
        dx, dy = v.x - px, v.y - py
        if dx >= 0 and dy <= 0:
            quads[0].append(v)
        elif dx < 0 and dy <= 0:
            quads[1].append(v)
        elif dx < 0 and dy > 0:
            quads[2].append(v)
        else:
            quads[3].append(v)

    yaw_rad = math.radians(yaw_deg)
    fallback_local = [(1.35, -1.35), (-1.35, -1.35), (-1.35, 1.35), (1.35, 1.35)]
    fallback_z = min_z + 0.72 * (max_z - min_z)

    anchors_uv = []
    for idx in range(4):
        pts = quads[idx]
        if pts:
            ax = sum(p.x for p in pts) / len(pts)
            ay = sum(p.y for p in pts) / len(pts)
            az = sum(p.z for p in pts) / len(pts)
        else:
            lx, ly = fallback_local[idx]
            ax = px + lx * math.cos(yaw_rad) - ly * math.sin(yaw_rad)
            ay = py + lx * math.sin(yaw_rad) + ly * math.cos(yaw_rad)
            az = fallback_z
        anchors_uv.append(proj_flutter(scene, cam, ax, ay, az))
    return anchors_uv


def build_road_graph_and_buildings(scene, cam):
    """Project S-curve MAIN_ROAD polyline and all 25 landmarks."""
    nodes = []
    edges = []

    def add_node(nid, x, y, z=0.05):
        u, v = proj_flutter(scene, cam, x, y, z)
        nodes.append({"id": nid, "u": u, "v": v, "_xy": (x, y)})

    for idx, (px, py) in enumerate(MAIN_ROAD):
        nid = f"road_{idx}"
        add_node(nid, px, py, 0.05)
        if idx > 0:
            edges.append([f"road_{idx - 1}", nid])

    road_nodes = list(nodes)
    building_by_id = {b[0]: b for b in BUILDINGS}
    buildings_out = []

    for bid in LANDMARK_BUILDING_ORDER:
        _, _, (px, py, pz_off), _, yaw_deg, _, conn_xy = building_by_id[bid]
        cx, cy = conn_xy
        door_x = px + (cx - px) * 0.38
        door_y = py + (cy - py) * 0.38
        door_id = f"door_{bid}"
        add_node(door_id, door_x, door_y, 0.14)

        nearest = min(
            road_nodes,
            key=lambda n: math.hypot(n["_xy"][0] - cx, n["_xy"][1] - cy),
        )
        edges.append([door_id, nearest["id"]])

        door_u, door_v = proj_flutter(scene, cam, door_x, door_y, 0.14)
        meshes = collect_building_meshes(bid)

        if bid.startswith("kumbet_"):
            dome_uvs = _kumbet_dome_anchors(scene, cam, bid, px, py, pz_off, yaw_deg, meshes)
            for d_idx, (bu, bv) in enumerate(dome_uvs, start=1):
                entry = {
                    "id": f"{bid}_d{d_idx}",
                    "doorNodeId": door_id,
                    "doorU": door_u,
                    "doorV": door_v,
                    "baseU": bu,
                    "baseV": bv,
                    "labelU": bu,
                    "labelV": bv,
                    "kind": "medrese",
                    "hitRadius": 0.032,
                }
                if bid in OCCLUDER_IDS:
                    entry["occluderId"] = bid
                buildings_out.append(entry)
        else:
            verts = world_vertices(meshes)
            zs = [v.z for v in verts]
            min_z = min(zs) if zs else (BUILDING_EMBED_Z + pz_off)
            max_z = max(zs) if zs else (min_z + 2.8)
            base_u, base_v = proj_flutter(scene, cam, px, py, min_z + 0.35 * (max_z - min_z))
            label_u, label_v = proj_flutter(scene, cam, px, py, max_z + 0.6)

            if bid == "balikligol":
                kind, hit_r = "daily27", 0.085
            elif bid == "gobeklitepe":
                kind, hit_r = "monument", 0.085
            else:
                kind, hit_r = "medrese", 0.088

            entry = {
                "id": bid,
                "doorNodeId": door_id,
                "doorU": door_u,
                "doorV": door_v,
                "baseU": base_u,
                "baseV": base_v,
                "labelU": label_u,
                "labelV": label_v,
                "kind": kind,
                "hitRadius": hit_r,
            }
            if bid in OCCLUDER_IDS:
                entry["occluderId"] = bid
            buildings_out.append(entry)

    clean_nodes = [{"id": n["id"], "u": n["u"], "v": n["v"]} for n in nodes]
    _, foot_v = proj_flutter(scene, cam, 0.0, -32.0, 0.05)
    _, head_v = proj_flutter(scene, cam, 0.0, -32.0, 1.10)
    halil_height_norm = round(abs(foot_v - head_v), 5)

    return clean_nodes, edges, buildings_out, halil_height_norm


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    bpy.ops.wm.open_mainfile(filepath=WORLD_BLEND)
    scene = bpy.context.scene

    for name in ("Halil_Rig", "Halil_Mesh"):
        obj = bpy.data.objects.get(name)
        if obj is not None:
            obj.hide_render = True
            obj.hide_viewport = True

    cam = setup_ortho_camera(scene)

    # Pass 1: full portrait town map
    scene.render.film_transparent = False
    scene.render.use_border = False
    scene.render.use_crop_to_border = False
    scene.cycles.samples = 36
    raw_map_png = os.path.join(OUT_DIR, "town_map_raw.png")
    scene.render.filepath = raw_map_png
    bpy.ops.render.render(write_still=True)

    # Pass 2: 5 cropped foreground occluders
    occluders = export_occluders(scene, cam)

    # Pass 3: screen-space road graph & 25 landmarks
    nodes, edges, buildings_out, halil_height_norm = build_road_graph_and_buildings(scene, cam)
    meta = {
        "mapWidth": MAP_W,
        "mapHeight": MAP_H,
        "halilHeightNorm": halil_height_norm,
        "occluders": occluders,
        "nodes": nodes,
        "edges": edges,
        "buildings": buildings_out,
    }
    meta_path = os.path.join(OUT_DIR, "town_map_meta_raw.json")
    with open(meta_path, "w", encoding="utf-8") as f:
        json.dump(meta, f, indent=2, ensure_ascii=False)

    print(f"EXPORT_TOWN_MAP_OK: {raw_map_png}")
    print(f"EXPORT_TOWN_META_OK: {meta_path}")


if __name__ == "__main__":
    main()
