"""Central Park (own model, CC0): a quiet park of 30 x 24 cells. Lawns, winding gravel paths, a natural
lake, groups of trees, shrubs, a few flowerbeds and benches; no attraction, no building, nothing moves.

  FREEMODELS/curated/central_park.glb   two nodes (units = cells), the middle of the park at the
      origin, +X east, +Z south: `ground` (lawn, paths, lake, plants, benches) and `trees`.
      Drawn by scripts/world/central_park.gd.

The camera looks from the south-east.

Usage:  python tools/make_central_park.py
Needs:  numpy, Pillow (make_drive_in.py).
"""
import os
import numpy as np

import make_vegas_buildings as V
import make_drive_in as D
import make_city_parks as C
import vegas_parts as P

lin = V.lin
MATERIALS = dict(C.MATERIALS)
MATERIALS.update({k: (lin(c), None, 0.0, 1.0) for k, c in {
    'meadow': '#74b957', 'shade': '#66a94f', 'gravel': '#e2d8c0', 'gravel_edge': '#c3b896',
    'shore': '#a9b77c', 'shallow': '#7dbfd6', 'lake': '#62abcd', 'deep': '#549dc2',
    'rock': '#a7a39c', 'rock_light': '#bdb9b0', 'reed': '#6d9a4c', 'pad': '#5f9f58',
    'bark': '#7a614d', 'birch': '#dcd8cd',
    'oak_a': '#3f7d45', 'oak_b': '#4f9150', 'oak_c': '#62a457',
    'elm_a': '#4c8743', 'elm_b': '#619d4c', 'elm_c': '#78b057',
    'light_a': '#6b9a49', 'light_b': '#83b055', 'light_c': '#9ac263',
    'pine_a': '#2f6650', 'pine_b': '#3b7759', 'pine_c': '#4a8763',
    'lavender': '#a99bd0', 'cream': '#f4ead2', 'rose': '#dfa3ae',
}.items()})

W, H = 30.0, 24.0
LAWN, EDGE, PATH = C.LAWN, 0.0505, 0.056
UP = (0, 1, 0)
# Ground left free for the billboard of ScenicProps (AmenitiesPlanner.BILLBOARD_SPOT): x0, x1, z0, z1.
BILLBOARD = (-11.4, -5.6, -12.0, -10.6)


# --- helpers ----------------------------------------------------------------------------------------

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


def smooth_line(pts, n=10, closed=False):
    """A soft line through all the points (Catmull-Rom)."""
    p = [np.asarray(q, float) for q in pts]
    k = len(p)
    at = (lambda i: p[i % k]) if closed else (lambda i: p[min(max(i, 0), k - 1)])
    out = []
    for i in range(k if closed else k - 1):
        a, b, c, d = at(i - 1), at(i), at(i + 1), at(i + 2)
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out if closed else out + [p[-1]]


def grown(pts, g):
    """A closed outline moved outwards by g."""
    n = len(pts)
    area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pts, pts[1:] + pts[:1]))
    out = []
    for i in range(n):
        d = pts[(i + 1) % n] - pts[i - 1]
        out.append(pts[i] + np.array([d[1], -d[0]]) / np.linalg.norm(d) * g * np.sign(area))
    return out


def fill(m, mat, pts, y):
    """A flat shape of any simple outline (ear clipping)."""
    pts = [np.asarray(p, float) for p in pts]
    turn = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    if sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(pts, pts[1:] + pts[:1])) < 0:
        pts = pts[::-1]
    left = list(range(len(pts)))
    while len(left) >= 3:
        for i in range(len(left)):
            a, b, c = left[i - 1], left[i], left[(i + 1) % len(left)]
            A, B, Q = pts[a], pts[b], pts[c]
            if len(left) > 3 and (turn(A, B, Q) <= 1e-12 or any(
                    turn(A, B, pts[k]) >= 0 and turn(B, Q, pts[k]) >= 0 and turn(Q, A, pts[k]) >= 0
                    for k in left if k not in (a, b, c))):
                continue
            m.tris(mat, [(p[0], y, p[1]) for p in (Q, B, A)], [UP] * 3)
            left.pop(i)
            break
        else:
            raise ValueError('outline crosses itself')


def inside(p, pts):
    x, z = p
    odd = False
    for a, b in zip(pts, pts[1:] + pts[:1]):
        if (a[1] > z) != (b[1] > z) and x < (b[0] - a[0]) * (z - a[1]) / (b[1] - a[1]) + a[0]:
            odd = not odd
    return odd


# --- the plan ---------------------------------------------------------------------------------------

LAKE = smooth_line([(-8.3, -2.3), (-7.0, -4.9), (-4.0, -5.7), (-1.2, -4.7), (1.6, -5.2), (4.2, -4.3), (4.9, -2.1),
                    (3.0, -0.5), (0.4, -0.7), (-1.6, 0.6), (-4.4, 1.5), (-7.2, 0.4)], 8, True)
WALK = smooth_line([(-9.5, -2.2), (-8.0, -6.0), (-4.2, -7.0), (-1.2, -6.1), (1.8, -6.5), (5.2, -5.3), (6.3, -2.0),
                    (3.7, 0.8), (0.9, 0.7), (-1.0, 1.9), (-4.4, 2.8), (-8.2, 1.6)], 8, True)


def on_walk(x, z):
    return min(WALK, key=lambda p: (p[0] - x) ** 2 + (p[1] - z) ** 2)


# (line, width): the walk round the lake, then the ways in and the path through the southern lawns.
PATHS = [
    (WALK + WALK[:2], 0.5),
    (smooth_line([(-15.0, 1.5), (-13.2, 1.4), (-11.4, 0.4), on_walk(-9.4, -0.6)]), 0.56),
    (smooth_line([(2.5, -12.0), (2.4, -10.4), (3.2, -8.6), on_walk(2.6, -6.5)]), 0.56),
    (smooth_line([(15.0, 0.5), (12.8, 0.4), (10.4, -1.1), (8.4, -1.4), on_walk(6.3, -1.4)]), 0.56),
    (smooth_line([(-2.5, 12.0), (-2.4, 10.2), (-1.2, 7.8), (-1.6, 5.0), on_walk(-2.0, 2.3)]), 0.56),
    (smooth_line([(-12.0, 0.9), (-12.3, 3.6), (-10.6, 6.4), (-7.0, 7.3), (-4.0, 6.9), (-1.35, 7.2)]), 0.42),
    (smooth_line([(-1.3, 7.9), (2.0, 8.9), (6.0, 8.8), (9.8, 7.2), (11.6, 4.2), (11.4, 0.1)]), 0.42),
    (smooth_line([(3.0, -9.0), (6.4, -9.2), (10.0, -8.0), (11.5, -4.8), (10.9, -0.9)]), 0.42),
]
# Open lawns, kept free of trees: x, z, half sizes.
OPEN = [(4.6, 4.9, 3.5, 1.9), (-6.4, 4.9, 1.8, 0.9), (8.4, -5.0, 1.3, 1.2), (-11.4, -4.9, 1.0, 1.5)]
# Flowerbeds beside the paths: x, z, half sizes, angle, colours.
BEDS = [(-3.5, 9.5, 0.75, 0.34, 80, ('lavender', 'cream')), (-0.85, 9.7, 0.75, 0.34, 95, ('cream', 'rose')),
        (12.6, 1.25, 0.8, 0.34, 0, ('rose', 'cream')), (-12.7, 2.2, 0.7, 0.32, 10, ('cream', 'lavender')),
        (3.6, -10.2, 0.32, 0.7, 0, ('lavender', 'cream')), (0.4, 2.0, 0.85, 0.34, 148, ('lavender', 'rose'))]
BENCH_EVERY = 3.3


def path_distance(x, z):
    """Distance from the edge of the nearest path."""
    best = 99.0
    for line, w in PATH_ARRAYS:
        best = min(best, np.sqrt(((line - (x, z)) ** 2).sum(1).min()) - w / 2)
    return best


def dense(line):
    out = []
    for a, b in zip(line, line[1:]):
        k = max(1, int(np.linalg.norm(b - a) / 0.08))
        out += [a + (b - a) * i / k for i in range(k)]
    return np.array(out + [line[-1]])


PATH_ARRAYS = [(dense(line), w) for line, w in PATHS]
LAKE_ARRAY = dense(LAKE + LAKE[:1])


def lake_distance(x, z):
    d = np.sqrt(((LAKE_ARRAY - (x, z)) ** 2).sum(1).min())
    return -d if inside((x, z), LAKE) else d


def benches():
    """(x, z, angle): along the paths on alternate sides, looking at the path; round the lake at the water."""
    out = []
    for n, (line, w) in enumerate(PATH_ARRAYS):
        step = np.linalg.norm(np.diff(line, axis=0), axis=1)
        s = np.concatenate([[0], np.cumsum(step)])
        at, side = 1.9, 1
        while at < s[-1] - 1.2:
            i = min(int(np.searchsorted(s, at)), len(line) - 2)
            d = (line[i + 1] - line[i - 1]) / np.linalg.norm(line[i + 1] - line[i - 1])
            normal = np.array([-d[1], d[0]])
            if n == 0:                                         # always on the outer side of the walk
                side = 1 if lake_distance(*(line[i] + normal)) > lake_distance(*(line[i] - normal)) else -1
            x, z = line[i] + normal * side * (w / 2 + 0.2)
            clear = abs(x) < W / 2 - 1 and abs(z) < H / 2 - 1 and path_distance(x, z) > 0.1 \
                and all(np.hypot(x - b[0], z - b[1]) > 1.1 for b in BEDS) and all(np.hypot(x - o[0], z - o[1]) > 1.6 for o in out)
            if clear:
                out.append((x, z, np.degrees(np.arctan2(-normal[0] * side, -normal[1] * side))))
                side = -side
            at += BENCH_EVERY if clear else 0.4
    return out


# --- trees ------------------------------------------------------------------------------------------

def ico():
    t = (1 + 5 ** 0.5) / 2
    v = [(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)]
    v = [np.array(p) / np.linalg.norm(p) for p in v]
    f = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
         (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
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


def leaves(m, tone, c, r, rng, low, high):
    """A lump of leaves: an uneven ball, darker below and lighter above (low..high = the whole crown)."""
    v = ICO_V * (1 + rng.uniform(-0.1, 0.1, (len(ICO_V), 1))) * np.asarray(r) + np.asarray(c)
    for f in ICO_F:
        p = v[list(f)]
        n = np.cross(p[1] - p[0], p[2] - p[0])
        n = n / np.linalg.norm(n)
        if n[1] < -0.75:
            continue
        # Soft light: half the flat side, half the round of the ball.
        ball = [(q - c) / np.linalg.norm(q - c) for q in p]
        ns = [(n + b) / np.linalg.norm(n + b) for b in ball]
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


def tree_places(benches_at):
    """(x, z, kind, size): a loose belt along the streets, then groups between the lawns."""
    rng = np.random.default_rng(1857)
    names = list(SPECIES)
    odds = np.array([SPECIES[k][1] for k in names])
    out = []

    def fits(x, z, r):
        if abs(x) > W / 2 - 0.3 - r or abs(z) > H / 2 - 0.3 - r:
            return False
        if BILLBOARD[0] - r < x < BILLBOARD[1] + r and BILLBOARD[2] - r < z < BILLBOARD[3] + r:
            return False
        if path_distance(x, z) < 0.24 + r * 0.45 or lake_distance(x, z) < 0.3 + r * 0.4:
            return False
        if any(((x - o[0]) / o[2]) ** 2 + ((z - o[1]) / o[3]) ** 2 < 1 for o in OPEN):
            return False
        if any(np.hypot(x - b[0], z - b[1]) < 0.85 + r * 0.5 for b in BEDS) or any(np.hypot(x - b[0], z - b[1]) < 0.4 + r * 0.6 for b in benches_at):
            return False
        # Nothing tall just in front of a bench or a bed, seen from the south-east.
        if any(0 < (x - b[0]) + (z - b[1]) < 2.2 and abs((x - b[0]) - (z - b[1])) < 0.7 for b in benches_at):
            return False
        if any(0 < (x - b[0]) + (z - b[1]) < 3.0 and abs((x - b[0]) - (z - b[1])) < 1.5 for b in BEDS):
            return False
        return all(np.hypot(x - t[0], z - t[1]) > (r + t[4]) * 0.86 for t in out)

    def plant(x, z, kind=None):
        kind = kind or names[rng.choice(len(names), p=odds / odds.sum())]
        size = rng.uniform(0.85, 1.2)
        if fits(x, z, SPECIES[kind][2] * size):
            out.append((x, z, kind, size, SPECIES[kind][2] * size))

    for _ in range(900):                                       # the belt
        t = rng.uniform(0, 2 * (W + H))
        d = 0.75 + abs(rng.normal(0, 0.55))
        x, z = ((t - W / 2, -H / 2 + d) if t < W else (W / 2 - d, t - W - H / 2) if t < W + H
                else (t - W - H - W / 2, H / 2 - d) if t < 2 * W + H else (-W / 2 + d, t - 2 * W - H - H / 2))
        if len(out) < 78:
            plant(x, z)
    for _ in range(95):                                        # groups, mostly of one kind
        cx, cz = rng.uniform(-W / 2, W / 2), rng.uniform(-H / 2, H / 2)
        kind = names[rng.choice(len(names), p=odds / odds.sum())]
        for _ in range(rng.integers(4, 9)):
            plant(cx + rng.normal(0, 0.95), cz + rng.normal(0, 0.95), kind if rng.random() < 0.7 else None)
    return out


def trees(m):
    rng = np.random.default_rng(5)
    for x, z, kind, size, _ in TREES:
        sub = SPECIES[kind][0][rng.integers(len(SPECIES[kind][0]))]
        a = rng.uniform(0, 2 * np.pi)
        c, s = np.cos(a), np.sin(a)
        R = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
        for mat, (pos, nrm) in sub.parts.items():
            m.tris(mat, np.concatenate(pos) @ R.T * size + (x, LAWN, z), np.concatenate(nrm) @ R.T)


# --- the ground -------------------------------------------------------------------------------------

def hedge_line(m, a, b, w=0.16, h=0.17):
    """The low clipped hedge along a street."""
    (x0, x1), (z0, z1) = sorted((a[0], b[0])), sorted((a[1], b[1]))
    C.hedge(m, x0 - w / 2, x1 + w / 2, z0 - w / 2, z1 + w / 2, h)


def stone(m, x, z, r, rng):
    v = ICO_V * (1 + rng.uniform(-0.12, 0.12, (len(ICO_V), 1))) * (r, r * 0.6, r * 0.8) + (x, LAWN + r * 0.15, z)
    for f in ICO_F:
        p = v[list(f)]
        n = np.cross(p[1] - p[0], p[2] - p[0])
        if n[1] > -1e-9:
            m.tris(('rock', 'rock_light')[int(n[1] > 0.6 * np.linalg.norm(n))], p, [n / np.linalg.norm(n)] * 3)


def lake(m):
    for mat, g, y in (('shore', 0.17, 0.0515), ('shallow', 0.0, 0.054), ('lake', -0.28, 0.0575), ('deep', -0.75, 0.061)):
        fill(m, mat, grown(LAKE, g), y)
    rng = np.random.default_rng(3)
    for i in rng.choice(len(LAKE), 30, replace=False):         # stones, a few together
        for _ in range(rng.integers(1, 4)):
            x, z = LAKE[i] + rng.normal(0, 0.09, 2)
            if path_distance(x, z) > 0.12:
                stone(m, x, z, rng.uniform(0.05, 0.12), rng)
    for i in (5, 7, 22, 37, 39, 57, 70, 72, 88):               # reeds
        for _ in range(12):
            x, z = LAKE[i] + rng.normal(0, 0.11, 2)
            h = rng.uniform(0.12, 0.25)
            P.beam(m, 'reed', (x, 0.05, z), (x + rng.uniform(-0.04, 0.04), 0.05 + h, z + rng.uniform(-0.04, 0.04)), 0.014)
    for cx, cz in ((-6.4, -3.4), (3.4, -2.2), (-3.6, 0.2)):    # water lilies
        for _ in range(8):
            x, z, r = cx + rng.normal(0, 0.3), cz + rng.normal(0, 0.22), rng.uniform(0.05, 0.085)
            C.disc(m, 'pad', x, z, r, 0.0635, seg=9)
            if rng.random() < 0.3:
                C.flower(m, 'white', x, z, 0.0635, 0.03)


def flowerbed(m, cx, cz, rx, rz, angle, mix, rng):
    """A soft oval of low plants, without an edging."""
    a = np.radians(angle)
    at = lambda u, v: (cx + u * np.cos(a) - v * np.sin(a), cz + u * np.sin(a) + v * np.cos(a))
    t = np.linspace(0, 2 * np.pi, 30, endpoint=False)
    C.outline(m, 'soil', [at(rx * np.cos(q) * (1 + 0.05 * np.sin(3 * q)), rz * np.sin(q)) for q in t], 0.053)
    for u in np.arange(-rx, rx, 0.082):
        for v in np.arange(-rz, rz, 0.082):
            u2, v2 = u + rng.uniform(-0.02, 0.02), v + rng.uniform(-0.02, 0.02)
            q = (u2 / rx) ** 2 + (v2 / rz) ** 2
            if q > 0.86:
                continue
            x, z = at(u2, v2)
            P.lathe(m, 'shrub_light' if q > 0.6 else 'shrub', x, z, [(0.044, 0.053), (0.03, 0.09), (0, 0.1)], 5)
            if q <= 0.6 or rng.random() < 0.3:
                C.flower(m, mix[int(q > 0.3)], x, z, 0.088, 0.025)


def tuft(m, x, z, col, rng):
    h = rng.uniform(0.07, 0.12)
    a0, mat = rng.uniform(0, 6.28), ('shrub', 'reed', 'shrub_light')[rng.integers(3)]
    for k in range(6):                                         # leaves arching out from the middle
        a = a0 + k * np.pi / 3
        u, v = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)]) * 0.016
        p, q = u * h * 0.55, u * h * 1.0
        P.quad(m, mat, [(x + v[0], LAWN, z + v[1]), (x - v[0], LAWN, z - v[1]), (x + p[0] - v[0], LAWN + h, z + p[1] - v[1]), (x + p[0] + v[0], LAWN + h, z + p[1] + v[1])], (-u[0] * 0.5, 0.86, -u[1] * 0.5))
        m.tris(mat, [(x + p[0] - v[0], LAWN + h, z + p[1] - v[1]), (x + p[0] + v[0], LAWN + h, z + p[1] + v[1]), (x + q[0], LAWN + h * 0.8, z + q[1])], [UP] * 3)
    if col:
        C.flower(m, col, x, z, LAWN + h * 0.9, 0.026)


def ground(m):
    D.slab(m, 'kerb', -W / 2 + 0.05, W / 2 - 0.05, -H / 2 + 0.05, H / 2 - 0.05, C.KERB, 0.2, side='kerb')
    m.box('grass', (-W / 2 + 0.1, C.KERB, -H / 2 + 0.1), (W / 2 - 0.1, LAWN, H / 2 - 0.1), 'xXYzZ')
    rng = np.random.default_rng(11)
    # Soft patches of longer grass under the groups of trees, then the shade of each tree.
    for x, z, _, _, r in TREES:
        t = np.linspace(0, 2 * np.pi, 26, endpoint=False)
        f = rng.uniform(0, 6.28, 2)
        k = 1.7 * r * (1 + 0.09 * np.sin(2 * t + f[0]) + 0.06 * np.sin(3 * t + f[1]))
        lim = np.array([W / 2 - 0.12, H / 2 - 0.12])
        C.outline(m, 'meadow', [np.clip((x + q * np.cos(a), z + q * np.sin(a)), -lim, lim) for a, q in zip(t, k)], 0.0468)
        C.disc(m, 'shade', x - 0.1 * r, z - 0.12 * r, r * 0.92, 0.0484, seg=16)
    C.LIMIT[:] = W / 2 - 0.05, H / 2 - 0.05
    for mat, g, y in (('gravel_edge', 0.07, EDGE), ('gravel', 0.0, PATH)):
        for line, w in PATHS:
            C.ribbon(m, mat, line, w + g, y)
            for x, z in (line[0], line[-1]):
                if abs(x) < W / 2 - 0.5 and abs(z) < H / 2 - 0.5:
                    C.disc(m, mat, x, z, (min(w, 0.5) + g) / 2, y, seg=16)
    lake(m)
    for b in BEDS:
        flowerbed(m, *b, rng)
    for x, z, a in BENCHES:
        C.bench(m, x, z, a, LAWN + 0.004, 0.44)
    # Shrubs in small groups at the foot of the trees and along the hedge.
    for x, z, _, _, r in TREES:
        if rng.random() < 0.42:
            a = rng.uniform(0, 2 * np.pi)
            for _ in range(rng.integers(2, 5)):
                a += rng.uniform(0.3, 0.6)
                sx, sz, q = x + r * np.cos(a), z + r * np.sin(a), rng.uniform(0.09, 0.16)
                if path_distance(sx, sz) > q + 0.05 and lake_distance(sx, sz) > q + 0.15 and abs(sx) < W / 2 - 0.6 and abs(sz) < H / 2 - 0.6 \
                        and all(np.hypot(sx - b[0], sz - b[1]) > 0.45 for b in BENCHES) and all(np.hypot(sx - b[0], sz - b[1]) > 0.95 for b in BEDS) \
                        and not (BILLBOARD[0] < sx < BILLBOARD[1] and sz < BILLBOARD[3]):
                    C.shrub(m, sx, sz, q, q * 1.15, LAWN, ('shrub', 'shrub', 'shrub_light', 'hedge')[rng.integers(4)])
    # Tufts of fern and low plants along the paths and by the water, a few in flower.
    for n, (line, w) in enumerate(PATH_ARRAYS):
        for i in range(12, len(line) - 12, 9):
            if rng.random() > 0.42:
                continue
            d = line[i + 1] - line[i - 1]
            side = np.array([-d[1], d[0]]) / np.linalg.norm(d) * rng.choice([-1, 1])
            c, col = line[i] + side * (w / 2 + 0.17), ('cream', 'lavender', None, None, None)[rng.integers(5)]
            for _ in range(rng.integers(3, 7)):
                x, z = c + rng.normal(0, 0.1, 2)
                if path_distance(x, z) < 0.07 or lake_distance(x, z) < 0.2 or any(np.hypot(x - b[0], z - b[1]) < 0.42 for b in BENCHES) \
                        or any(np.hypot(x - b[0], z - b[1]) < 0.95 for b in BEDS) or abs(x) > W / 2 - 0.5 or abs(z) > H / 2 - 0.5:
                    continue
                tuft(m, x, z, col, rng)
    # The hedge, open at the four ways in and behind the billboard.
    X, Z = W / 2 - 0.3, H / 2 - 0.3
    for a, b in (((-X, -Z), (BILLBOARD[0], -Z)), ((BILLBOARD[1], -Z), (1.95, -Z)), ((3.05, -Z), (X, -Z)), ((X, -Z), (X, -0.05)), ((X, 1.05), (X, Z)),
                 ((-1.95, Z), (X, Z)), ((-X, Z), (-3.05, Z)), ((-X, -Z), (-X, 0.95)), ((-X, 2.05), (-X, Z))):
        hedge_line(m, a, b)


BENCHES = benches()
TREES = tree_places(BENCHES)

if __name__ == '__main__':
    models, used, total = [], set(), 0
    for name, build in (('ground', ground), ('trees', trees)):
        m = V.Model(name)
        build(m)
        models.append(m)
        used |= set(m.parts)
        lo, hi = m.size()
        n = sum(len(np.concatenate(p)) for p, _ in m.parts.values())
        total += n
        print('%-8s min %s  max %s  %6d triangles' % (name, np.round(lo, 2), np.round(hi, 2), n))
    print('%d trees, %d benches, %d triangles in all' % (len(TREES), len(BENCHES), total))
    V.write_pack(models, os.path.join(V.CUR, 'central_park.glb'), 'central_park', {k: v for k, v in MATERIALS.items() if k in used})
