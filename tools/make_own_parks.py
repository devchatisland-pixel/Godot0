"""Nine parks of the commercial district that each have a model of their own (own models, CC0), so that
none looks like another. The other lots share the parks of tools/make_city_parks.py.

  FREEMODELS/curated/own_parks.glb   one node per park, named park_<width>x<depth>_<name>
      (units = cells, centred on the origin, the front on +Z)

  park_4x4_formal    gravel, a long water mirror, parterres edged with box, clipped trees
  park_4x4_woodland  tall trees round an open lawn, a grassy mound, boulders, picnic tables
  park_3x4_water     a natural pond, a willow, reeds, a plank walk and its deck
  park_3x4_play      soft ground, a slide on a mound, a climbing dome, swings, a wooden fence
  park_4x4_oak       a brick square round one great oak, a round bench under it
  park_3x3_flowers   arcs of flowers round the cherry trees of a corner
  park_3x4_japanese  raked gravel, moss, stones, red maples, a wooden shelter
  park_3x3_lavender  rows of lavender, olive trees, cypresses, a lane for petanque
  park_3x4_kitchen   raised beds of vegetables, a greenhouse, a tool shed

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
    'brick': '#c9927a', 'lilac': '#cdb4e6', 'orange': '#ee9450',
    'blossom_a': '#dd8fab', 'blossom_b': '#eba9bf', 'blossom_c': '#f6c9d6',
    'maple_a': '#a8443a', 'maple_b': '#c25a45', 'maple_c': '#d97a55',
    'moss': '#86a95c', 'moss_dark': '#74974f', 'raked': '#eae6da', 'rake_line': '#cfcabb',
    'tile': '#5d6274', 'tile_light': '#6d7286', 'bamboo': '#c9b877', 'bamboo_b': '#b8a566',
    'olive_a': '#768c68', 'olive_b': '#8fa47e', 'olive_c': '#a9ba96', 'sage': '#8ea586',
    'lavender_a': '#8468bd', 'lavender_b': '#a68bd8', 'straw': '#b9bd74', 'ochre': '#e8d5ab', 'earth': '#b58c66',
    'wall': '#cfc3ad', 'wall_cap': '#e0d6c3', 'terracotta': '#cd7a55',
    'chips': '#cfae86', 'cabbage': '#a9cba0', 'beet': '#8d4a63', 'beet_light': '#ad6480',
}.items()})
T.SPECIES.update({
    'cherry': ([T.broadleaf('blossom', 'bark', 0.4, (0.54, 0.44), 5, s) for s in (31, 32)], 0, 0.54),
    'maple': ([T.broadleaf('maple', 'bark', 0.36, (0.56, 0.4), 5, s) for s in (33, 34)], 0, 0.56),
    'olive': ([T.broadleaf('olive', 'bark', 0.3, (0.44, 0.36), 4, s) for s in (35, 36)], 0, 0.44),
})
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


# --- B-02702: the great oak -------------------------------------------------------------------------

def round_bench(m, cx, cz, r, y):
    """A slatted bench all round, looking outwards."""
    n = 28
    t = 2 * np.pi * np.arange(n + 1) / n
    p = lambda q, a, h: (cx + q * np.cos(a), y + h, cz + q * np.sin(a))
    for q in (r - 0.05, r, r + 0.05):
        for a, b in zip(t, t[1:]):                             # each slat runs a little into the next
            P.beam(m, 'wood', p(q, a - 0.012, 0.095), p(q, b + 0.012, 0.095), 0.04)
    for a in t[:-1:2]:
        P.beam(m, 'frame', p(r - 0.06, a, 0.072), p(r + 0.06, a, 0.072), 0.018)
        P.beam(m, 'frame', p(r + 0.05, a, 0.0), p(r + 0.05, a, 0.075), 0.018)


def great_oak(m, x, z, y, rng):
    """An old oak: a thick trunk, heavy limbs, a wide crown of many lumps in two rings."""
    P.lathe(m, 'bark', x, z, [(0.17, y), (0.12, y + 0.09), (0.1, y + 0.3), (0.105, y + 0.62), (0.07, y + 0.95)], 10)
    low, high = y + 0.62, y + 2.0
    for n, q, h, size, turn in ((8, 0.62, 1.02, 0.4, 0.2), (6, 0.4, 1.38, 0.42, 0.5)):
        for k in range(n):
            a = turn + 2 * np.pi * k / n + rng.uniform(-0.12, 0.12)
            d, hh, g = q * rng.uniform(0.92, 1.08), h + rng.uniform(-0.09, 0.07), size * rng.uniform(0.9, 1.08)
            at = (x + d * np.cos(a), y + hh, z + d * np.sin(a))
            if n == 8:
                P.beam(m, 'bark', (x, y + 0.52, z), (x + d * 0.75 * np.cos(a), y + hh - 0.16, z + d * 0.75 * np.sin(a)), 0.06)
            T.leaves(m, 'oak', at, (g, g * 0.8, g), rng, low, high)
    T.leaves(m, 'oak', (x, y + 1.6, z), (0.46, 0.38, 0.46), rng, low, high)


def hoop(m, cx, cz, y, w=0.15, h=0.15):
    """A steel hoop for bicycles, across X."""
    t = np.linspace(0, np.pi, 7)
    pts = [(cx + w / 2, y, cz)] + [(cx + w / 2 * np.cos(a), y + h - w / 2 + w / 2 * np.sin(a), cz) for a in t] + [(cx - w / 2, y, cz)]
    for a, b in zip(pts, pts[1:]):
        P.beam(m, 'steel', a, b, 0.016)


def oak_4x4(m):
    X, Z = C.ground(m, 4, 4)
    rng = np.random.default_rng(21)
    D.slab(m, 'brick', -X, X, -Z, Z, 0.049, 0.12)
    for r0, r1 in ((1.7, 1.78), (1.34, 1.39)):                 # pale rings and spokes in the brick
        C.band(m, 'paving', 0, 0, r0, r1, 0.0525, seg=56)
    for k in range(16):
        a = 2 * np.pi * (k + 0.5) / 16
        C.ribbon(m, 'paving', [(q * np.cos(a), q * np.sin(a)) for q in (1.38, 1.71)], 0.04, 0.0525)
    C.disc(m, 'paving', 0, 0, 1.1, 0.0525, seg=48)
    # The oak on its round of grass, held by a low stone rim.
    C.disc(m, 'stone', 0, 0, 0.82, PATH + 0.07, 'stone', LAWN, seg=44)
    C.disc(m, 'grass', 0, 0, 0.765, PATH + 0.074, seg=44)
    mound(m, 0, 0, 0.72, 0.72, 0.07, 'grass', PATH + 0.074, 32, 6)
    top = PATH + 0.144
    great_oak(m, 0, 0, top - 0.01, rng)
    for k in range(6):                                         # its roots
        a = 2 * np.pi * k / 6 + rng.uniform(-0.3, 0.3)
        q = rng.uniform(0.27, 0.36)
        P.beam(m, 'bark', (0.09 * np.cos(a), top + 0.05, 0.09 * np.sin(a)), (q * np.cos(a), top - 0.016, q * np.sin(a)), 0.045)
    for k in range(40):
        a, q = rng.uniform(0, 2 * np.pi), rng.uniform(0.6, 0.72)
        x, z = q * np.cos(a), q * np.sin(a)
        P.lathe(m, 'shrub_light', x, z, [(0.034, PATH + 0.074), (0, PATH + 0.108)], 5)
        C.flower(m, ('white', 'cream', 'violet')[k % 3], x, z, PATH + 0.098, 0.022)
    round_bench(m, 0, 0, 0.93, 0.0525)
    # The corners: a quarter of lawn with a young tree at the back, low planting in front.
    for sx, sz in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        cx, cz, r = sx * (X - 0.06), sz * (Z - 0.06), 0.5
        a0 = {(-1, -1): 0, (1, -1): 90, (1, 1): 180, (-1, 1): 270}[(sx, sz)]
        t = np.radians(np.linspace(a0, a0 + 90, 10))
        quarter = lambda q: [(cx, cz)] + [(cx + q * np.cos(a), cz + q * np.sin(a)) for a in t]
        K.fill(m, 'stone', quarter(r + 0.035), 0.056)
        K.fill(m, 'grass', quarter(r), 0.0595)
        C.hedge_arc(m, cx, cz, r - 0.07, a0 + 6, a0 + 84, w=0.08, h=0.1, y=0.0595)
        if (sx, sz) == (1, 1):
            C.shrub(m, cx - 0.16, cz - 0.16, 0.12, y=0.0595)
        else:
            tree(m, cx - sx * 0.17, cz - sz * 0.17, 'birch', (0.66, 0.6, 0.6)[(sx > 0) + (sz > 0)], rng, 0.0595)
        for u, v in ((0.3, 0.1), (0.1, 0.3), (0.3, 0.2), (0.2, 0.3)):
            x, z = cx - sx * u, cz - sz * v
            P.lathe(m, 'shrub_light', x, z, [(0.04, 0.0595), (0, 0.1)], 5)
            C.flower(m, 'white' if u > v else 'violet', x, z, 0.088, 0.028)
    for s in (-1, 1):
        C.bench(m, s * 0.5, -Z + 0.14, 0)
        C.bench(m, -X + 0.14, s * 0.5, 90)
    for k in range(4):
        hoop(m, X - 0.2, -0.36 + 0.24 * k, 0.0525)
    C.bin_(m, -0.95, -Z + 0.14)


# --- B-02716: the flower garden ---------------------------------------------------------------------

def flowers_3x3(m):
    """Bands of flowers in arcs round the far corner, where the cherry trees stand."""
    X, Z = C.ground(m, 3, 3)
    rng = np.random.default_rng(22)
    ox, oz = -X, -Z
    at = lambda q, a: (ox + q * np.cos(a), oz + q * np.sin(a))
    for r0, r1 in ((1.33, 1.55), (2.27, 2.49)):                # the two walks
        C.band(m, 'gravel_edge', ox, oz, r0 - 0.018, r1 + 0.018, 0.0495, 0, 90, seg=112)
        C.band(m, 'gravel', ox, oz, r0, r1, 0.0535, 0, 90, seg=112)
    d = np.pi / 4
    C.ribbon(m, 'gravel_edge', [at(0.57, d), at(2.4, d)], 0.236, 0.0495)
    C.ribbon(m, 'gravel', [at(0.57, d), at(2.4, d)], 0.2, 0.0535)
    for r0, r1, cols in ((0.74, 0.92, ('violet',)), (0.92, 1.1, ('lilac',)), (1.1, 1.28, ('white',)),
                         (1.6, 1.8, ('yellow',)), (1.8, 2.0, ('orange',)), (2.0, 2.2, ('red', 'red', 'pink'))):
        q = (r0 + r1) / 2
        gap, end = np.arcsin(0.15 / q), np.arcsin(0.1 / q)
        for a0, a1 in ((end, d - gap), (d + gap, np.pi / 2 - end)):
            C.band(m, 'soil', ox, oz, r0, r1, 0.056, np.degrees(a0), np.degrees(a1), seg=120)
            rows = 2
            for i in range(rows):
                rr = r0 + (r1 - r0) * (i + 0.5) / rows
                n = int(rr * (a1 - a0) / 0.082)
                for k in range(n):
                    x, z = at(rr + rng.uniform(-0.01, 0.01), a0 + (a1 - a0) * (k + 0.5 + 0.25 * (i % 2)) / n)
                    P.lathe(m, 'shrub_light' if (i + k) % 2 else 'shrub', x, z, [(0.044, 0.056), (0, 0.105)], 5)
                    C.flower(m, cols[rng.integers(len(cols))], x, z, 0.09 + rng.uniform(-0.006, 0.01), 0.032)
    for x, z, size in ((-1.07, -1.07, 0.72), (1.16, -1.16, 0.44), (-1.12, 1.12, 0.5)):
        tree(m, x, z, 'cherry', size, rng)
        for _ in range(int(26 * size)):                        # fallen petals
            a, q = rng.uniform(0, 2 * np.pi), 0.42 * size * rng.uniform(0.3, 1.1)
            C.disc(m, 'blossom_c', np.clip(x + q * np.cos(a), -X + 0.03, X), np.clip(z + q * np.sin(a), -Z + 0.03, Z), 0.013, 0.05, seg=5)
    C.bench(m, *at(0.655, d), 45, y=0.0535, L=0.34)
    # The near corner: a lawn with two benches looking at the colours.
    C.bench(m, 0.94, 0.38, 225, y=LAWN, L=0.36)
    C.bench(m, 0.38, 0.94, 225, y=LAWN, L=0.36)
    C.shrub(m, 1.18, 1.18, 0.12)
    C.shrub(m, 1.0, 1.24, 0.08, mat='shrub_light')
    C.shrub(m, 1.24, 1.0, 0.08, mat='shrub_light')
    C.bin_(m, 0.68, 0.68, LAWN)


# --- B-02710: the Japanese garden -------------------------------------------------------------------

def cloud_pine(m, x, z, size, seed, y=LAWN):
    """A pine trained in flat clouds on a leaning trunk."""
    rng, s = np.random.default_rng(seed), size
    line = [(0, 0, 0), (0.1, 0.24, 0.03), (0.02, 0.46, -0.03), (0.12, 0.7, 0.02)]
    pts = [np.array([x + a * s, y + b * s, z + c * s]) for a, b, c in line]
    for a, b, w in zip(pts, pts[1:], (0.075, 0.06, 0.045)):
        P.beam(m, 'bark', a, b, w * s)
    for dx, h, dz, r in ((0.12, 0.78, 0.02, 0.26), (-0.24, 0.52, 0.1, 0.2), (0.36, 0.5, -0.08, 0.2), (0.08, 0.4, 0.26, 0.17)):
        c = np.array([x + dx * s, y + h * s, z + dz * s])
        P.beam(m, 'bark', pts[2] if h > 0.5 else pts[1], c, 0.028 * s)
        T.leaves(m, 'pine', c, (r * s, 0.09 * s, r * s), rng, c[1] - 0.09 * s, c[1] + 0.09 * s, flat=0.5)


def shelter(m, cx, cz, w, d, y):
    """An open wooden shelter: four posts, a bench inside, a low hipped roof."""
    m.box('stone', (cx - w / 2 - 0.05, LAWN, cz - d / 2 - 0.05), (cx + w / 2 + 0.05, y, cz + d / 2 + 0.05), 'xXYzZ')
    m.box('plank', (cx - w / 2, y, cz - d / 2), (cx + w / 2, y + 0.02, cz + d / 2), 'xXYzZ')
    h = 0.46
    for sx in (-1, 1):
        for sz in (-1, 1):
            P.beam(m, 'wood_dark', (cx + sx * (w / 2 - 0.04), y, cz + sz * (d / 2 - 0.04)), (cx + sx * (w / 2 - 0.04), y + h, cz + sz * (d / 2 - 0.04)), 0.036)
    for sz in (-1, 1):
        P.beam(m, 'wood_dark', (cx - w / 2, y + h - 0.02, cz + sz * (d / 2 - 0.04)), (cx + w / 2, y + h - 0.02, cz + sz * (d / 2 - 0.04)), 0.032)
    m.box('wood', (cx - w / 2 + 0.07, y + 0.095, cz - d / 2 + 0.05), (cx + w / 2 - 0.07, y + 0.12, cz - d / 2 + 0.17))
    # The roof: steep at the ridge, flatter at the eaves.
    e = [(w / 2 + 0.08, d / 2 + 0.08, y + h - 0.01), (w / 2 - 0.05, d / 2 - 0.05, y + h + 0.07), (w / 2 - 0.17, 0.012, y + h + 0.19)]
    for (a, b, h0), (a1, b1, h1) in zip(e, e[1:]):
        lo = [(cx - a, h0, cz - b), (cx + a, h0, cz - b), (cx + a, h0, cz + b), (cx - a, h0, cz + b)]
        hi = [(cx - a1, h1, cz - b1), (cx + a1, h1, cz - b1), (cx + a1, h1, cz + b1), (cx - a1, h1, cz + b1)]
        for i in range(4):
            j = (i + 1) % 4
            n = np.cross(np.subtract(lo[j], lo[i]), np.subtract(hi[i], lo[i]))
            n = n * np.sign(n[1]) / np.linalg.norm(n)
            P.quad(m, 'tile' if i % 2 else 'tile_light', [lo[i], lo[j], hi[j], hi[i]], n)
    a, b, h0 = e[0]
    for p, q in (((-a, -b), (a, -b)), ((a, -b), (a, b)), ((a, b), (-a, b)), ((-a, b), (-a, -b))):
        P.beam(m, 'wood_dark', (cx + p[0], h0 - 0.008, cz + p[1]), (cx + q[0], h0 - 0.008, cz + q[1]), 0.02)
    P.beam(m, 'tile', (cx - w / 2 + 0.13, e[2][2] + 0.005, cz), (cx + w / 2 - 0.13, e[2][2] + 0.005, cz), 0.038)


def bamboo_fence(m, a, b, h=0.27, y=LAWN):
    a, b = np.asarray(a, float), np.asarray(b, float)
    n = int(round(np.linalg.norm(b - a) / 0.05))
    for i in range(n + 1):
        q = a + (b - a) * i / n
        post = i % 9 == 0 or i == n
        P.beam(m, 'wood_dark' if post else ('bamboo', 'bamboo_b')[i % 2], (q[0], y, q[1]), (q[0], y + h * (1.08 if post else 1.0), q[1]), 0.036 if post else 0.034)
    for k in (0.3, 0.8):
        P.beam(m, 'wood_dark', (a[0], y + h * k, a[1]), (b[0], y + h * k, b[1]), 0.046)


def japanese_3x4(m):
    X, Z = C.ground(m, 3, 4, 'moss')
    rng = np.random.default_rng(23)
    sea = K.smooth_line([(-1.12, -0.7), (-0.72, -1.22), (-0.05, -1.05), (0.42, -0.62), (0.62, -0.1), (0.5, 0.42), (0.72, 0.92), (0.35, 1.3),
                         (-0.3, 1.18), (-0.82, 1.24), (-1.14, 0.75), (-0.98, 0.05)], 7, True)
    K.fill(m, 'rake_line', K.grown(sea, 0.03), 0.0485)
    K.fill(m, 'raked', sea, 0.0515)
    islands = [(-0.42, -0.42, 0.3, 0.24), (-0.4, 0.66, 0.24, 0.2), (0.26, 0.5, 0.13, 0.11)]
    for x in np.arange(-1.16, 0.8, 0.066):                     # the lines of the rake, along the garden
        zs = [z for z in np.arange(-1.4, 1.42, 0.02) if K.inside((x, z), sea) and K.inside((x + 0.03, z), sea) and K.inside((x - 0.03, z), sea)]
        runs, start = [], None
        for a, b in zip(zs, zs[1:] + [99]):
            start = a if start is None else start
            if b - a > 0.03:
                runs.append((start, a))
                start = None
        for z0, z1 in runs:
            if z1 - z0 > 0.1:
                P.quad(m, 'rake_line', [(x - 0.008, 0.0545, z0 + 0.03), (x + 0.008, 0.0545, z0 + 0.03), (x + 0.008, 0.0545, z1 - 0.03), (x - 0.008, 0.0545, z1 - 0.03)], UP)
    t = np.linspace(0, 2 * np.pi, 36, endpoint=False)
    oval = lambda cx, cz, a, b, g: [(cx + (a + g) * np.cos(q), cz + (b + g) * np.sin(q)) for q in t]
    for cx, cz, a, b in islands:                               # and round the islands
        y = 0.0575
        for g, mat in ((0.2, 'raked'), (0.175, 'rake_line'), (0.16, 'raked'), (0.115, 'rake_line'), (0.1, 'raked'), (0.055, 'rake_line'), (0.04, 'raked')):
            C.outline(m, mat, oval(cx, cz, a, b, g), y)
            y += 0.0022
        if a > 0.2:
            C.outline(m, 'moss_dark', oval(cx, cz, a, b, 0.0), y, 'moss_dark', y - 0.004)
            mound(m, cx, cz, a * 0.96, b * 0.96, 0.06, 'moss', y, 26, 5)
    for x, z, r in ((-0.5, -0.46, 0.15), (-0.3, -0.36, 0.09), (-0.44, -0.3, 0.06), (-0.44, 0.7, 0.12), (-0.3, 0.6, 0.075), (0.26, 0.5, 0.12), (0.17, 0.56, 0.06)):
        K.stone(m, x, z, r, rng)
    # Stepping stones over the moss, from the front to the shelter.
    for x, z in K.smooth_line([(0.42, Z - 0.1), (0.62, 1.55), (0.98, 1.2), (0.94, 0.7), (0.78, 0.2), (0.92, -0.25), (0.8, -0.72)], 3):
        r = rng.uniform(0.075, 0.095)
        C.outline(m, 'rock_light', [(x + r * rng.uniform(0.88, 1.08) * np.cos(q), z + r * rng.uniform(0.8, 1.0) * np.sin(q)) for q in np.linspace(0, 2 * np.pi, 9, endpoint=False)], LAWN + 0.018, 'rock', LAWN)
    shelter(m, 0.68, -1.3, 0.72, 0.5, 0.075)
    bamboo_fence(m, (-X + 0.07, -Z + 0.07), (X - 0.07, -Z + 0.07))
    bamboo_fence(m, (X - 0.07, -Z + 0.07), (X - 0.07, 0.9))
    for x, z, size in ((-0.62, -1.42, 0.82), (1.02, 0.42, 0.5), (-1.02, 1.5, 0.56)):
        tree(m, x, z, 'maple', size, rng)
    cloud_pine(m, -0.02, -1.45, 0.92, 4)
    cloud_pine(m, 0.02, 1.52, 0.66, 5)
    for x, z, r, mat in ((-1.15, -1.45, 0.15, 'shrub'), (-1.2, -1.2, 0.11, 'hedge'), (-0.32, -1.68, 0.12, 'hedge'), (1.14, -0.78, 0.13, 'shrub'),
                         (1.16, -0.02, 0.1, 'hedge'), (1.14, 1.62, 0.14, 'shrub'), (0.96, 1.7, 0.1, 'pink'), (-0.62, 1.62, 0.13, 'hedge'), (-0.44, 1.7, 0.09, 'pink'),
                         (-1.24, 0.3, 0.1, 'shrub'), (-1.22, -0.32, 0.09, 'hedge')):
        P.lathe(m, mat, x, z, [(r * 0.9, LAWN), (r, LAWN + r * 0.25), (r * 0.88, LAWN + r * 0.55), (r * 0.5, LAWN + r * 0.8), (0, LAWN + r * 0.88)], 11)
    for x, z, r in ((0.9, 1.52, 0.07), (-1.18, 1.12, 0.08), (0.46, -0.92, 0.09), (-1.05, -0.98, 0.07)):
        K.stone(m, x, z, r, rng)


# --- B-02718: the lavender garden -------------------------------------------------------------------

def lavender_row(m, x, z0, z1, rng, y):
    n = int(round((z1 - z0) / 0.095))
    for i in range(n):
        z, r = z0 + (z1 - z0) * (i + 0.5) / n, rng.uniform(0.066, 0.078)
        xx = x + rng.uniform(-0.008, 0.008)
        P.lathe(m, 'sage', xx, z, [(r * 0.94, y), (r, y + 0.045)], 7)
        P.lathe(m, 'lavender_a', xx, z, [(r, y + 0.045), (r * 0.98, y + 0.08)], 7)
        P.lathe(m, 'lavender_b', xx, z, [(r * 0.98, y + 0.08), (r * 0.62, y + 0.122), (0, y + 0.138)], 7)


def cypress(m, x, z, h, y=LAWN, r=0.095):
    P.lathe(m, 'bark', x, z, [(0.022, y), (0.022, y + 0.07)], 6)
    P.lathe(m, 'pine_a', x, z, [(r * 0.55, y + 0.05), (r * 0.95, y + h * 0.2)], 10)
    P.lathe(m, 'pine_b', x, z, [(r * 0.95, y + h * 0.2), (r, y + h * 0.38), (r * 0.78, y + h * 0.66), (r * 0.36, y + h * 0.9), (0, y + h)], 10)


def dry_wall(m, x0, x1, z0, z1, h, y=LAWN):
    """A low wall of pale stone, its cap a little wider, the joints drawn on its faces."""
    m.box('wall', (x0, y, z0), (x1, y + h, z1), 'xXzZ')
    m.box('wall_cap', (x0 - 0.012, y + h, z0 - 0.012), (x1 + 0.012, y + h + 0.026, z1 + 0.012))
    along_x = x1 - x0 > z1 - z0
    L = (x1 - x0) if along_x else (z1 - z0)
    n = max(2, int(round(L / 0.17)))
    for row in range(2):
        for i in range(n + row - 1):
            u = L * (i + 1 - 0.5 * row) / n
            a0, a1 = y + h * row / 2, y + h * (row + 1) / 2
            if along_x:
                P.pane(m, 'joint', 'Z', z1, x0 + u - 0.005, x0 + u + 0.005, a0, a1, 0.002)
            else:
                P.pane(m, 'joint', 'X', x1, z0 + u - 0.005, z0 + u + 0.005, a0, a1, 0.002)
    if along_x:
        P.pane(m, 'joint', 'Z', z1, x0, x1, y + h / 2 - 0.005, y + h / 2 + 0.005, 0.002)
    else:
        P.pane(m, 'joint', 'X', x1, z0, z1, y + h / 2 - 0.005, y + h / 2 + 0.005, 0.002)


def pot(m, x, z, y, r=0.06, plant='shrub'):
    P.lathe(m, 'terracotta', x, z, [(r * 0.68, y), (r, y + r * 1.5), (r * 1.14, y + r * 1.5), (r * 1.14, y + r * 1.8), (r * 0.9, y + r * 1.8), (0, y + r * 1.7)], 11)
    ball(m, x, z, y + r * 1.72, r * 1.05)
    for k in range(5):
        a = 2 * np.pi * k / 5
        C.flower(m, plant, x + r * 0.7 * np.cos(a), z + r * 0.7 * np.sin(a), y + r * 3.1, 0.02)


def lavender_3x3(m):
    X, Z = C.ground(m, 3, 3, 'straw')
    rng = np.random.default_rng(24)
    D.slab(m, 'ochre', -X + 0.03, X - 0.03, -Z + 0.03, Z - 0.03, 0.0485, 0.08)
    dry_wall(m, -X + 0.06, X - 0.06, -Z + 0.06, -Z + 0.15, 0.13)
    dry_wall(m, -X + 0.06, -X + 0.15, -Z + 0.18, Z - 0.35, 0.13)
    # The lavender, in rows on strips of earth.
    for i in range(5):
        x = -1.06 + 0.235 * i
        z0, z1 = -0.72, 1.12
        D.slab(m, 'earth', x - 0.082, x + 0.082, z0 - 0.04, z1 + 0.04, 0.0515, 0.06)
        lavender_row(m, x, z0, z1, rng, 0.0515)
    # The lane for petanque, framed in timber, a game under way.
    x0, x1, z0, z1 = 0.52, 1.02, -0.78, 1.0
    m.box('sand', (x0, 0.0525, z0), (x1, 0.0525, z1), 'Y')
    for a, b in (((x0, z0), (x1, z0)), ((x1, z0), (x1, z1)), ((x1, z1), (x0, z1)), ((x0, z1), (x0, z0))):
        P.beam(m, 'wood_dark', (a[0], 0.062, a[1]), (b[0], 0.062, b[1]), 0.04)
    for x, z, mat, r in ((0.8, -0.38, 'red', 0.013), (0.74, -0.3, 'steel', 0.022), (0.88, -0.44, 'steel', 0.022), (0.83, -0.22, 'frame', 0.022), (0.68, -0.48, 'frame', 0.022)):
        P.lathe(m, mat, x, z, [(r * 0.7, 0.0525), (r, 0.0525 + r * 0.9), (r * 0.7, 0.0525 + r * 1.7), (0, 0.0525 + r * 2)], 8)
    for x, z, size in ((0.22, -1.0, 0.86), (-0.62, -1.02, 0.66), (0.28, 0.86, 0.5)):
        tree(m, x, z, 'olive', size, rng, 0.0485)
    for x, h in ((-1.12, 0.92), (-0.92, 0.78), (0.72, 0.82), (0.92, 0.96), (1.12, 0.86)):
        cypress(m, x, -1.08, h, 0.0485)
    C.bench(m, 1.2, 0.36, -90, y=0.0485, L=0.36)
    C.bench(m, 1.2, -0.28, -90, y=0.0485, L=0.36)
    C.bench(m, 0.28, 0.12, 90, y=0.0485, L=0.36)
    pot(m, 0.3, -0.22, 0.0485, 0.062, 'red')
    pot(m, 0.3, 0.44, 0.0485, 0.062, 'pink')
    pot(m, -0.2, 1.27, 0.0485, 0.052, 'red')
    pot(m, 0.42, 1.27, 0.0485, 0.052, 'red')
    for x, z in ((-1.2, 1.26), (-0.95, 1.28), (1.24, 1.24), (1.22, 0.84), (1.24, -0.72)):
        K.stone(m, x, z, rng.uniform(0.045, 0.075), rng)
        K.tuft(m, x - 0.07, z - 0.05, None, rng)


# --- B-02714: the kitchen garden --------------------------------------------------------------------

def gable_house(m, cx, cz, w, d, h, rise, wall, roof, frame, over=0.04, y=LAWN):
    """A small house with its ridge along Z."""
    x0, x1, z0, z1 = cx - w / 2, cx + w / 2, cz - d / 2, cz + d / 2
    m.box(wall, (x0, y, z0), (x1, y + h, z1), 'xXzZ')
    k = rise / (w / 2)
    n = np.array([rise, w / 2]) / np.hypot(rise, w / 2)
    for z, s in ((z0, -1), (z1, 1)):
        P.quad(m, wall, [(x0, y + h, z), (x1, y + h, z), (cx + 1e-4, y + h + rise, z), (cx - 1e-4, y + h + rise, z)], (0, 0, s))
        for sx in (-1, 1):
            P.beam(m, frame, (cx + sx * (w / 2 + over), y + h - over * k, z + s * over), (cx, y + h + rise, z + s * over), 0.026)
    for sx in (-1, 1):
        e = cx + sx * (w / 2 + over)
        P.quad(m, roof, [(e, y + h - over * k + 0.012, z0 - over), (e, y + h - over * k + 0.012, z1 + over), (cx, y + h + rise + 0.012, z1 + over), (cx, y + h + rise + 0.012, z0 - over)], (sx * n[0], n[1], 0))
    P.beam(m, frame, (cx, y + h + rise + 0.012, z0 - over), (cx, y + h + rise + 0.012, z1 + over), 0.026)


def greenhouse(m, cx, cz, w=0.72, d=0.86, y=LAWN):
    h, rise = 0.36, 0.2
    gable_house(m, cx, cz, w, d, h, rise, 'glass', 'glass', 'trim', 0.012, y)
    m.box('brick', (cx - w / 2 - 0.012, y, cz - d / 2 - 0.012), (cx + w / 2 + 0.012, y + 0.1, cz + d / 2 + 0.012), 'xXYzZ')
    k = rise / (w / 2)
    for i in range(6):                                         # the glazing bars
        z = cz - d / 2 + d * i / 5
        for sx in (-1, 1):
            x = cx + sx * (w / 2 + 0.004)
            P.beam(m, 'trim', (x, y + 0.1, z), (x, y + h, z), 0.018)
            P.beam(m, 'trim', (x, y + h + 0.012, z), (cx, y + h + rise + 0.016, z), 0.018)
    for sx in (-1, 1):
        x = cx + sx * (w / 2 + 0.004)
        P.beam(m, 'trim', (x, y + h, cz - d / 2), (x, y + h, cz + d / 2), 0.024)
        P.beam(m, 'trim', (x, y + 0.23, cz - d / 2), (x, y + 0.23, cz + d / 2), 0.012)
    z = cz + d / 2 + 0.006
    for x in (cx - w / 4 - 0.02, cx - 0.09, cx + 0.09, cx + w / 4 + 0.02):
        P.beam(m, 'trim', (x, y + 0.02, z), (x, y + h + rise - abs(x - cx) * k, z), 0.018)
    P.beam(m, 'trim', (cx - w / 2, y + h, z), (cx + w / 2, y + h, z), 0.018)
    m.box('trim', (cx - 0.09, y, z), (cx + 0.09, y + 0.12, z + 0.012), 'xXYzZ')


def raised_bed(m, cx, cz, w, d):
    """A bed framed in boards; returns the height of its soil."""
    x0, x1, z0, z1 = cx - w / 2, cx + w / 2, cz - d / 2, cz + d / 2
    e, h = 0.022, 0.09
    m.box('wood', (x0, LAWN, z0), (x1, LAWN + h, z0 + e), 'xXYzZ')
    m.box('wood', (x0, LAWN, z1 - e), (x1, LAWN + h, z1), 'xXYzZ')
    m.box('plank_b', (x0, LAWN, z0 + e), (x0 + e, LAWN + h, z1 - e), 'xXY')
    m.box('plank_b', (x1 - e, LAWN, z0 + e), (x1, LAWN + h, z1 - e), 'xXY')
    m.box('soil', (x0 + e, LAWN + h - 0.018, z0 + e), (x1 - e, LAWN + h - 0.018, z1 - e), 'Y')
    return LAWN + h - 0.018


def crop(m, kind, cx, cz, w, d, rng):
    y = raised_bed(m, cx, cz, w, d)
    grid = lambda nx, nz: [(cx + (w - 0.08) * ((i + 0.5) / nx - 0.5), cz + (d - 0.08) * ((k + 0.5) / nz - 0.5), i, k) for i in range(nx) for k in range(nz)]
    if kind == 'salad':
        for x, z, i, k in grid(6, 3):
            mat, top = (('shrub_light', 'willow_c'), ('beet', 'beet_light'))[k % 2]
            P.lathe(m, mat, x, z, [(0.022, y), (0.046, y + 0.024), (0.03, y + 0.034)], 7)
            P.lathe(m, top, x, z, [(0.03, y + 0.026), (0.022, y + 0.05), (0, y + 0.05)], 6)
    elif kind == 'cabbage':
        for x, z, i, k in grid(5, 2):
            P.lathe(m, 'sage', x, z, [(0.02, y), (0.066, y + 0.03), (0.044, y + 0.036)], 8)
            P.lathe(m, 'cabbage', x, z, [(0.044, y + 0.022), (0.046, y + 0.05), (0.028, y + 0.074), (0, y + 0.08)], 8)
    elif kind == 'carrot':
        for x, z, i, k in grid(9, 4):
            for j in range(4):
                a = 1.57 * j + rng.uniform(0, 1)
                P.beam(m, ('reed', 'shrub_light')[j % 2], (x, y, z), (x + 0.03 * np.cos(a), y + rng.uniform(0.06, 0.085), z + 0.03 * np.sin(a)), 0.013)
            P.lathe(m, 'orange', x, z, [(0.014, y), (0, y + 0.013)], 5)
    elif kind == 'tomato':
        for x, z, i, k in grid(5, 2):
            P.beam(m, 'bamboo', (x, y, z), (x, y + 0.3, z), 0.012)
            for j, r in enumerate((0.052, 0.046, 0.036)):
                P.lathe(m, ('shrub', 'hedge')[j % 2], x, z, [(r * 0.6, y + 0.02 + 0.08 * j), (r, y + 0.055 + 0.08 * j), (0, y + 0.115 + 0.08 * j)], 6)
            for j in range(6):
                a, h = rng.uniform(0, 6.28), 0.05 + 0.032 * j
                q = 0.05 - 0.05 * h
                C.flower(m, 'red', x + q * np.cos(a), z + q * np.sin(a), y + h, 0.02)
    elif kind == 'beans':
        for x in (cx - w * 0.3, cx, cx + w * 0.3):             # canes tied in wigwams
            for j in range(6):
                a = 2 * np.pi * j / 6
                p, q = np.array([x + 0.09 * np.cos(a), y, cz + 0.11 * np.sin(a)]), np.array([x - 0.012 * np.cos(a), y + 0.42, cz - 0.012 * np.sin(a)])
                P.beam(m, 'bamboo', p, q, 0.011)
                for f in (0.12, 0.32, 0.52, 0.7):
                    c = p + (q - p) * f
                    P.lathe(m, ('shrub', 'shrub_light')[(j + int(f * 10)) % 2], c[0], c[2], [(0.018, c[1] - 0.02), (0.032, c[1] + 0.01), (0, c[1] + 0.045)], 5)
    elif kind == 'pumpkin':
        for x, z, i, k in grid(8, 3):
            P.lathe(m, ('hedge', 'shrub')[(i + k) % 2], x + rng.uniform(-0.02, 0.02), z, [(0.012, y), (0.058, y + 0.03), (0, y + 0.042)], 6)
        for x, z, r in ((cx - w * 0.3, cz + 0.07, 0.05), (cx - 0.02, cz - 0.05, 0.058), (cx + w * 0.27, cz + 0.06, 0.05)):
            P.lathe(m, 'orange', x, z, [(r * 0.6, y + 0.01), (r, y + 0.035), (r * 0.92, y + 0.065), (r * 0.5, y + 0.085), (0, y + 0.078)], 10)
            P.beam(m, 'reed', (x, y + 0.075, z), (x + 0.008, y + 0.105, z), 0.012)


def sunflower(m, x, z, h, turn, y=LAWN):
    P.beam(m, 'reed', (x, y, z), (x, y + h, z), 0.016)
    for f, s in ((0.35, 1), (0.55, -1), (0.72, 1)):
        P.quad(m, 'shrub', [(x, y + h * f, z - 0.012), (x + s * 0.06, y + h * f + 0.03, z - 0.022), (x + s * 0.09, y + h * f + 0.006, z), (x + s * 0.04, y + h * f, z + 0.024)], UP)
    d = np.array([np.sin(turn) * 0.8, 0.6, np.cos(turn) * 0.8])   # the head looks up and to the sun
    d /= np.linalg.norm(d)
    u = np.cross(d, UP)
    u /= np.linalg.norm(u)
    v = np.cross(u, d)
    c = np.array([x, y + h, z])
    for mat, r, off, n in (('yellow', 0.062, 0.012, 10), ('soil', 0.03, 0.018, 10)):
        ring = [c + d * off + (u * np.cos(a) + v * np.sin(a)) * r * (1 if mat == 'soil' or k % 2 else 0.78) for k, a in enumerate(np.linspace(0, 2 * np.pi, 2 * n, endpoint=False))]
        for a, b in zip(ring, ring[1:] + ring[:1]):
            for tri, nn in (((c + d * off, a, b), d), ((c + d * off * 0.9, b, a), -d)):
                w = np.cross(tri[1] - tri[0], tri[2] - tri[0])
                m.tris(mat, tri if np.dot(w, nn) > 0 else (tri[0], tri[2], tri[1]), [nn] * 3)


def kitchen_3x4(m):
    X, Z = C.ground(m, 3, 4)
    rng = np.random.default_rng(25)
    # Wood chips on the walks between the beds.
    D.slab(m, 'chips', -1.2, 1.2, -0.76, 1.62, 0.0495, 0.1)
    C.ribbon(m, 'chips', [(0, 1.6), (0, Z)], 0.32, 0.0495)
    C.ribbon(m, 'chips', [(0, -0.75), (0, -1.1)], 0.3, 0.0495)
    rows = (('beans', 'salad'), ('tomato', 'cabbage'), ('carrot', 'pumpkin'), ('cabbage', 'carrot'), ('salad', 'strawberry'))
    for i, pair in enumerate(rows):
        z = -0.5 + 0.47 * i
        for s, kind in zip((-1, 1), pair):
            if kind != 'strawberry':
                crop(m, kind, s * 0.62, z, 0.84, 0.31, rng)
                continue
            y = raised_bed(m, s * 0.62, z, 0.84, 0.31)
            for k in range(14):
                x, zz = s * 0.62 - 0.35 + 0.1 * (k % 7) + 0.05, z - 0.06 + 0.12 * (k // 7)
                P.lathe(m, 'hedge', x, zz, [(0.014, y), (0.05, y + 0.024), (0, y + 0.036)], 6)
                for a in rng.uniform(0, 6.28, 2):
                    C.flower(m, 'red' if k % 3 else 'white', x + 0.04 * np.cos(a), zz + 0.04 * np.sin(a), y + 0.02, 0.015)
    greenhouse(m, -0.72, -1.32)
    # The tool shed, its door to the garden, a water butt beside it.
    gable_house(m, 0.78, -1.42, 0.56, 0.5, 0.4, 0.17, 'plank', 'tile', 'trim', 0.05)
    z = -1.17
    for x in np.arange(0.54, 1.04, 0.07):
        P.pane(m, 'plank_b', 'Z', z, x, x + 0.008, LAWN, LAWN + 0.4, 0.002)
    P.pane(m, 'wood_dark', 'Z', z, 0.69, 0.87, LAWN, LAWN + 0.33, 0.006)
    P.pane(m, 'trim', 'Z', z, 0.84, 0.855, LAWN + 0.15, LAWN + 0.18, 0.012)
    P.pane(m, 'trim', 'X', 1.06, -1.52, -1.32, LAWN + 0.16, LAWN + 0.31, 0.005)
    P.pane(m, 'glass', 'X', 1.06, -1.5, -1.34, LAWN + 0.18, LAWN + 0.29, 0.009)
    P.lathe(m, 'slate', 1.16, -1.08, [(0.062, LAWN), (0.074, LAWN + 0.09), (0.066, LAWN + 0.19), (0.07, LAWN + 0.2), (0, LAWN + 0.201)], 12)
    m.box('plank_b', (0.2, LAWN, -1.74), (0.42, LAWN + 0.13, -1.52), 'xXzZ')          # the compost
    m.box('soil', (0.215, LAWN + 0.11, -1.725), (0.405, LAWN + 0.11, -1.535), 'Y')
    m.box('wood', (0.19, LAWN + 0.12, -1.75), (0.43, LAWN + 0.14, -1.725))
    m.box('wood', (0.19, LAWN + 0.12, -1.535), (0.43, LAWN + 0.14, -1.51))
    for i, x in enumerate((-0.2, -0.09, 0.02, 0.12)):
        sunflower(m, x, -1.68 + 0.04 * (i % 2), 0.5 + 0.06 * ((i * 2) % 3), 0.7)
    f = 0.07
    picket_fence(m, (-X + f, -Z + f), (X - f, -Z + f), h=0.13)
    for s in (-1, 1):
        picket_fence(m, (s * (X - f), -Z + f), (s * (X - f), Z - f), h=0.13)
        picket_fence(m, (s * (X - f), Z - f), (s * 0.2, Z - f), h=0.13)
        P.beam(m, 'wood_dark', (s * 0.2, LAWN, Z - f), (s * 0.2, LAWN + 0.2, Z - f), 0.04)
        C.bench(m, s * 0.62, Z - 0.17, 180, y=LAWN, L=0.36)
    K.flowerbed(m, 1.21, 0.2, 0.62, 0.05, 90, ('yellow', 'orange'), rng)


PARKS = [
    ('park_4x4_formal', formal_4x4),
    ('park_4x4_woodland', woodland_4x4),
    ('park_3x4_water', water_3x4),
    ('park_3x4_play', play_3x4),
    ('park_4x4_oak', oak_4x4),
    ('park_3x3_flowers', flowers_3x3),
    ('park_3x4_japanese', japanese_3x4),
    ('park_3x3_lavender', lavender_3x3),
    ('park_3x4_kitchen', kitchen_3x4),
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
