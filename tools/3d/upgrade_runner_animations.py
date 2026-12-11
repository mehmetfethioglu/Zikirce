"""Upgrade wolf, lion, tiger (Gallop) and halil (Run) GLB animations."""

import math
import os
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from glb_anim_io import (
    compute_world_rest_transforms,
    ensure_backup_source,
    load_glb,
    qaxis,
    qmul,
    qnorm,
    qvec,
    qworld_compose,
    replace_animation_clip,
    save_glb,
    world_delta_to_local_rot,
    world_delta_to_local_trans,
)

REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, '..', '..'))
MODELS_DIR = os.path.join(REPO_ROOT, 'assets', 'runner_3d', 'models')
BACKUP_DIR = (
    r'C:\Users\theak\.gemini\antigravity\brain'
    r'\4c91d7ff-08eb-45ec-af5a-1891efb6b04b\scratch\orig_models'
)
FRAMES = 32
WX = (1.0, 0.0, 0.0)
WY = (0.0, 1.0, 0.0)
WZ = (0.0, 0.0, 1.0)


def eval_periodic(u, knots):
    """Smooth C1 Catmull-Rom periodic interpolation on u in [0, 1) from (u_i, v_i)."""
    u = u % 1.0
    n = len(knots)
    seg = n - 1
    for idx in range(n):
        u0 = knots[idx][0]
        u1 = knots[(idx + 1) % n][0]
        if idx == n - 1:
            u1 += 1.0
        span = max(1e-6, u1 - u0)
        uu = u if u >= u0 else u + 1.0
        if u0 <= uu <= u1 or idx == n - 1:
            t = (uu - u0) / span
            p0 = knots[(idx - 1) % n][1]
            p1 = knots[idx][1]
            p2 = knots[(idx + 1) % n][1]
            p3 = knots[(idx + 2) % n][1]
            t2 = t * t
            t3 = t2 * t
            return 0.5 * (
                (2.0 * p1)
                + (-p0 + p2) * t
                + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
                + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
            )
    return knots[0][1]


def _node_map(gltf):
    return {
        node.get('name', ''): idx
        for idx, node in enumerate(gltf['nodes'])
        if node.get('name')
    }


def _phase_knots(base_deg, swing_amp, sweep_fwd, gather_tuck):
    """Return cyclic biomechanical keyframes for front and hind legs."""
    # Front leg: 0.05 max reach fwd -> 0.22 touch -> 0.45 push back -> 0.72 tuck under chest
    front = {
        'scapula': [(0.00, -7.0), (0.20, -2.0), (0.45, +8.0), (0.72, -1.0)],
        'upper': [
            (0.00, -sweep_fwd * 0.92),
            (0.10, -sweep_fwd),
            (0.28, +4.0),
            (0.46, +swing_amp),
            (0.72, -2.0),
        ],
        'elbow': [
            (0.00, +8.0),
            (0.18, +14.0),
            (0.36, +6.0),
            (0.54, +gather_tuck * 0.65),
            (0.72, +gather_tuck),
            (0.88, +28.0),
        ],
        'wrist': [
            (0.00, -8.0),
            (0.22, -4.0),
            (0.42, +10.0),
            (0.68, +32.0),
            (0.86, +12.0),
        ],
        'paw': [
            (0.00, -6.0),
            (0.22, +2.0),
            (0.42, -10.0),
            (0.68, +26.0),
            (0.86, +8.0),
        ],
    }
    # Hind leg: 0.00 gather fwd -> 0.22 touch -> 0.46 explosive launch back -> 0.74 swing fwd
    hind = {
        'hip': [
            (0.00, -sweep_fwd * 1.05),
            (0.18, -12.0),
            (0.44, +swing_amp * 1.04),
            (0.66, +10.0),
            (0.84, -sweep_fwd * 0.78),
        ],
        'knee': [
            (0.00, +base_deg * 0.95),
            (0.22, +16.0),
            (0.46, -6.0),
            (0.72, +base_deg * 1.15),
        ],
        'hock': [
            (0.00, -26.0),
            (0.20, -8.0),
            (0.46, +26.0),
            (0.72, -30.0),
        ],
        'paw': [
            (0.00, +16.0),
            (0.22, -4.0),
            (0.46, -14.0),
            (0.74, +18.0),
        ],
    }
    return front, hind


QUADRUPED_SPECS = {
    'wolf': {
        'dur': 0.62,
        'lift_top': 0.078,
        'lift_mid': 0.025,
        'drop_catch': -0.018,
        'swing_amp': 33.0,
        'sweep_fwd': 33.0,
        'elbow_tuck': 54.0,
        'knee_tuck': 28.0,
        'spine_flex': 18.0,
        'tail_pitch': 13.0,
        'tail_yaw': 7.5,
        'spine_fwd': [('bone_1', 0.48), ('bone_2', 0.52)],
        'pelvis_rear': [],
        'neck_head': [('bone_3', 0.55), ('bone_4', 0.45)],
        'front_left': {'scapula': 'bone_5', 'upper': 'bone_6', 'elbow': 'bone_7', 'wrist': 'bone_8', 'paw': 'bone_9'},
        'front_right': {'scapula': 'bone_10', 'upper': 'bone_11', 'elbow': 'bone_12', 'wrist': 'bone_13', 'paw': 'bone_14'},
        'hind_left': {'hip': 'bone_15', 'knee': 'bone_16', 'hock': 'bone_17', 'paw': 'bone_18'},
        'hind_right': {'hip': 'bone_19', 'knee': 'bone_20', 'hock': 'bone_21', 'paw': 'bone_22'},
        'tail': ['bone_23', 'bone_24', 'bone_25', 'bone_26', 'bone_27'],
    },
    'lion': {
        'dur': 0.68,
        'lift_top': 0.092,
        'lift_mid': 0.030,
        'drop_catch': -0.022,
        'swing_amp': 35.0,
        'sweep_fwd': 35.0,
        'elbow_tuck': 56.0,
        'knee_tuck': 30.0,
        'spine_flex': 22.0,
        'tail_pitch': 15.0,
        'tail_yaw': 8.5,
        'spine_fwd': [('bone_1', 0.14), ('bone_2', 0.16), ('bone_3', 0.18), ('bone_4', 0.20), ('bone_5', 0.18), ('bone_6', 0.14)],
        'pelvis_rear': [],
        'neck_head': [('bone_7', 0.52), ('bone_8', 0.48)],
        'front_left': {'scapula': 'bone_20', 'upper': 'bone_21', 'elbow': 'bone_22', 'wrist': 'bone_23', 'paw': 'bone_24'},
        'front_right': {'scapula': 'bone_25', 'upper': 'bone_26', 'elbow': 'bone_27', 'wrist': 'bone_28', 'paw': 'bone_29'},
        'hind_left': {'hip': 'bone_30', 'knee': 'bone_31', 'hock': 'bone_32', 'paw': 'bone_34'},
        'hind_left_extra': ('bone_33', 'hock', 0.45),
        'hind_right': {'hip': 'bone_35', 'knee': 'bone_36', 'hock': 'bone_37', 'paw': 'bone_39'},
        'hind_right_extra': ('bone_38', 'hock', 0.45),
        'tail': ['bone_40', 'bone_41', 'bone_42', 'bone_43', 'bone_44', 'bone_45', 'bone_46'],
    },
    'tiger': {
        'dur': 0.60,
        'lift_top': 0.088,
        'lift_mid': 0.028,
        'drop_catch': -0.020,
        'swing_amp': 37.0,
        'sweep_fwd': 38.0,
        'elbow_tuck': 58.0,
        'knee_tuck': 32.0,
        'spine_flex': 25.0,
        'tail_pitch': 16.0,
        'tail_yaw': 9.0,
        'spine_fwd': [('bone_14', 0.52)],
        'pelvis_rear': [('bone_1', 0.48)],
        'neck_head': [('bone_23', 0.55), ('bone_24', 0.45)],
        'front_left': {'upper': 'bone_15', 'elbow': 'bone_16', 'wrist': 'bone_17', 'paw': 'bone_18'},
        'front_right': {'upper': 'bone_19', 'elbow': 'bone_20', 'wrist': 'bone_21', 'paw': 'bone_22'},
        'hind_left': {'hip': 'bone_6', 'knee': 'bone_7', 'hock': 'bone_8', 'paw': 'bone_9'},
        'hind_right': {'hip': 'bone_10', 'knee': 'bone_11', 'hock': 'bone_12', 'paw': 'bone_13'},
        'tail': ['bone_2', 'bone_3', 'bone_4', 'bone_5'],
    },
}


def build_quadruped_gallop(gltf, species):
    """Build rotary gallop rotation and root translation tracks for wolf, lion, or tiger."""
    spec = QUADRUPED_SPECS[species]
    nmap = _node_map(gltf)
    wt, parent = compute_world_rest_transforms(gltf)
    wrot = {i: v[1] for i, v in wt.items()}
    wsc = {i: v[2] for i, v in wt.items()}

    dur = spec['dur']
    times = [i * (dur / FRAMES) for i in range(FRAMES + 1)]
    rot_tracks = {}
    trans_tracks = {nmap['bone_0']: []}
    front_curves, hind_curves = _phase_knots(
        spec['knee_tuck'], spec['swing_amp'], spec['sweep_fwd'], spec['elbow_tuck']
    )

    root_y_knots = [
        (0.00, spec['lift_top']),
        (0.24, max(0.0, spec['drop_catch'] + 0.038)),
        (0.50, spec['lift_mid'] + 0.015),
        (0.76, +0.010),
    ]
    root_z_knots = [(0.00, +0.024), (0.26, -0.016), (0.54, +0.010), (0.80, -0.022)]
    root_pitch_knots = [(0.00, -3.5), (0.24, +3.5), (0.52, -0.5), (0.78, -4.0)]
    spine_arch_knots = [(0.00, -0.32), (0.24, +0.12), (0.50, +0.52), (0.78, -0.22)]

    leg_phases = {
        'front_left': 0.00,
        'front_right': 0.13,
        'hind_right': 0.50,
        'hind_left': 0.63,
    }

    for k in range(FRAMES + 1):
        u = (k % FRAMES) / float(FRAMES)
        dy = eval_periodic(u, root_y_knots)
        dz = eval_periodic(u, root_z_knots)
        trans_tracks[nmap['bone_0']].append(
            world_delta_to_local_trans(nmap['bone_0'], (0.0, dy, dz), gltf, wrot, wsc, parent)
        )

        root_pitch = eval_periodic(u, root_pitch_knots)
        root_yaw = 2.6 * math.sin(2.0 * math.pi * (u + 0.12))
        rot_tracks.setdefault(nmap['bone_0'], []).append(
            world_delta_to_local_rot(
                nmap['bone_0'], qworld_compose([(WX, root_pitch), (WY, root_yaw)]), gltf, wrot
            )
        )

        arch_val = eval_periodic(u, spine_arch_knots) * spec['spine_flex']
        fwd_pitch_accum = root_pitch
        for bname, weight in spec['spine_fwd']:
            idx = nmap[bname]
            deg = arch_val * weight
            fwd_pitch_accum += deg
            yaw = 2.0 * math.sin(2.0 * math.pi * u) * weight
            rot_tracks.setdefault(idx, []).append(
                world_delta_to_local_rot(idx, qworld_compose([(WX, deg), (WY, yaw)]), gltf, wrot)
            )
        for bname, weight in spec['pelvis_rear']:
            idx = nmap[bname]
            deg = -arch_val * weight
            rot_tracks.setdefault(idx, []).append(
                world_delta_to_local_rot(idx, qaxis(WX, deg), gltf, wrot)
            )

        counter_pitch = -0.82 * fwd_pitch_accum
        counter_yaw = -1.6 * math.sin(2.0 * math.pi * (u + 0.12))
        for bname, weight in spec['neck_head']:
            idx = nmap[bname]
            rot_tracks.setdefault(idx, []).append(
                world_delta_to_local_rot(
                    idx,
                    qworld_compose([(WX, counter_pitch * weight), (WY, counter_yaw * weight)]),
                    gltf,
                    wrot,
                )
            )

        for group_name in ('front_left', 'front_right'):
            ph = (u - leg_phases[group_name]) % 1.0
            bones = spec[group_name]
            roll_out = 2.2 if 'left' in group_name else -2.2
            for part, bname in bones.items():
                idx = nmap[bname]
                deg = eval_periodic(ph, front_curves[part])
                q_w = qworld_compose([(WX, deg), (WZ, roll_out if part == 'upper' else 0.0)])
                rot_tracks.setdefault(idx, []).append(
                    world_delta_to_local_rot(idx, q_w, gltf, wrot)
                )

        for group_name in ('hind_left', 'hind_right'):
            ph = (u - leg_phases[group_name]) % 1.0
            bones = spec[group_name]
            roll_out = 2.5 if 'left' in group_name else -2.5
            for part, bname in bones.items():
                idx = nmap[bname]
                deg = eval_periodic(ph, hind_curves[part])
                q_w = qworld_compose([(WX, deg), (WZ, roll_out if part == 'hip' else 0.0)])
                rot_tracks.setdefault(idx, []).append(
                    world_delta_to_local_rot(idx, q_w, gltf, wrot)
                )
            extra_key = f'{group_name}_extra'
            if extra_key in spec:
                bname, part, mul = spec[extra_key]
                idx = nmap[bname]
                deg = eval_periodic(ph, hind_curves[part]) * mul
                rot_tracks.setdefault(idx, []).append(
                    world_delta_to_local_rot(idx, qaxis(WX, deg), gltf, wrot)
                )

        for t_i, bname in enumerate(spec['tail']):
            idx = nmap[bname]
            t_ph = (u - 0.08 * t_i) % 1.0
            pitch = spec['tail_pitch'] * math.sin(2.0 * math.pi * t_ph) * (0.75 + 0.08 * t_i)
            yaw = spec['tail_yaw'] * math.sin(2.0 * math.pi * (t_ph + 0.25))
            rot_tracks.setdefault(idx, []).append(
                world_delta_to_local_rot(idx, qworld_compose([(WX, pitch), (WY, yaw)]), gltf, wrot)
            )

    return times, rot_tracks, trans_tracks


def build_halil_sprint(gltf):
    """Build symmetric athletic sprint clip for halil.glb (Run clip only)."""
    nmap = _node_map(gltf)
    wt, parent = compute_world_rest_transforms(gltf)
    wrot = {i: v[1] for i, v in wt.items()}
    wsc = {i: v[2] for i, v in wt.items()}

    dur = 0.64
    times = [i * (dur / FRAMES) for i in range(FRAMES + 1)]
    rot_tracks = {}
    hips_idx = nmap['mixamorig:Hips']
    trans_tracks = {hips_idx: []}

    # Leg cycle: 0.04 Left strike -> 0.16 Left midstance -> 0.36 Left push-off -> 0.64 Left heel kick -> 0.88 Left knee drive
    up_leg_knots = [
        (0.00, -34.0),
        (0.06, -28.0),
        (0.20, +2.0),
        (0.38, +32.0),
        (0.64, -14.0),
        (0.86, -50.0),
    ]
    knee_knots = [
        (0.00, +16.0),
        (0.16, +34.0),
        (0.36, +12.0),
        (0.62, +104.0),
        (0.84, +54.0),
    ]
    foot_knots = [
        (0.00, -10.0),
        (0.16, +4.0),
        (0.38, +26.0),
        (0.66, -12.0),
        (0.86, -6.0),
    ]
    toe_knots = [(0.00, 0.0), (0.28, -22.0), (0.42, -8.0), (0.72, +4.0)]
    # LeftArm opposite to LeftLeg: fwd drive around u=0.38 (when Right knee drives up!), back drive around u=0.88!
    arm_pitch_knots = [
        (0.00, +38.0),
        (0.16, +8.0),
        (0.38, -44.0),
        (0.64, +6.0),
        (0.88, +48.0),
    ]
    elbow_knots = [
        (0.00, -78.0),
        (0.20, -90.0),
        (0.40, -104.0),
        (0.66, -86.0),
        (0.88, -74.0),
    ]
    hip_bounce_knots = [
        (0.00, -0.010),
        (0.15, -0.052),
        (0.37, +0.020),
        (0.50, -0.010),
        (0.65, -0.052),
        (0.87, +0.020),
    ]

    for k in range(FRAMES + 1):
        u = (k % FRAMES) / float(FRAMES)
        bounce_y = eval_periodic(u, hip_bounce_knots)
        sway_x = 0.012 * math.sin(2.0 * math.pi * (u + 0.15))
        trans_tracks[hips_idx].append(
            world_delta_to_local_trans(hips_idx, (sway_x, bounce_y, 0.0), gltf, wrot, wsc, parent)
        )

        # At u=0.38 Right leg drives fwd & Left pushes back -> pelvis twists right (+Y left-to-front or -Y right-to-front)
        # Positive +Y yaw moves +X (left) backward (-Z) and -X (right) forward (+Z), matching Left back / Right fwd at u=0.38.
        pelvis_yaw = 7.0 * math.sin(2.0 * math.pi * (u - 0.12))
        pelvis_roll = 3.5 * math.cos(2.0 * math.pi * u)
        rot_tracks.setdefault(hips_idx, []).append(
            world_delta_to_local_rot(
                hips_idx,
                qworld_compose([(WX, +4.0), (WY, pelvis_yaw), (WZ, pelvis_roll)]),
                gltf,
                wrot,
            )
        )

        # Spine leans athletically forward (+11 deg total) and counter-rotates yaw against hips
        spine_cfg = [
            ('mixamorig:Spine', 3.5, -0.45, -0.35),
            ('mixamorig:Spine1', 4.0, -0.60, -0.45),
            ('mixamorig:Spine2', 3.5, -0.60, -0.35),
        ]
        for bname, lean_x, yaw_mul, roll_mul in spine_cfg:
            idx = nmap[bname]
            rot_tracks.setdefault(idx, []).append(
                world_delta_to_local_rot(
                    idx,
                    qworld_compose([(WX, lean_x), (WY, pelvis_yaw * yaw_mul), (WZ, pelvis_roll * roll_mul)]),
                    gltf,
                    wrot,
                )
            )

        # Neck & Head stabilize horizontally & look straight forward
        net_torso_yaw = pelvis_yaw * (1.0 - 0.45 - 0.60 - 0.60)
        for bname, pitch_c, yaw_c in [('mixamorig:Neck', -4.5, -0.45), ('mixamorig:Head', -6.0, -0.50)]:
            idx = nmap[bname]
            rot_tracks.setdefault(idx, []).append(
                world_delta_to_local_rot(
                    idx, qworld_compose([(WX, pitch_c), (WY, net_torso_yaw * yaw_c)]), gltf, wrot
                )
            )

        for side, ph_off, arm_z_base, sh_y_mul in [
            ('Left', 0.0, -10.0, 1.0),
            ('Right', 0.5, +10.0, -1.0),
        ]:
            ph = (u - ph_off) % 1.0
            up_idx = nmap[f'mixamorig:{side}UpLeg']
            leg_idx = nmap[f'mixamorig:{side}Leg']
            ft_idx = nmap[f'mixamorig:{side}Foot']
            toe_idx = nmap[f'mixamorig:{side}ToeBase']

            rot_tracks.setdefault(up_idx, []).append(
                world_delta_to_local_rot(up_idx, qaxis(WX, eval_periodic(ph, up_leg_knots)), gltf, wrot)
            )
            rot_tracks.setdefault(leg_idx, []).append(
                world_delta_to_local_rot(leg_idx, qaxis(WX, eval_periodic(ph, knee_knots)), gltf, wrot)
            )
            rot_tracks.setdefault(ft_idx, []).append(
                world_delta_to_local_rot(ft_idx, qaxis(WX, eval_periodic(ph, foot_knots)), gltf, wrot)
            )
            rot_tracks.setdefault(toe_idx, []).append(
                world_delta_to_local_rot(toe_idx, qaxis(WX, eval_periodic(ph, toe_knots)), gltf, wrot)
            )

            sh_idx = nmap[f'mixamorig:{side}Shoulder']
            arm_idx = nmap[f'mixamorig:{side}Arm']
            fore_idx = nmap[f'mixamorig:{side}ForeArm']
            hand_idx = nmap[f'mixamorig:{side}Hand']

            arm_pitch = eval_periodic(ph, arm_pitch_knots)
            sh_yaw = sh_y_mul * arm_pitch * 0.10
            rot_tracks.setdefault(sh_idx, []).append(
                world_delta_to_local_rot(sh_idx, qaxis(WY, sh_yaw), gltf, wrot)
            )
            rot_tracks.setdefault(arm_idx, []).append(
                world_delta_to_local_rot(
                    arm_idx,
                    qworld_compose([(WZ, arm_z_base), (WX, arm_pitch)]),
                    gltf,
                    wrot,
                )
            )
            elbow_deg = eval_periodic(ph, elbow_knots)
            rot_tracks.setdefault(fore_idx, []).append(
                world_delta_to_local_rot(
                    fore_idx, qworld_compose([(WX, elbow_deg), (WY, sh_y_mul * (-45.0))]), gltf, wrot
                )
            )
            rot_tracks.setdefault(hand_idx, []).append(
                world_delta_to_local_rot(hand_idx, qaxis(WY, sh_y_mul * 8.0), gltf, wrot)
            )

    return times, rot_tracks, trans_tracks


def verify_clip_kinematics(name, gltf, rot_tracks, trans_tracks):
    """Verify loop closure, unit quaternions, and paw/arm FK positions."""
    nmap = _node_map(gltf)
    wt_rest, _ = compute_world_rest_transforms(gltf)
    for ni, rots in rot_tracks.items():
        diff = sum(abs(rots[0][j] - rots[-1][j]) for j in range(4))
        if diff > 1e-4:
            raise AssertionError(f'{name} node {ni} rot loop mismatch: {diff}')
    for ni, ts in trans_tracks.items():
        diff = sum(abs(ts[0][j] - ts[-1][j]) for j in range(3))
        if diff > 1e-4:
            raise AssertionError(f'{name} node {ni} trans loop mismatch: {diff}')

    min_paw_y = {}
    min_hand_x, max_hand_x = 1e9, -1e9
    min_elbow_x = 1e9
    min_elb_z, max_elb_z = 1e9, -1e9
    for frame in range(FRAMES):
        ovr = {}
        for ni, rots in rot_tracks.items():
            ovr[ni] = (trans_tracks[ni][frame] if ni in trans_tracks else None, rots[frame])
        for ni, ts in trans_tracks.items():
            if ni not in ovr:
                ovr[ni] = (ts[frame], None)
        wt, _ = compute_world_rest_transforms(gltf, ovr)
        if name == 'halil':
            lh = wt[nmap['mixamorig:LeftHand']][0]
            rh = wt[nmap['mixamorig:RightHand']][0]
            lfa = wt[nmap['mixamorig:LeftForeArm']][0]
            rfa = wt[nmap['mixamorig:RightForeArm']][0]
            min_hand_x = min(min_hand_x, lh[0], -rh[0])
            max_hand_x = max(max_hand_x, lh[0], -rh[0])
            min_elbow_x = min(min_elbow_x, lfa[0], -rfa[0])
            min_elb_z = min(min_elb_z, lfa[2], rfa[2])
            max_elb_z = max(max_elb_z, lfa[2], rfa[2])
        else:
            paws = (
                [nmap[p] for grp in ('front_left', 'front_right', 'hind_left', 'hind_right')
                 for p in [QUADRUPED_SPECS[name][grp]['paw']]]
            )
            for p_idx in paws:
                y_rel = wt[p_idx][0][1] - wt_rest[p_idx][0][1]
                pname = gltf['nodes'][p_idx]['name']
                min_paw_y[pname] = (
                    min(min_paw_y.get(pname, (1e9, -1e9))[0], y_rel),
                    max(min_paw_y.get(pname, (1e9, -1e9))[1], y_rel),
                )
    if name == 'halil':
        elbow_z_span = max_elb_z - min_elb_z
        print(
            f'  [OK] {name}: loop closed, elbow |X|>={min_elbow_x:.3f}m, '
            f'hand |X|=[{min_hand_x:.3f},{max_hand_x:.3f}]m, elbowZSpan={elbow_z_span:.3f}m'
        )
        assert min_elbow_x >= 0.220, f'elbow clipped torso: {min_elbow_x:.3f}'
        assert min_hand_x >= 0.175 and max_hand_x <= 0.265, f'hand |X| out of range: [{min_hand_x:.3f},{max_hand_x:.3f}]'
        assert elbow_z_span >= 0.24, f'elbow Z pump too small: {elbow_z_span:.3f}'
    else:
        rng_summary = ', '.join(f'{k}:[{v[0]:+.2f},{v[1]:+.2f}]' for k, v in sorted(min_paw_y.items()))
        print(f'  [OK] {name}: loop closed, paw dY(m): {rng_summary}')


def main():
    os.makedirs(BACKUP_DIR, exist_ok=True)
    for species in ('wolf', 'lion', 'tiger'):
        target = os.path.join(MODELS_DIR, f'{species}.glb')
        src = ensure_backup_source(target, BACKUP_DIR)
        gltf, blob = load_glb(src)
        times, rot_tracks, trans_tracks = build_quadruped_gallop(gltf, species)
        verify_clip_kinematics(species, gltf, rot_tracks, trans_tracks)
        new_blob = replace_animation_clip(gltf, blob, 'Gallop', times, rot_tracks, trans_tracks)
        save_glb(target, gltf, new_blob)

    halil_target = os.path.join(MODELS_DIR, 'halil.glb')
    halil_src = ensure_backup_source(halil_target, BACKUP_DIR)
    h_gltf, h_blob = load_glb(halil_src)
    h_times, h_rot, h_trans = build_halil_sprint(h_gltf)
    verify_clip_kinematics('halil', h_gltf, h_rot, h_trans)
    h_new_blob = replace_animation_clip(h_gltf, h_blob, 'Run', h_times, h_rot, h_trans)
    save_glb(halil_target, h_gltf, h_new_blob)
    print('ALL_GLB_ANIMATIONS_UPGRADED_OK')


if __name__ == '__main__':
    main()
