"""Central Park (own model, CC0): one landscape of 30 x 24 cells, unlike the small parks of
tools/make_city_parks.py (no round squares, ponds with a plank bridge, playgrounds or cafes here).

  FREEMODELS/curated/central_park.glb   one node per part (units = cells). The fixed parts are in
      the coordinates of the park, its middle at the origin, +X east, +Z south: the ground (lawns,
      paths, lake, tulips, railway line), the hill with its waterfall and lookout tower, the island
      temple, the stone bridge, the palm house, the hedge maze, the open-air theatre, the floral
      clock, the boathouse, the station, the mill, the giant chess, the gates. The parts that move
      (scripts/world/central_park.gd) are round their own origin: engine, coach, sails, carousel,
      boats, swan.

No tree and no lamp, as everywhere on the map. The line of the railway (TRACK) is repeated in
scripts/world/central_park.gd. The camera looks from the south-east: the tall things stand behind.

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
MATERIALS.update({k: (lin(c), None, 0.0, 0.9) for k, c in {
    'grass_dark': '#74ba56', 'meadow': '#8fca66', 'gravel': '#eadfc6', 'gravel_edge': '#cdbf9f',
    'shallow': '#86cfe8', 'deep': '#4ba6d8', 'shore': '#dccfae',
    'rock': '#a39c96', 'rock_dark': '#857f7c', 'rock_light': '#bbb4aa', 'hill': '#79b858', 'hill_top': '#8cc865',
    'marble': '#f1eee8', 'marble_shade': '#d9d5cf', 'copper': '#76bfa9', 'copper_dark': '#5ba48f', 'gold': '#e2b54c',
    'pane': '#bfe3e6', 'pane_blue': '#a6d3e2', 'pane_green': '#a3cfae', 'iron': '#f3f1ec',
    'brick': '#c9805f', 'slate': '#6c7590', 'teal': '#3f9c98', 'cream': '#f6ecd6', 'coral': '#ef8b74',
    'orange': '#f29b4b', 'tulip_red': '#e0504e', 'tulip_yellow': '#f7d24e', 'tulip_pink': '#f28db4',
    'tulip_violet': '#9a6fd0', 'tulip_blue': '#5b8fdc', 'leaf': '#5da852',
    'ballast': '#b3aca3', 'tie': '#77604f', 'rail': '#8b90a0', 'green': '#2f7d5b', 'black': '#3b3f4c',
    'silver': '#dfe6ee', 'night': '#4a4f66', 'maroon': '#9c3f4a',
}.items()})



def cross3(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def fast_quad(m, mat, pts, n):
    """vegas_parts.quad without numpy.cross, which took most of the time for a model this big."""
    p = [tuple(map(float, q)) for q in pts]
    n = np.broadcast_to(np.asarray(n, float), (4, 3))
    d = lambda a, b: (b[0] - a[0], b[1] - a[1], b[2] - a[2])
    c0, c1 = cross3(d(p[0], p[1]), d(p[0], p[2])), cross3(d(p[0], p[2]), d(p[0], p[3]))
    s = n.sum(0)
    if sum((u + v) * w for u, v, w in zip(c0, c1, s)) < 0:
        p, n = p[::-1], n[::-1]
        c0, c1 = c1, c0
    for t in ((0, 1, 2), (0, 2, 3)):
        c = cross3(d(p[t[0]], p[t[1]]), d(p[t[0]], p[t[2]]))
        if c[0] ** 2 + c[1] ** 2 + c[2] ** 2 > 1e-20:
            m.tris(mat, [p[k] for k in t], n[list(t)])


P.quad = fast_quad

W, H = 30.0, 24.0
LAWN, PATH, EDGE = C.LAWN, 0.056, 0.0505
UP = (0, 1, 0)
TRACK = (13.9, 10.9, 3.0)               # half sizes and corner radius of the railway line
TRAIN_CLEAR = 0.78                      # ground over the line that hides a train
GATES = {'S': (-2.5, 12.0), 'N': (2.5, -12.0), 'W': (-15.0, 1.5), 'E': (15.0, 0.5)}
HILL = (-11.1, -8.1)
MAZE = (8.9, -5.7, 3.25)
THEATRE = (8.9, 4.7)
CLOCK = (-2.5, 6.5)
CAROUSEL = (2.5, 7.6)
MILL = (4.55, -8.6)
PALACE = (-9.1, 5.5)
ISLAND = (1.3, -1.0)


# --- helpers ----------------------------------------------------------------------------------------

def placed(m, sub, t=(0, 0, 0), R=np.eye(3)):
    """The model `sub`, turned by R and moved by t, added to `m`."""
    R, t = np.asarray(R, float), np.asarray(t, float)
    for mat, (pos, nrm) in sub.parts.items():
        for p, n in zip(pos, nrm):
            m.tris(mat, p @ R.T + t, n @ R.T)


def rot(axis, deg):
    a = np.radians(deg)
    c, s = np.cos(a), np.sin(a)
    return np.array({'x': [[1, 0, 0], [0, c, -s], [0, s, c]], 'y': [[c, 0, s], [0, 1, 0], [-s, 0, c]],
                     'z': [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[axis])


def blob(m, mat, c, r, rings=5, seg=9, R=np.eye(3)):
    """A smooth ellipsoid of half sizes r."""
    r = np.asarray(r, float)
    A, B = np.linspace(0, np.pi, rings + 1), np.linspace(0, 2 * np.pi, seg + 1)
    e = lambda a, b: np.array([np.sin(a) * np.cos(b), np.cos(a), np.sin(a) * np.sin(b)])
    for a0, a1 in zip(A, A[1:]):
        for b0, b1 in zip(B, B[1:]):
            q = [e(a0, b0), e(a1, b0), e(a1, b1), e(a0, b1)]
            P.quad(m, mat, [np.asarray(c) + R @ (v * r) for v in q],
                   [R @ ((v / r) / np.linalg.norm(v / r)) for v in q])


def ngon(m, mat, pts, z0, z1, R=np.eye(3), t=(0, 0, 0)):
    """An upright plate of any simple outline (x, y), from depth z0 to z1 (ear clipping)."""
    pts = [np.asarray(p, float) for p in pts]
    cross = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    if sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(pts, pts[1:] + pts[:1])) < 0:
        pts = pts[::-1]
    sub, left, tris = V.Model('x'), list(range(len(pts))), []
    while len(left) > 3:
        for i in range(len(left)):
            a, b, c = left[i - 1], left[i], left[(i + 1) % len(left)]
            if cross(pts[a], pts[b], pts[c]) <= 1e-12:
                continue
            if any(cross(pts[a], pts[b], pts[k]) >= 0 and cross(pts[b], pts[c], pts[k]) >= 0 and cross(pts[c], pts[a], pts[k]) >= 0
                   for k in left if k not in (a, b, c)):
                continue
            tris.append((a, b, c))
            left.pop(i)
            break
        else:
            break
    tris.append(tuple(left[:3]))
    for a, b, c in tris:
        f = [np.array([*pts[k], z1]) for k in (a, b, c)]
        sub.tris(mat, f, [(0, 0, 1)] * 3)
        sub.tris(mat, [np.array([*pts[k], z0]) for k in (c, b, a)], [(0, 0, -1)] * 3)
    for p, q in zip(pts, pts[1:] + pts[:1]):
        n = np.array([q[1] - p[1], p[0] - q[0], 0]) / np.hypot(*(q - p))
        P.quad(sub, mat, [(*p, z0), (*q, z0), (*q, z1), (*p, z1)], n)
    placed(m, sub, t, R)


def sides(pts, w):
    """The two edges of a band of width w along a line of (x, z) points."""
    pts = [np.asarray(p, float) for p in pts]
    a, b = [], []
    for i, p in enumerate(pts):
        d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
        n = np.array([-d[1], d[0]]) / np.linalg.norm(d)
        a.append(p + n * w / 2)
        b.append(p - n * w / 2)
    return np.array(a), np.array(b)


def hedge_line(m, pts, w=0.12, h=0.16, y=LAWN, b=0.02, side='hedge', top='hedge_top'):
    """A clipped hedge along any line."""
    o0, o1 = sides(pts, w)
    i0, i1 = sides(pts, w - 2 * b)
    v = lambda p, yy: (p[0], yy, p[1])
    for k in range(len(pts) - 1):
        n = np.array([o0[k][0] - o1[k][0], 0, o0[k][1] - o1[k][1]]) / w
        for o, i, s in ((o0, i0, 1), (o1, i1, -1)):
            P.quad(m, side, [v(o[k], y), v(o[k + 1], y), v(o[k + 1], y + h - b), v(o[k], y + h - b)], n * s)
            P.quad(m, top, [v(o[k], y + h - b), v(o[k + 1], y + h - b), v(i[k + 1], y + h), v(i[k], y + h)], (n * s + [0, 1, 0]) * 0.7071)
        P.quad(m, top, [v(i0[k], y + h), v(i0[k + 1], y + h), v(i1[k + 1], y + h), v(i1[k], y + h)], UP)
    for k, s in ((0, -1), (-1, 1)):
        d = np.asarray(pts[1 if k == 0 else -1], float) - np.asarray(pts[0 if k == 0 else -2], float)
        n = np.array([d[0], 0, d[1]]) / np.linalg.norm(d) * s
        P.quad(m, side, [v(o0[k], y), v(o1[k], y), v(i1[k], y + h), v(i0[k], y + h)], n)


def path(m, pts, w=0.5):
    C.ribbon(m, 'gravel_edge', pts, w + 0.09, EDGE)
    C.ribbon(m, 'gravel', pts, w, PATH)
    for x, z in (pts[0], pts[-1]):                             # round ends, so that paths join without corners
        if abs(x) < W / 2 - 0.6 and abs(z) < H / 2 - 0.6:
            r = min(w, 0.5) / 2
            C.disc(m, 'gravel_edge', x, z, r + 0.045, EDGE, seg=16)
            C.disc(m, 'gravel', x, z, r, PATH, seg=16)


def plaza(m, cx, cz, r):
    C.disc(m, 'gravel_edge', cx, cz, r + 0.045, EDGE, seg=40)
    C.disc(m, 'gravel', cx, cz, r, PATH, seg=40)


def block(m, mat, x0, x1, y0, y1, z0, z1, faces='xXYzZ'):
    m.box(mat, (x0, y0, z0), (x1, y1, z1), faces)


# --- the lake ---------------------------------------------------------------------------------------

def shore(a, g=0.0):
    """The shore of the lake at angle a, g cells outside it."""
    return np.array([0.2 + (6.6 + 0.55 * np.cos(2 * a + 0.5) + 0.4 * np.sin(3 * a) + g) * np.cos(a),
                     -0.5 + (3.55 + 0.5 * np.sin(2 * a) + 0.3 * np.cos(3 * a + 1.0) + g) * np.sin(a)])


def shore_z(x, south=True):
    """Where the shore is at x."""
    t = np.linspace(0.02, np.pi - 0.02, 400) * (1 if south else -1)
    q = np.array([shore(a) for a in t])
    return q[np.argmin(np.abs(q[:, 0] - x)), 1]


ANGLES = np.linspace(0, 2 * np.pi, 72, endpoint=False)
STREAM = C.curve((-7.35, -5.0), (-6.4, -4.7), (-7.2, -3.3), (-5.9, -2.6), (-5.3, -1.7), n=16)


def lake(m):
    for mat, g, y in (('shore', 0.2, 0.0535), ('shallow', 0.0, 0.058), ('water', -0.3, 0.0625), ('deep', -0.85, 0.067)):
        C.outline(m, mat, [shore(a, g) for a in ANGLES], y)
    # Stones and reeds along the water.
    rng = np.random.default_rng(3)
    for a in rng.uniform(0, 2 * np.pi, 34):
        x, z = shore(a, rng.uniform(-0.02, 0.16))
        if abs(x - ISLAND[0]) < 0.5 and z > 0 or -5.6 < x < -3.6 and z > 0:
            continue
        r = rng.uniform(0.05, 0.12)
        blob(m, ('rock', 'rock_light', 'rock_dark')[rng.integers(3)], (x, 0.055, z), (r, r * 0.6, r * 0.8), 4, 6, rot('y', rng.uniform(0, 180)))
    for a in (0.5, 2.5, 2.75, 3.5, 4.2, 5.4, 5.9):
        x, z = shore(a, -0.06)
        for _ in range(9):
            dx, dz, h = rng.uniform(-0.16, 0.16), rng.uniform(-0.09, 0.09), rng.uniform(0.16, 0.3)
            P.beam(m, 'leaf', (x + dx, 0.05, z + dz), (x + dx * 1.3, 0.05 + h, z + dz * 1.3), 0.016)
            if rng.random() < 0.5:
                P.beam(m, 'tie', (x + dx * 1.3, 0.05 + h, z + dz * 1.3), (x + dx * 1.33, 0.11 + h, z + dz * 1.33), 0.026)
    # The stream from the waterfall.
    C.ribbon(m, 'shore', STREAM, 0.62, 0.055)
    C.ribbon(m, 'shallow', STREAM, 0.42, 0.0595)
    C.disc(m, 'shore', -7.55, -5.05, 0.78, 0.0545, seg=20)
    C.disc(m, 'shallow', -7.55, -5.05, 0.64, 0.0597, seg=20)


def island(m):
    """A rotunda on its island: steps, eight columns, a copper dome."""
    cx, cz = ISLAND
    t = np.linspace(0, 2 * np.pi, 26, endpoint=False)
    C.outline(m, 'grass', [(cx + (1.42 + 0.07 * np.sin(3 * a)) * np.cos(a), cz + (1.36 + 0.07 * np.cos(4 * a)) * np.sin(a)) for a in t], 0.15, 'rock', 0.05)
    for r, y0, y1 in ((1.0, 0.15, 0.2), (0.9, 0.2, 0.25), (0.8, 0.25, 0.3)):
        P.lathe(m, 'marble_shade', cx, cz, [(r, y0), (r, y1)], 28)
        C.disc(m, 'marble', cx, cz, r, y1)
    for i in range(8):
        a = np.pi / 8 + i * np.pi / 4
        x, z = cx + 0.64 * np.cos(a), cz + 0.64 * np.sin(a)
        P.lathe(m, 'marble', x, z, [(0.075, 0.3), (0.075, 0.335), (0.052, 0.35), (0.044, 1.06), (0.075, 1.1), (0.075, 1.13)], 10)
    P.lathe(m, 'marble', cx, cz, [(0.56, 1.13), (0.76, 1.13), (0.76, 1.23), (0.82, 1.25), (0.82, 1.3), (0.7, 1.32)], 28)
    P.lathe(m, 'marble_shade', cx, cz, [(0.7, 1.31), (0.7, 1.39)], 28)
    P.lathe(m, 'copper', cx, cz, P.dome_profile(0.7, 1.39, 0.52, 7), 28)
    for i in range(12):                                        # the ribs of the dome
        a = i * np.pi / 6
        prof = P.dome_profile(0.712, 1.39, 0.532, 7)
        for (r0, y0), (r1, y1) in zip(prof, prof[1:]):
            P.beam(m, 'copper_dark', (cx + r0 * np.cos(a), y0, cz + r0 * np.sin(a)), (cx + r1 * np.cos(a) + 1e-4, y1, cz + r1 * np.sin(a)), 0.022)
    P.lathe(m, 'gold', cx, cz, [(0.09, 1.9), (0.09, 1.95), (0.035, 1.98), (0.07, 2.04), (0.035, 2.1), (0.012, 2.16), (0, 2.28)], 10)
    P.lathe(m, 'gold', cx, cz, [(0.15, 0.3), (0.15, 0.38), (0.06, 0.4), (0.05, 0.6), (0.17, 0.66), (0.17, 0.69), (0, 0.69)], 12)
    for i in range(9):                                         # hydrangeas round the steps
        a = 0.35 + i * 0.7
        if abs(np.sin(a) - 1) > 0.12:
            C.shrub(m, cx + 1.2 * np.cos(a), cz + 1.17 * np.sin(a), 0.1, 0.13, 0.15, ('tulip_blue', 'tulip_pink', 'shrub')[i % 3])


def bridge(m):
    """A stone bridge of three arches from the south bank to the island."""
    x, w = ISLAND[0], 0.27
    z0, z1 = 0.22, shore_z(ISLAND[0]) + 0.42
    n = 48
    u = np.linspace(0, 1, n + 1)
    zs = z0 + (z1 - z0) * u
    deck = np.interp(u, [0, 1], [0.15, PATH]) + 0.36 * np.sin(np.pi * u) ** 0.9
    under = np.full(n + 1, 0.05)
    for c, half, top in ((0.22, 0.105, 0.24), (0.5, 0.135, 0.37), (0.78, 0.105, 0.21)):
        k = np.abs(u - c) < half
        under[k] = 0.05 + (top - 0.05) * np.sqrt(np.clip(1 - ((u[k] - c) / half) ** 2, 0, 1))
    for i in range(n):
        slope = np.array([0, zs[i + 1] - zs[i], -(deck[i + 1] - deck[i])])
        slope = slope / np.linalg.norm(slope)
        P.quad(m, 'gravel', [(x - w, deck[i], zs[i]), (x + w, deck[i], zs[i]), (x + w, deck[i + 1], zs[i + 1]), (x - w, deck[i + 1], zs[i + 1])], slope)
        for s in (-1, 1):
            f, g = x + s * (w + 0.06), x + s * w
            P.quad(m, 'rock_light', [(f, under[i], zs[i]), (f, under[i + 1], zs[i + 1]), (f, deck[i + 1] + 0.13, zs[i + 1]), (f, deck[i] + 0.13, zs[i])], (s, 0, 0))
            P.quad(m, 'rock_light', [(g, deck[i], zs[i]), (g, deck[i + 1], zs[i + 1]), (g, deck[i + 1] + 0.13, zs[i + 1]), (g, deck[i] + 0.13, zs[i])], (-s, 0, 0))
            P.beam(m, 'marble', (x + s * (w + 0.03), deck[i] + 0.14, zs[i]), (x + s * (w + 0.03), deck[i + 1] + 0.14, zs[i + 1]), 0.085)
            if under[i] > 0.051 or under[i + 1] > 0.051:       # the ring of the arch
                P.beam(m, 'rock', (f + s * 0.004, under[i] + 0.02, zs[i]), (f + s * 0.004, under[i + 1] + 0.02, zs[i + 1]), 0.045)
                P.quad(m, 'rock_dark', [(x - w, under[i], zs[i]), (x + w, under[i], zs[i]), (x + w, under[i + 1], zs[i + 1]), (x - w, under[i + 1], zs[i + 1])], (0, -1, 0))
    for z, y in ((z0, deck[0]), (z1, deck[-1])):
        for s in (-1, 1):
            block(m, 'marble', x + s * 0.32 - 0.075, x + s * 0.32 + 0.075, 0.05, y + 0.27, z - 0.075, z + 0.075)
            P.lathe(m, 'marble', x + s * 0.32, z, [(0.03, y + 0.27), (0.062, y + 0.33), (0.045, y + 0.38), (0, y + 0.4)], 9)


def boathouse(m):
    """Half on the bank, half on piles, a jetty beside it."""
    x, z = -4.7, shore_z(-4.7)
    for px in np.arange(x - 0.55, x + 1.35, 0.3):
        for pz in (z - 0.95, z - 0.35):
            P.beam(m, 'wood_dark', (px, 0.05, pz), (px, 0.15, pz), 0.05)
    block(m, 'wood', x - 0.68, x + 1.25, 0.13, 0.165, z - 1.05, z + 0.12)
    for i in range(8):
        zz = z - 1.05 + 0.146 * (i + 1)
        block(m, 'wood_dark', x - 0.68, x + 1.25, 0.165, 0.167, zz - 0.006, zz + 0.006, 'Y')
    a, b, c, d, y = x - 0.6, x + 0.3, z - 0.9, z + 0.02, 0.165
    P.walls(m, 'teal', a, b, c, d, y, y + 0.42)
    for zz in np.arange(c + 0.08, d, 0.1):
        P.pane(m, 'copper_dark', 'X', b, zz - 0.005, zz + 0.005, y, y + 0.42, 0.003)
    for xx in np.arange(a + 0.08, b, 0.1):
        P.pane(m, 'copper_dark', 'Z', d, xx - 0.005, xx + 0.005, y, y + 0.42, 0.003)
    P.wbox(m, 'cream', 'X', b, c + 0.3, d - 0.3, y, y + 0.34, 0.012)
    P.pane(m, 'wood', 'X', b, c + 0.33, d - 0.33, y, y + 0.31, 0.015)
    P.wbox(m, 'cream', 'Z', d, a + 0.27, b - 0.27, y + 0.12, y + 0.34, 0.012)
    P.pane(m, 'pane_blue', 'Z', d, a + 0.3, b - 0.3, y + 0.15, y + 0.31, 0.015)
    e, top, r = 0.1, y + 0.76, (a + b) / 2                      # the gable roof, its ridge along Z
    for s, xe in ((-1, a - e), (1, b + e)):
        k = np.array([s * (top - y - 0.36), abs(xe - r), 0])
        P.quad(m, 'maroon', [(r, top, c - e), (r, top, d + e), (xe, y + 0.36, d + e), (xe, y + 0.36, c - e)], k / np.linalg.norm(k))
        P.beam(m, 'cream', (r, top, d + e), (xe, y + 0.36, d + e), 0.035)
    for zz, n in ((d, 1), (c, -1)):
        m.tris('teal', [(a, y + 0.42, zz), (b, y + 0.42, zz), (r, top - 0.02, zz)][::n], [(0, 0, n)] * 3)


def boat(m, hull):
    """A rowing boat, its bow to +Z."""
    n = 16
    t = np.linspace(0, 2 * np.pi, n, endpoint=False)
    ring = lambda w, l, y: [(w * np.sin(a) * (1 - 0.35 * max(0, np.cos(a))), y + 0.035 * max(0, np.cos(a)) ** 2, l * np.cos(a)) for a in t]
    lo, hi, inn, flo = ring(0.07, 0.2, 0.0), ring(0.125, 0.29, 0.085), ring(0.105, 0.265, 0.085), ring(0.075, 0.2, 0.03)
    for i in range(n):
        j = (i + 1) % n
        a = t[i] + np.pi / n
        out = np.array([np.sin(a), 0.3, np.cos(a) * 0.6])
        out = out / np.linalg.norm(out)
        P.quad(m, hull, [lo[i], lo[j], hi[j], hi[i]], out)
        P.quad(m, 'cream', [hi[i], hi[j], inn[j], inn[i]], UP)
        P.quad(m, 'wood', [inn[i], inn[j], flo[j], flo[i]], -out * [1, -1, 1])
    C.outline(m, 'wood', [(p[0], p[2]) for p in flo], 0.031)
    for z in (-0.12, 0.02, 0.14):
        block(m, 'wood_dark', -0.095, 0.095, 0.06, 0.075, z - 0.022, z + 0.022, 'Y')
    for s in (-1, 1):
        P.beam(m, 'wood', (s * 0.05, 0.1, -0.03), (s * 0.33, 0.03, 0.09), 0.014)
        P.beam(m, 'cream', (s * 0.33, 0.03, 0.09), (s * 0.4, 0.014, 0.12), 0.03)


def swan(m):
    blob(m, 'white', (0, 0.05, 0), (0.062, 0.05, 0.1), 5, 9)
    blob(m, 'white', (0, 0.085, -0.075), (0.035, 0.03, 0.055), 4, 7, rot('x', 30))
    neck = [(0, 0.07, 0.08), (0, 0.13, 0.115), (0, 0.19, 0.095), (0, 0.225, 0.1), (0, 0.23, 0.13)]
    for a, b in zip(neck, neck[1:]):
        P.beam(m, 'white', a, b, 0.026)
    blob(m, 'white', (0, 0.228, 0.135), (0.02, 0.02, 0.028), 4, 7)
    P.beam(m, 'orange', (0, 0.224, 0.155), (0, 0.218, 0.19), 0.014)


# --- the railway line -------------------------------------------------------------------------------

def track(n_corner=14):
    """The line as a closed list of points, clockwise seen from above, from the middle of the north."""
    hx, hz, r = TRACK
    pts = [np.array([0.0, -hz])]
    for cx, cz, a0 in ((hx - r, -hz + r, -90), (hx - r, hz - r, 0), (-hx + r, hz - r, 90), (-hx + r, -hz + r, 180)):
        pts += [np.array([cx + r * np.cos(a), cz + r * np.sin(a)]) for a in np.radians(np.linspace(a0, a0 + 90, n_corner))]
    out = []
    for p, q in zip(pts, pts[1:] + pts[:1]):
        k = max(1, int(np.linalg.norm(q - p) / 0.17 + 0.5))
        out += [p + (q - p) * i / k for i in range(k)]
    return out


def railway(m):
    pts = track()
    loop = pts + pts[:2]
    C.ribbon(m, 'ballast', loop, 0.42, 0.054)
    for s in (-1, 1):
        l, r = sides(loop, 0.17)
        rail = l if s > 0 else r
        for a, b in zip(rail[:-1], rail[1:]):
            d = (b - a) / np.linalg.norm(b - a) * 0.012
            nn = np.array([-d[1], d[0]])
            P.quad(m, 'rail', [(p[0], 0.086, p[1]) for p in (a + nn, b + nn, b - nn, a - nn)], UP)
            for q in (1, -1):
                P.quad(m, 'black', [(a[0] + q * nn[0], 0.06, a[1] + q * nn[1]), (b[0] + q * nn[0], 0.06, b[1] + q * nn[1]),
                                    (b[0] + q * nn[0], 0.086, b[1] + q * nn[1]), (a[0] + q * nn[0], 0.086, a[1] + q * nn[1])],
                       np.array([nn[0], 0, nn[1]]) * q / 0.012)
    for a, b in zip(pts, pts[1:] + pts[:1]):
        d = (b - a) / np.linalg.norm(b - a)
        n = np.array([-d[1], d[0]])
        c = (a + b) / 2
        P.quad(m, 'tie', [(q[0], 0.066, q[1]) for q in (c + d * 0.032 + n * 0.15, c - d * 0.032 + n * 0.15, c - d * 0.032 - n * 0.15, c + d * 0.032 - n * 0.15)], UP)
    # The level crossings of the four ways in, in planks.
    for k, (gx, gz) in GATES.items():
        for i in range(9):
            o = -0.4 + 0.1 * i
            if k in 'NS':
                z = np.sign(gz) * TRACK[1]
                block(m, 'wood' if i % 2 else 'wood_dark', gx + o - 0.045, gx + o + 0.045, 0.05, 0.081, z - 0.27, z + 0.27)
            else:
                x = np.sign(gx) * TRACK[0]
                block(m, 'wood' if i % 2 else 'wood_dark', x - 0.27, x + 0.27, 0.05, 0.081, gz + o - 0.045, gz + o + 0.045)


# --- the hill ---------------------------------------------------------------------------------------

def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def bumps(x, z):
    return (np.sin(x * 1.9 + 0.7) * np.cos(z * 2.3 - 0.4) + 0.6 * np.sin(x * 3.7 - z * 2.9 + 1.0) + 0.35 * np.cos(x * 6.1 + z * 5.3)) / 1.95


FALL = (np.array([-10.0, -7.15]), np.array([-7.75, -5.2]))     # top and foot of the waterfall


def fall_line(x, z):
    """(share of the way down, distance from the line) of the waterfall."""
    a, d = FALL[0], FALL[1] - FALL[0]
    q = np.array([x, z]) - a
    t = np.dot(q, d) / np.dot(d, d)
    return t, np.linalg.norm(q - np.clip(t, 0, 1.2) * d)


def bare_hill(x, z):
    """The hill before the railway is cut through it."""
    edge = smooth(0.0, 0.95, x + 14.9) * smooth(0.0, 0.95, z + 11.9)
    d = np.hypot(x - HILL[0], (z - HILL[1]) * 1.06)
    f = 1 - smooth(0.9, 5.3, d + 0.35 * bumps(x, z))
    h = 2.45 * f * edge
    h = 0.42 * h + 0.58 * (np.floor(h / 0.44) + smooth(0.55, 1.0, h / 0.44 % 1.0)) * 0.44     # ledges
    h += 0.1 * bumps(x * 1.4, z * 1.4) * min(1.0, h)
    if d < 0.75:
        h = 2.3 + (h - 2.3) * smooth(0.5, 0.75, d)
    t, off = fall_line(x, z)
    if -0.12 < t < 1.12:
        h -= 0.26 * (1 - smooth(0.24, 0.5, off))
    return max(0.0, h * smooth(0.62, 1.0, np.hypot(x + 7.55, z + 5.05)))


LINE = track()
LINE_AT = np.array(LINE)
_over = [i for i, p in enumerate(LINE) if bare_hill(*p) > TRAIN_CLEAR]
TUNNEL = (LINE[_over[0]], LINE[_over[-1]])                     # the train runs from [0] to [1] inside


def hill_height(x, z):
    h = bare_hill(x, z)
    q = np.array([x, z])
    near = LINE_AT[np.argmin(((LINE_AT - q) ** 2).sum(1))]
    off = np.linalg.norm(near - q)
    inside = near[0] < TUNNEL[0][0] + 0.02 if abs(near[1] + TRACK[1]) < 0.01 else near[1] < max(TUNNEL[0][1], TUNNEL[1][1]) + 0.02
    inside = inside and near[0] < -5 and near[1] < -3
    if off < 0.6:
        if inside:
            return max(h, TRAIN_CLEAR)
        return h * smooth(0.36, 0.6, off)
    return h


def hill(m):
    s = 0.17
    xs, zs = np.arange(-14.9, -4.6, s), np.arange(-11.9, -2.2, s)
    Hh = np.array([[hill_height(x, z) for z in zs] for x in xs])
    rng = np.random.default_rng(8)
    for i in range(len(xs) - 1):
        for j in range(len(zs) - 1):
            c = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]
            if max(Hh[q] for q in c) < 0.02:
                continue
            v = [np.array([xs[a], LAWN - 0.008 + Hh[a, b], zs[b]]) for a, b in c]
            for t in ((0, 1, 2), (0, 2, 3)):
                p = [v[k] for k in t]
                n = np.cross(p[1] - p[0], p[2] - p[0])
                n = n / np.linalg.norm(n)
                y = (p[0][1] + p[1][1] + p[2][1]) / 3
                if n[1] < 0.66:
                    mat = ('rock', 'rock_light', 'rock_dark', 'rock')[rng.integers(4)]
                else:
                    mat = 'hill_top' if y > 1.25 else 'hill'
                m.tris(mat, p, [n] * 3)
    h = lambda x, z: LAWN + hill_height(x, z)
    # The waterfall, laid over its bed.
    d = FALL[1] - FALL[0]
    side = np.array([-d[1], d[0]]) / np.linalg.norm(d)
    prev = None
    for t in np.linspace(-0.02, 1.0, 34):
        c = FALL[0] + d * t
        y = max(h(*(c + side * o + d * e)) for o in (-0.2, -0.1, 0, 0.1, 0.2) for e in (-0.03, 0, 0.03)) + 0.04
        if prev is not None:
            y = min(y, prev[1])
            drop = prev[1] - y
            n = np.array([d[0] * drop, np.linalg.norm(d) * 0.066, d[1] * drop])
            q = lambda cc, yy, o: (cc[0] + side[0] * o, yy, cc[1] + side[1] * o)
            mat = 'foam' if drop > 0.05 else 'shallow'
            P.quad(m, mat, [q(prev[0], prev[1], -0.2), q(prev[0], prev[1], 0.2), q(c, y, 0.2), q(c, y, -0.2)], n / np.linalg.norm(n))
            for o in (-0.09, 0.06, 0.14):
                P.quad(m, 'white', [q(prev[0], prev[1] + 0.006, o - 0.012), q(prev[0], prev[1] + 0.006, o + 0.012), q(c, y + 0.006, o + 0.012), q(c, y + 0.006, o - 0.012)], n / np.linalg.norm(n))
        prev = (c, y)
    foot = FALL[1]
    for i in range(9):
        a = i * 0.7
        blob(m, 'foam', (foot[0] + 0.12 + 0.16 * np.cos(a), 0.07, foot[1] + 0.1 + 0.14 * np.sin(a)), (0.075, 0.05, 0.075), 4, 7)
    # Boulders and heather.
    for _ in range(46):
        x, z = rng.uniform(-14.3, -6.2), rng.uniform(-11.3, -3.2)
        hh = hill_height(x, z)
        if hh < 0.1 or fall_line(x, z)[1] < 0.34 or min(np.linalg.norm(p - [x, z]) for p in LINE) < 0.62 or np.hypot(x - HILL[0], z - HILL[1]) < 0.8:
            continue
        if rng.random() < 0.4:
            r = rng.uniform(0.09, 0.2)
            blob(m, ('rock_light', 'rock')[rng.integers(2)], (x, LAWN + hh, z), (r, r * 0.75, r * 0.85), 3, 6, rot('y', rng.uniform(0, 180)))
        else:
            C.shrub(m, x, z, rng.uniform(0.07, 0.12), None, LAWN + hh - 0.03, ('shrub', 'tulip_violet', 'shrub_light', 'shrub')[rng.integers(4)])
    # Steps up to the lookout.
    a, b = np.array([-10.6, -3.3]), np.array([-11.05, -7.45])
    for t in np.linspace(0, 1, 44):
        c = a + (b - a) * t + [0.22 * np.sin(t * 7), 0]
        y = max(h(c[0] - 0.12, c[1]), h(c[0] + 0.12, c[1]), h(*c)) + 0.035
        block(m, 'marble_shade', c[0] - 0.19, c[0] + 0.19, 0.04, y, c[1] - 0.07, c[1] + 0.03)
    lookout(m, HILL[0], HILL[1], LAWN + 2.28)
    for p, face in ((TUNNEL[0], 'X'), (TUNNEL[1], 'Z')):
        portal(m, p, face)


def lookout(m, x, z, y):
    """A round stone tower with battlements and a flag."""
    P.lathe(m, 'rock_light', x, z, [(0.5, y - 0.25), (0.46, y + 0.06), (0.4, y + 0.1), (0.36, y + 0.95), (0.44, y + 1.03), (0.44, y + 1.16), (0.36, y + 1.16), (0.36, y + 1.08), (0, y + 1.08)], 18)
    for i in range(9):
        a = i * 2 * np.pi / 9
        c, s = np.cos(a), np.sin(a)
        sub = V.Model('x')
        block(sub, 'rock_light', -0.075, 0.075, 0, 0.11, -0.04, 0.04)
        placed(m, sub, (x + 0.4 * c, y + 1.16, z + 0.4 * s), rot('y', 90 - np.degrees(a)))
    for ang, yy, hh in ((60, 0.1, 0.32), (20, 0.55, 0.2), (85, 0.6, 0.2), (150, 0.55, 0.2), (-40, 0.55, 0.2)):
        a = np.radians(ang)
        sub = V.Model('x')
        w = 0.085 if yy < 0.3 else 0.045
        ngon(sub, 'night', [(-w, 0), (w, 0), (w, hh * 0.7), (w * 0.6, hh * 0.93), (0, hh), (-w * 0.6, hh * 0.93), (-w, hh * 0.7)], -0.03, 0.012)
        r = 0.402 - 0.045 * (yy - 0.1)
        placed(m, sub, (x + r * np.cos(a), y + yy, z + r * np.sin(a)), rot('y', 90 - ang))
    P.beam(m, 'cream', (x, y + 1.08, z), (x, y + 1.9, z), 0.026)
    for i in range(5):                                         # the flag, in the wind
        f = lambda k: (x + 0.013 + 0.085 * k, 0.018 * np.sin(k * 1.5))
        (x0, d0), (x1, d1) = f(i), f(i + 1)
        for s in (1, -1):
            P.quad(m, 'tulip_red', [(x0, y + 1.64, z + d0), (x1, y + 1.64, z + d1), (x1, y + 1.87, z + d1), (x0, y + 1.87, z + d0)][::s], (0, 0.2, s))


def portal(m, p, face):
    """The stone mouth of the tunnel."""
    sub = V.Model('x')
    w, top, spring, r = 0.72, 0.98, 0.3, 0.29
    arch = [(r * np.cos(t), spring + r * np.sin(t)) for t in np.linspace(0, np.pi, 13)]
    ngon(sub, 'rock_light', [(w, 0), (w, 0.74), (0.5, top), (-0.5, top), (-w, 0.74), (-w, 0), (-r, 0)] + arch[::-1] + [(r, 0)], -0.12, 0.1)
    ngon(sub, 'black', [(r, 0.0), *arch, (-r, 0.0)], -0.14, -0.1)
    for a, b in zip(arch, arch[1:]):                           # the stones of the arch
        mid = (np.array(a) + b) / 2 - [0, spring]
        o = mid / np.linalg.norm(mid) * 0.05
        P.beam(sub, 'marble_shade', (a[0] + o[0], a[1] + o[1], 0.105), (b[0] + o[0], b[1] + o[1], 0.105), 0.085)
    block(sub, 'marble_shade', -0.56, 0.56, top, top + 0.06, -0.15, 0.13)
    placed(m, sub, (p[0], 0.045, p[1]), rot('y', 90) if face == 'X' else np.eye(3))


# --- the palm house ---------------------------------------------------------------------------------

def palm_house(m):
    """A Victorian glasshouse: a domed hall, two vaulted wings, a small pavilion at each end."""
    cx, cz = PALACE
    rng = np.random.default_rng(12)
    shade = lambda y: ('pane_green', 'pane_green', 'pane', 'pane_blue')[rng.integers(4)] if y < 0.75 else ('pane', 'pane_blue', 'pane')[rng.integers(3)]
    D.slab(m, 'marble_shade', cx - 3.75, cx + 3.75, cz - 1.35, cz + 1.35, 0.1, 0.3, side='marble_shade')
    D.slab(m, 'marble_shade', cx - 1.0, cx + 1.0, cz + 0.8, cz + 1.75, 0.1, 0.05, side='marble_shade')
    y0 = 0.1

    def wing(x0, x1, hz=0.72, wall=0.5, rise=0.5):
        prof = [(hz, y0 + 0.1), (hz, y0 + wall)] + [(hz * np.cos(t), y0 + wall + rise * np.sin(t)) for t in np.linspace(0, np.pi, 11)[1:-1]] + [(-hz, y0 + wall), (-hz, y0 + 0.1)]
        block(m, 'marble', x0, x1, y0, y0 + 0.1, cz - hz - 0.02, cz + hz + 0.02)
        n = int(round((x1 - x0) / 0.24))
        X = np.linspace(x0, x1, n + 1)
        for a, b in zip(X, X[1:]):
            for (p0, q0), (p1, q1) in zip(prof, prof[1:]):
                nn = np.array([0, p0 - p1, q1 - q0])
                P.quad(m, shade(q0), [(a, q0, cz + p0), (b, q0, cz + p0), (b, q1, cz + p1), (a, q1, cz + p1)], nn / np.linalg.norm(nn))
        for a in X:
            for (p0, q0), (p1, q1) in zip(prof, prof[1:]):
                P.beam(m, 'iron', (a, q0, cz + p0), (a, q1, cz + p1), 0.03)
        for (p0, q0) in prof[1:-1:2] + [(0, y0 + wall + rise)]:
            P.beam(m, 'iron', (x0, q0, cz + p0), (x1, q0, cz + p0), 0.034)
        for a in X[1::2]:                                      # the cresting of the ridge
            P.lathe(m, 'iron', a, cz, [(0.018, y0 + wall + rise), (0.03, y0 + wall + rise + 0.05), (0, y0 + wall + rise + 0.09)], 6)

    def rotunda(x, r, wall, rise, seg, lantern):
        P.lathe(m, 'marble', x, cz, [(r + 0.03, y0), (r + 0.03, y0 + 0.1), (r, y0 + 0.1)], seg)
        prof = [(r, y0 + 0.1), (r, y0 + wall * 0.55), (r, y0 + wall)] + [(r * np.cos(t), y0 + wall + rise * np.sin(t)) for t in np.linspace(0, np.pi / 2, 7)[1:]]
        prof[-1] = (0.12 if lantern else 0.0, prof[-1][1])
        T = np.linspace(0, 2 * np.pi, seg + 1)
        for ta, tb in zip(T, T[1:]):
            tm = (ta + tb) / 2
            for (r0, q0), (r1, q1) in zip(prof, prof[1:]):
                n = np.array([(q1 - q0) * np.cos(tm), r0 - r1, (q1 - q0) * np.sin(tm)])
                P.quad(m, shade(q0), [(x + r0 * np.cos(ta), q0, cz + r0 * np.sin(ta)), (x + r0 * np.cos(tb), q0, cz + r0 * np.sin(tb)),
                                      (x + r1 * np.cos(tb), q1, cz + r1 * np.sin(tb)), (x + r1 * np.cos(ta), q1, cz + r1 * np.sin(ta))], n / np.linalg.norm(n))
                P.beam(m, 'iron', (x + r0 * np.cos(ta), q0, cz + r0 * np.sin(ta)), (x + r1 * np.cos(ta) + 1e-5, q1, cz + r1 * np.sin(ta)), 0.032)
        for q, dr in ((y0 + wall * 0.55, 0.018), (y0 + wall, 0.05)):
            P.lathe(m, 'iron', x, cz, [(r, q - 0.025), (r + dr, q - 0.02), (r + dr, q + 0.02), (r, q + 0.03)], seg)
        top = prof[-1][1]
        if lantern:
            P.lathe(m, 'pane', x, cz, [(0.14, top - 0.02), (0.14, top + 0.17)], 10)
            P.lathe(m, 'iron', x, cz, [(0.18, top - 0.03), (0.18, top + 0.01), (0.14, top + 0.01)], 10)
            P.lathe(m, 'copper', x, cz, [(0.19, top + 0.16), (0.12, top + 0.25), (0.03, top + 0.32), (0.02, top + 0.45), (0, top + 0.5)], 10)
        else:
            P.lathe(m, 'copper', x, cz, [(0.07, top - 0.02), (0.045, top + 0.05), (0.015, top + 0.09), (0, top + 0.2)], 8)

    wing(cx - 2.75, cx - 0.9)
    wing(cx + 0.9, cx + 2.75)
    rotunda(cx, 1.08, 0.95, 0.85, 20, True)
    for s in (-1, 1):
        rotunda(cx + s * 3.0, 0.66, 0.62, 0.5, 14, False)
    # The porch.
    zf = cz + 1.04
    block(m, 'marble', cx - 0.32, cx + 0.32, y0, y0 + 0.55, zf - 0.2, zf + 0.2)
    ngon(m, 'marble', [(-0.36, 0), (0.36, 0), (0, 0.2)], -0.22, 0.24, t=(cx, y0 + 0.55, zf))
    P.pane(m, 'teal', 'Z', zf + 0.2, cx - 0.17, cx + 0.17, y0, y0 + 0.43, 0.006)
    for s in (-1, 1):
        P.pane(m, 'pane', 'Z', zf + 0.2, cx + s * 0.085 - 0.06, cx + s * 0.085 + 0.06, y0 + 0.1, y0 + 0.4, 0.012)
        C.cone_shrub(m, cx + s * 0.6, zf + 0.42, 0.08, 0.42, y0)
    # The knot garden: two scrolls of box over coloured beds, a still canal between them.
    zg = cz + 3.25
    D.slab(m, 'marble', cx - 0.36, cx + 0.36, zg - 0.95, zg + 0.95, 0.085, 0.3, side='marble_shade')
    D.slab(m, 'water', cx - 0.29, cx + 0.29, zg - 0.88, zg + 0.88, 0.09, 0.25)
    for s in (-1, 1):
        ox = cx + s * 1.95
        x0, x1, z0, z1 = ox - 1.28, ox + 1.28, zg - 0.92, zg + 0.92
        D.slab(m, 'marble_shade', x0, x1, z0, z1, 0.056, 0.12, side='marble_shade')
        D.slab(m, 'gravel', x0 + 0.05, x1 - 0.05, z0 + 0.05, z1 - 0.05, 0.061, 0.1)
        for q, col in ((-1, 'tulip_violet'), (1, 'tulip_pink')):
            sp = []
            for t in np.linspace(0, 1, 34):                    # a scroll winding out from its eye
                a, r = s * q * (t * 2.9 * np.pi) + (0 if q > 0 else np.pi), 0.07 + 0.5 * t
                sp.append((ox + q * 0.6 + r * np.cos(a), zg + r * np.sin(a) * 1.25))
            hedge_line(m, sp, 0.075, 0.1, 0.061, 0.015)
            C.disc(m, 'soil', ox + q * 0.6, zg, 0.045, 0.066, seg=8)
            for k in range(0, 34, 2):                          # flowers along the scroll
                px, pz = sp[k]
                e = np.array([px - ox - q * 0.6, (pz - zg)])
                e = e / max(1e-6, np.linalg.norm(e))
                if k > 16:
                    C.flower(m, col, px - e[0] * 0.085, pz - e[1] * 0.085, 0.063, 0.035)
        for c in ((x0 + 0.17, z0 + 0.17), (x1 - 0.17, z0 + 0.17), (x0 + 0.17, z1 - 0.17), (x1 - 0.17, z1 - 0.17)):
            blob(m, 'shrub', (c[0], 0.13, c[1]), (0.09, 0.09, 0.09), 5, 9)


# --- the maze ---------------------------------------------------------------------------------------

def maze(m):
    cx, cz, R = MAZE
    C.disc(m, 'gravel_edge', cx, cz, R + 0.16, 0.0515, seg=56)
    C.disc(m, 'gravel', cx, cz, R + 0.1, PATH, seg=56)
    h, w = 0.34, 0.15
    # Radius of each ring, and the middle of its openings (degrees, 180 = west, where the way in is).
    rings = [(R - 0.02, [180]), (2.78, [70, 250]), (2.32, [150, 330]), (1.86, [20, 215]), (1.4, [110, 300]), (0.94, [240])]
    gap = 0.44
    for r, holes in rings:
        half = np.degrees(gap / 2 / r)
        for a, b in zip(holes, holes[1:] + [holes[0] + 360]):
            C.hedge_arc(m, cx, cz, r, a + half, b - half, w, h, PATH, 0.025)
    walls = [(0, 1, (205, 100, 320)), (1, 2, (110, 285)), (2, 3, (60, 255)), (3, 4, (70, 160, 330)), (4, 5, (190, 30))]
    for i, j, angles in walls:
        for ang in angles:
            a = np.radians(ang)
            u = np.array([np.cos(a), np.sin(a)])
            c = np.array([cx, cz])
            hedge_line(m, [c + u * (rings[j][0] + w / 2 - 0.02), c + u * (rings[i][0] - w / 2 + 0.02)], w, h, PATH, 0.025)
    # The prize in the middle: a golden sundial on a mosaic.
    C.disc(m, 'tulip_blue', cx, cz, 0.6, PATH + 0.004, seg=24)
    for i in range(8):
        a = i * np.pi / 4
        p = lambda r, t: (cx + r * np.cos(t), PATH + 0.009, cz + r * np.sin(t))
        m.tris('cream', [p(0.58, a), p(0.2, a - 0.39), p(0.2, a + 0.39)], [UP] * 3)
    P.lathe(m, 'marble', cx, cz, [(0.24, PATH), (0.24, 0.13), (0.1, 0.16), (0.08, 0.4), (0.16, 0.46), (0.16, 0.5), (0, 0.5)], 14)
    for k in range(3):
        a0 = k * np.pi / 3
        for i in range(16):
            t0, t1 = i * np.pi / 8, (i + 1) * np.pi / 8
            f = lambda t: (cx + 0.21 * np.cos(t) * np.cos(a0), 0.74 + 0.21 * np.sin(t), cz + 0.21 * np.cos(t) * np.sin(a0))
            P.beam(m, 'gold', f(t0), f(t1), 0.024)
    blob(m, 'gold', (cx, 0.74, cz), (0.065, 0.065, 0.065), 5, 9)


# --- the theatre ------------------------------------------------------------------------------------

def theatre(m):
    """A shell over a round stage, benches on grass steps in front of it."""
    cx, cz = THEATRE
    plaza_r = 1.75
    C.disc(m, 'gravel_edge', cx, cz, plaza_r + 0.05, 0.052, seg=44)
    C.disc(m, 'gravel', cx, cz, plaza_r, PATH, seg=44)
    C.disc(m, 'wood', cx, cz, 1.22, 0.2, 'cream', 0.05, seg=36)
    for x in np.arange(-1.05, 1.1, 0.15):
        q = np.sqrt(max(0, 1.2 ** 2 - x * x))
        block(m, 'wood_dark', cx + x - 0.006, cx + x + 0.006, 0.2, 0.203, cz - q, cz + q, 'Y')
    # The shell: arches one inside the other, each in its colour.
    k = 7
    rr = 1.3 * np.cos(np.linspace(0, 1.18, k + 1))
    zz = cz + 0.42 - 1.25 * np.sin(np.linspace(0, 1.18, k + 1))
    cols = ['coral', 'cream', 'orange', 'cream', 'tulip_yellow', 'cream', 'teal']
    T = np.linspace(0, np.pi, 21)
    at = lambda r, z, t: np.array([cx + r * np.cos(t), 0.2 + r * np.sin(t) * 0.98, z])
    for i in range(k):
        for t0, t1 in zip(T, T[1:]):
            tm = (t0 + t1) / 2
            q = [at(rr[i], zz[i], t0), at(rr[i], zz[i], t1), at(rr[i + 1], zz[i + 1], t1), at(rr[i + 1], zz[i + 1], t0)]
            n = np.array([-np.cos(tm), -np.sin(tm), 0.0]) * abs(zz[i] - zz[i + 1]) + np.array([0, 0, 1.0]) * abs(rr[i] - rr[i + 1])
            n = n / np.linalg.norm(n)
            P.quad(m, cols[i], q, n)
            o = lambda j, t: at(rr[j] + 0.05, zz[j] - 0.035, t)
            P.quad(m, 'marble', [o(i, t0), o(i, t1), o(i + 1, t1), o(i + 1, t0)], -n)
    for t0, t1 in zip(T, T[1:]):                               # the end wall and the thick front edge
        c = np.array([cx, 0.2, zz[-1]])
        m.tris('teal', [c, at(rr[-1], zz[-1], t0), at(rr[-1], zz[-1], t1)], [(0, 0, 1)] * 3)
        b = c - [0, 0, 0.035]
        m.tris('marble', [b, at(rr[-1] + 0.05, zz[-1] - 0.035, t1), at(rr[-1] + 0.05, zz[-1] - 0.035, t0)], [(0, 0, -1)] * 3)
        P.beam(m, 'marble', at(rr[0] + 0.02, zz[0], t0), at(rr[0] + 0.02, zz[0], t1), 0.1)
    # A grand piano waits on the stage.
    px, pz = cx + 0.25, cz + 0.5
    ngon(m, 'black', [(-0.2, -0.13), (0.2, -0.13), (0.2, 0.02), (0.06, 0.09), (0.0, 0.24), (-0.12, 0.27), (-0.2, 0.2)], 0.12, 0.18, rot('x', -90), (px, 0.2, pz))
    for dx, dz in ((-0.16, 0.1), (0.16, 0.1), (-0.1, -0.2)):
        P.beam(m, 'black', (px + dx, 0.2, pz + dz), (px + dx, 0.33, pz + dz), 0.022)
    block(m, 'white', px - 0.18, px + 0.18, 0.345, 0.352, pz + 0.1, pz + 0.16, 'YZ')
    block(m, 'wood_dark', px - 0.09, px + 0.09, 0.2, 0.28, pz + 0.23, pz + 0.31)
    # The steps: a grass tread, a bench on each, three stairs between.
    r0, dr, n = 1.95, 0.3, 5
    parts = [(16, 58), (64, 116), (122, 164)]
    for i in range(n):
        a, b, y = r0 + i * dr, r0 + (i + 1) * dr, 0.09 + 0.085 * i
        for a0, a1 in parts:
            tt = np.radians(np.linspace(a0, a1, 11))
            C.band(m, 'meadow', cx, cz, a, b, y, a0, a1, 72)
            for t0, t1 in zip(tt, tt[1:]):
                u, v = (np.array([np.cos(t), np.sin(t)]) for t in (t0, t1))
                P.quad(m, 'marble_shade', [(cx + a * u[0], 0.04, cz + a * u[1]), (cx + a * v[0], 0.04, cz + a * v[1]), (cx + a * v[0], y, cz + a * v[1]), (cx + a * u[0], y, cz + a * u[1])], (-u[0], 0, -u[1]))
                for rb in (0.07, 0.13):
                    P.beam(m, 'wood', (cx + (a + rb) * u[0], y + 0.055, cz + (a + rb) * u[1]), (cx + (a + rb) * v[0], y + 0.055, cz + (a + rb) * v[1]), 0.045)
                if i == n - 1:
                    P.quad(m, 'marble_shade', [(cx + b * u[0], 0.04, cz + b * u[1]), (cx + b * v[0], 0.04, cz + b * v[1]), (cx + b * v[0], y, cz + b * v[1]), (cx + b * u[0], y, cz + b * u[1])], (u[0], 0, u[1]))
            for t, s in ((tt[0], -1), (tt[-1], 1)):
                u = np.array([np.cos(t), np.sin(t)])
                P.quad(m, 'marble_shade', [(cx + a * u[0], 0.04, cz + a * u[1]), (cx + b * u[0], 0.04, cz + b * u[1]), (cx + b * u[0], y, cz + b * u[1]), (cx + a * u[0], y, cz + a * u[1])], (-u[1] * s, 0, u[0] * s))
        for a0, a1 in ((58, 64), (116, 122)):
            C.band(m, 'marble', cx, cz, a, b, y - 0.02, a0, a1, 72)
            u = np.radians((a0 + a1) / 2)
            e = 0.055 * a
            if i == n - 1:
                p, q = ((cx + b * np.cos(t), cz + b * np.sin(t)) for t in np.radians([a0, a1]))
                P.quad(m, 'marble_shade', [(p[0], 0.04, p[1]), (q[0], 0.04, q[1]), (q[0], y - 0.02, q[1]), (p[0], y - 0.02, p[1])], (np.cos(u), 0, np.sin(u)))
            P.beam(m, 'marble', (cx + a * np.cos(u) - e * np.sin(u), y - 0.045, cz + a * np.sin(u) + e * np.cos(u)), (cx + a * np.cos(u) + e * np.sin(u), y - 0.045, cz + a * np.sin(u) - e * np.cos(u)), 0.05)
    C.hedge_arc(m, cx, cz, r0 + n * dr + 0.12, 14, 166, 0.13, 0.2)


# --- the floral clock, the tulips, the mill -----------------------------------------------------------

def floral_clock(m):
    cx, cz = CLOCK
    plaza(m, cx, cz, 1.62)
    sub, r = V.Model('x'), 1.0
    C.disc(sub, 'marble', 0, 0, r + 0.07, 0.0, 'marble_shade', -0.75, seg=40)
    C.disc(sub, 'leaf', 0, 0, r, 0.012, seg=40)
    spots = []
    for rad, n, mat in ((0.94, 60, 'tulip_red'), (0.865, 55, 'tulip_red'), (0.52, 34, 'tulip_yellow'), (0.445, 29, 'orange'), (0.37, 24, 'tulip_yellow')):
        spots += [(rad * np.cos(2 * np.pi * i / n), rad * np.sin(2 * np.pi * i / n), mat) for i in range(n)]
    for i in range(22):                                        # white between the hours
        a = 2 * np.pi * i / 22
        spots.append((0.24 * np.cos(a), 0.24 * np.sin(a), 'tulip_violet'))
    for x, z, mat in spots:
        C.flower(sub, mat, x, z, 0.012, 0.043)
    for i in range(12):                                        # the hours
        big = i % 3 == 0
        t = rot('y', -30 * i)
        q = V.Model('x')
        block(q, 'white', -(0.04 if big else 0.022), 0.04 if big else 0.022, 0.0, 0.06, -0.8, -0.62)
        placed(sub, q, (0, 0.01, 0), t)
    for deg, L, w in ((-305, 0.46, 0.04), (-60, 0.74, 0.028)):  # ten past ten
        q = V.Model('x')
        ngon(q, 'night', [(-w * 0.6, -0.12), (w * 0.6, -0.12), (w, L * 0.7), (0, L), (-w, L * 0.7)], 0, 0.025, rot('x', -90))
        placed(sub, q, (0, 0.085, 0), rot('y', deg))
    P.lathe(sub, 'gold', 0, 0, [(0.06, 0.07), (0.06, 0.125), (0, 0.135)], 12)
    placed(m, sub, (cx, 0.5, cz), rot('x', 24))
    C.disc(m, 'soil', cx, cz, 1.2, PATH + 0.004, seg=36)
    for i in range(38):
        a = 2 * np.pi * i / 38
        C.flower(m, ('white', 'tulip_pink')[i % 2], cx + 1.14 * np.cos(a), cz + 1.12 * np.sin(a), PATH + 0.004, 0.05)


def tulip(m, mat, x, z, y):
    P.lathe(m, mat, x, z, [(0.012, y), (0.036, y + 0.035), (0.024, y + 0.078)], 5)
    C.disc(m, mat, x, z, 0.024, y + 0.07, seg=5)


def tulips(m):
    """Seven ribbons of tulips waving down to the lake."""
    cols = ['tulip_red', 'orange', 'tulip_yellow', 'white', 'tulip_pink', 'tulip_violet', 'tulip_blue']
    rng = np.random.default_rng(21)
    X = np.linspace(-4.7, 1.75, 34)
    wave = lambda x, i: -9.65 + 0.58 * i + 0.34 * np.sin(x * 0.95 + 0.4) + 0.1 * np.sin(x * 2.1)
    for i, c in enumerate(cols):
        x0 = -4.7 + 0.12 * abs(i - 3) ** 1.5
        x1 = 1.75 - 0.1 * abs(i - 3) ** 1.4
        line = [(x, wave(x, i)) for x in X if x0 <= x <= x1]
        C.ribbon(m, 'soil', line, 0.46, 0.052)
        C.ribbon(m, 'leaf', line, 0.4, 0.062)
        for x in np.arange(x0 + 0.06, x1 - 0.03, 0.118):
            for k, o in enumerate((-0.13, 0.0, 0.13)):
                tulip(m, c, x + (0.059 if k == 1 else 0) + rng.uniform(-0.012, 0.012), wave(x, i) + o + rng.uniform(-0.012, 0.012), 0.062 + rng.uniform(0, 0.02))


def mill(m):
    """A Dutch mill beside its tulips (its sails turn: `sails`)."""
    x, z = MILL
    plaza(m, x, z, 1.0)
    P.lathe(m, 'brick', x, z, [(0.6, 0.05), (0.56, 0.5)], 8)
    P.lathe(m, 'marble', x, z, [(0.56, 0.5), (0.72, 0.52), (0.72, 0.56), (0.5, 0.56)], 8)
    P.lathe(m, 'teal', x, z, [(0.5, 0.56), (0.34, 1.62)], 8)
    P.lathe(m, 'cream', x, z, [(0.34, 1.6), (0.39, 1.62), (0.39, 1.68), (0.33, 1.68)], 8)
    P.lathe(m, 'maroon', x, z, [(0.37, 1.68), (0.35, 1.8), (0.24, 1.94), (0.1, 2.02), (0, 2.04)], 12)
    for i in range(16):                                        # the rail of the gallery
        a, b = i * np.pi / 8, (i + 1) * np.pi / 8
        p, q = ((x + 0.69 * np.cos(t), z + 0.69 * np.sin(t)) for t in (a, b))
        P.beam(m, 'cream', (p[0], 0.56, p[1]), (p[0], 0.7, p[1]), 0.02)
        P.beam(m, 'cream', (p[0], 0.7, p[1]), (q[0], 0.7, q[1]), 0.022)
    for ang, y, r, h, w, mat in ((45, 0.06, 0.575, 0.34, 0.1, 'maroon'), (45, 0.85, 0.42, 0.17, 0.06, 'cream'), (90, 0.85, 0.42, 0.17, 0.06, 'cream'),
                                 (0, 0.85, 0.42, 0.17, 0.06, 'cream'), (90, 0.2, 0.555, 0.17, 0.07, 'cream'), (0, 0.2, 0.555, 0.17, 0.07, 'cream')):
        a = np.radians(ang)
        c = V.Model('x')
        block(c, mat, -w, w, 0, h, -0.08, 0.02)
        if mat == 'cream':
            block(c, 'pane_blue', -w + 0.018, w - 0.018, 0.018, h - 0.018, 0, 0.024, 'Z')
        placed(m, c, (x + r * np.cos(a), y, z + r * np.sin(a)), rot('y', 90 - ang))
    d = np.array([np.sin(np.pi / 4), 0, np.cos(np.pi / 4)])
    P.beam(m, 'wood_dark', np.array([x, 1.8, z]), np.array([x, 1.8, z]) + d * 0.52, 0.07)


def sails(m):
    """Four sails round the origin, turning about Z, their front on +Z."""
    for k in range(4):
        q = V.Model('x')
        P.beam(q, 'wood_dark', (0, 0, 0), (0, 1.08, 0), 0.035)
        for i in range(8):
            y = 0.24 + 0.115 * i
            P.beam(q, 'cream', (-0.02, y, 0.0), (0.24, y, 0.03), 0.014)
        P.beam(q, 'cream', (0.24, 0.24, 0.03), (0.24, 1.045, 0.03), 0.018)
        for s, n in ((1, (0.1, 0, 1)), (-1, (-0.1, 0, -1))):
            P.quad(q, 'white', [(0.03, 0.26, 0.008 + 0.002 * s), (0.22, 0.26, 0.03 + 0.002 * s), (0.22, 1.02, 0.03 + 0.002 * s), (0.03, 1.02, 0.008 + 0.002 * s)], n)
        placed(m, q, (0, 0, 0), rot('z', 90 * k))
    blob(m, 'gold', (0, 0, 0.03), (0.07, 0.07, 0.06), 5, 9)


# --- the carousel -----------------------------------------------------------------------------------

HORSE = [(-0.15, 0.02), (-0.13, 0.1), (-0.145, 0.15), (-0.11, 0.175), (0.03, 0.165), (0.07, 0.24), (0.075, 0.275), (0.1, 0.262),
         (0.15, 0.215), (0.14, 0.19), (0.105, 0.2), (0.105, 0.13), (0.17, 0.09), (0.165, 0.04), (0.145, 0.045), (0.14, 0.08), (0.07, 0.085),
         (-0.05, 0.085), (-0.085, 0.06), (-0.12, 0.005)]


def carousel(m):
    """The turning part, round the origin."""
    n, R = 16, 1.02
    C.disc(m, 'cream', 0, 0, R - 0.02, 0.15, 'maroon', 0.09, seg=32)
    C.band(m, 'wood', 0, 0, 0.36, R - 0.08, 0.153, seg=32)
    P.lathe(m, 'cream', 0, 0, [(0.3, 0.15), (0.3, 0.22), (0.24, 0.24), (0.24, 0.8), (0.34, 0.86)], 12)
    for i in range(6):
        a = i * np.pi / 3
        q = V.Model('x')
        block(q, 'gold', -0.09, 0.09, 0.3, 0.72, 0.2, 0.215, 'Z')
        block(q, 'pane', -0.075, 0.075, 0.315, 0.705, 0.2, 0.219, 'Z')
        placed(m, q, (0, 0, 0), rot('y', np.degrees(a)))
    T = np.linspace(0, 2 * np.pi, n + 1)
    p = lambda r, y, t: np.array([r * np.cos(t), y, r * np.sin(t)])
    for i, (a, b) in enumerate(zip(T, T[1:])):                 # the striped roof and its scallops
        mat = 'teal' if i % 2 else 'cream'
        t = (a + b) / 2
        for (r0, y0), (r1, y1) in (((R + 0.1, 0.9), (0.55, 1.12)), ((0.55, 1.12), (0.14, 1.42))):
            nrm = np.array([(y1 - y0) * np.cos(t), r0 - r1, (y1 - y0) * np.sin(t)])
            P.quad(m, mat, [p(r0, y0, a), p(r0, y0, b), p(r1, y1, b), p(r1, y1, a)], nrm / np.linalg.norm(nrm))
        o = np.array([np.cos(t), 0, np.sin(t)])
        P.quad(m, 'maroon', [p(R + 0.1, 0.9, a), p(R + 0.1, 0.9, b), p(R + 0.1, 0.83, b), p(R + 0.1, 0.83, a)], o)
        m.tris('gold', np.array([p(R + 0.1, 0.83, a), p(R + 0.1, 0.83, b), p(R + 0.1, 0.765, t)])[::(1 if np.dot(np.cross(p(R, 0.83, b) - p(R, 0.83, a), p(R, 0.765, t) - p(R, 0.83, a)), o) > 0 else -1)], [o] * 3)
    P.lathe(m, 'maroon', 0, 0, [(0.16, 1.4), (0.16, 1.45), (0.05, 1.5), (0, 1.5)], 12)
    P.lathe(m, 'gold', 0, 0, [(0.03, 1.5), (0.055, 1.56), (0.03, 1.61), (0, 1.7)], 8)
    coats = ['white', 'tulip_pink', 'tulip_yellow', 'tulip_blue', 'coral', 'white', 'tulip_violet', 'orange']
    for i in range(8):
        a = i * np.pi / 4
        x, z, up = 0.78 * np.cos(a), 0.78 * np.sin(a), 0.2 + 0.06 * (i % 2)
        P.beam(m, 'gold', (x, 0.15, z), (x, 0.9, z), 0.018)
        R3 = rot('y', -np.degrees(a) - 90)
        ngon(m, coats[i], HORSE, -0.03, 0.03, R3, (x, up, z))
        ngon(m, 'maroon', [(-0.06, 0.12), (0.03, 0.12), (0.035, 0.18), (-0.065, 0.185)], -0.036, 0.036, R3, (x, up, z))
        ngon(m, 'gold', [(0.0, 0.17), (0.03, 0.165), (0.075, 0.275), (0.05, 0.27)], -0.014, 0.014, R3, (x - 0.0, up + 0.004, z))


def carousel_base(m):
    plaza(m, *CAROUSEL, 1.5)
    C.disc(m, 'marble_shade', *CAROUSEL, 1.12, 0.09, 'marble_shade', 0.05, seg=36)


# --- the railway station and the train ------------------------------------------------------------------

def station(m):
    x0, x1 = 4.7, 7.3
    D.slab(m, 'marble_shade', x0, x1, 9.55, 10.62, 0.12, 0.08, side='rock')
    block(m, 'tulip_yellow', x0 + 0.08, x1 - 0.08, 0.12, 0.124, 10.53, 10.565, 'Y')
    a, b, c, d, y = 5.35, 6.65, 9.65, 10.12, 0.12
    P.walls(m, 'brick', a, b, c, d, y, y + 0.46)
    P.ring(m, 'cream', a, b, c, d, y, y + 0.07, 0.012)
    for xx in (5.55, 6.45):
        P.wbox(m, 'cream', 'Z', d, xx - 0.105, xx + 0.105, y + 0.13, y + 0.38, 0.012)
        P.pane(m, 'pane_blue', 'Z', d, xx - 0.08, xx + 0.08, y + 0.155, y + 0.355, 0.016)
    P.wbox(m, 'cream', 'Z', d, 5.87, 6.13, y, y + 0.38, 0.012)
    P.pane(m, 'green', 'Z', d, 5.895, 6.105, y, y + 0.355, 0.016)
    P.wbox(m, 'cream', 'X', b, c + 0.12, d - 0.12, y + 0.13, y + 0.38, 0.012)
    P.pane(m, 'pane_blue', 'X', b, c + 0.145, d - 0.145, y + 0.155, y + 0.355, 0.016)
    r, top, e = (c + d) / 2, y + 0.82, 0.1                       # the roof, its ridge along X
    for s, ze in ((-1, c - e), (1, d + e)):
        n = np.array([0, abs(ze - r), s * (top - y - 0.42)])
        P.quad(m, 'slate', [(a - e, top, r), (b + e, top, r), (b + e, y + 0.42, ze), (a - e, y + 0.42, ze)], n / np.linalg.norm(n))
    for xx, s in ((b, 1), (a, -1)):
        m.tris('brick', [(xx, y + 0.46, d), (xx, y + 0.46, c), (xx, top - 0.02, r)][::s], [(s, 0, 0)] * 3)
        for ze in (c - e, d + e):
            P.beam(m, 'cream', (xx + s * e, top, r), (xx + s * e, y + 0.42, ze), 0.035)
    for xx in (5.6, 6.4):
        block(m, 'brick', xx - 0.05, xx + 0.05, top - 0.2, top + 0.14, r - 0.05, r + 0.05)
        block(m, 'cream', xx - 0.062, xx + 0.062, top + 0.14, top + 0.17, r - 0.062, r + 0.062)
    # The canopy over the platform.
    P.quad(m, 'green', [(5.1, y + 0.5, d), (6.9, y + 0.5, d), (6.9, y + 0.42, 10.5), (5.1, y + 0.42, 10.5)], (0, 0.98, 0.2))
    for i in range(18):
        u, v = 5.1 + 0.1 * i, 5.2 + 0.1 * i
        m.tris('cream', [(u, y + 0.42, 10.5), ((u + v) / 2, y + 0.35, 10.5), (v, y + 0.42, 10.5)], [(0, 0, 1)] * 3)
    for xx in (5.15, 6.0, 6.85):
        P.beam(m, 'green', (xx, y, 10.44), (xx, y + 0.43, 10.44), 0.03)
    for xx in (4.95, 7.05):
        C.bench(m, xx, 9.9, 0, y, 0.32)


def wheel(m, x, y, z, r):
    q = V.Model('x')
    P.lathe(q, 'maroon', 0, 0, [(r, -0.012), (r, 0.012), (r * 0.8, 0.014), (0, 0.014)], 12)
    placed(m, q, (x, y, z), rot('z', -90 if x > 0 else 90))


def engine(m):
    """A little steam engine and its tender, the nose to +Z, standing on the ground of the rails."""
    y = 0.05
    block(m, 'black', -0.1, 0.1, y, y + 0.045, -0.3, 0.3, 'xXYzZ')
    b = V.Model('x')
    P.lathe(b, 'green', 0, 0, [(0.085, -0.06), (0.085, 0.25)], 14)
    P.lathe(b, 'black', 0, 0, [(0.09, 0.25), (0.09, 0.31), (0.07, 0.325), (0, 0.33)], 14)
    for q in (0.0, 0.1, 0.2):
        P.lathe(b, 'gold', 0, 0, [(0.088, q), (0.091, q + 0.005), (0.091, q + 0.013), (0.088, q + 0.018)], 14)
    placed(m, b, (0, y + 0.145, 0), rot('x', 90))
    P.lathe(m, 'black', 0, 0.25, [(0.03, y + 0.21), (0.026, y + 0.33), (0.05, y + 0.37), (0.05, y + 0.39), (0, y + 0.385)], 10)
    P.lathe(m, 'gold', 0, 0.11, [(0.04, y + 0.21), (0.04, y + 0.25), (0.025, y + 0.28), (0, y + 0.29)], 10)
    block(m, 'green', -0.12, 0.12, y + 0.045, y + 0.21, -0.27, -0.06, 'xXzZY')
    for sx in (-0.11, 0.11):
        for z in (-0.26, -0.07):
            P.beam(m, 'green', (sx, y + 0.2, z), (sx, y + 0.36, z), 0.022)
    block(m, 'maroon', -0.145, 0.145, y + 0.36, y + 0.385, -0.31, -0.03, 'xXYzZ')
    for s in (-1, 1):
        for z, r in ((-0.17, 0.07), (0.0, 0.07), (0.17, 0.05), (0.27, 0.05)):
            wheel(m, s * 0.1, 0.036 + r, z, r)
        P.beam(m, 'rail', (s * 0.12, 0.1, -0.17), (s * 0.12, 0.1, 0.0), 0.018)
    m.tris('maroon', [(-0.12, y - 0.01, 0.3), (0.12, y - 0.01, 0.3), (0, y + 0.05, 0.37)], [(0, 0.6, 0.8)] * 3)
    P.quad(m, 'maroon', [(-0.12, y, 0.3), (0.12, y, 0.3), (0.12, y + 0.06, 0.31), (-0.12, y + 0.06, 0.31)], (0, 0, 1))


def coach(m, col):
    """An open coach with benches under a canopy."""
    y = 0.06
    block(m, 'black', -0.1, 0.1, y - 0.01, y + 0.03, -0.27, 0.27)
    block(m, col, -0.135, 0.135, y + 0.03, y + 0.13, -0.27, 0.27, 'xXzZ')
    block(m, 'wood', -0.125, 0.125, y + 0.06, y + 0.062, -0.26, 0.26, 'Y')
    for s in (-1, 1):
        block(m, 'cream', s * 0.13 - 0.01, s * 0.13 + 0.01, y + 0.13, y + 0.145, -0.275, 0.275)
    for z in (-0.18, 0.0, 0.18):
        block(m, 'wood_dark', -0.12, 0.12, y + 0.062, y + 0.11, z - 0.03, z + 0.03)
        block(m, 'wood_dark', -0.12, 0.12, y + 0.11, y + 0.17, z - 0.035, z - 0.02)
    for sx in (-0.125, 0.125):
        for z in (-0.255, 0.255):
            P.beam(m, 'cream', (sx, y + 0.13, z), (sx, y + 0.31, z), 0.016)
    for i in range(6):                                         # the striped canopy, slightly arched
        a, b = -0.155 + 0.0517 * i, -0.155 + 0.0517 * (i + 1)
        f = lambda x: y + 0.345 - 1.4 * x * x
        n = np.array([2.8 * (a + b) / 2, 1, 0])
        P.quad(m, 'white' if i % 2 else col, [(a, f(a), -0.3), (b, f(b), -0.3), (b, f(b), 0.3), (a, f(a), 0.3)], n / np.linalg.norm(n))
        P.quad(m, 'cream', [(a, f(a), 0.3), (b, f(b), 0.3), (b, f(b) - 0.03, 0.3), (a, f(a) - 0.03, 0.3)], (0, 0, 1))
        P.quad(m, 'cream', [(a, f(a), -0.3), (b, f(b), -0.3), (b, f(b) - 0.03, -0.3), (a, f(a) - 0.03, -0.3)], (0, 0, -1))
    for s in (-1, 1):
        P.quad(m, 'cream', [(s * 0.155, y + 0.28, -0.3), (s * 0.155, y + 0.28, 0.3), (s * 0.155, y + 0.311, 0.3), (s * 0.155, y + 0.311, -0.3)], (s, 0, 0))
        for z in (-0.17, 0.17):
            wheel(m, s * 0.1, 0.036 + 0.05, z, 0.05)


# --- chess, gates, the ground --------------------------------------------------------------------------

def chess(m):
    cx, cz, s = 11.1, -1.25, 0.19
    D.slab(m, 'marble_shade', cx - 0.92, cx + 0.92, cz - 0.92, cz + 0.92, 0.075, 0.06, side='marble_shade')
    for i in range(8):
        for j in range(8):
            x, z = cx + (i - 4) * s, cz + (j - 4) * s
            block(m, 'cream' if (i + j) % 2 else 'night', x, x + s, 0.0, 0.081, z, z + s, 'Y')
    base = [(0.068, 0.0), (0.068, 0.025), (0.04, 0.045)]
    kinds = {
        'p': base + [(0.026, 0.12), (0.045, 0.135), (0.02, 0.145), (0.04, 0.175), (0.03, 0.205), (0, 0.215)],
        'r': base + [(0.036, 0.17), (0.055, 0.18), (0.055, 0.235), (0.035, 0.235), (0.035, 0.215), (0, 0.215)],
        'b': base + [(0.028, 0.18), (0.05, 0.195), (0.022, 0.205), (0.043, 0.245), (0.02, 0.3), (0, 0.315)],
        'q': base + [(0.03, 0.22), (0.055, 0.235), (0.025, 0.25), (0.058, 0.33), (0.03, 0.33), (0.02, 0.36), (0, 0.37)],
        'k': base + [(0.032, 0.24), (0.058, 0.255), (0.03, 0.27), (0.052, 0.35), (0.02, 0.37), (0, 0.37)],
    }
    # A game under way: the pieces of each side (kind, column, row).
    game = {'white': [('r', 0, 7), ('b', 2, 7), ('q', 3, 7), ('k', 4, 7), ('r', 7, 7), ('b', 2, 4), ('n', 5, 5), ('n', 2, 5)]
            + [('p', c, r) for c, r in ((0, 6), (1, 6), (2, 6), (3, 5), (4, 4), (5, 6), (6, 6), (7, 6))],
            'maroon': [('r', 0, 0), ('b', 2, 0), ('q', 3, 0), ('k', 4, 0), ('r', 7, 0), ('b', 2, 3), ('n', 2, 2), ('n', 5, 2)]
            + [('p', c, r) for c, r in ((0, 1), (1, 1), (2, 1), (3, 1), (4, 3), (5, 1), (6, 1), (7, 1))]}
    for col, men in game.items():
        for k, i, j in men:
            x, z = cx + (i - 3.5) * s, cz + (j - 3.5) * s
            if k == 'n':
                P.lathe(m, col, x, z, [(r, 0.081 + y) for r, y in base] + [(0.036, 0.15), (0, 0.15)], 10)
                ngon(m, col, [(-0.04, 0.05), (0.04, 0.05), (0.03, 0.13), (0.065, 0.15), (0.06, 0.18), (0.01, 0.235), (-0.03, 0.2)], -0.02, 0.02, rot('y', 90 if col == 'white' else -90), (x, 0.081, z))
            else:
                P.lathe(m, col, x, z, [(r, 0.081 + y) for r, y in kinds[k]], 10)
            if k == 'k':
                P.beam(m, col, (x, 0.45, z), (x, 0.51, z), 0.014)
                P.beam(m, col, (x - 0.022, 0.485, z), (x + 0.022, 0.485, z), 0.014)


def gates(m):
    """Stone piers at the four ways in; the name over the two that the camera sees from outside."""
    for k, (gx, gz) in GATES.items():
        sub = V.Model('x')
        for s in (-1, 1):
            block(sub, 'marble_shade', s * 0.62 - 0.15, s * 0.62 + 0.15, 0.03, 0.12, -0.15, 0.15)
            block(sub, 'marble', s * 0.62 - 0.115, s * 0.62 + 0.115, 0.12, 0.78, -0.115, 0.115)
            block(sub, 'marble_shade', s * 0.62 - 0.15, s * 0.62 + 0.15, 0.78, 0.84, -0.15, 0.15)
            P.lathe(sub, 'copper', s * 0.62, 0, [(0.05, 0.84), (0.05, 0.87), (0.1, 0.93), (0.085, 1.0), (0, 1.05)], 10)
        name = k in 'SE'
        T = np.linspace(0, np.pi, 17)
        for r in ((0.5, 0.74) if name else (0.56,)):           # the iron arch
            for a, b in zip(T, T[1:]):
                f = lambda t: (0.52 * np.cos(t), 0.72 + (r - 0.2) * np.sin(t) if name else 0.72 + 0.4 * np.sin(t), 0)
                P.beam(sub, 'green', f(a), f(b), 0.03)
        if name:
            w = V.word_width('CENTRAL PARK') * 0.17
            D.convex(sub, 'green', D.rounded(-w / 2 - 0.13, w / 2 + 0.13, 1.18, 1.46, 0.13), -0.03, 0.03)
            D.letters(sub, 'gold', 'CENTRAL PARK', 0, 1.32, 0.034, 0.17, 0.2)
        placed(m, sub, (gx - np.sign(gx) * 0.32 if k in 'WE' else gx, 0, gz - np.sign(gz) * 0.32 if k in 'NS' else gz), rot('y', {'S': 0, 'N': 180, 'E': 90, 'W': -90}[k]))


def border(m):
    """The hedge along the streets, a ribbon of flowers before it, open at the gates, the hill and
    the billboard beside it (ScenicProps)."""
    X, Z = W / 2 - 0.42, H / 2 - 0.42
    runs = [((-3.9, -Z), (2.5 - 0.95, -Z)), ((2.5 + 0.95, -Z), (X, -Z)), ((X, -Z), (X, 0.5 - 0.95)), ((X, 0.5 + 0.95), (X, Z)),
            ((X, Z), (-2.5 + 0.95, Z)), ((-2.5 - 0.95, Z), (-X, Z)), ((-X, Z), (-X, 1.5 + 0.95)), ((-X, 1.5 - 0.95), (-X, -3.9))]
    cols = ['tulip_yellow', 'white', 'tulip_pink', 'coral']
    for n, (a, b) in enumerate(runs):
        a, b = np.array(a, float), np.array(b, float)
        hedge_line(m, [a, b], 0.17, 0.24)
        d = (b - a) / np.linalg.norm(b - a)
        inn = np.array([-d[1], d[0]])
        if np.dot(inn, a + b) > 0:
            inn = -inn
        L = np.linalg.norm(b - a)
        for i in range(int((L - 0.5) / 0.26)):
            p = a + d * (0.3 + 0.26 * i) + inn * 0.17
            C.flower(m, cols[(i // 6 + n) % 4], p[0], p[1], LAWN, 0.055)


def pebble(m):
    """A mirror-bright sculpture on the lawn, and rugs for a picnic round it."""
    C.disc(m, 'gravel_edge', 9.1, 1.75, 0.62, 0.052, seg=28)
    blob(m, 'silver', (9.1, 0.34, 1.75), (0.52, 0.3, 0.3), 10, 20, rot('y', 45))
    blob(m, 'white', (9.02, 0.5, 1.9), (0.2, 0.1, 0.12), 6, 10, rot('y', 45))
    for x, z, a, mat in ((11.0, 1.95, 20, 'tulip_red'), (11.7, 2.6, -35, 'tulip_blue'), (6.3, -9.6 + 17.9, 10, 'tulip_yellow'), (-6.7, 1.9, 30, 'tulip_red'), (-0.2, 9.6, -20, 'tulip_blue')):
        q = V.Model('x')
        for i in range(5):
            for j in range(4):
                block(q, mat if (i + j) % 2 else 'white', -0.25 + 0.1 * i, -0.15 + 0.1 * i, 0, 0.056, -0.2 + 0.1 * j, -0.1 + 0.1 * j, 'Y')
        block(q, 'wood', -0.05, 0.09, 0.056, 0.13, -0.05, 0.05)
        P.beam(q, 'wood_dark', (-0.03, 0.13, 0), (0.02, 0.2, 0), 0.012)
        P.beam(q, 'wood_dark', (0.02, 0.2, 0), (0.07, 0.13, 0), 0.012)
        placed(m, q, (x, 0, z), rot('y', a))


def ground(m):
    D.slab(m, 'kerb', -W / 2 + 0.05, W / 2 - 0.05, -H / 2 + 0.05, H / 2 - 0.05, C.KERB, 0.2, side='kerb')
    # The lawn, mown in stripes.
    n = 26
    e = np.linspace(-H / 2 + 0.1, H / 2 - 0.1, n + 1)
    for i in range(n):
        block(m, 'grass' if i % 2 else 'grass_dark', -W / 2 + 0.1, W / 2 - 0.1, C.KERB, LAWN, e[i], e[i + 1],
              'xXY' + ('z' if i == 0 else '') + ('Z' if i == n - 1 else ''))
    C.LIMIT[:] = W / 2 - 0.05, H / 2 - 0.05
    walk = [shore(a, 0.78) for a in ANGLES]
    path(m, walk + walk[:2], 0.52)
    near = lambda x, z: min(walk, key=lambda p: (p[0] - x) ** 2 + (p[1] - z) ** 2)
    path(m, [(-2.5, 12.0), (-2.5, 6.5)], 0.72)
    path(m, [(-2.5, 6.5), near(-2.5, 4)], 0.6)
    path(m, [(2.5, -12.0), near(2.5, -4.5)], 0.72)
    path(m, C.curve((-15.0, 1.5), (-11.5, 1.5), (-9.5, 0.2), near(-7.5, 0.0)), 0.6)
    path(m, C.curve((15.0, 0.5), (11.5, 0.5), (9.5, 0.3), near(7.8, 0.0)), 0.6)
    path(m, C.curve((-10.6, 0.98), (-12.2, -0.6), (-10.7, -1.6), (-10.6, -3.35)), 0.4)
    path(m, C.curve(near(-6, 2.2), (-6.3, 4.0), (-4.2, 6.2), (-5.4, 7.45), (-9.1, 7.42)), 0.44)
    path(m, [(-12.5, 7.42), (-5.9, 7.42)], 0.44)
    path(m, C.curve((-4.0, 6.7), (-4.8, 6.7), (-5.0, 7.2), (-5.7, 7.4)), 0.44)
    path(m, C.curve((-1.3, 7.3), (0.0, 8.6), (1.2, 7.8)), 0.44)
    path(m, C.curve(near(4.6, 2.8), (4.4, 5.5), (4.0, 7.0), (2.5, 7.6)), 0.44)
    path(m, C.curve((3.6, 8.1), (5.0, 8.5), (5.4, 9.1), (6.6, 8.95), (9.0, 8.75), n=18), 0.44)
    path(m, C.curve((9.0, 8.75), (12.9, 8.6), (13.4, 5.0), (12.3, 2.6), (12.2, 0.5), n=20), 0.44)
    path(m, [(6.0, 8.95), (6.0, 9.6)], 0.44)
    path(m, C.curve((12.4, 4.0), (11.6, 4.3), (10.6, 4.7)), 0.4)
    path(m, C.curve((2.5, -6.6), (3.6, -6.6), (4.4, -5.7), (5.7, -5.7)), 0.44)
    path(m, [(2.6, -8.6), (4.0, -8.6)], 0.4)
    path(m, [(11.1, 0.4), (11.1, -0.5)], 0.4)
    lake(m)
    railway(m)
    tulips(m)
    border(m)
    pebble(m)
    # The slab that takes the lakeside walk over the stream.
    c = np.array(STREAM[10])
    w = np.array(near(*c))
    q = V.Model('x')
    block(q, 'rock_light', -0.45, 0.45, 0.03, 0.1, -0.3, 0.3)
    for s in (-1, 1):
        block(q, 'marble', -0.45, 0.45, 0.1, 0.17, s * 0.3 - 0.035, s * 0.3 + 0.035)
    placed(m, q, (w[0], 0, w[1]), rot('y', 62))
    for x, z, a in ((-3.6, 4.35, 170), (4.0, 4.15, 200), (-1.2, -5.0, 10), (-7.6, 1.5, 120)):
        C.bench(m, x, z, a, LAWN + 0.004, 0.44)


PARTS = [
    ('ground', ground), ('hill', hill), ('temple', island), ('bridge', bridge), ('boathouse', boathouse),
    ('palm_house', palm_house), ('maze', maze), ('theatre', theatre), ('floral_clock', floral_clock), ('mill', mill),
    ('carousel_base', carousel_base), ('station', station), ('chess', chess), ('gates', gates),
    ('sails', sails), ('carousel', carousel), ('engine', engine),
    ('coach_a', lambda m: coach(m, 'tulip_red')), ('coach_b', lambda m: coach(m, 'tulip_blue')), ('coach_c', lambda m: coach(m, 'orange')),
    ('boat_a', lambda m: boat(m, 'maroon')), ('boat_b', lambda m: boat(m, 'teal')), ('swan', swan),
]


if __name__ == '__main__':
    models, used, total = [], set(), 0
    for name, build in PARTS:
        m = V.Model(name)
        build(m)
        models.append(m)
        used |= set(m.parts)
        lo, hi = m.size()
        n = sum(len(np.concatenate(p)) for p, _ in m.parts.values())
        total += n
        print('%-14s min %s  max %s  %6d triangles' % (name, np.round(lo, 2), np.round(hi, 2), n))
    print('tunnel from %s to %s, %d triangles in all' % (np.round(TUNNEL[0], 2), np.round(TUNNEL[1], 2), total))
    V.write_pack(models, os.path.join(V.CUR, 'central_park.glb'), 'central_park', {k: v for k, v in MATERIALS.items() if k in used})
