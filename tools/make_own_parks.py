"""Four parks of the commercial district that each have a model of their own (own models, CC0), so that
none looks like another. The other lots share the parks of tools/make_city_parks.py.

  FREEMODELS/curated/own_parks.glb   one node per park, named park_<width>x<depth>_<name>
      (units = cells, centred on the origin, the front on +Z)

  park_4x4_formal    gravel, a long water mirror, parterres edged with box, clipped trees
  park_4x4_woodland  tall trees round an open lawn, a grassy mound, boulders, picnic tables
  park_3x4_water     a natural pond, a willow, reeds, a plank walk and its deck
  park_3x4_play      soft ground, a slide on a mound, a climbing dome, swings, a wooden fence

scripts/generation/commercial_fill.gd (OWN_PARKS) says which lot gets which, and
scripts/procedural/park_meshes.gd loads them. The game looks from the south-east: the tall trees
stand on the far sides of each lot. No lamp, nothing moves.

Usage:  python tools/make_own_parks.py
Needs:  numpy, Pillow (make_drive_in.py).
"""
import os
import numpy as np

import make_vegas_buildings as V
import make_drive_in as D
import vegas_parts as P
import make_city_parks as C
import make_central_park as K
import park_trees as T

MATERIALS = dict(K.MATERIALS)
MATERIALS.update({k: (V.lin(c), None, 0.0, 1.0) for k, c in {
    'clip_a': '#3f8049', 'clip_b': '#4f9553', 'clip_c': '#63a85e',
    'willow_a': '#6f9a45', 'willow_b': '#8ab457', 'willow_c': '#a5c96b',
    'clay': '#cf9c82', 'clay_light': '#e0b99f', 'slate': '#86a9bd', 'plank': '#b48f68', 'plank_b': '#a5805b',
}.items()})
LAWN, PATH, UP = C.LAWN, C.PATH, (0, 1, 0)


# --- shared pieces ----------------------------------------------------------------------------------

def gravel_path(m, pts, w):
    """A soft-edged path; its line is smoothed through the points."""
    line = K.smooth_line(pts, 9)
    C.ribbon(m, 'gravel_edge', line, w + 0.035, 0.0495)
    C.ribbon(m, 'gravel', line, w, 0.0535)


def tree(m, x, z, kind, size, rng, y=LAWN):
    """A tree with the ring of bare soil at its foot."""
    C.disc(m, 'soil', x, z, 0.1 * size + 0.03, y + 0.004, seg=10)
    T.plant(m, x, z, kind, size, rng, y)


def clipped_tree(m, x, z, rng, trunk=0.36, r=0.2, y=PATH):
    """A tree clipped to a ball on a clean trunk."""
    P.lathe(m, 'bark', x, z, [(0.03, y), (0.021, y + 0.06), (0.019, y + trunk + 0.05)], 7)
    c = y + trunk + r * 0.9
    T.leaves(m, 'clip', (x, c, z), (r, r * 0.95, r), rng, c - r, c + r, flat=0.35)


def cone(m, x, z, y=PATH, r=0.085, h=0.36):
    """A yew clipped to a cone, straight in the ground."""
    P.lathe(m, 'clip_a', x, z, [(r * 0.9, y), (r, y + 0.035)], 12)
    P.lathe(m, 'clip_b', x, z, [(r, y + 0.035), (r * 0.52, y + h * 0.55), (0.012, y + h), (0, y + h + 0.004)], 12)


def ball(m, x, z, y, r):
    P.lathe(m, 'clip_a', x, z, [(r * 0.8, y), (r, y + r * 0.6)], 12)
    P.lathe(m, 'clip_b', x, z, [(r, y + r * 0.6), (r * 0.9, y + r * 1.15), (r * 0.55, y + r * 1.6), (0, y + r * 1.78)], 12)


def mound(m, x, z, rx, rz, h, mat='grass', y=LAWN, seg=36, n=9):
    """A soft rise of the lawn."""
    q = np.linspace(1, 0, n)
    lift = h * (0.5 + 0.5 * np.cos(np.pi * q))
    slope = h * np.pi * 0.5 * np.sin(np.pi * q)
    t = np.linspace(0, 2 * np.pi, seg + 1)
    at = lambda i, a: (x + rx * q[i] * np.cos(a), y + 0.0005 + lift[i], z + rz * q[i] * np.sin(a))
    def nrm(i, a):
        v = np.array([slope[i] * np.cos(a) / rx, 1.0, slope[i] * np.sin(a) / rz])
        return v / np.linalg.norm(v)
    for i in range(n - 1):
        for a, b in zip(t, t[1:]):
            P.quad(m, mat, [at(i, a), at(i, b), at(i + 1, b), at(i + 1, a)], [nrm(i, a), nrm(i, b), nrm(i + 1, b), nrm(i + 1, a)])


def planks(m, a, b, w, y, pitch=0.062):
    """A plank walk from a to b, (x, z), its boards laid across two side beams."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    L = np.linalg.norm(b - a)
    d = (b - a) / L
    s = np.array([-d[1], d[0]])
    p = lambda u, v, h: (a[0] + d[0] * u + s[0] * v, h, a[1] + d[1] * u + s[1] * v)
    n = max(1, int(round(L / pitch)))
    for i in range(n):
        u0, u1 = L * i / n + 0.004, L * (i + 1) / n - 0.004
        P.quad(m, 'plank' if i % 3 else 'plank_b', [p(u0, -w / 2, y), p(u1, -w / 2, y), p(u1, w / 2, y), p(u0, w / 2, y)], UP)
    for v in (-1, 1):
        nn = (s[0] * v, 0, s[1] * v)
        P.quad(m, 'wood_dark', [p(0, v * w / 2, y), p(L, v * w / 2, y), p(L, v * w / 2, LAWN), p(0, v * w / 2, LAWN)], nn)
    for u, k in ((0, -1), (L, 1)):
        P.quad(m, 'wood_dark', [p(u, -w / 2, y), p(u, w / 2, y), p(u, w / 2, LAWN), p(u, -w / 2, LAWN)], (d[0] * k, 0, d[1] * k))
    P.quad(m, 'wood_dark', [p(0, -w / 2, y - 0.006), p(L, -w / 2, y - 0.006), p(L, w / 2, y - 0.006), p(0, w / 2, y - 0.006)], UP)


def rail(m, pts, y, h=0.15):
    """Posts and a handrail along a line of points."""
    for a, b in zip(pts, pts[1:]):
        a, b = np.asarray(a, float), np.asarray(b, float)
        n = max(1, int(round(np.linalg.norm(b - a) / 0.26)))
        for i in range(n + 1):
            q = a + (b - a) * i / n
            P.beam(m, 'wood_dark', (q[0], y - 0.05, q[1]), (q[0], y + h, q[1]), 0.024)
        for k, w in ((1.0, 0.03), (0.55, 0.016)):
            P.beam(m, 'wood', (a[0], y + h * k, a[1]), (b[0], y + h * k, b[1]), w)


def picnic_table(m, cx, cz, angle, y=LAWN):
    at = C.turned(m, cx, cz, angle)
    for z in (-0.055, 0.0, 0.055):
        P.beam(m, 'wood', at(-0.19, y + 0.15, z), at(0.19, y + 0.15, z), 0.046)
    for z in (-0.155, 0.155):
        P.beam(m, 'wood', at(-0.19, y + 0.085, z), at(0.19, y + 0.085, z), 0.05)
    for x in (-0.13, 0.13):
        P.beam(m, 'wood_dark', at(x, y, -0.13), at(x, y + 0.14, -0.04), 0.024)
        P.beam(m, 'wood_dark', at(x, y, 0.13), at(x, y + 0.14, 0.04), 0.024)
        P.beam(m, 'wood_dark', at(x, y + 0.065, -0.16), at(x, y + 0.065, 0.16), 0.022)


def reeds(m, x, z, rng, n=11, spread=0.075, tall=0.24):
    for i in range(n):
        dx, dz = rng.normal(0, spread, 2)
        h = rng.uniform(0.55, 1.0) * tall
        top = (x + dx * 1.35, LAWN + h, z + dz * 1.35)
        P.beam(m, 'reed', (x + dx, LAWN, z + dz), top, 0.013)
        if i % 4 == 0:                                         # a bulrush
            P.beam(m, 'wood_dark', top, (top[0], top[1] + 0.045, top[2]), 0.02)


def willow(m, x, z, size, seed, y=LAWN):
    """A weeping willow: a low round crown and curtains of hanging twigs."""
    rng, s = np.random.default_rng(seed), size
    C.disc(m, 'soil', x, z, 0.12 * s, y + 0.004, seg=10)
    P.lathe(m, 'bark', x, z, [(0.085 * s, y), (0.055 * s, y + 0.12 * s), (0.045 * s, y + 0.7 * s)], 8)
    low, high = y + 0.6 * s, y + 1.32 * s
    for i in range(5):
        a = 2 * np.pi * i / 5 + rng.uniform(-0.2, 0.2)
        T.leaves(m, 'willow', (x + 0.3 * s * np.cos(a), y + 0.93 * s, z + 0.3 * s * np.sin(a)),
                 (0.3 * s, 0.24 * s, 0.3 * s), rng, low, high)
    T.leaves(m, 'willow', (x, y + 1.06 * s, z), (0.38 * s, 0.27 * s, 0.38 * s), rng, low, high)
    for ring, (r, n, drop) in enumerate(((0.55, 26, 0.72), (0.42, 18, 0.6))):
        for k in range(n):
            a = 2 * np.pi * (k + 0.5 * ring) / n + rng.uniform(-0.05, 0.05)
            out, side = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)])
            top, d = y + rng.uniform(0.9, 1.0) * s, drop * s * rng.uniform(0.75, 1.0)
            w = rng.uniform(0.04, 0.062) * s
            prof = [(r - 0.08, 0.0, 0.8), (r + 0.02, 0.18, 1.0), (r + 0.045, 0.55, 0.85), (r + 0.03, 1.0, 0.12)]
            mat = 'willow' + ('_b', '_c', '_b', '_a')[(k + ring) % 4]
            for (r0, f0, w0), (r1, f1, w1) in zip(prof, prof[1:]):
                p = lambda rr, f, q: (x + out[0] * rr * s + side[0] * w * q, top - d * f, z + out[1] * rr * s + side[1] * w * q)
                quad = [p(r0, f0, -w0), p(r0, f0, w0), p(r1, f1, w1), p(r1, f1, -w1)]
                P.quad(m, mat, quad, (out[0] * 0.8, 0.6, out[1] * 0.8))
                P.quad(m, 'willow_a', quad[::-1], (-out[0] * 0.8, 0.6, -out[1] * 0.8))


def meadow_flowers(m, cx, cz, rx, rz, n, colours, rng):
    """Grass tufts and wild flowers, thinner towards the edge."""
    for _ in range(n):
        a, q = rng.uniform(0, 2 * np.pi), rng.uniform(0, 1) ** 0.7
        K.tuft(m, cx + rx * q * np.cos(a), cz + rz * q * np.sin(a), colours[rng.integers(len(colours))], rng)


# --- B-02703: the formal garden ---------------------------------------------------------------------

def parterre(m, x0, x1, z0, z1, mix):
    """A panel of lawn edged with low box: a bed at each end, a clipped ball in a ring of flowers."""
    y = PATH + 0.004
    m.box('grass', (x0, y, z0), (x1, y, z1), 'Y')
    e = 0.055
    for a in ((x0, x1, z0, z0 + e), (x0, x1, z1 - e, z1), (x0, x0 + e, z0 + e, z1 - e), (x1 - e, x1, z0 + e, z1 - e)):
        C.hedge(m, *a, h=0.075, y=PATH, b=0.013)
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    C.round_bed(m, cx, cz, 0.205, mix, y=y, rim=False, centre=False)
    ball(m, cx, cz, y + 0.034, 0.085)
    for s in (-1, 1):
        zc = cz + s * ((z1 - z0) / 2 - 0.195)
        C.bed(m, x0 + 0.13, x1 - 0.13, zc - 0.11, zc + 0.11, mix, y=y)
    for x in (x0 + e / 2, x1 - e / 2):
        for z in (z0 + e / 2, z1 - e / 2):
            ball(m, x, z, PATH + 0.05, 0.05)


def formal_4x4(m):
    X, Z = C.ground(m, 4, 4)
    rng = np.random.default_rng(1)
    g = 0.3                                                    # the lawn left round the gravel
    D.slab(m, 'gravel_edge', -X + g - 0.02, X - g + 0.02, -Z + g - 0.02, Z - g + 0.02, 0.049, 0.0)
    D.slab(m, 'gravel', -X + g, X - g, -Z + g, Z - g, PATH, 0.0)
    for s in (-1, 1):                                          # the four ways in
        for a in (((0, s * (Z - g - 0.02)), (0, s * Z)), ((s * (X - g - 0.02), 0), (s * X, 0))):
            C.ribbon(m, 'gravel', a, 0.42, PATH)
    # The water mirror, its ends rounded.
    def basin(g, n=12):
        r, z = 0.27 + g, 0.86
        t = np.linspace(0, np.pi, n + 1)
        return [(r * np.cos(a), z + r * np.sin(a)) for a in t] + [(-r * np.cos(a), -z - r * np.sin(a)) for a in t]
    C.outline(m, 'stone', basin(0.07), PATH + 0.05, 'stone', LAWN)
    C.outline(m, 'trim', basin(0.045), PATH + 0.053)
    C.outline(m, 'water', basin(0.0), PATH + 0.056)
    C.outline(m, 'lake', basin(-0.07), PATH + 0.059)
    for z in (-0.86, 0.0, 0.86):                               # three low jets
        y = PATH + 0.06
        C.band(m, 'foam', 0, z, 0.055, 0.075, y + 0.003, seg=16)
        P.lathe(m, 'foam', 0, z, [(0.03, y), (0.012, y + 0.08), (0.017, y + 0.17), (0, y + 0.2)], 8)
    mixes = (('white', 'pink'), ('violet', 'white'))
    for sx in (-1, 1):
        for sz in (-1, 1):
            parterre(m, *sorted((sx * 0.55, sx * 1.22)), *sorted((sz * 0.24, sz * 1.36)), mixes[int(sx * sz > 0)])
    # Hedges round the garden, cones at the ways in.
    for s in (-1, 1):
        for q in (-1, 1):
            C.hedge(m, *sorted((q * 0.3, q * (X - 0.06))), *sorted((s * (Z - 0.16), s * (Z - 0.05))), h=0.15)
            C.hedge(m, *sorted((s * (X - 0.16), s * (X - 0.05))), *sorted((q * 0.3, q * (Z - 0.19))), h=0.15)
            cone(m, q * 0.3, s * (Z - 0.3), PATH)
            cone(m, s * (X - 0.3), q * 0.3, PATH)
    # Clipped trees in line on the two far sides (-X and +Z), cones on the near ones.
    for z in (-1.28, -0.8, 0.8, 1.28):
        clipped_tree(m, -X + 0.24, z, rng, y=LAWN)
        cone(m, X - 0.24, z, LAWN, 0.075, 0.3)
    for x in (-1.12, -0.64, 0.64, 1.12, 1.6):
        clipped_tree(m, x, Z - 0.26, rng, y=LAWN)
        if x < 1.6:
            cone(m, x, -Z + 0.24, LAWN, 0.075, 0.3)
    clipped_tree(m, -X + 0.24, Z - 0.26, rng, y=LAWN)
    for s in (-1, 1):
        C.bench(m, -X + 0.42, s * 1.04, 90)
        C.bench(m, X - 0.42, s * 1.04, -90)
        C.bench(m, 0, s * 1.33, 180 if s > 0 else 0, L=0.36)


# --- B-02705: the woodland lawn ---------------------------------------------------------------------

def woodland_4x4(m):
    X, Z = C.ground(m, 4, 4, 'meadow')
    rng = np.random.default_rng(5)
    # The darker floor of the wood on the two far sides, its edge uneven.
    wood = K.smooth_line([(-X + 0.02, 1.0), (-1.2, 0.75), (-1.02, 0.1), (-1.1, -0.45), (-0.55, -0.95), (0.2, -1.02),
                          (0.75, -1.3), (1.05, -Z + 0.02)], 6) + [np.array([-X + 0.02, -Z + 0.02])]
    K.fill(m, 'shade', wood, 0.0472)
    mound(m, 0.62, -0.42, 0.88, 0.62, 0.2, 'grass', 0.046)
    # One path winds from the front to the side, one leaves it for the wood.
    gravel_path(m, [(-0.5, Z + 0.1), (-0.42, 1.3), (-0.05, 0.75), (0.7, 0.5), (1.4, 0.42), (X + 0.1, 0.1)], 0.24)
    gravel_path(m, [(-0.2, 0.93), (-0.62, 0.45), (-0.72, -0.2), (-0.7, -0.8), (-1.15, -1.25), (-X - 0.1, -1.4)], 0.18)
    for x, z, kind, size in (
            (-1.32, -0.62, 'oak', 0.98), (-0.98, -1.5, 'pine', 0.95), (-0.28, -1.42, 'oak', 0.82), (-1.52, -1.72, 'pine', 0.7),
            (0.42, -1.55, 'pine', 0.8), (-1.5, 0.2, 'pine', 0.92), (-1.2, 0.72, 'elm', 0.8), (-0.32, -0.72, 'birch', 0.72),
            (1.0, -1.45, 'elm', 0.72), (1.55, -1.5, 'birch', 0.8), (-1.5, 1.5, 'birch', 0.72), (0.66, -0.42, 'oak', 0.78)):
        tree(m, x, z, kind, size, rng, LAWN + (0.198 if (x, z) == (0.66, -0.42) else 0))
    # Boulders, two at the foot of the mound and some along the wood.
    for x, z, r in ((1.42, -0.12, 0.13), (1.56, -0.26, 0.085), (1.3, 0.0, 0.06), (-0.92, 1.42, 0.12), (-0.78, 1.52, 0.075),
                    (-0.98, 0.32, 0.08), (0.02, -1.0, 0.1), (0.14, -0.92, 0.06)):
        K.stone(m, x, z, r, rng)
    for x, z in ((-1.7, -0.2), (-1.1, -1.05), (-0.6, -1.7), (0.1, -1.72), (0.72, -1.72), (-1.68, 0.62), (1.75, -1.1), (-1.72, -1.15)):
        C.shrub(m, x, z, rng.uniform(0.09, 0.13), mat=('shrub', 'hedge')[rng.integers(2)])
    # Long grass and wild flowers between the paths, where nobody walks.
    meadow_flowers(m, -0.98, 1.6, 0.34, 0.2, 16, ('white', 'yellow', None), rng)
    meadow_flowers(m, 1.62, 0.78, 0.2, 0.17, 12, ('white', 'violet', None), rng)
    meadow_flowers(m, -0.35, 0.1, 0.17, 0.3, 14, ('yellow', 'white', None), rng)
    meadow_flowers(m, 1.5, -0.85, 0.27, 0.2, 12, ('violet', 'white', None), rng)
    for _ in range(26):                                        # ferns of the wood
        x, z = rng.uniform(-X + 0.1, 0.9), rng.uniform(-Z + 0.1, -1.05)
        K.tuft(m, x, z, None, rng)
    picnic_table(m, 0.42, 1.28, 24)
    picnic_table(m, 1.22, 1.42, -38)
    C.bench(m, 0.52, 0.76, 192, y=LAWN)
    C.bench(m, -0.98, -0.02, 90, y=LAWN)
    C.bin_(m, 0.86, 0.72, LAWN)


# --- B-02707: the water garden ----------------------------------------------------------------------

def water_3x4(m):
    X, Z = C.ground(m, 3, 4)
    rng = np.random.default_rng(7)
    pond = K.smooth_line([(-0.86, -0.55), (-0.5, -1.12), (0.15, -1.3), (0.78, -1.08), (0.98, -0.5), (0.72, 0.02), (0.82, 0.55),
                          (0.42, 0.98), (-0.2, 0.92), (-0.5, 0.45), (-0.95, 0.12)], 7, True)
    K.fill(m, 'shore', K.grown(pond, 0.075), 0.0485)
    mid = sum(pond) / len(pond)
    for mat, k, y in (('shallow', 1.0, 0.0515), ('lake', 0.86, 0.0545), ('deep', 0.62, 0.0575)):
        K.fill(m, mat, [mid + (q - mid) * k for q in pond], y)
    # The path along the west and the front, then planks over the water to the deck.
    gravel_path(m, [(-0.35, Z + 0.1), (-0.45, 1.5), (-0.95, 1.05), (-1.18, 0.4), (-1.13, -0.4), (-1.1, -1.0), (-0.72, -1.5), (0.1, -1.62), (0.9, -1.6), (X + 0.1, -1.42)], 0.2)
    gravel_path(m, [(-0.42, 1.52), (0.2, 1.42), (0.62, 1.4), (1.1, 1.22), (X + 0.1, 1.1)], 0.2)
    y = 0.1
    planks(m, (0.3, 1.36), (0.3, 0.31), 0.22, y)               # it turns twice, at right angles
    planks(m, (0.41, 0.2), (-0.41, 0.2), 0.22, y)
    planks(m, (-0.3, 0.09), (-0.3, -0.17), 0.22, y)
    planks(m, (-0.62, -0.42), (0.02, -0.42), 0.5, y + 0.002)   # the deck
    rail(m, [(0.02, -0.66), (-0.61, -0.66), (-0.61, -0.3)], y)
    C.bench(m, -0.3, -0.54, 0, y=y + 0.002, L=0.34)
    # Water lilies, reeds and stones of the banks.
    for cx, cz, n in ((0.5, -0.72, 9), (0.48, 0.45, 7), (-0.12, 0.52, 5)):
        for _ in range(n):
            x, z, r = cx + rng.normal(0, 0.12), cz + rng.normal(0, 0.1), rng.uniform(0.032, 0.055)
            C.disc(m, 'pad', x, z, r, 0.061, seg=9)
            if rng.random() < 0.4:
                C.flower(m, 'white' if rng.random() < 0.6 else 'pink', x, z, 0.061, 0.024)
    for i in (2, 9, 15, 21, 24, 40, 43, 62, 68, 73):
        reeds(m, *pond[i % len(pond)], rng)
    for i in range(0, len(pond), 3):
        if i % 9 == 6:
            continue
        x, z = K.grown(pond, 0.04)[i] + rng.normal(0, 0.02, 2)
        if abs(x - 0.27) > 0.2 or z < 0.6:
            K.stone(m, x, z, rng.uniform(0.035, 0.085), rng)
    willow(m, -0.72, -1.2, 0.84, 3)
    for x, z, kind, size in ((0.72, -1.32, 'birch', 0.72), (1.06, -1.18, 'birch', 0.6), (-1.12, 1.52, 'elm', 0.6), (1.14, 0.62, 'birch', 0.56)):
        tree(m, x, z, kind, size, rng)
    # Waterside plants in loose drifts.
    K.flowerbed(m, 1.14, -0.2, 0.36, 0.15, 90, ('violet', 'white'), rng)
    K.flowerbed(m, 0.86, 1.62, 0.36, 0.13, -8, ('lavender', 'cream'), rng)
    K.flowerbed(m, -0.74, 0.76, 0.24, 0.11, 60, ('pink', 'white'), rng)
    for _ in range(26):
        i = rng.integers(len(pond))
        x, z = K.grown(pond, 0.13)[i] + rng.normal(0, 0.03, 2)
        if abs(x - 0.28) > 0.2 or z < 0.6:
            K.tuft(m, x, z, (None, None, 'yellow')[rng.integers(3)], rng)
    C.bench(m, 0.74, 1.2, 180, y=LAWN, L=0.36)
    for x, z in ((-1.24, -1.6), (-1.25, 0.95), (1.24, 1.5), (0.35, -1.78), (1.26, -0.72)):
        C.shrub(m, x, z, 0.085, mat='shrub_light' if x > 0 else 'shrub')


# --- B-02712: the playground ------------------------------------------------------------------------

def picket_fence(m, a, b, h=0.15, y=LAWN):
    a, b = np.asarray(a, float), np.asarray(b, float)
    L = np.linalg.norm(b - a)
    for k in (0.35, 0.78):
        P.beam(m, 'plank_b', (a[0], y + h * k, a[1]), (b[0], y + h * k, b[1]), 0.014)
    n = int(round(L / 0.075))
    for i in range(n + 1):
        q = a + (b - a) * i / n
        big = i % 8 == 0 or i == n
        P.beam(m, 'wood_dark' if big else 'plank', (q[0], y, q[1]), (q[0], y + h * (1.12 if big else 1), q[1]), 0.034 if big else 0.02)


def climbing_dome(m, cx, cz, r, y):
    """Half a geodesic ball of thin tubes."""
    v, f = T.ICO_V, T.ICO_F
    tilt = np.array([v[0], np.cross(v[0], (0, 0, 1)), (0, 0, 0)])
    tilt[1] /= np.linalg.norm(tilt[1])
    tilt[2] = np.cross(tilt[1], tilt[0])
    pts = np.stack([v @ tilt[1], v @ tilt[0], v @ tilt[2]], 1)     # a corner of the ball on top
    done = set()
    for t in f:
        for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])):
            k = (min(a, b), max(a, b))
            if k in done or pts[a][1] < -0.05 or pts[b][1] < -0.05:
                continue
            done.add(k)
            p, q = (np.array([cx, y, cz]) + pts[i] * r for i in (a, b))
            P.beam(m, 'slate' if abs(pts[a][1] - pts[b][1]) > 0.12 else 'blue', p, q, 0.016)
    for p in pts:
        if p[1] > -0.05:
            c = np.array([cx, y, cz]) + p * r
            P.lathe(m, 'yellow', c[0], c[2], [(0.0, c[1] - 0.018), (0.018, c[1]), (0.0, c[1] + 0.018)], 6)


def seesaw(m, cx, cz, angle, y):
    at = C.turned(m, cx, cz, angle)
    P.beam(m, 'steel', at(0, y, -0.05), at(0, y + 0.09, 0), 0.02)
    P.beam(m, 'steel', at(0, y, 0.05), at(0, y + 0.09, 0), 0.02)
    P.beam(m, 'wood', at(-0.36, y + 0.045, 0), at(0.36, y + 0.145, 0), 0.036)
    for s in (-1, 1):
        x, h = s * 0.3, y + 0.095 + s * 0.042
        P.beam(m, 'red', at(x - s * 0.02, h + 0.022, 0), at(x + s * 0.05, h + 0.032, 0), 0.05)
        P.beam(m, 'steel', at(x - s * 0.07, h, 0), at(x - s * 0.07, h + 0.075, 0), 0.012)
        P.beam(m, 'steel', at(x - s * 0.07, h + 0.075, -0.035), at(x - s * 0.07, h + 0.075, 0.035), 0.012)


def play_3x4(m):
    X, Z = C.ground(m, 3, 4)
    rng = np.random.default_rng(9)
    soft = K.smooth_line([(-1.0, -0.85), (-0.55, -1.42), (0.15, -1.38), (0.6, -1.02), (0.72, -0.35), (1.02, 0.15), (0.96, 0.82),
                          (0.4, 1.2), (-0.25, 1.12), (-0.85, 1.12), (-1.08, 0.5), (-0.88, -0.15)], 7, True)
    K.fill(m, 'stone', K.grown(soft, 0.03), 0.049)
    K.fill(m, 'clay', soft, 0.0525)
    y = 0.056
    for a in ([(-0.92, -0.72), (-0.5, -1.25), (0.1, -1.22), (0.42, -0.9), (0.0, -0.62), (-0.55, -0.5)],
              [(0.0, 0.35), (0.6, 0.12), (0.86, 0.5), (0.6, 0.92), (0.1, 0.86)]):
        K.fill(m, 'clay_light', K.smooth_line(a, 7, True), y)
    for i, (x, z) in enumerate(((-0.36, -0.26), (-0.2, -0.17), (-0.03, -0.2), (0.12, -0.3), (0.29, -0.36), (0.46, -0.31))):   # hopping dots
        C.disc(m, ('white', 'slate')[i % 2], x, z, 0.055, y, seg=14)
    C.swings(m, -0.3, -0.92, y)
    climbing_dome(m, 0.52, 0.32, 0.33, y)
    seesaw(m, 0.14, 0.92, -6, y)
    # The mound with its slide, steps of logs up its back.
    mx, mz, h = -0.62, 0.2, 0.33
    mound(m, mx, mz, 0.48, 0.5, h, 'grass', 0.053)
    top, foot = np.array([mx, 0.053 + h + 0.02, mz + 0.05]), np.array([mx, y + 0.035, mz + 0.62])
    d = (foot - top) / np.linalg.norm(foot - top)
    n = np.array([0, d[2], -d[1]])
    end = foot + (0, -0.005, 0.1)
    e = np.array([0.075, 0, 0])
    P.quad(m, 'yellow', [top - e, top + e, foot + e, foot - e], n)
    P.quad(m, 'yellow', [foot - e, foot + e, end + e, end - e], UP)
    for x in (-0.085, 0.085):
        side = np.array([x, 0.015, 0])
        P.beam(m, 'steel', top + side, foot + side, 0.034)
        P.beam(m, 'steel', foot + side, end + side, 0.034)
        P.beam(m, 'steel', end + side, end + side - (0, 0.045, 0.0), 0.024)
        P.beam(m, 'red', top + (x, -0.02, 0), top + (x, 0.15, 0), 0.022)
    P.beam(m, 'red', top + (-0.085, 0.15, 0), top + (0.085, 0.15, 0), 0.022)
    for k in range(4):
        q = 0.86 - 0.2 * k
        hh = 0.053 + h * (0.5 + 0.5 * np.cos(np.pi * q))
        P.beam(m, 'wood_dark', (mx - 0.48 * q, hh + 0.012, mz - 0.1), (mx - 0.48 * q, hh + 0.012, mz + 0.1), 0.034)
    # The sandpit in its ring of logs.
    sx, sz, r = 0.8, -1.28, 0.27
    C.disc(m, 'sand', sx, sz, r, 0.062, seg=20)
    for k in range(22):
        a = 2 * np.pi * k / 22
        P.lathe(m, ('wood', 'plank')[k % 2], sx + r * np.cos(a), sz + r * np.sin(a), [(0.037, LAWN), (0.037, LAWN + 0.052), (0, LAWN + 0.054)], 7)
    P.lathe(m, 'sand', sx + 0.05, sz - 0.05, [(0.085, 0.062), (0.03, 0.095), (0, 0.1)], 9)
    P.lathe(m, 'red', sx - 0.1, sz + 0.07, [(0.02, 0.062), (0.027, 0.1), (0, 0.098)], 8)
    # The fence, open at the front, and the walk along the street with its benches.
    f = 0.09
    zf = Z - 0.5
    picket_fence(m, (-X + f, -Z + f), (X - f, -Z + f))
    for s in (-1, 1):
        picket_fence(m, (s * (X - f), -Z + f), (s * (X - f), zf))
        picket_fence(m, (s * (X - f), zf), (s * 0.24, zf))
    gravel_path(m, [(-X - 0.1, Z - 0.22), (0, Z - 0.22), (X + 0.1, Z - 0.22)], 0.26)
    gravel_path(m, [(0.0, Z - 0.2), (0.0, 1.32), (-0.02, 1.1)], 0.24)
    for s in (-1, 1):
        C.bench(m, s * 0.72, Z - 0.35, 0)
    C.bench(m, 0.98, -0.32, -90, y=LAWN, L=0.36)
    C.bin_(m, 1.12, Z - 0.35)
    picnic_table(m, -1.02, -1.42, 90)
    # Trees and shrubs on the far sides (-Z and +X).
    for x, z, kind, size in ((-0.42, -1.6, 'elm', 0.6), (0.22, -1.6, 'birch', 0.72), (1.1, -0.78, 'elm', 0.62), (1.12, 1.12, 'birch', 0.62)):
        tree(m, x, z, kind, size, rng)
    for x, z in ((1.2, -0.02), (1.2, -1.7), (-1.22, -0.5), (-1.2, 1.24), (0.5, -1.72)):
        C.shrub(m, x, z, 0.085, mat='shrub_light' if z > -1 else 'shrub')
    K.flowerbed(m, 0.68, 1.3, 0.26, 0.07, 0, ('yellow', 'white'), rng)
    K.flowerbed(m, -0.62, 1.3, 0.26, 0.07, 0, ('yellow', 'red'), rng)


PARKS = [
    ('park_4x4_formal', formal_4x4),
    ('park_4x4_woodland', woodland_4x4),
    ('park_3x4_water', water_3x4),
    ('park_3x4_play', play_3x4),
]


if __name__ == '__main__':
    models, used = [], set()
    for name, build in PARKS:
        m = V.Model(name)
        build(m)
        models.append(m)
        used |= set(m.parts)
        lo, hi = m.size()
        w, d = (int(v) / 2 for v in name.split('_')[1].split('x'))
        print('%s  size %s  %5d triangles' % (name, np.round(hi - lo, 2), sum(len(np.concatenate(p)) for p, _ in m.parts.values())))
        assert np.all(np.abs([lo[0], hi[0]]) <= w) and np.all(np.abs([lo[2], hi[2]]) <= d), '%s sticks out of its lot: %s %s' % (name, lo, hi)
    V.write_pack(models, os.path.join(V.CUR, 'own_parks.glb'), 'own_parks', {k: v for k, v in MATERIALS.items() if k in used})
