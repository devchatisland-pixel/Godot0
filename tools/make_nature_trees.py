"""The trees of the nature zone and the palms of its beaches (own models, CC0):

  FREEMODELS/curated/nature_trees.glb   one node per plant (oak, elm, birch, pine, bush, palm_a, palm_b,
      palm_c), its foot at the origin, units = cells, and a lighter <name>_far of each for the
      zoomed out view

The trees are those of the parks (tools/park_trees.py) with fewer triangles, since thousands of them
stand on the map. scripts/generation/forest_sites.gd says where they grow.

Usage:  python tools/make_nature_trees.py
Needs:  numpy, Pillow (make_drive_in.py).
"""
import os
import numpy as np

import make_vegas_buildings as V
import vegas_parts as P
from park_trees import MATERIALS as TREES, ROUGH, leaves

MATERIALS = dict(TREES)
MATERIALS.update({k: (V.lin(c), None, 0.0, 1.0) for k, c in {
    'shade': '#4f8f45', 'sand_shade': '#cfbb86',
    'palm_a': '#4c8a45', 'palm_b': '#62a04c', 'palm_c': '#7fb556',
    'trunk_a': '#a48a63', 'trunk_b': '#8a7150', 'nut': '#6d4d30',
}.items()})
UP = (0, 1, 0)


def shade(m, mat, r, y=0.02, n=10):
    a = np.linspace(0, 2 * np.pi, n + 1)
    p = [(r * np.cos(t), y, r * np.sin(t)) for t in a]
    for k in range(n):
        m.tris(mat, [(0, y, 0), p[k + 1], p[k]], [UP] * 3)


def broadleaf(name, tone, bark, trunk, crown, lumps, seed):
    m, rng = V.Model(name), np.random.default_rng(seed)
    rx, ry = crown
    cy = trunk + ry * 0.8
    shade(m, 'shade', rx * 0.95)
    P.lathe(m, bark, 0, 0, [(0.055, 0), (0.034, trunk + ry * 0.4)], 5)
    low, high = trunk - ry * 0.1, cy + ry
    for i in range(lumps):
        a = 2 * np.pi * i / lumps + rng.uniform(-0.25, 0.25)
        k, s = rng.uniform(0.46, 0.56), rng.uniform(0.6, 0.7)
        at = (rx * k * np.cos(a), cy + ry * rng.uniform(-0.36, 0.0), rx * k * np.sin(a))
        leaves(m, tone, at, (rx * s, ry * s * 0.95, rx * s), rng, low, high, ROUGH, 0.25)
    leaves(m, tone, (0, cy + ry * 0.34, 0), (rx * 0.7, ry * 0.66, rx * 0.7), rng, low, high, flat=0.4)
    return m


def cones(m, tiers, n, r, y0, step, high, rng, tones):
    for i in range(tiers):
        r0, y = r * (1 - i / (tiers + 0.6)), y0 + step * i
        a = np.linspace(0, 2 * np.pi, n + 1) + rng.uniform(0, 1)
        rr = r0 * rng.uniform(0.88, 1.1, n)
        rr = np.append(rr, rr[0])
        for k in range(n):
            p = np.array([(rr[k] * np.cos(a[k]), y, rr[k] * np.sin(a[k])), (0, y + high, 0), (rr[k + 1] * np.cos(a[k + 1]), y, rr[k + 1] * np.sin(a[k + 1]))])
            q = np.cross(p[1] - p[0], p[2] - p[0])
            m.tris('pine' + tones[i], p, [q / np.linalg.norm(q)] * 3)


def pine(name):
    m, rng = V.Model(name), np.random.default_rng(9)
    shade(m, 'shade', 0.42)
    P.lathe(m, 'bark', 0, 0, [(0.05, 0), (0.035, 0.32)], 5)
    cones(m, 5, 8, 0.42, 0.22, 0.27, 0.44, rng, ('_a', '_b', '_b', '_c', '_c'))
    return m


def bush(name):
    m, rng = V.Model(name), np.random.default_rng(12)
    shade(m, 'shade', 0.27, n=8)
    for x, z, r, h in ((-0.08, 0.02, 0.17, 0.17), (0.12, -0.05, 0.14, 0.13), (0.03, 0.13, 0.11, 0.1)):
        leaves(m, 'elm', (x, h * 0.75, z), (r, h, r), rng, -0.05, 0.36, ROUGH, 0.25)
    return m


def palm(name, height, lean, fronds, seed, far=False):
    """A leaning ringed trunk and a head of arched, feathered leaves, some nuts under them."""
    m, rng = V.Model(name), np.random.default_rng(seed)
    if not far:
        shade(m, 'sand_shade', 0.36)
    line = lambda t: np.array([lean * t ** 1.8, height * t, 0.0])
    rings, sides = (2, 3) if far else (6, 5)
    a = np.linspace(0, 2 * np.pi, sides + 1)
    for i in range(rings):
        t0, t1 = i / rings, (i + 1) / rings
        r0, r1 = (0.05 - 0.02 * t0) * (1.25 if i == 0 else 1.0), (0.05 - 0.02 * t1) * 0.88
        for k in range(sides):
            n0, n1 = (np.array([np.cos(u), 0, np.sin(u)]) for u in (a[k], a[k + 1]))
            P.quad(m, 'trunk_a' if i % 2 else 'trunk_b', [line(t0) + n0 * r0, line(t0) + n1 * r0, line(t1) + n1 * r1, line(t1) + n0 * r1], [n0, n1, n1, n0])
    top = line(1.0)
    parts = 3 if far else 7
    for f in range(fronds):
        upper = f % 2 == 1                                      # every other leaf stands higher
        u = 2 * np.pi * f / fronds + rng.uniform(-0.18, 0.18)
        out, side = np.array([np.cos(u), 0, np.sin(u)]), np.array([-np.sin(u), 0, np.cos(u)])
        L = rng.uniform(0.56, 0.68) * (0.86 if upper else 1.0)
        rise, drop = (0.34, 0.42) if upper else (0.2, 0.5)
        rib = lambda s: top + out * L * s * (1 - 0.12 * s) + np.array([0, rise * s - drop * s * s, 0])
        for k in range(parts):
            s0, s1 = k / parts, (k + 1) / parts
            w = 0.21 * np.sin(np.pi * min(0.97, (s0 + 0.16) ** 0.75))
            tone = ('_c' if upper else '_b') if k * 2 >= parts else ('_b' if upper else '_a')
            for q in (-1, 1):
                tip = rib(min(1.0, s1 + 0.09)) + side * q * w - np.array([0, w * 0.42, 0])
                p = np.array([rib(s0), rib(s1), tip])
                n = np.cross(p[1] - p[0], p[2] - p[0])
                if n[1] < 0:
                    p, n = p[::-1], -n
                n = n / np.linalg.norm(n) + np.array([0, 0.6, 0])
                m.tris('palm' + tone, p, [n / np.linalg.norm(n)] * 3)
    if not far:
        for k in range(3):
            u = 2.1 * k + 0.5
            P.lathe(m, 'nut', top[0] + 0.05 * np.cos(u), 0.05 * np.sin(u), [(0.0, height - 0.085), (0.032, height - 0.05), (0.0, height - 0.015)], 5)
    return m


def far_tree(name, tone, trunk, crown, seed):
    m, rng = V.Model(name), np.random.default_rng(seed)
    rx, ry = crown
    leaves(m, tone, (0, trunk + ry * 0.85, 0), (rx, ry * 1.1, rx), rng, trunk - ry * 0.2, trunk + ry * 2, ROUGH)
    return m


def far_pine(name):
    m = V.Model(name)
    cones(m, 2, 5, 0.42, 0.16, 0.55, 1.0, np.random.default_rng(9), ('_b', '_c'))
    return m


OAK, ELM, BIRCH = (0.42, (0.62, 0.5)), (0.5, (0.5, 0.62)), (0.5, (0.36, 0.52))
PALMS = (('palm_a', 1.3, 0.24, 10, 21), ('palm_b', 1.08, 0.42, 10, 22), ('palm_c', 1.52, 0.12, 11, 23))
MODELS = [
    broadleaf('oak', 'oak', 'bark', *OAK, 4, 1), broadleaf('elm', 'elm', 'bark', *ELM, 3, 5),
    broadleaf('birch', 'light', 'birch', *BIRCH, 3, 7), pine('pine'), bush('bush'), *(palm(*p) for p in PALMS),
    far_tree('oak_far', 'oak', *OAK, 1), far_tree('elm_far', 'elm', *ELM, 5), far_tree('birch_far', 'light', *BIRCH, 7),
    far_pine('pine_far'), far_tree('bush_far', 'elm', -0.02, (0.2, 0.15), 3),
    *(palm(p[0] + '_far', *p[1:3], 7, p[4], far=True) for p in PALMS),
]

if __name__ == '__main__':
    for m in MODELS:
        lo, hi = m.size()
        print('%-11s size %s  %4d triangles' % (m.name, np.round(hi - lo, 2), sum(len(np.concatenate(p)) for p, _ in m.parts.values())))
    used = set().union(*(m.parts for m in MODELS))
    V.write_pack(MODELS, os.path.join(V.CUR, 'nature_trees.glb'), 'nature_trees', {k: v for k, v in MATERIALS.items() if k in used})
