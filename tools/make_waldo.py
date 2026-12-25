"""Waldo's head (the pixel art of "NES - Wheres Waldo -Waldo" by Carl.Kirsch, CC-BY-4.0) as
FREEMODELS/curated/waldo.glb: 1 cell high, its cut-off bottom at y = 0, looking to +Z. The colours of
its one-row palette texture become plain materials (a palette blurs when it is drawn small).

Usage:  python tools/make_waldo.py [FREEMODELS/_incoming/nes_-_wheres_waldo_-waldo.glb]
"""
import io
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_vegas_buildings as V
from extract_prison_map import local
from split_glb_pack import read_glb

SRC = os.path.join(V.CUR, '..', '_incoming', 'nes_-_wheres_waldo_-waldo.glb')
HEIGHT = 1.0


def main(src):
    j, blob = read_glb(src)

    def view(i):
        v = j['bufferViews'][i]
        return blob[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']], v.get('byteStride')

    def read(i):
        a = j['accessors'][i]
        kind = {5123: '<u2', 5125: '<u4', 5126: '<f4'}[a['componentType']]
        n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}[a['type']]
        data, stride = view(a['bufferView'])
        width = np.dtype(kind).itemsize * n
        start = a.get('byteOffset', 0)
        return np.array([np.frombuffer(data, kind, n, start + k * (stride or width)) for k in range(a['count'])])

    palette = Image.open(io.BytesIO(view(j['images'][0]['bufferView'])[0])).convert('RGB')
    m, materials = V.Model('waldo'), {}

    def walk(i, at):
        node = j['nodes'][i]
        at = at @ local(node)
        for prim in j['meshes'][node['mesh']]['primitives'] if 'mesh' in node else []:
            index = read(prim['indices']).reshape(-1, 3)
            pos = read(prim['attributes']['POSITION']) @ at[:3, :3].T + at[:3, 3]
            nrm = read(prim['attributes']['NORMAL']) @ np.linalg.inv(at[:3, :3])
            nrm /= np.linalg.norm(nrm, axis=1)[:, None]
            u = read(prim['attributes']['TEXCOORD_0'])[index].mean(1)[:, 0]
            for tri, x in zip(index, np.clip((u * palette.width).astype(int), 0, palette.width - 1)):
                name = '#%02x%02x%02x' % palette.getpixel((int(x), 0))
                materials[name] = (V.lin(name), None, 0.0, 1.0)
                m.tris(name, pos[tri], nrm[tri])
        for k in node.get('children', []):
            walk(k, at)

    for root in j['scenes'][j.get('scene', 0)]['nodes']:
        walk(root, np.eye(4))
    every = np.concatenate([np.concatenate(p).reshape(-1, 3) for p, _ in m.parts.values()])
    lo, hi = every.min(0), every.max(0)
    foot = np.array([(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2])
    for p, _ in m.parts.values():
        p[:] = [(q - foot) * HEIGHT / (hi[1] - lo[1]) for q in p]
    V.write_pack([m], os.path.join(V.CUR, 'waldo.glb'), 'waldo_pack', materials)
    print('waldo', np.round((hi - lo) * HEIGHT / (hi[1] - lo[1]), 2), {k: sum(len(q) for q in p) for k, (p, _) in m.parts.items()})


if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else SRC)
