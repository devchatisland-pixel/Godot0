"""The small parks of the commercial district (own models, CC0), built from the parts of
tools/vegas_parts.py and tools/make_drive_in.py:

  FREEMODELS/curated/city_parks.glb   one node per park, named park_<width>x<depth>_<letter>
      (units = cells, centred on the origin, the front on +Z): squares with a fountain, a pond,
      a playground, a rose garden, a cafe terrace, and planted strips for the ground one cell wide

Lawns, paved paths, clipped hedges, round shrubs, flowers and small trees (TREES, the models of
tools/park_trees.py); no lamp. Nothing is made of little cubes; the kerb is that of the streets.
scripts/generation/commercial_fill.gd lays them, scripts/procedural/park_meshes.gd loads them.

Usage:  python tools/make_city_parks.py
Needs:  numpy, Pillow (make_drive_in.py).
"""
import os
import numpy as np

import make_vegas_buildings as V
import make_drive_in as D
import vegas_parts as P
import park_trees

lin = V.lin
MATERIALS = {
    'kerb': (lin('#c3c8ee'), None, 0.0, 0.9),
    'grass': (lin('#7cc35d'), None, 0.0, 1.0),
    'grass_dark': (lin('#6fb552'), None, 0.0, 1.0),
    'paving': (lin('#e3d9c2'), None, 0.0, 0.9),
    'joint': (lin('#cbbfa6'), None, 0.0, 0.9),
    'stone': (lin('#d3d2da'), None, 0.0, 0.85),
    'trim': (lin('#e6e4e6'), None, 0.0, 0.85),
    'hedge': (lin('#4c9350'), None, 0.0, 1.0),
    'hedge_top': (lin('#5fa85a'), None, 0.0, 1.0),
    'shrub': (lin('#57a05a'), None, 0.0, 1.0),
    'shrub_light': (lin('#86bf5c'), None, 0.0, 1.0),
    'soil': (lin('#7a5a44'), None, 0.0, 1.0),
    'pink': (lin('#ee8fb0'), None, 0.0, 0.9),
    'white': (lin('#f7f3ee'), None, 0.0, 0.9),
    'yellow': (lin('#f3c956'), None, 0.0, 0.9),
    'red': (lin('#dc5a55'), None, 0.0, 0.9),
    'violet': (lin('#a88ad8'), None, 0.0, 0.9),
    'water': (lin('#63b9e2'), None, 0.0, 0.25),
    'foam': (lin('#d9f1fb'), None, 0.0, 0.4),
    'wood': (lin('#a9805a'), None, 0.0, 0.9),
    'wood_dark': (lin('#7f5c40'), None, 0.0, 0.9),
    'frame': (lin('#4a5062'), None, 0.0, 0.7),
    'steel': (lin('#9aa1b4'), None, 0.0, 0.7),
    'hvac': (lin('#c3c8d2'), None, 0.0, 0.7),
    'sand': (lin('#ecdcb0'), None, 0.0, 1.0),
    'blue': (lin('#5f9fc4'), None, 0.0, 0.8),
    'glass': (lin('#a9d6e2'), None, 0.0, 0.4),
}
MATERIALS.update(park_trees.MATERIALS)

MARGIN = 0.05           # from the edge of the lot to the kerb
KERB, LAWN, PATH = 0.035, 0.045, 0.052
UP = (0, 1, 0)
MIXES = [('pink', 'white'), ('yellow', 'red'), ('violet', 'white'), ('red', 'white'), ('yellow', 'violet')]


# --- flat shapes ------------------------------------------------------------------------------------

def outline(m, mat, pts, y, side=None, y0=0.0):
    """A flat shape round its middle (star-shaped outline of (x, z)), with walls down to y0."""
    pts = [np.asarray(p, float) for p in pts]
    c = sum(pts) / len(pts)
    for a, b in zip(pts, pts[1:] + pts[:1]):
        tri = [np.array([c[0], y, c[1]]), np.array([b[0], y, b[1]]), np.array([a[0], y, a[1]])]
        if np.cross(tri[1] - tri[0], tri[2] - tri[0])[1] < 0:
            tri = [tri[0], tri[2], tri[1]]
        m.tris(mat, tri, [UP] * 3)
        if side:
            n = np.array([b[1] - a[1], 0, a[0] - b[0]])
            if np.dot(n, [(a[0] + b[0]) / 2 - c[0], 0, (a[1] + b[1]) / 2 - c[1]]) < 0:
                n = -n
            P.quad(m, side, [(a[0], y, a[1]), (b[0], y, b[1]), (b[0], y0, b[1]), (a[0], y0, a[1])],
                   n / np.linalg.norm(n))


def circle(cx, cz, r, seg=28):
    t = np.linspace(0, 2 * np.pi, seg, endpoint=False)
    return [(cx + r * np.cos(a), cz + r * np.sin(a)) for a in t]


def disc(m, mat, cx, cz, r, y, side=None, y0=0.0, seg=28):
    outline(m, mat, circle(cx, cz, r, seg), y, side, y0)


def band(m, mat, cx, cz, r0, r1, y, a0=0.0, a1=360.0, seg=28):
    """A flat slice of ring."""
    t = np.radians(np.linspace(a0, a1, max(2, int(seg * (a1 - a0) / 360)) + 1))
    for a, b in zip(t, t[1:]):
        P.quad(m, mat, [(cx + r * np.cos(u), y, cz + r * np.sin(u)) for r, u in ((r0, a), (r1, a), (r1, b), (r0, b))], UP)


def curve(*ctrl, n=14):
    """A Bezier curve through its control points' hull, as (x, z) points."""
    c = np.asarray(ctrl, float)
    out = []
    for t in np.linspace(0, 1, n + 1):
        q = c
        while len(q) > 1:
            q = q[:-1] * (1 - t) + q[1:] * t
        out.append(q[0])
    return out


LIMIT = [9.0, 9.0]      # half sizes of the lawn being drawn (ground): paths are cut there


def ribbon(m, mat, pts, w, y):
    """A path of width w along a line of points, its corners mitred, cut at the edge of the lawn."""
    pts = [np.asarray(p, float) for p in pts]
    left, right = [], []
    for i, p in enumerate(pts):
        d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
        n = np.array([-d[1], d[0]]) / np.linalg.norm(d)
        left.append(p + n * w / 2)
        right.append(p - n * w / 2)
    left, right = (np.clip(q, [-LIMIT[0], -LIMIT[1]], LIMIT) for q in (left, right))
    for i in range(len(pts) - 1):
        P.quad(m, mat, [(q[0], y, q[1]) for q in (left[i], left[i + 1], right[i + 1], right[i])], UP)


# --- plants -----------------------------------------------------------------------------------------

def hedge(m, x0, x1, z0, z1, h=0.13, y=LAWN, b=0.022):
    """A clipped hedge: straight sides, a chamfer all round, a lighter top."""
    m.box('hedge', (x0, y, z0), (x1, y + h - b, z1), 'xXzZ')
    lo = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
    hi = [(x0 + b, z0 + b), (x1 - b, z0 + b), (x1 - b, z1 - b), (x0 + b, z1 - b)]
    k = 0.7071
    for i, n in enumerate(((0, k, -k), (k, k, 0), (0, k, k), (-k, k, 0))):
        j = (i + 1) % 4
        P.quad(m, 'hedge_top', [(lo[i][0], y + h - b, lo[i][1]), (lo[j][0], y + h - b, lo[j][1]),
                                (hi[j][0], y + h, hi[j][1]), (hi[i][0], y + h, hi[i][1])], n)
    m.box('hedge_top', (x0 + b, y + h, z0 + b), (x1 - b, y + h, z1 - b), 'Y')


def hedge_arc(m, cx, cz, r, a0, a1, w=0.1, h=0.12, y=LAWN, b=0.02):
    """The same hedge bent round a circle."""
    t = np.radians(np.linspace(a0, a1, max(3, int(abs(a1 - a0) / 10)) + 1))
    prof = [(r - w / 2, 0), (r - w / 2, h - b), (r - w / 2 + b, h), (r + w / 2 - b, h), (r + w / 2, h - b), (r + w / 2, 0)]
    at = lambda rr, yy, u: (cx + rr * np.cos(u), y + yy, cz + rr * np.sin(u))
    for u, v in zip(t, t[1:]):
        for k, ((ra, ya), (rb, yb)) in enumerate(zip(prof, prof[1:])):
            n2 = np.array([-(yb - ya), rb - ra]) / np.hypot(yb - ya, rb - ra)     # (radial, up), outwards
            ns = [(n2[0] * np.cos(q), n2[1], n2[0] * np.sin(q)) for q in (u, u, v, v)]
            P.quad(m, 'hedge' if k in (0, 4) else 'hedge_top',
                   [at(ra, ya, u), at(rb, yb, u), at(rb, yb, v), at(ra, ya, v)], ns)
    for u, s in ((t[0], -1), (t[-1], 1)):
        n = np.array([-np.sin(u), 0, np.cos(u)]) * s
        c = at(r, h / 2, u)
        for (ra, ya), (rb, yb) in zip(prof, prof[1:] + prof[:1]):
            tri = np.array([c, at(ra, ya, u), at(rb, yb, u)])
            cr = np.cross(tri[1] - tri[0], tri[2] - tri[0])
            if np.linalg.norm(cr) > 1e-9:
                m.tris('hedge', tri if np.dot(cr, n) > 0 else tri[::-1], [n] * 3)


def shrub(m, x, z, r=0.09, h=None, y=LAWN, mat='shrub'):
    h = h or r * 1.25
    P.lathe(m, mat, x, z, [(r * 0.86, y)] + [(r * a, y + h * b) for a, b in
            ((1.0, 0.3), (0.93, 0.6), (0.7, 0.86), (0.36, 0.98), (0.0, 1.0))], 9)


def cone_shrub(m, x, z, r=0.07, h=0.3, y=LAWN):
    """A small box plant clipped to a cone, in a round stone pot."""
    P.lathe(m, 'stone', x, z, [(r * 0.75, y), (r * 1.0, y + 0.07), (r * 0.85, y + 0.07), (0, y + 0.0701)], 10)
    P.lathe(m, 'shrub', x, z, [(r * 0.95, y + 0.07), (r * 0.9, y + 0.1), (0.012, y + h), (0, y + h + 0.004)], 9)


def flower(m, mat, x, z, y, r=0.026):
    P.lathe(m, mat, x, z, [(r, y), (r * 0.8, y + r * 0.75), (0, y + r * 1.05)], 5)


def flowers_in(m, pts, y, mix):
    """Low green tufts with a round blossom on each, the two colours of the mix in turn."""
    for i, (x, z, k) in enumerate(pts):
        P.lathe(m, 'shrub_light', x, z, [(0.036, y), (0, y + 0.032)], 5)
        flower(m, mix[k % 2], x, z, y + 0.024)


def round_bed(m, cx, cz, r, mix, y=LAWN, rim=True, centre=True):
    if rim:
        disc(m, 'stone', cx, cz, r + 0.035, y + 0.03, 'stone', y)
    disc(m, 'soil', cx, cz, r, y + 0.034)
    pts, k = [], 0
    q = r - 0.045
    while q > (0.09 if centre else 0.02):
        n = max(5, int(2 * np.pi * q / 0.083))
        pts += [(cx + q * np.cos(2 * np.pi * i / n + k), cz + q * np.sin(2 * np.pi * i / n + k), k) for i in range(n)]
        q -= 0.078
        k += 1
    flowers_in(m, pts, y + 0.034, mix)
    if centre:
        shrub(m, cx, cz, min(0.1, r * 0.42), y=y + 0.03, mat='shrub', h=0.16)


def bed(m, x0, x1, z0, z1, mix, y=LAWN):
    """A flowerbed with a thin stone edge, its flowers in rows."""
    D.slab(m, 'stone', x0, x1, z0, z1, y + 0.026, 0.03, side='stone')
    m.box('soil', (x0 + 0.025, y + 0.03, z0 + 0.025), (x1 - 0.025, y + 0.03, z1 - 0.025), 'Y')
    nx, nz = max(1, int((x1 - x0 - 0.05) / 0.08)), max(1, int((z1 - z0 - 0.05) / 0.08))
    dx, dz = (x1 - x0 - 0.05) / nx, (z1 - z0 - 0.05) / nz
    long_x = nx >= nz
    flowers_in(m, [(x0 + 0.025 + dx * (i + 0.5), z0 + 0.025 + dz * (j + 0.5), j if long_x else i)
                   for i in range(nx) for j in range(nz)], y + 0.03, mix)


# --- furniture --------------------------------------------------------------------------------------

def turned(m, cx, cz, angle):
    """A drawing helper: beams and boxes given round (0, 0) land at (cx, cz), turned by `angle`
    degrees (0 looks to +Z, 90 to +X)."""
    a = np.radians(angle)
    c, s = np.cos(a), np.sin(a)
    return lambda x, y, z: np.array([cx + x * c + z * s, y, cz - x * s + z * c])


def bench(m, cx, cz, angle, y=PATH, L=0.4):
    """Slatted bench, looking to `angle`."""
    at = turned(m, cx, cz, angle)
    for z in (-0.045, -0.005, 0.035):
        P.beam(m, 'wood', at(-L / 2, y + 0.085, z), at(L / 2, y + 0.085, z), 0.03)
    for h, z in ((0.13, -0.075), (0.17, -0.085)):
        P.beam(m, 'wood', at(-L / 2, y + h, z), at(L / 2, y + h, z), 0.03)
    for x in (-L / 2 + 0.05, L / 2 - 0.05):
        P.beam(m, 'frame', at(x, y, 0.04), at(x, y + 0.08, 0.04), 0.018)
        P.beam(m, 'frame', at(x, y, -0.055), at(x, y + 0.18, -0.098), 0.018)
        P.beam(m, 'frame', at(x, y + 0.075, -0.06), at(x, y + 0.075, 0.05), 0.016)


def bin_(m, x, z, y=PATH):
    P.lathe(m, 'frame', x, z, [(0.026, y), (0.032, y + 0.085), (0.024, y + 0.085), (0, y + 0.0851)], 8)


def fountain(m, cx, cz, r, y=PATH):
    """A round basin, a bowl on a foot in the middle, the water falling from it."""
    k = r / 0.5
    P.lathe(m, 'stone', cx, cz, [(r, y), (r, y + 0.09), (r + 0.02, y + 0.095), (r + 0.02, y + 0.12),
                                 (r - 0.06, y + 0.12), (r - 0.06, y + 0.07)], 28)
    disc(m, 'water', cx, cz, r - 0.055, y + 0.085)
    band(m, 'foam', cx, cz, 0.2 * k, 0.235 * k, y + 0.087)
    P.lathe(m, 'trim', cx, cz, [(0.085 * k, y + 0.07), (0.05 * k, y + 0.13), (0.04 * k, y + 0.21), (0.07 * k, y + 0.25),
                                (0.2 * k, y + 0.29), (0.205 * k, y + 0.31), (0.175 * k, y + 0.31), (0.15 * k, y + 0.295)], 18)
    disc(m, 'water', cx, cz, 0.17 * k, y + 0.302, seg=18)
    P.lathe(m, 'foam', cx, cz, [(0.045 * k, y + 0.3), (0.018, y + 0.37), (0.022, y + 0.43), (0.0, y + 0.47)], 8)
    for i in range(10):                                        # the threads of water off the bowl
        a = 2 * np.pi * i / 10
        p = lambda q, h: (cx + q * np.cos(a), y + h, cz + q * np.sin(a))
        P.beam(m, 'foam', p(0.2 * k, 0.305), p(0.222 * k, 0.22), 0.012)
        P.beam(m, 'foam', p(0.222 * k, 0.22), p(0.23 * k, 0.09), 0.012)


def table_set(m, x, z, mat, y=PATH):
    P.table(m, x, z, y, r=0.075)
    P.parasol(m, x, z, y, mat=mat, r=0.19, h=0.29)
    for a in (0.4, 1.97, 3.54, 5.11):
        cx, cz = x + 0.135 * np.cos(a), z + 0.135 * np.sin(a)
        P.lathe(m, 'wood', cx, cz, [(0.022, y), (0.022, y + 0.042), (0.032, y + 0.046), (0, y + 0.052)], 8)


def kiosk(m, cx, cz, y=PATH):
    """A small round-cornered coffee kiosk with a striped awning, its counter to +Z."""
    w, d, h = 0.3, 0.2, 0.36
    pts = D.rounded(cx - w, cx + w, cz - d, cz + d, 0.06)
    for (ax, az), (bx, bz) in zip(pts, pts[1:] + pts[:1]):
        n = np.array([bz - az, 0, ax - bx])
        if np.linalg.norm(n) < 1e-6:
            continue
        if np.dot(n, [(ax + bx) / 2 - cx, 0, (az + bz) / 2 - cz]) < 0:
            n = -n
        n = n / np.linalg.norm(n)
        P.quad(m, 'blue', [(ax, y, az), (bx, y, bz), (bx, y + 0.11, bz), (ax, y + 0.11, az)], n)
        P.quad(m, 'trim', [(ax, y + 0.11, az), (bx, y + 0.11, bz), (bx, y + h, bz), (ax, y + h, az)], n)
    P.pane(m, 'frame', 'Z', cz + d, cx - 0.21, cx + 0.21, y + 0.14, y + 0.3, 0.003)
    P.pane(m, 'glass', 'Z', cz + d, cx - 0.195, cx + 0.195, y + 0.155, y + 0.285, 0.006)
    m.box('wood', (cx - 0.23, y + 0.125, cz + d), (cx + 0.23, y + 0.14, cz + d + 0.06))
    for i in range(8):                                         # the awning, in stripes
        a, b = cx - 0.24 + 0.06 * i, cx - 0.18 + 0.06 * i
        mat = 'red' if i % 2 else 'white'
        P.quad(m, mat, [(a, y + 0.34, cz + d), (b, y + 0.34, cz + d), (b, y + 0.285, cz + d + 0.14), (a, y + 0.285, cz + d + 0.14)], (0, 0.93, 0.37))
        P.quad(m, mat, [(a, y + 0.285, cz + d + 0.14), (b, y + 0.285, cz + d + 0.14), (b, y + 0.262, cz + d + 0.14), (a, y + 0.262, cz + d + 0.14)], (0, 0, 1))
    P.pane(m, 'glass', 'X', cx + w, cz - 0.09, cz + 0.09, y + 0.16, y + 0.29, 0.004)
    D.slab(m, 'trim', cx - w - 0.04, cx + w + 0.04, cz - d - 0.04, cz + d + 0.04, y + h + 0.03, 0.08)
    outline(m, 'blue', D.rounded(cx - w - 0.04, cx + w + 0.04, cz - d - 0.04, cz + d + 0.04, 0.08), y + h + 0.03, 'blue', y + h - 0.005)
    outline(m, 'trim', D.rounded(cx - w + 0.02, cx + w - 0.02, cz - d + 0.02, cz + d - 0.02, 0.05), y + h + 0.05, 'trim', y + h + 0.03)


def pergola(m, x0, x1, z0, z1, y=PATH, h=0.42):
    """Wooden posts and rafters over a path, roses climbing on them."""
    n = max(2, int(round((x1 - x0) / 0.5)) + 1)
    for z in (z0, z1):
        for x in np.linspace(x0, x1, n):
            m.box('stone', (x - 0.035, y - 0.01, z - 0.035), (x + 0.035, y + 0.05, z + 0.035), 'xXYzZ')
            m.box('wood', (x - 0.02, y + 0.05, z - 0.02), (x + 0.02, y + h, z + 0.02), 'xXzZ')
        m.box('wood', (x0 - 0.1, y + h, z - 0.018), (x1 + 0.1, y + h + 0.045, z + 0.018))
    for x in np.linspace(x0 - 0.05, x1 + 0.05, int((x1 - x0) / 0.12) + 2):
        m.box('wood_dark', (x - 0.012, y + h + 0.045, z0 - 0.09), (x + 0.012, y + h + 0.08, z1 + 0.09))
    rng = np.random.default_rng(int((x1 - x0) * 100))
    for z in (z0, z1):                                         # the climbers
        for x in np.linspace(x0, x1, n):
            for k in range(3):
                shrub(m, x + rng.uniform(-0.03, 0.03), z + rng.uniform(-0.02, 0.02), 0.05 - 0.006 * k, 0.12, y + 0.02 + 0.12 * k, 'shrub')
            for k in range(5):
                a = rng.uniform(0, 6.28)
                flower(m, 'pink' if k % 2 else 'white', x + 0.045 * np.cos(a), z + 0.045 * np.sin(a), y + 0.08 + 0.07 * k, 0.018)
        for x in np.linspace(x0 + 0.1, x1 - 0.1, max(2, int((x1 - x0) / 0.24))):
            shrub(m, x, z, 0.055, 0.06, y + h + 0.05, 'shrub')
            flower(m, 'pink', x + 0.02, z + 0.01, y + h + 0.1, 0.02)


def swings(m, cx, cz, y):
    xa, xb, h = cx - 0.42, cx + 0.42, 0.44
    for x in (xa, xb):
        for s in (-1, 1):
            P.beam(m, 'red', (x, y, cz + s * 0.16), (x, y + h, cz), 0.028)
    P.beam(m, 'red', (xa - 0.03, y + h, cz), (xb + 0.03, y + h, cz), 0.03)
    for x, sway in ((cx - 0.2, 0.07), (cx + 0.2, -0.05)):
        for dx in (-0.05, 0.05):
            P.beam(m, 'steel', (x + dx, y + h, cz), (x + dx, y + 0.13, cz + sway), 0.01)
        m.box('blue', (x - 0.065, y + 0.115, cz + sway - 0.03), (x + 0.065, y + 0.135, cz + sway + 0.03))


def slide_tower(m, cx, cz, y):
    """A little tower with a pointed roof, a ladder behind and a slide to the +X side."""
    w = 0.13
    for dx in (-w, w):
        for dz in (-w, w):
            P.beam(m, 'wood', (cx + dx, y, cz + dz), (cx + dx, y + 0.56, cz + dz), 0.03)
    m.box('wood', (cx - w - 0.02, y + 0.28, cz - w - 0.02), (cx + w + 0.02, y + 0.305, cz + w + 0.02))
    for z in (cz - w, cz + w):
        P.beam(m, 'blue', (cx - w, y + 0.4, z), (cx + w, y + 0.4, z), 0.018)
        P.beam(m, 'blue', (cx - w, y + 0.35, z), (cx + w, y + 0.35, z), 0.018)
    top, e = np.array([cx, y + 0.74, cz]), w + 0.05
    c = [(cx - e, y + 0.55, cz - e), (cx + e, y + 0.55, cz - e), (cx + e, y + 0.55, cz + e), (cx - e, y + 0.55, cz + e)]
    for i, n in enumerate(((0, 0.7, -0.71), (0.71, 0.7, 0), (0, 0.7, 0.71), (-0.71, 0.7, 0))):
        tri = np.array([top, c[i], c[(i + 1) % 4]])
        if np.dot(np.cross(tri[1] - tri[0], tri[2] - tri[0]), n) < 0:
            tri = tri[::-1]
        m.tris('red', tri, [n] * 3)
    x0, x1 = cx + w + 0.02, cx + w + 0.6
    P.quad(m, 'yellow', [(x0, y + 0.3, cz - 0.075), (x0, y + 0.3, cz + 0.075), (x1, y + 0.04, cz + 0.075), (x1, y + 0.04, cz - 0.075)],
           np.array([0.26, 0.58, 0]) / np.hypot(0.26, 0.58))
    for dz in (-0.08, 0.08):
        P.beam(m, 'red', (x0, y + 0.325, cz + dz), (x1 + 0.02, y + 0.055, cz + dz), 0.026)
    for dz in (-0.07, 0.07):
        P.beam(m, 'steel', (cx - w - 0.16, y, cz + dz), (cx - w, y + 0.3, cz + dz), 0.02)
    for k in range(1, 5):
        x, h = cx - w - 0.16 + 0.16 * k / 5, y + 0.3 * k / 5
        P.beam(m, 'steel', (x, h, cz - 0.07), (x, h, cz + 0.07), 0.016)


def roundabout(m, cx, cz, y, r=0.2):
    disc(m, 'blue', cx, cz, r, y + 0.05, 'yellow', y + 0.02)
    band(m, 'yellow', cx, cz, r * 0.72, r * 0.86, y + 0.052)
    P.beam(m, 'steel', (cx, y + 0.05, cz), (cx, y + 0.17, cz), 0.025)
    for i in range(4):
        a = np.pi / 4 + i * np.pi / 2
        p = np.array([cx + r * 0.85 * np.cos(a), 0, cz + r * 0.85 * np.sin(a)])
        P.beam(m, 'red', p + [0, y + 0.05, 0], p + [0, y + 0.16, 0], 0.016)
        P.beam(m, 'red', p + [0, y + 0.16, 0], (cx, y + 0.165, cz), 0.016)


# --- grounds ----------------------------------------------------------------------------------------

def ground(m, w, d, mat='grass'):
    """The lot: the kerb of the streets round a lawn. Returns the half sizes of the lawn."""
    X, Z = w / 2 - MARGIN, d / 2 - MARGIN
    c = min(0.16, w * 0.12)
    D.slab(m, 'kerb', -X, X, -Z, Z, KERB, c, side='kerb')
    D.slab(m, mat, -X + 0.045, X - 0.045, -Z + 0.045, Z - 0.045, LAWN, c - 0.03, side=mat)
    LIMIT[:] = X - 0.045, Z - 0.045
    return X - 0.045, Z - 0.045


def plaza(m, cx, cz, r, y=PATH, rings=True):
    disc(m, 'paving', cx, cz, r, y, 'joint', LAWN, seg=36)
    if rings:
        for q in np.arange(r - 0.05, 0.1, -0.17):
            band(m, 'joint', cx, cz, q - 0.012, q, y + 0.001, seg=36)


def path(m, pts, w=0.26):
    ribbon(m, 'joint', pts, w + 0.03, PATH - 0.003)
    ribbon(m, 'paving', pts, w, PATH - 0.0015)


# --- the parks --------------------------------------------------------------------------------------

def square_4x4(m):
    """The square: a fountain, four ways to it, a flowerbed and a hedge in each quarter."""
    X, Z = ground(m, 4, 4)
    for a, b in (((-X, 0), (X, 0)), ((0, -Z), (0, Z))):
        path(m, [a, b], 0.36)
    plaza(m, 0, 0, 0.88)
    fountain(m, 0, 0, 0.44)
    for i, (sx, sz) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        a = 45 + 90 * i
        hedge_arc(m, 0, 0, 1.03, a - 30, a + 30)
        bx, bz = 0.68 * np.cos(np.radians(a)), 0.68 * np.sin(np.radians(a))
        bench(m, bx, bz, np.degrees(np.arctan2(-bx, -bz)))
        round_bed(m, sx * 1.22, sz * 1.22, 0.27, MIXES[i])
        hedge(m, *sorted((sx * 0.4, sx * (X - 0.08))), *sorted((sz * (Z - 0.17), sz * (Z - 0.08))))
        hedge(m, *sorted((sx * (X - 0.17), sx * (X - 0.08))), *sorted((sz * 0.4, sz * (Z - 0.22))))
        shrub(m, sx * 1.6, sz * 0.62, 0.09)
        shrub(m, sx * 0.62, sz * 1.6, 0.09, mat='shrub_light')


def pond_park(m, w, d):
    """A pond with a little bridge, a path winding round it, shrubs on its banks."""
    X, Z = ground(m, w, d)
    k = d / 4.0 if d > 3 else 0.86
    t = np.linspace(0, 2 * np.pi, 40, endpoint=False)
    shape = lambda g: [((0.80 * (X / 1.4) + 0.1 * np.cos(2 * a + 0.6) + g) * np.cos(a),
                        (0.98 * k + 0.12 * np.sin(3 * a) + g) * np.sin(a) * 0.92) for a in t]
    outline(m, 'stone', shape(0.05), LAWN + 0.012, 'stone', LAWN)
    outline(m, 'water', shape(0.0), LAWN + 0.0135)
    # Water lilies.
    for x, z, r in ((-0.3, 0.42, 0.06), (-0.42, 0.33, 0.045), (0.34, -0.5, 0.055), (0.24, -0.42, 0.04), (0.42, 0.46, 0.05)):
        disc(m, 'shrub', x, z * k, r * 1.5, LAWN + 0.019, seg=12)
        flower(m, 'white', x + r * 0.3, z * k, LAWN + 0.02, 0.028)
    # The way across, on an arched wooden bridge.
    B = 0.80 * (X / 1.4) + 0.24
    for s in (-1, 1):
        path(m, [(s * X, 0), (s * (B - 0.05), 0)], 0.28)
    xs = np.linspace(-B, B, 15)
    ys = PATH + 0.13 * np.cos(xs / B * np.pi / 2)
    for i in range(14):
        n = np.array([-(ys[i + 1] - ys[i]), xs[i + 1] - xs[i], 0])
        P.quad(m, 'wood' if i % 2 else 'wood_dark', [(xs[i], ys[i], -0.15), (xs[i + 1], ys[i + 1], -0.15),
               (xs[i + 1], ys[i + 1], 0.15), (xs[i], ys[i], 0.15)], n / np.linalg.norm(n))
        for z in (-0.15, 0.15):
            P.beam(m, 'wood_dark', (xs[i], ys[i] - 0.015, z), (xs[i + 1], ys[i + 1] - 0.015, z), 0.035)
            P.beam(m, 'trim', (xs[i], ys[i] + 0.13, z), (xs[i + 1], ys[i + 1] + 0.13, z), 0.022)
            if i % 2 == 0:
                P.beam(m, 'trim', (xs[i], ys[i], z), (xs[i], ys[i] + 0.13, z), 0.018)
    rng = np.random.default_rng(int(w * 10 + d))
    # The two ends: a lawn walk with benches and flowers.
    for s in (-1, 1):
        zc = s * (Z - 0.24)
        path(m, curve((-X - 0.1, s * (Z - 0.66)), (-X * 0.5, s * (Z - 0.05)), (X * 0.5, s * (Z - 0.05)), (X + 0.1, s * (Z - 0.66))), 0.24)
        bench(m, 0, zc + s * -0.2 if d > 3.5 else zc, 0 if s < 0 else 180)
        for q in (-1, 1):
            round_bed(m, q * (X - 0.2), s * (Z - 0.2), 0.13, MIXES[(s + q + 2) % 5], centre=False)
            shrub(m, q * (X - 0.14), s * 0.42, 0.085)
            shrub(m, q * (X - 0.25), s * 0.56, 0.06, mat='shrub_light')
    for a in (0.7, 2.3, 3.9, 5.5):                             # reeds on the banks
        x, z = (0.80 * (X / 1.4) + 0.12) * np.cos(a), 1.0 * k * np.sin(a)
        for _ in range(6):
            dx, dz, h = rng.uniform(-0.05, 0.05), rng.uniform(-0.05, 0.05), rng.uniform(0.1, 0.17)
            P.beam(m, 'shrub_light', (x + dx, LAWN, z + dz), (x + dx * 1.7, LAWN + h, z + dz * 1.7), 0.012)


def play_park(m, w, d):
    """A playground on sand, benches round it, a hedge on three sides."""
    X, Z = ground(m, w, d)
    hedge(m, -X + 0.07, X - 0.07, -Z + 0.07, -Z + 0.17)
    for s in (-1, 1):
        hedge(m, *sorted((s * (X - 0.17), s * (X - 0.07))), -Z + 0.2, Z - 0.55)
    zs = Z - 0.42                                              # the sand ends here
    D.slab(m, 'stone', -X + 0.29, X - 0.29, -Z + 0.29, zs, LAWN + 0.02, 0.22, side='stone')
    D.slab(m, 'sand', -X + 0.33, X - 0.33, -Z + 0.33, zs - 0.04, LAWN + 0.024, 0.19)
    y = LAWN + 0.024
    mid = (-Z + zs) / 2
    if d > 3.5:
        swings(m, 0, mid - 0.78, y)
        slide_tower(m, -0.42, mid + 0.02, y)
        roundabout(m, 0.5, mid + 0.72, y)
        P.lathe(m, 'blue', -0.4, mid + 0.75, [(0.24, y), (0.24, y + 0.05), (0.2, y + 0.05), (0.2, y + 0.03), (0, y + 0.034)], 18)
    else:
        swings(m, 0.3, mid - 0.42, y)
        slide_tower(m, -0.5, mid + 0.18, y)
        roundabout(m, 0.62, mid + 0.36, y, 0.18)
    path(m, [(-X, Z - 0.2), (X, Z - 0.2)], 0.28)
    path(m, [(0, Z - 0.4), (0, Z)], 0.3)
    for s in (-1, 1):
        bench(m, s * (X - 0.45), Z - 0.27, 0)
        round_bed(m, s * (X - 0.13), Z - 0.46, 0.08, MIXES[1 if s > 0 else 0], centre=False)
    bin_(m, 0.24, Z - 0.3)


def fountain_garden(m):
    """3 x 3: a fountain in a round plaza, curved beds at the corners."""
    X, Z = ground(m, 3, 3)
    for a, b in (((-X, 0), (X, 0)), ((0, -Z), (0, Z))):
        path(m, [a, b], 0.3)
    plaza(m, 0, 0, 0.72)
    fountain(m, 0, 0, 0.36)
    for i, (sx, sz) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        a = 45 + 90 * i
        bx, bz = 0.56 * np.cos(np.radians(a)), 0.56 * np.sin(np.radians(a))
        bench(m, bx, bz, np.degrees(np.arctan2(-bx, -bz)), L=0.34)
        hedge_arc(m, 0, 0, 0.86, a - 28, a + 28)
        round_bed(m, sx * 1.02, sz * 1.02, 0.21, MIXES[(i + 1) % 5])
        shrub(m, sx * 1.22, sz * 0.52, 0.08, mat='shrub_light')
        shrub(m, sx * 0.52, sz * 1.22, 0.08)


def rose_garden(m):
    """3 x 3: a pergola of roses between two parterres."""
    X, Z = ground(m, 3, 3)
    path(m, [(-X, 0), (X, 0)], 0.5)
    pergola(m, -0.95, 0.95, -0.25, 0.25)
    for s in (-1, 1):
        path(m, [(0, s * 0.25), (0, s * Z)], 0.26)
        for q in (-1, 1):
            x0, x1 = sorted((q * 0.24, q * (X - 0.1)))
            z0, z1 = sorted((s * 0.42, s * (Z - 0.1)))
            for hx0, hx1, hz0, hz1 in ((x0, x1, z0, z0 + 0.08), (x0, x1, z1 - 0.08, z1),
                                       (x0, x0 + 0.08, z0 + 0.08, z1 - 0.08), (x1 - 0.08, x1, z0 + 0.08, z1 - 0.08)):
                hedge(m, hx0, hx1, hz0, hz1, h=0.09, b=0.015)
            round_bed(m, (x0 + x1) / 2, (z0 + z1) / 2, 0.24, MIXES[(q + 2 * s + 3) % 5], rim=False)
            for cx in (x0 + 0.17, x1 - 0.17):
                shrub(m, cx, z1 - 0.17 if s > 0 else z0 + 0.17, 0.05, mat='shrub_light')
    bench(m, -0.48, -0.12, 0, L=0.36)
    bench(m, 0.48, 0.12, 180, L=0.36)


def cafe_2x3(m):
    """2 x 3 (w x d): a coffee kiosk and its terrace under parasols."""
    X, Z = ground(m, 2, 3)
    D.slab(m, 'joint', -X + 0.17, X - 0.17, -Z + 0.17, Z, PATH - 0.001, 0.14, side='joint')
    D.slab(m, 'paving', -X + 0.185, X - 0.185, -Z + 0.185, Z, PATH, 0.13)
    for z in np.arange(-Z + 0.5, Z, 0.36):
        m.box('joint', (-X + 0.19, PATH + 0.001, z - 0.006), (X - 0.19, PATH + 0.001, z + 0.006), 'Y')
    kiosk(m, 0, -0.84)
    for i, (x, z) in enumerate(((-0.36, 0.02), (0.36, 0.2), (-0.36, 0.62), (0.36, 0.85))):
        table_set(m, x, z, 'red' if i % 3 else 'white')
    for s in (-1, 1):
        hedge(m, *sorted((s * (X - 0.13), s * (X - 0.03))), -Z + 0.05, Z - 0.3)
        cone_shrub(m, s * (X - 0.09), Z - 0.14, y=LAWN)
        cone_shrub(m, s * 0.5, -0.62, r=0.055, h=0.26, y=PATH)
    hedge(m, -X + 0.17, X - 0.17, -Z + 0.03, -Z + 0.13)
    bin_(m, 0.42, -0.35)


def garden_2x3(m):
    """2 x 3: a path winding between beds, two benches."""
    X, Z = ground(m, 2, 3)
    path(m, curve((0.1, Z), (0.75, 0.55), (-0.75, -0.55), (-0.1, -Z), n=18), 0.26)
    for s in (-1, 1):
        round_bed(m, s * -0.42, s * 0.72, 0.27, MIXES[0 if s > 0 else 2])
        plaza(m, s * 0.6, s * 0.42, 0.24, rings=False)
        bench(m, s * 0.66, s * 0.42, -90 * s, L=0.36)
        hedge(m, *sorted((s * (X - 0.15), s * (X - 0.05))), *sorted((s * 0.74, s * (Z - 0.06))))
        hedge(m, *sorted((s * -(X - 0.05), s * -(X - 0.15))), *sorted((s * 0.02, s * 1.0)))
        shrub(m, s * -0.62, s * 1.17, 0.1, mat='shrub_light')
        shrub(m, s * 0.52, s * 1.14, 0.075)
        shrub(m, s * -0.6, s * 0.2, 0.08)


def promenade_2x4(m):
    """2 x 4: two walks along a long bed with a small basin in its middle."""
    X, Z = ground(m, 2, 4)
    D.slab(m, 'paving', -0.62, 0.62, -Z, Z, PATH, 0.0, side='joint')
    D.slab(m, 'grass', -0.3, 0.3, -Z + 0.34, Z - 0.34, PATH + 0.02, 0.28, side='stone')
    fountain(m, 0, 0, 0.27, PATH + 0.02)
    for s in (-1, 1):
        for i, z in enumerate((0.62, 1.2)):
            round_bed(m, 0, s * z, 0.17, MIXES[(i + (1 if s > 0 else 3)) % 5], y=PATH + 0.02)
        shrub(m, 0, s * 0.91, 0.07, y=PATH + 0.02)
        for q in (-1, 1):
            hedge(m, *sorted((q * (X - 0.14), q * (X - 0.04))), *sorted((s * 0.1, s * (Z - 0.08))))
            bench(m, q * 0.7, s * 0.8, -90 * q, L=0.38)
            shrub(m, q * 0.72, s * 1.5, 0.06, mat='shrub_light')
            shrub(m, q * 0.72, s * 0.25, 0.06, mat='shrub_light')


def round_garden_2x2(m):
    """2 x 2: a big round bed, a ring walk, benches."""
    X, Z = ground(m, 2, 2)
    plaza(m, 0, 0, 0.68, rings=False)
    band(m, 'joint', 0, 0, 0.6, 0.612, PATH + 0.001, seg=36)
    round_bed(m, 0, 0, 0.32, MIXES[0], y=PATH)
    path(m, [(0, 0.6), (0, Z)], 0.28)
    for i, (sx, sz) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        shrub(m, sx * 0.7, sz * 0.7, 0.12, mat='shrub' if i % 2 else 'shrub_light')
        shrub(m, sx * 0.8, sz * 0.5, 0.06, mat='shrub_light' if i % 2 else 'shrub')
    for a in (180, 0):
        x = 0.51 if a else -0.51
        bench(m, x, 0, -90 if a else 90, L=0.36)
    hedge(m, -0.5, 0.5, -Z + 0.05, -Z + 0.14)


def fountain_2x2(m):
    """2 x 2: a paved corner with a small fountain between four beds."""
    X, Z = ground(m, 2, 2)
    for a, b in (((-X, 0), (X, 0)), ((0, -Z), (0, Z))):
        path(m, [a, b], 0.3)
    plaza(m, 0, 0, 0.46, rings=False)
    fountain(m, 0, 0, 0.27)
    for i, (sx, sz) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        bed(m, *sorted((sx * 0.5, sx * (X - 0.09))), *sorted((sz * 0.5, sz * (Z - 0.09))), MIXES[(i % 2) + 2])
        shrub(m, sx * 0.28 + sx * 0.1, sz * 0.72, 0.06)
        shrub(m, sx * 0.72, sz * 0.38, 0.06)


def terrace_2x2(m):
    """2 x 2: tables under parasols behind a hedge."""
    X, Z = ground(m, 2, 2)
    D.slab(m, 'paving', -X + 0.2, X - 0.2, -Z + 0.2, Z, PATH, 0.12, side='joint')
    for i, (x, z) in enumerate(((-0.33, -0.3), (0.35, -0.24), (-0.3, 0.42), (0.36, 0.46))):
        table_set(m, x, z, ('blue', 'white', 'white', 'blue')[i])
    hedge(m, -X + 0.05, X - 0.05, -Z + 0.05, -Z + 0.15)
    for s in (-1, 1):
        hedge(m, *sorted((s * (X - 0.15), s * (X - 0.05))), -Z + 0.19, Z - 0.3)
        cone_shrub(m, s * (X - 0.1), Z - 0.14)


def strip(m, n, kind):
    """1 x n: a planted strip, long along Z."""
    X, Z = ground(m, 1, n)
    if kind == 'bench':
        path(m, [(0, -Z), (0, Z)], 0.28)
        for s in (-1, 1):
            hedge(m, *sorted((s * (X - 0.12), s * (X - 0.03))), -Z + 0.08, Z - 0.08, h=0.12)
        for i in range(n):
            z = i - (n - 1) / 2.0
            s = -1 if i % 2 else 1
            bed(m, *sorted((s * 0.16, s * 0.29)), z - 0.36, z + 0.36, MIXES[(i + n) % 5])
            bench(m, s * -0.2, z, 90 * s, L=0.36)
    else:
        for i in range(n):
            z = i - (n - 1) / 2.0
            round_bed(m, 0, z, 0.24, MIXES[(2 * i + n) % 5])
            for s in (-1, 1):
                shrub(m, s * 0.29, z + 0.31, 0.065, mat='shrub_light')
                shrub(m, s * 0.29, z - 0.31, 0.065)
        for i in range(n - 1):
            z = i + 1 - n / 2.0
            hedge(m, -0.2, 0.2, z - 0.05, z + 0.05, h=0.11)


PARKS = [
    ('park_4x4_a', square_4x4),
    ('park_3x4_a', lambda m: pond_park(m, 3, 4)),
    ('park_3x4_b', lambda m: play_park(m, 3, 4)),
    ('park_3x3_a', fountain_garden),
    ('park_3x3_b', rose_garden),
    ('park_3x3_c', lambda m: play_park(m, 3, 3)),
    ('park_2x4_a', promenade_2x4),
    ('park_2x3_a', garden_2x3),
    ('park_2x3_b', cafe_2x3),
    ('park_2x2_a', round_garden_2x2),
    ('park_2x2_b', fountain_2x2),
    ('park_2x2_c', terrace_2x2),
    ('park_1x3_a', lambda m: strip(m, 3, 'bench')),
    ('park_1x3_b', lambda m: strip(m, 3, 'beds')),
    ('park_1x2_a', lambda m: strip(m, 2, 'bench')),
    ('park_1x2_b', lambda m: strip(m, 2, 'beds')),
    ('park_1x1_a', lambda m: strip(m, 1, 'beds')),
    ('park_1x1_b', lambda m: strip(m, 1, 'bench')),
]


# Trees of each park: x, z, kind, size (1 = as tall as in the central park). They stand clear of the
# paths, benches and tables, and their crowns stay over the lot.
TREES = {
    'park_4x4_a': [(1.57, 1.57, 'elm', 0.62), (-1.57, 1.57, 'birch', 0.72), (-1.57, -1.57, 'oak', 0.55), (1.57, -1.57, 'elm', 0.66),
                   (1.64, -0.72, 'birch', 0.6), (-1.64, 0.72, 'birch', 0.6)],
    'park_3x4_a': [(1.13, 0.88, 'birch', 0.72), (-1.1, 0.92, 'elm', 0.6), (-1.1, -0.9, 'oak', 0.52), (1.13, -0.88, 'elm', 0.6)],
    'park_3x4_b': [(-0.98, -1.48, 'elm', 0.66), (0.98, -1.48, 'oak', 0.55), (1.0, -0.32, 'birch', 0.7)],
    'park_3x3_a': [(1.17, 0.6, 'birch', 0.66), (-0.6, 1.17, 'elm', 0.5), (-1.17, -0.6, 'elm', 0.52), (0.6, -1.17, 'birch', 0.7)],
    'park_3x3_b': [(1.13, 1.13, 'birch', 0.6), (-1.13, 1.13, 'elm', 0.5), (-1.13, -1.13, 'birch', 0.66), (1.13, -1.13, 'elm', 0.54)],
    'park_3x3_c': [(-0.98, -0.98, 'oak', 0.55), (1.02, -1.02, 'elm', 0.56)],
    'park_2x4_a': [(0.72, 1.5, 'birch', 0.62), (-0.72, 1.5, 'birch', 0.56), (-0.72, -1.5, 'birch', 0.66), (0.72, -1.5, 'birch', 0.58)],
    'park_2x3_a': [(-0.62, 1.15, 'elm', 0.54), (0.62, -1.15, 'oak', 0.46), (-0.66, 0.16, 'birch', 0.6)],
    'park_2x3_b': [(0.64, -1.13, 'elm', 0.54), (-0.64, -1.13, 'birch', 0.68)],
    'park_2x2_a': [(-0.69, -0.69, 'elm', 0.5), (0.69, -0.69, 'birch', 0.64), (-0.69, 0.69, 'birch', 0.56)],
    'park_2x2_b': [(-0.66, -0.66, 'birch', 0.68), (0.66, 0.66, 'birch', 0.58)],
    'park_2x2_c': [(-0.69, -0.69, 'birch', 0.68), (0.69, -0.69, 'elm', 0.48)],
    'park_1x3_a': [(-0.21, -0.5, 'birch', 0.56), (0.21, 0.5, 'birch', 0.6)],
    'park_1x3_b': [(0, -1.0, 'birch', 0.74), (0, 1.0, 'elm', 0.6)],
    'park_1x2_a': [(0.2, 0.0, 'birch', 0.58)],
    'park_1x2_b': [(0, -0.5, 'elm', 0.62)],
    'park_1x1_a': [(0, 0, 'birch', 0.76)],
    'park_1x1_b': [(-0.23, -0.27, 'birch', 0.46)],
}


if __name__ == '__main__':
    models, used = [], set()
    for name, build in PARKS:
        m = V.Model(name)
        build(m)
        rng = np.random.default_rng(len(models))
        for x, z, kind, size in TREES[name]:
            park_trees.plant(m, x, z, kind, size, rng, LAWN)
        models.append(m)
        used |= set(m.parts)
        lo, hi = m.size()
        w, d = (int(v) / 2 for v in name.split('_')[1].split('x'))
        assert np.all(np.abs([lo[0], hi[0]]) <= w) and np.all(np.abs([lo[2], hi[2]]) <= d), name + ' sticks out of its lot'
        print('%s  size %s  %5d triangles' % (name, np.round(hi - lo, 2), sum(len(np.concatenate(p)) for p, _ in m.parts.values())))
    V.write_pack(models, os.path.join(V.CUR, 'city_parks.glb'), 'city_parks', {k: v for k, v in MATERIALS.items() if k in used})
