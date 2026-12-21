"""Pack the approved Meshy skinned GLBs for the cafe renderer."""
import argparse
import io
import json
import struct
from pathlib import Path

import numpy as np
from PIL import Image


def matrix(node):
    if 'matrix' in node:
        return np.array(node['matrix']).reshape(4, 4).T
    x, y, z, w = node.get('rotation', [0, 0, 0, 1])
    m = np.eye(4)
    m[:3, :3] = np.array([
        [1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)],
        [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)],
        [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)],
    ]) @ np.diag(node.get('scale', [1, 1, 1]))
    m[:3, 3] = node.get('translation', [0, 0, 0])
    return m


def pack(path, output):
    data = path.read_bytes()
    magic, version, length, json_length, kind = struct.unpack_from('<5I', data)
    assert (magic, version, length, kind) == (0x46546c67, 2, len(data), 0x4e4f534a)
    spec = json.loads(data[20:20+json_length])
    binary = memoryview(data)[28+json_length:]
    types = {5121: np.dtype('u1'), 5123: np.dtype('<u2'), 5125: np.dtype('<u4'), 5126: np.dtype('<f4')}
    count = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}

    def view(index):
        v = spec['bufferViews'][index]
        offset = v.get('byteOffset', 0)
        return binary[offset:offset+v['byteLength']]

    def attr(index):
        a = spec['accessors'][index]
        v = spec['bufferViews'][a['bufferView']]
        dtype, n = types[a['componentType']], count[a['type']]
        return np.ndarray((a['count'], n), dtype, buffer=view(a['bufferView']),
                          offset=a.get('byteOffset', 0), strides=(v.get('byteStride', dtype.itemsize*n), dtype.itemsize)).copy()

    worlds = {}
    nodes = spec['nodes']

    def walk(i, parent):
        worlds[i] = parent @ matrix(nodes[i])
        for child in nodes[i].get('children', []):
            walk(child, worlds[i])

    for root in spec['scenes'][spec.get('scene', 0)]['nodes']:
        walk(root, np.eye(4))
    mesh_node = next(n for n in nodes if 'mesh' in n)
    skin = spec['skins'][mesh_node['skin']]
    primitive = spec['meshes'][mesh_node['mesh']]['primitives'][0]
    attrs = primitive['attributes']
    pos, normals = attr(attrs['POSITION']), attr(attrs['NORMAL'])
    uv, joints, weights = attr(attrs['TEXCOORD_0']), attr(attrs['JOINTS_0']), attr(attrs['WEIGHTS_0'])
    indices = attr(primitive['indices']).reshape(-1)
    inverse = attr(skin['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1)
    transforms = np.array([worlds[i] for i in skin['joints']]) @ inverse
    # Apply bind matrices once. Cafe coordinates face -Z and keep metres.
    pos = (np.einsum('nvab,nb->nva', transforms[joints], np.column_stack([pos, np.ones(len(pos))])) * weights[:,:,None]).sum(1)[:, :3]
    normals = (np.einsum('nvab,nb->nva', transforms[joints], np.column_stack([normals, np.zeros(len(normals))])) * weights[:,:,None]).sum(1)[:, :3]
    base = pos[:, 1].min()
    scale = 1.32 / np.ptp(pos[:, 1])
    def points(p):
        return (p - np.array([0, base, 0])) * np.array([-scale, scale, -scale])
    pos = points(pos)
    normals *= [-1, 1, -1]
    normals /= np.maximum(1e-9, np.linalg.norm(normals, axis=1, keepdims=True))
    assert len(pos) < 65536 and len(skin['joints']) < 256
    assert np.isfinite(pos).all() and np.isfinite(weights).all()
    names = [nodes[i]['name'].split(':')[-1] for i in skin['joints']]
    locations = points(np.array([worlds[i][:3, 3] for i in skin['joints']]))
    payload = bytearray(struct.pack('<4sIII', b'CAV1', len(pos), len(indices), len(names)))
    for name, location in zip(names, locations):
        text = name.encode('ascii'); payload.extend(struct.pack('<B', len(text))); payload.extend(text)
        payload.extend(np.asarray(location, dtype='<f4').tobytes())
    for values in (pos, normals, uv, weights):
        payload.extend(np.asarray(values, dtype='<f4').tobytes())
    payload.extend(np.asarray(joints, dtype='u1').tobytes())
    payload.extend(np.asarray(indices, dtype='<u2').tobytes())
    output.with_suffix('.bin').write_bytes(payload)
    material = spec['materials'][primitive['material']]['pbrMetallicRoughness']
    texture = spec['textures'][material['baseColorTexture']['index']]
    image = spec['images'][texture['source']]
    source = Image.open(io.BytesIO(view(image['bufferView']))).convert('RGB')
    source.thumbnail((1024, 1024), Image.Resampling.LANCZOS)
    source.save(output.with_suffix('.webp'), quality=86, method=6)
    print(output.name, len(pos), len(indices)//3, len(names))


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('source', type=Path)
    parser.add_argument('output', type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    for name in ('man', 'woman'):
        pack(args.source / f'{name}-A-rigged.glb', args.output / f'avatar-{name}-v1')
