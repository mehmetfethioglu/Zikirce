"""SSOT portrait S-curve town masterplan layout: 10 historical landmarks along a winding road."""

import math


def catmull_rom_chain(ctrl_pts, subdiv=2):
    """Subdivide control points into a smooth centripetal-like Catmull-Rom polyline."""
    if len(ctrl_pts) < 2 or subdiv <= 1:
        return list(ctrl_pts)
    pts = [ctrl_pts[0], *ctrl_pts, ctrl_pts[-1]]
    out = [ctrl_pts[0]]
    for i in range(1, len(pts) - 2):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[i + 1], pts[i + 2]
        for step in range(1, subdiv + 1):
            t = step / subdiv
            t2 = t * t
            t3 = t2 * t
            x = 0.5 * (
                (2.0 * p1[0])
                + (-p0[0] + p2[0]) * t
                + (2.0 * p0[0] - 5.0 * p1[0] + 4.0 * p2[0] - p3[0]) * t2
                + (-p0[0] + 3.0 * p1[0] - 3.0 * p2[0] + p3[0]) * t3
            )
            y = 0.5 * (
                (2.0 * p1[1])
                + (-p0[1] + p2[1]) * t
                + (2.0 * p0[1] - 5.0 * p1[1] + 4.0 * p2[1] - p3[1]) * t2
                + (-p0[1] + 3.0 * p1[1] - 3.0 * p2[1] + p3[1]) * t3
            )
            out.append((round(x, 3), round(y, 3)))
    return out


MAIN_ROAD_CTRL = [
    (0.0, -58.0),
    (-2.4, -49.5),
    (-3.2, -41.5),
    (0.4, -36.5),
    (3.4, -32.0),
    (2.2, -26.5),
    (-3.4, -21.5),
    (-2.2, -16.0),
    (3.6, -11.5),
    (3.2, -5.0),
    (1.8, 1.5),
    (4.2, 8.0),
    (-0.6, 12.0),
    (-3.6, 15.5),
    (-2.4, 20.5),
    (3.6, 24.0),
    (1.4, 28.0),
    (-3.0, 31.0),
    (1.2, 35.0),
]
MAIN_ROAD = catmull_rom_chain(MAIN_ROAD_CTRL, subdiv=2)
ALL_ROADS = [MAIN_ROAD]

# (id, filename, (x, y, z_offset), scale, yaw_deg, plaza_radius, connect_to_xy)
BUILDINGS = [
    ("kumbet_l1", "kumbet.glb", (-9.5, -42.0, 0.0), 4.0, 38.0, 4.2, (-3.2, -41.5)),
    ("kumbet_r1", "kumbet.glb", (9.2, -33.0, 0.0), 4.1, -40.0, 4.2, (3.4, -32.0)),
    ("kumbet_l2", "kumbet.glb", (-9.8, -22.5, 0.0), 3.9, 30.0, 4.0, (-3.4, -21.5)),
    ("kumbet_r2", "kumbet.glb", (9.5, -13.0, 0.0), 4.0, -34.0, 4.0, (3.6, -11.5)),
    ("balikligol", "balikligol.glb", (-2.2, -1.5, 0.0), 5.8, -38.0, 6.6, (3.0, -3.8)),
    ("kumbet_r3", "kumbet.glb", (10.0, 7.5, 0.0), 3.8, -26.0, 3.9, (4.2, 8.0)),
    ("harrankulliye", "harrankulliye.glb", (-9.5, 15.5, 0.0), 5.6, 36.0, 6.2, (-3.6, 15.5)),
    ("gobeklitepe", "gobeklitepe.glb", (10.0, 23.5, 0.35), 5.2, -34.0, 5.8, (3.6, 24.0)),
    ("rasathane", "rasathane.glb", (-9.6, 31.5, 0.0), 5.0, 30.0, 5.6, (-3.0, 31.0)),
    ("cami", "cami.glb", (3.2, 38.5, 0.0), 5.8, -10.0, 6.6, (1.2, 35.0)),
]

# Low rustic limestone courtyard walls flanking the southern Harran entrance curves
MAHALLE_WALLS = [
    ((-5.2, -52.5), (-5.8, -46.8)),
    ((3.6, -52.2), (3.8, -46.2)),
    ((-5.4, -35.8), (-5.8, -29.8)),
    ((5.0, -25.8), (5.3, -19.8)),
]


def dist_point_to_segment(px, py, ax, ay, bx, by):
    """Shortest 2D Euclidean distance from point (px, py) to segment AB."""
    vx, vy = bx - ax, by - ay
    wx, wy = px - ax, py - ay
    denom = vx * vx + vy * vy
    t = max(0.0, min(1.0, (wx * vx + wy * vy) / denom)) if denom > 1e-6 else 0.0
    return math.hypot(px - (ax + t * vx), py - (ay + t * vy))


def min_dist_to_roads(px, py):
    """Minimum distance from (px, py) to any cobblestone road segment."""
    best = 1e9
    for road in ALL_ROADS:
        for i in range(len(road) - 1):
            d = dist_point_to_segment(px, py, road[i][0], road[i][1], road[i + 1][0], road[i + 1][1])
            if d < best:
                best = d
    return best


def _is_clear_tree_spot(px, py):
    if min_dist_to_roads(px, py) < 3.4:
        return False
    for _, _, (bx, by, _), _, _, plaza_r, _ in BUILDINGS:
        if math.hypot(px - bx, py - by) < plaza_r + 1.5:
            return False
    return True


def _filter_spots(raw_spots):
    return [s for s in raw_spots if _is_clear_tree_spot(s[0], s[1])]


# (x, y, scale, yaw_deg) — Şanlıurfa flora spread across the full portrait valley
PISTACHIO_GROVE = _filter_spots([
    (-13.8, -52.0, 1.25, 18.0),
    (11.8, -48.5, 1.30, -35.0),
    (14.5, -39.5, 1.28, 70.0),
    (-15.5, -33.0, 1.32, 120.0),
    (15.2, -23.0, 1.25, -80.0),
    (-15.2, -12.5, 1.30, 42.0),
    (14.8, -3.5, 1.30, 155.0),
    (-13.2, 4.5, 1.35, -20.0),
    (15.6, 14.5, 1.28, 95.0),
    (-15.8, 24.0, 1.35, -130.0),
    (15.5, 34.5, 1.32, 50.0),
    (-14.2, 44.5, 1.40, -65.0),
    (12.8, 48.0, 1.35, 110.0),
])

OLIVE_SPOTS = _filter_spots([
    (-8.8, -54.5, 1.28, 25.0),
    (7.6, -55.0, 1.25, 115.0),
    (-15.6, -44.5, 1.35, -35.0),
    (14.2, -29.0, 1.25, 80.0),
    (-14.5, -17.5, 1.30, 160.0),
    (14.5, 0.5, 1.25, -55.0),
    (-10.8, 8.2, 1.25, 45.0),
    (15.5, 29.0, 1.35, 140.0),
    (-14.5, 39.0, 1.38, -90.0),
    (-5.5, 48.5, 1.42, 65.0),
    (7.5, 51.0, 1.40, 175.0),
])

CYPRESS_SPOTS = _filter_spots([
    (-6.2, -49.0, 1.15, 12.0),
    (6.2, -42.5, 1.18, 82.0),
    (-4.2, -29.0, 1.15, 140.0),
    (4.8, -19.5, 1.18, 200.0),
    (-10.8, -6.8, 1.20, 40.0),
    (8.8, 1.5, 1.22, 110.0),
    (-4.8, 7.5, 1.18, 260.0),
    (7.5, 16.5, 1.22, 300.0),
    (-4.8, 24.5, 1.20, 75.0),
    (-4.5, 38.5, 1.28, 155.0),
    (10.5, 42.5, 1.30, 220.0),
    (0.5, 51.5, 1.32, 30.0),
])


def sample_polyline(pts, step=1.15):
    """Return evenly spaced (x, y, yaw_rad) samples along a 2D polyline."""
    samples = []
    for i in range(len(pts) - 1):
        ax, ay = pts[i]
        bx, by = pts[i + 1]
        dx, dy = bx - ax, by - ay
        seg_len = math.hypot(dx, dy)
        if seg_len < 1e-5:
            continue
        yaw = math.atan2(-dx, dy)
        count = max(1, int(round(seg_len / step)))
        for k in range(count):
            t = k / count
            samples.append((ax + dx * t, ay + dy * t, yaw))
    if pts:
        lx, ly = pts[-1]
        px, py = pts[-2] if len(pts) > 1 else (lx, ly - 1.0)
        samples.append((lx, ly, math.atan2(-(lx - px), ly - py)))
    return samples
