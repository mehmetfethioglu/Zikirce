"""Clean glTF/GLB binary reader, FK math helpers, and single-clip animation rewriter."""

import json
import math
import os
import shutil
import struct

COMPONENT_FLOAT = 5126
ARRAY_BUFFER_PADDING = 4


def load_glb(path):
    """Load a GLB file and return (gltf_dict, bin_bytes)."""
    with open(path, 'rb') as f:
        magic, version, _ = struct.unpack('<4sII', f.read(12))
        if magic != b'glTF' or version != 2:
            raise ValueError(f'Unsupported GLB header in {path}')
        jlen, jtype = struct.unpack('<II', f.read(8))
        if jtype != 0x4E4F534A:
            raise ValueError(f'Expected JSON chunk in {path}')
        gltf = json.loads(f.read(jlen).decode('utf-8'))
        blen, btype = struct.unpack('<II', f.read(8))
        if btype != 0x004E4942:
            raise ValueError(f'Expected BIN chunk in {path}')
        blob = f.read(blen)
    return gltf, blob


def save_glb(path, gltf, blob):
    """Write a valid 4-byte-aligned GLB v2 file."""
    bin_bytes = bytearray(blob)
    while len(bin_bytes) % ARRAY_BUFFER_PADDING != 0:
        bin_bytes.append(0)
    gltf['buffers'][0]['byteLength'] = len(bin_bytes)

    json_bytes = bytearray(
        json.dumps(gltf, separators=(',', ':'), ensure_ascii=False).encode('utf-8')
    )
    while len(json_bytes) % ARRAY_BUFFER_PADDING != 0:
        json_bytes.append(0x20)

    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_bytes)
    header = struct.pack('<4sII', b'glTF', 2, total_len)
    jhdr = struct.pack('<II', len(json_bytes), 0x4E4F534A)
    bhdr = struct.pack('<II', len(bin_bytes), 0x004E4942)
    with open(path, 'wb') as f:
        f.write(header)
        f.write(jhdr)
        f.write(json_bytes)
        f.write(bhdr)
        f.write(bin_bytes)


def ensure_backup_source(model_path, backup_dir):
    """Preserve a pristine copy of model_path in backup_dir and return its path."""
    os.makedirs(backup_dir, exist_ok=True)
    backup_path = os.path.join(backup_dir, os.path.basename(model_path))
    if not os.path.exists(backup_path):
        shutil.copy2(model_path, backup_path)
    return backup_path


def qnorm(q):
    """Normalize quaternion (x, y, z, w) with non-negative scalar fallback."""
    x, y, z, w = q
    n = math.sqrt(x * x + y * y + z * z + w * w)
    if n < 1e-12:
        return (0.0, 0.0, 0.0, 1.0)
    return (x / n, y / n, z / n, w / n)


def qmul(a, b):
    """Multiply two quaternions (x, y, z, w)."""
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return (
        aw * bx + ax * bw + ay * bz - az * by,
        aw * by - ax * bz + ay * bw + az * bx,
        aw * bz + ax * by - ay * bx + az * bw,
        aw * bw - ax * bx - ay * by - az * bz,
    )


def qinv(q):
    """Inverse of a unit quaternion."""
    return (-q[0], -q[1], -q[2], q[3])


def qvec(q, v):
    """Rotate 3-vector v by unit quaternion q."""
    qv = qmul(qmul(q, (v[0], v[1], v[2], 0.0)), qinv(q))
    return (qv[0], qv[1], qv[2])


def qaxis(axis, deg):
    """Quaternion rotating by deg degrees around axis."""
    if abs(deg) < 1e-9:
        return (0.0, 0.0, 0.0, 1.0)
    l = math.sqrt(axis[0] ** 2 + axis[1] ** 2 + axis[2] ** 2)
    if l < 1e-12:
        return (0.0, 0.0, 0.0, 1.0)
    half = math.radians(deg) * 0.5
    s = math.sin(half) / l
    return (axis[0] * s, axis[1] * s, axis[2] * s, math.cos(half))


def qworld_compose(rot_ops):
    """Compose a sequence of (world_axis, deg) rotations applied in list order."""
    q = (0.0, 0.0, 0.0, 1.0)
    for axis, deg in rot_ops:
        if abs(deg) > 1e-7:
            q = qmul(qaxis(axis, deg), q)
    return qnorm(q)


def compute_world_rest_transforms(gltf, overrides=None):
    """Compute world (pos, rot, scale) per node index and parent map."""
    overrides = overrides or {}
    nodes = gltf['nodes']
    parent = {}
    for i, node in enumerate(nodes):
        for child in node.get('children', []):
            parent[child] = i

    cache = {}

    def _resolve(idx):
        if idx in cache:
            return cache[idx]
        node = nodes[idx]
        ovr_t, ovr_r = overrides.get(idx, (None, None))
        t = tuple(ovr_t if ovr_t is not None else node.get('translation', (0.0, 0.0, 0.0)))
        r = qnorm(tuple(ovr_r if ovr_r is not None else node.get('rotation', (0.0, 0.0, 0.0, 1.0))))
        sc = tuple(node.get('scale', (1.0, 1.0, 1.0)))
        if idx not in parent:
            cache[idx] = (t, r, sc)
        else:
            pt, pr, psc = _resolve(parent[idx])
            st = (t[0] * psc[0], t[1] * psc[1], t[2] * psc[2])
            rt = qvec(pr, st)
            cache[idx] = (
                (pt[0] + rt[0], pt[1] + rt[1], pt[2] + rt[2]),
                qnorm(qmul(pr, r)),
                (psc[0] * sc[0], psc[1] * sc[1], psc[2] * sc[2]),
            )
        return cache[idx]

    for i in range(len(nodes)):
        _resolve(i)
    return cache, parent


def world_delta_to_local_rot(node_idx, world_delta_q, gltf, rest_world_rots):
    """Convert a world-space delta quaternion to the node's local rotation quaternion."""
    rest_local = qnorm(tuple(gltf['nodes'][node_idx].get('rotation', (0.0, 0.0, 0.0, 1.0))))
    w = rest_world_rots[node_idx]
    local_delta = qmul(qinv(w), qmul(world_delta_q, w))
    return qnorm(qmul(rest_local, local_delta))


def world_delta_to_local_trans(node_idx, world_delta_vec, gltf, rest_world_rots, rest_world_scales, parent_map):
    """Convert a world-space translation offset to local translation relative to rest."""
    rest_t = tuple(gltf['nodes'][node_idx].get('translation', (0.0, 0.0, 0.0)))
    if node_idx not in parent_map:
        return (
            rest_t[0] + world_delta_vec[0],
            rest_t[1] + world_delta_vec[1],
            rest_t[2] + world_delta_vec[2],
        )
    p = parent_map[node_idx]
    pw_rot = rest_world_rots[p]
    pw_sc = rest_world_scales[p]
    unrot = qvec(qinv(pw_rot), world_delta_vec)
    local_delta = (
        unrot[0] / (pw_sc[0] or 1.0),
        unrot[1] / (pw_sc[1] or 1.0),
        unrot[2] / (pw_sc[2] or 1.0),
    )
    return (
        rest_t[0] + local_delta[0],
        rest_t[1] + local_delta[1],
        rest_t[2] + local_delta[2],
    )


def _append_accessor(gltf, bin_buf, data_type, values):
    while len(bin_buf) % 4 != 0:
        bin_buf.append(0)
    offset = len(bin_buf)
    if data_type == 'SCALAR':
        raw = struct.pack('<' + 'f' * len(values), *values)
        vmin = [min(values)]
        vmax = [max(values)]
    else:
        k = len(values[0])
        flat = [c for item in values for c in item]
        raw = struct.pack('<' + 'f' * len(flat), *flat)
        vmin = [min(item[j] for item in values) for j in range(k)]
        vmax = [max(item[j] for item in values) for j in range(k)]
    bin_buf.extend(raw)

    bv_idx = len(gltf['bufferViews'])
    gltf['bufferViews'].append({'buffer': 0, 'byteOffset': offset, 'byteLength': len(raw)})
    acc_idx = len(gltf['accessors'])
    gltf['accessors'].append({
        'bufferView': bv_idx,
        'componentType': COMPONENT_FLOAT,
        'count': len(values),
        'type': data_type,
        'min': vmin,
        'max': vmax,
    })
    return acc_idx


def replace_animation_clip(gltf, blob, clip_name, times, rot_tracks, trans_tracks):
    """Replace an animation clip's channels & samplers while keeping other clips intact."""
    target_idx = None
    for idx, anim in enumerate(gltf.get('animations', [])):
        if anim.get('name') == clip_name:
            target_idx = idx
            break
    if target_idx is None:
        raise KeyError(f'Clip {clip_name!r} not found')

    bin_buf = bytearray(blob)
    time_acc = _append_accessor(gltf, bin_buf, 'SCALAR', times)
    samplers = []
    channels = []

    for node_idx, rots in sorted(rot_tracks.items()):
        out_acc = _append_accessor(gltf, bin_buf, 'VEC4', rots)
        s_idx = len(samplers)
        samplers.append({'input': time_acc, 'interpolation': 'LINEAR', 'output': out_acc})
        channels.append({'sampler': s_idx, 'target': {'node': node_idx, 'path': 'rotation'}})

    for node_idx, pts in sorted(trans_tracks.items()):
        out_acc = _append_accessor(gltf, bin_buf, 'VEC3', pts)
        s_idx = len(samplers)
        samplers.append({'input': time_acc, 'interpolation': 'LINEAR', 'output': out_acc})
        channels.append({'sampler': s_idx, 'target': {'node': node_idx, 'path': 'translation'}})

    gltf['animations'][target_idx] = {
        'name': clip_name,
        'channels': channels,
        'samplers': samplers,
    }
    return bytes(bin_buf)
