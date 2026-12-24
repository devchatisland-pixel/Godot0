"""The trees of the parks (own models, CC0): oaks, elms, birches and pines, their crowns in uneven lumps
of leaves, darker below and lighter above. Used by tools/make_central_park.py, tools/make_city_parks.py
and tools/make_nature_trees.py, which put MATERIALS among theirs.
"""
import numpy as np

import make_vegas_buildings as V
import vegas_parts as P

MATERIALS = {k: (V.lin(c), None, 0.0, 1.0) for k, c in {
    'bark': '#7a614d', 'birch': '#dcd8cd',
    'oak_a': '#3f7d45', 'oak_b': '#4f9150', 'oak_c': '#62a457',
    'elm_a': '#4c8743', 'elm_b': '#619d4c', 'elm_c': '#78b057',
    'light_a': '#6b9a49', 'light_b': '#83b055', 'light_c': '#9ac263',
    'pine_a': '#2f6650', 'pine_b': '#3b7759', 'pine_c': '#4a8763',
}.items()}


def cross3(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def fast_quad(m, mat, pts, n):
    """vegas_parts.quad without numpy.cross, which takes most of the time for a model this big."""
    p = [tuple(map(float, q)) for q in pts]
    n = np.broadcast_to(np.asarray(n, float), (4, 3))
    d = lambda a, b: (b[0] - a[0], b[1] - a[1], b[2] - a[2])
    c0, c1 = cross3(d(p[0], p[1]), d(p[0], p[2])), cross3(d(p[0], p[2]), d(p[0], p[3]))
    if sum((u + v) * w for u, v, w in zip(c0, c1, n.sum(0))) < 0:
        p, n = p[::-1], n[::-1]
    for t in ((0, 1, 2), (0, 2, 3)):
        c = cross3(d(p[t[0]], p[t[1]]), d(p[t[0]], p[t[2]]))
        if c[0] ** 2 + c[1] ** 2 + c[2] ** 2 > 1e-20:
            m.tris(mat, [p[k] for k in t], n[list(t)])


P.quad = fast_quad


def ico(fine=True):
    t = (1 + 5 ** 0.5) / 2
    v = [(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)]
    v = [np.array(p) / np.linalg.norm(p) for p in v]
    f = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
         (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    if not fine:
        return np.array(v), f
    mid, out = {}, []
    def half(a, b):
        k = (min(a, b), max(a, b))
        if k not in mid:
            q = v[a] + v[b]
            v.append(q / np.linalg.norm(q))
            mid[k] = len(v) - 1
        return mid[k]
    for a, b, c in f:
        ab, bc, ca = half(a, b), half(b, c), half(c, a)
        out += [(a, ab, ca), (b, bc, ab), (c, ca, bc), (ab, bc, ca)]
    return np.array(v), out


ICO_V, ICO_F = ico()
ROUGH = ico(fine=False)                                        # 20 faces instead of 80


def leaves(m, tone, c, r, rng, low, high, ball=(ICO_V, ICO_F), flat=1.0):
    """A lump of leaves: an uneven ball, darker below and lighter above (low..high = the whole crown)."""
    v = ball[0] * (1 + rng.uniform(-0.1, 0.1, (len(ball[0]), 1))) * np.asarray(r) + np.asarray(c)
    for f in ball[1]:
        p = v[list(f)]
        n = np.cross(p[1] - p[0], p[2] - p[0])
        n = n / np.linalg.norm(n)
        if n[1] < -0.75:
            continue
        # Soft light: half the flat side (`flat`: less of it), half the round of the ball.
        out = [(q - c) / np.linalg.norm(q - c) for q in p]
        ns = [(n * flat + b) / np.linalg.norm(n * flat + b) for b in out]
        light = 0.55 * (p[:, 1].mean() - low) / (high - low) + 0.45 * (n[1] * 0.5 + 0.5) + rng.uniform(-0.05, 0.05)
        m.tris(tone + ('_a' if light < 0.42 else '_b' if light < 0.68 else '_c'), p, ns)


def broadleaf(tone, bark, trunk, crown, lumps, seed):
    """A tree: trunk height, crown (half width, half height), number of lumps of leaves round its middle."""
    m, rng = V.Model('x'), np.random.default_rng(seed)
    rx, ry = crown
    cy = trunk + ry * 0.8
    P.lathe(m, bark, 0, 0, [(0.062, 0), (0.04, 0.1), (0.032, trunk + ry * 0.5)], 7)
    low, high = trunk - ry * 0.1, cy + ry
    turn = rng.uniform(0, 6.28)
    for i in range(lumps):
        a = turn + 2 * np.pi * i / lumps + rng.uniform(-0.25, 0.25)
        k = rng.uniform(0.46, 0.56)
        at = (rx * k * np.cos(a), cy + ry * rng.uniform(-0.36, 0.05), rx * k * np.sin(a))
        P.beam(m, bark, (0, trunk * 0.75, 0), (at[0] * 0.7, at[1] - ry * 0.2, at[2] * 0.7), 0.024)
        s = rng.uniform(0.54, 0.64)
        leaves(m, tone, at, (rx * s, ry * s * 0.95, rx * s), rng, low, high)
    leaves(m, tone, (rng.uniform(-0.04, 0.04), cy + ry * 0.36, rng.uniform(-0.04, 0.04)), (rx * 0.66, ry * 0.64, rx * 0.66), rng, low, high)
    return m


def pine(seed):
    m, rng = V.Model('x'), np.random.default_rng(seed)
    P.lathe(m, 'bark', 0, 0, [(0.05, 0), (0.035, 0.34)], 7)
    tiers, n = 5, 9
    for i in range(tiers):
        r0, y0 = 0.4 * (1 - i / (tiers + 0.6)), 0.24 + 0.27 * i
        y1 = y0 + 0.44
        a = np.linspace(0, 2 * np.pi, n + 1) + rng.uniform(0, 1)
        rr = r0 * rng.uniform(0.88, 1.1, n)
        rr = np.append(rr, rr[0])
        for k in range(n):
            p = np.array([(rr[k] * np.cos(a[k]), y0, rr[k] * np.sin(a[k])), (0, y1, 0), (rr[k + 1] * np.cos(a[k + 1]), y0, rr[k + 1] * np.sin(a[k + 1]))])
            q = np.cross(p[1] - p[0], p[2] - p[0])
            if q[1] < 0:
                p, q = p[::-1], -q
            m.tris('pine' + ('_a', '_b', '_b', '_c', '_c')[i], p, [q / np.linalg.norm(q)] * 3)
    return m


# Kind: (models, how often, half width of the crown).
SPECIES = {
    'oak': ([broadleaf('oak', 'bark', 0.42, (0.62, 0.5), 5, s) for s in (1, 2, 3)], 0.36, 0.62),
    'elm': ([broadleaf('elm', 'bark', 0.5, (0.5, 0.62), 4, s) for s in (4, 5, 6)], 0.34, 0.5),
    'birch': ([broadleaf('light', 'birch', 0.5, (0.36, 0.52), 3, s) for s in (7, 8)], 0.18, 0.36),
    'pine': ([pine(s) for s in (9, 10)], 0.12, 0.4),
}


def plant(m, x, z, kind, size, rng, y):
    """One of the models of `kind`, turned at random, its foot at (x, y, z)."""
    sub = SPECIES[kind][0][rng.integers(len(SPECIES[kind][0]))]
    a = rng.uniform(0, 2 * np.pi)
    c, s = np.cos(a), np.sin(a)
    R = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
    for mat, (pos, nrm) in sub.parts.items():
        m.tris(mat, np.concatenate(pos) @ R.T * size + (x, y, z), np.concatenate(nrm) @ R.T)
