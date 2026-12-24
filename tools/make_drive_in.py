"""The drive-in cinema (own model, CC0), built from the architecture parts of tools/vegas_parts.py:

  FREEMODELS/curated/drive_in.glb   one node, the whole lot of 11 x 10 cells (units = cells), the
      screen at the back (-Z), the street coming in at the middle of the front (+Z): a fan of
      curved rows aimed at the screen, a glass-fronted snack bar with the projection booth on its
      roof, a covered ticket gate, a road sign, a small playground under the screen, a rail fence
  textures/drive_in_film.png        the film on the screen (drawn by scripts/procedural/
      drive_in_meshes.gd, which also lights the model at night and parks the cars)

The look follows the buildings around it (white walls, red accents, light blue glass, the asphalt
and the pale kerb of the streets). The letters are smooth neon tubes, nothing is made of little
cubes (owner, 2026-10-30, and again for the first drive-in, 2026-12-24).
The numbers of the field (FOCUS_Z, ROWS, BAY...) are repeated in drive_in_meshes.gd.

Usage:  python tools/make_drive_in.py
Needs:  numpy, Pillow.
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import make_vegas_buildings as V
import vegas_parts as P

lin = V.lin
MATERIALS = {
    'asphalt': (lin('#666b80'), None, 0.0, 0.95),
    'edge': (lin('#525566'), None, 0.0, 0.95),
    'bay': (lin('#7d8197'), None, 0.0, 0.95),
    'kerb': (lin('#c3c8ee'), None, 0.0, 0.9),
    'paint': (lin('#e4e6f2'), None, 0.0, 0.9),
    'grass': (lin('#7dbb5e'), None, 0.0, 1.0),
    'paving': (lin('#ddd5c6'), None, 0.0, 0.9),
    'white': (lin('#e6e4e6'), None, 0.0, 0.85),
    'trim': (lin('#d3d2da'), None, 0.0, 0.85),
    'red': (lin('#d8443c'), None, 0.0, 0.8),
    'base': (lin('#80849a'), None, 0.0, 0.9),
    'frame': (lin('#3d4252'), None, 0.0, 0.7),
    'steel': (lin('#9aa1b4'), None, 0.0, 0.7),
    'hvac': (lin('#c3c8d2'), None, 0.0, 0.7),
    'roof': (lin('#b9bcc8'), None, 0.0, 0.95),
    'wood': (lin('#a9805a'), None, 0.0, 0.9),
    'sand': (lin('#e6d3a4'), None, 0.0, 1.0),
    'blue': (lin('#5f9fc4'), None, 0.0, 0.8),
    'yellow': (lin('#f0bd4a'), None, 0.0, 0.8),
    'glass': (lin('#9fd0de'), None, 0.0, 0.3),
    # Lit at night by drive_in_meshes.gd.
    'window': (lin('#a9d6e2'), None, 0.0, 0.4),
    'window_cool': (lin('#a9d6e2'), None, 0.0, 0.4),
    'letters': (lin('#fff3d6'), None, 0.0, 0.9),
    'bulb': (lin('#fff0c4'), None, 0.0, 0.9),
}

V.GLYPHS.update({
    'V': [[('M', 0, 1), ('L', 0.33, 0), ('L', 0.66, 1)]],
    'T': [[('M', 0, 1), ('L', 0.6, 1)], [('M', 0.3, 1), ('L', 0.3, 0)]],
    '-': [[('M', 0, 0.48), ('L', 0.34, 0.48)]],
})

FOCUS_Z = -7.5                          # the rows are arcs round (0, FOCUS_Z)
FIELD = (4.2, 11.05, 29.0)              # radii and half angle (degrees) of the asphalt
ROWS = [5.45, 6.85, 8.25, 9.65]         # radius of the middle of each row of cars
ROW_HALF = 24.0                         # half angle of the rows: side lanes stay free
BAY = 0.47                              # width of a bay
GAP = [0.0, 0.0, 1.95, 1.95]            # half width kept free for the snack bar in each row
FRONT = P.PLANES['Z']


# --- the field --------------------------------------------------------------------------------------

def polar(r, a, y=0.0):
    t = np.radians(a)
    return np.array([r * np.sin(t), y, FOCUS_Z + r * np.cos(t)])


def fan(m, mat, r0, r1, a0, a1, y, corner=0.0, side=None, n=56, y0=0.0):
    """A slice of ring with round corners, its top at y; `side` gives it walls down to y0."""
    rm = (r0 + r1) / 2
    A = np.unique(np.concatenate([np.linspace(a0, a1, n + 1)] + ([
        a0 + np.degrees(corner / rm) * (1 - np.cos(np.linspace(0, np.pi / 2, 8))),
        a1 - np.degrees(corner / rm) * (1 - np.cos(np.linspace(0, np.pi / 2, 8)))] if corner else [])))
    lo, hi = [], []
    for a in A:
        d = np.radians(min(a - a0, a1 - a)) * rm
        cut = corner - np.sqrt(max(0.0, corner ** 2 - (corner - d) ** 2)) if d < corner else 0.0
        lo.append(polar(r0 + cut, a, y))
        hi.append(polar(r1 - cut, a, y))
    for i in range(len(A) - 1):
        P.quad(m, mat, [lo[i], lo[i + 1], hi[i + 1], hi[i]], (0, 1, 0))
    if side:
        rim = lo + hi[::-1]
        for p, q in zip(rim, rim[1:] + rim[:1]):
            e = q - p
            if np.linalg.norm(e) > 1e-6:
                nrm = np.array([e[2], 0, -e[0]]) / np.linalg.norm(e)
                probe = (p + q) / 2 + nrm * 0.01
                rr = np.hypot(probe[0], probe[2] - FOCUS_Z)
                aa = np.degrees(np.arctan2(probe[0], probe[2] - FOCUS_Z))
                if r0 < rr < r1 and a0 < aa < a1:
                    nrm = -nrm
                P.quad(m, side, [p, q, [q[0], y0, q[2]], [p[0], y0, p[2]]], nrm)


def slab(m, mat, x0, x1, z0, z1, y, corner=0.0, side=None):
    """A flat plate with round corners."""
    pts = []
    for cx, cz, t0 in ((x1 - corner, z1 - corner, 0), (x0 + corner, z1 - corner, 90),
                       (x0 + corner, z0 + corner, 180), (x1 - corner, z0 + corner, 270)):
        for t in np.radians(np.linspace(t0, t0 + 90, 7 if corner else 1)):
            pts.append((cx + corner * np.cos(t), cz + corner * np.sin(t)))
    c = np.array([(x0 + x1) / 2, y, (z0 + z1) / 2])
    for (ax, az), (bx, bz) in zip(pts, pts[1:] + pts[:1]):
        tri = [c, np.array([bx, y, bz]), np.array([ax, y, az])]
        if np.cross(tri[1] - tri[0], tri[2] - tri[0])[1] < 0:
            tri = [tri[0], tri[2], tri[1]]
        m.tris(mat, tri, [(0, 1, 0)] * 3)
        if side:
            nrm = np.array([bz - az, 0, ax - bx])
            if np.dot(nrm, [(ax + bx) / 2 - c[0], 0, (az + bz) / 2 - c[2]]) < 0:
                nrm = -nrm
            P.quad(m, side, [(ax, y, az), (bx, y, bz), (bx, 0, bz), (ax, 0, az)], nrm / np.linalg.norm(nrm))


def row_spans(i):
    """The one or two stretches of row i (degrees)."""
    if GAP[i] == 0:
        return [(-ROW_HALF, ROW_HALF)]
    g = np.degrees(np.arcsin(GAP[i] / ROWS[i]))
    return [(-ROW_HALF, -g), (g, ROW_HALF)]


def bays(i):
    """Middle angle of every bay of row i, and the angle of one bay."""
    out = []
    step = np.degrees(BAY / ROWS[i])
    for a0, a1 in row_spans(i):
        n = int((a1 - a0) / step + 1e-6)
        s = (a0 + a1) / 2 - n * step / 2
        out += [s + (k + 0.5) * step for k in range(n)]
    return out, step


def field(m):
    r0, r1, a = FIELD
    k = 0.07
    ka = np.degrees(k / ((r0 + r1) / 2))
    top, kerb = 0.036, 0.03
    fan(m, 'kerb', r0 - k, r1 + k, -a - ka, a + ka, kerb, corner=0.52, side='kerb')
    fan(m, 'asphalt', r0, r1, -a, a, top, corner=0.45)
    # The way in: a plaza under the gate, and the stub that meets the street.
    slab(m, 'kerb', -1.32, 1.32, 3.3, 4.72, kerb + 0.001, 0.2, side='kerb')
    slab(m, 'kerb', -0.5, 0.5, 4.4, 5.36, kerb + 0.0015, 0.0, side='kerb')
    slab(m, 'asphalt', -1.25, 1.25, 3.2, 4.65, top + 0.0005, 0.16)
    # The lane and the dark edges of the street go on to the gate, over the kerb at its end.
    slab(m, 'edge', -0.405, 0.405, 4.65, 5.38, top + 0.001)
    slab(m, 'asphalt', -0.305, 0.305, 4.5, 5.5, top + 0.002)
    for i, r in enumerate(ROWS):
        middles, step = bays(i)
        for a0, a1 in row_spans(i):
            fan(m, 'bay', r - 0.36, r + 0.34, a0, a1, top + 0.003, corner=0.03)
            # The planted strip the cars look over, with its kerb.
            fan(m, 'kerb', r - 0.56, r - 0.38, a0, a1, 0.055, corner=0.085, side='kerb')
            fan(m, 'grass', r - 0.53, r - 0.41, a0 + 0.25, a1 - 0.25, 0.062, corner=0.055, side='grass')
        edges = sorted({round(c + s * step / 2, 4) for c in middles for s in (-1, 1)})
        for e in edges:                                     # the lines between the bays
            w = np.degrees(0.009 / r)
            fan(m, 'paint', r - 0.33, r + 0.31, e - w, e + w, top + 0.005, n=1)
        for e in edges[1::2]:                               # a speaker post for two cars
            p = polar(r - 0.47, e)
            P.beam(m, 'steel', p, p + [0, 0.21, 0], 0.022)
            c = p + [0, 0.215, 0]
            m.box('red', c - [0.045, 0.025, 0.02], c + [0.045, 0.03, 0.02])


# --- the screen -------------------------------------------------------------------------------------

FILM = (-2.75, 2.75, 0.92, 3.32, -4.395)   # x0, x1, y0, y1, z of the film (drawn by the game)


def convex(m, mat, outline, z0, z1, face_mat=None):
    """An upright plate: a convex outline (x, y), from depth z0 to z1, its front on +Z."""
    o = [np.array(p, float) for p in outline]
    c = sum(o) / len(o)
    tris = [(c, p, q) for p, q in zip(o, o[1:] + o[:1])]
    m.flat(face_mat or mat, tris, (0, 0, z1), *FRONT)
    m.flat(mat, [(np.array([-a[0], a[1]]), np.array([-b[0], b[1]]), np.array([-d[0], d[1]])) for a, b, d in tris],
           (0, 0, z0), *P.PLANES['z'])
    for p, q in zip(o, o[1:] + o[:1]):
        if np.linalg.norm(q - p) < 1e-6:
            continue
        n = np.array([q[1] - p[1], p[0] - q[0]])
        if np.dot(n, (p + q) / 2 - c) < 0:
            n = -n
        n = n / np.linalg.norm(n)
        P.quad(m, mat, [(*p, z0), (*q, z0), (*q, z1), (*p, z1)], (n[0], n[1], 0))


def rounded(x0, x1, y0, y1, r, n=6):
    pts = []
    for cx, cy, t0 in ((x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180), (x1 - r, y0 + r, 270)):
        for t in np.radians(np.linspace(t0, t0 + 90, n + 1)):
            pts.append((cx + r * np.cos(t), cy + r * np.sin(t)))
    return pts


def letters(m, mat, word, x, y, z, cap, bold=0.18):
    """A word in smooth tubes on a board facing the front."""
    V.TUBE = bold
    V.neon_word(m, mat, word, (x, y, z), FRONT, cap)


def screen(m):
    x0, x1, y0, y1, zf = FILM
    X0, X1, Y0, Y1 = x0 - 0.17, x1 + 0.17, y0 - 0.17, y1 + 0.17
    back, front = -4.62, zf - 0.005
    # The white wall, its red edge, and the dark mask round the film.
    m.box('white', (X0, Y0, back), (X1, Y1, front))
    P.wbox(m, 'frame', 'Z', front, x0 - 0.045, x1 + 0.045, y0 - 0.045, y1 + 0.045, 0.003)
    m.box('red', (X0 - 0.03, Y1, back - 0.03), (X1 + 0.03, Y1 + 0.07, front + 0.05))
    m.box('trim', (X0 - 0.02, Y0 - 0.05, back - 0.02), (X1 + 0.02, Y0, front + 0.04))
    # Legs, a brace behind each of them, ties between them.
    xs = np.linspace(X0 + 0.18, X1 - 0.18, 6)
    for x in xs:
        m.box('steel', (x - 0.05, 0, back + 0.04), (x + 0.05, Y0 - 0.05, front - 0.04), 'xXzZ')
        m.box('kerb', (x - 0.1, 0, back - 0.02), (x + 0.1, 0.06, front + 0.02), 'xXYzZ')
        P.beam(m, 'steel', (x, 0.0, -4.97), (x, Y1 - 0.5, back), 0.05)
        P.beam(m, 'steel', (x, 0.85, -4.86), (x, 0.85, back), 0.035)
        m.box('steel', (x - 0.025, Y0, back - 0.03), (x + 0.025, Y1, back), 'xXz')
    for i, (a, b) in enumerate(zip(xs, xs[1:])):
        lo, hi = 0.1, Y0 - 0.08
        P.beam(m, 'steel', (a, lo if i % 2 else hi, front - 0.12), (b, hi if i % 2 else lo, front - 0.12), 0.03)
    # The title on top, on a rounded board between two posts.
    for x in (-1.5, 1.5):
        m.box('steel', (x - 0.04, Y1, back + 0.05), (x + 0.04, Y1 + 0.3, back + 0.13), 'xXzZ')
    ty, th = Y1 + 0.15, 0.62
    convex(m, 'white', rounded(-1.98, 1.98, ty, ty + th, th / 2), -4.6, -4.45)
    convex(m, 'red', rounded(-1.93, 1.93, ty + 0.05, ty + th - 0.05, th / 2 - 0.05), -4.5, -4.43)
    letters(m, 'letters', 'DRIVE-IN', 0, ty + th / 2, -4.426, 0.4, 0.2)


# --- the snack bar ------------------------------------------------------------------------------------

def snack_bar(m):
    rng = np.random.default_rng(7)
    X, z0, z1, H = 1.22, 0.42, 1.52, 0.5
    slab(m, 'paving', -1.62, 1.62, 0.2, 2.28, 0.056, 0.22, side='kerb')
    b = 0.05
    P.walls(m, 'white', -X, X, z0, z1, 0, H)
    P.ring(m, 'base', -X, X, z0, z1, 0, b + 0.05, 0.015)
    # Glass all along the front and the corner, a white pier at the other end with the door.
    P.shopfront(m, rng, 'Z', z1, -0.62, X - 0.03, H - 0.07, 8, frame='trim', base='red', lit=1.0, y0=b)
    P.shopfront(m, rng, 'X', X, z0 + 0.3, z1 - 0.03, H - 0.07, 4, frame='trim', base='red', lit=1.0, y0=b)
    P.wbox(m, 'trim', 'Z', z1, -1.05, -0.75, b, 0.38, 0.02)
    P.pane(m, 'frame', 'Z', z1, -1.02, -0.78, b, 0.36, 0.022)
    for a0, a1 in ((-1.01, -0.906), (-0.894, -0.79)):
        P.pane(m, 'window', 'Z', z1, a0, a1, b + 0.03, 0.35, 0.026)
    P.service_door(m, 'x', -X, 0.8)
    P.service_door(m, 'z', z0, -0.6, w=0.3, roll=True)
    P.window_row(m, rng, 'z', z0, -0.2, 1.1, 0.24, 4, 0.18, 0.13, lit=1.0)
    # A thin roof reaching far over the terrace, on slim posts, red along its edge.
    e, zf = 0.14, z1 + 0.4
    m.box('white', (-X - e, H, z0 - 0.08), (X + e, H + 0.05, zf))
    m.box('red', (-X - e - 0.012, H + 0.05, z0 - 0.092), (X + e + 0.012, H + 0.1, zf + 0.012))
    m.box('roof', (-X - e + 0.05, H + 0.1, z0 - 0.03), (X + e - 0.05, H + 0.104, zf - 0.05), 'Y')
    P.posts(m, np.linspace(-X - 0.04, X + 0.04, 5), zf - 0.05, H, 'trim', 0.03)
    y = H + 0.1
    # The projection booth on the roof, its ports to the screen.
    P.walls(m, 'white', -0.4, 0.4, 0.46, 0.96, y, y + 0.32)
    m.box('red', (-0.45, y + 0.32, 0.41), (0.45, y + 0.37, 1.01))
    m.box('roof', (-0.41, y + 0.37, 0.45), (0.41, y + 0.373, 0.97), 'Y')
    for x in (-0.18, 0.18):
        P.wbox(m, 'frame', 'z', 0.46, x - 0.07, x + 0.07, y + 0.13, y + 0.25, 0.02)
        P.pane(m, 'window', 'z', 0.46, x - 0.05, x + 0.05, y + 0.15, y + 0.23, 0.024)
    P.window_row(m, rng, 'Z', 0.96, -0.36, 0.36, y + 0.12, 3, 0.15, 0.12, lit=1.0, panes=1)
    P.window(m, rng, 'X', 0.4, 0.71, y + 0.12, 0.2, 0.12, lit=1.0)
    P.ac_unit(m, 0.88, 0.72, y, 0.3, 0.24, 0.12)
    P.vent(m, -0.72, 0.62, y)
    P.vent(m, -0.9, 0.62, y, h=0.15)
    P.duct(m, -1.1, -0.62, 0.98, y)
    # Its name along the front of the roof.
    cap = 0.19
    w = V.word_width('SNACK BAR') * cap if ' ' in V.GLYPHS else 1.3
    zs = zf - 0.13
    convex(m, 'white', rounded(-w / 2 - 0.17, w / 2 + 0.17, y + 0.05, y + 0.41, 0.18), zs - 0.06, zs + 0.02)
    convex(m, 'red', rounded(-w / 2 - 0.135, w / 2 + 0.135, y + 0.085, y + 0.375, 0.145), zs - 0.03, zs + 0.035)
    letters(m, 'letters', 'SNACK BAR', 0, y + 0.23, zs + 0.039, cap)
    for x in (-w / 2, w / 2):
        m.box('steel', (x - 0.02, y, zs - 0.045), (x + 0.02, y + 0.08, zs - 0.005), 'xXzZ')
    # Tables with parasols on the terrace.
    for i, x in enumerate((-1.3, -0.5, 0.5, 1.3)):
        z = 2.08
        P.table(m, x, z, 0.056, r=0.075)
        P.parasol(m, x, z, 0.056, mat='red' if i % 2 else 'white', r=0.17, h=0.27)
        for dx in (-0.13, 0.13):
            m.box('wood', (x + dx - 0.03, 0.056, z - 0.03), (x + dx + 0.03, 0.1, z + 0.03), 'xXYzZ')


V.GLYPHS[' '] = []
_strokes = V.glyph_strokes
V.glyph_strokes = lambda c: ([], 0.3) if c == ' ' else _strokes(c)


# --- the gate and the road sign --------------------------------------------------------------------

def gate(m):
    z0, z1, y = 3.92, 4.4, 0.66
    # The booth on its island between the two lanes.
    slab(m, 'paving', -0.19, 0.19, 3.72, 4.5, 0.07, 0.17, side='kerb')
    P.walls(m, 'white', -0.13, 0.13, 3.98, 4.3, 0.06, 0.5)
    P.ring(m, 'red', -0.13, 0.13, 3.98, 4.3, 0.06, 0.16, 0.012)
    m.box('white', (-0.17, 0.5, 3.94), (0.17, 0.535, 4.34))
    for f, at, c, h in (('Z', 4.3, 0, 0.09), ('X', 0.13, 4.14, 0.12), ('x', -0.13, 4.14, 0.12), ('z', 3.98, 0, 0.09)):
        P.wbox(m, 'trim', f, at, c - h - 0.015, c + h + 0.015, 0.215, 0.45, 0.012)
        P.pane(m, 'window', f, at, c - h, c + h, 0.23, 0.435, 0.016)
    # The roof over both lanes.
    for x in (-1.12, 1.12):
        slab(m, 'paving', x - 0.08, x + 0.08, z0 + 0.02, z1 - 0.02, 0.07, 0.07, side='kerb')
        for z in (z0 + 0.09, z1 - 0.09):
            m.box('trim', (x - 0.025, 0.06, z - 0.025), (x + 0.025, y, z + 0.025), 'xXzZ')
    m.box('white', (-1.3, y, z0), (1.3, y + 0.05, z1))
    m.box('red', (-1.312, y + 0.05, z0 - 0.012), (1.312, y + 0.2, z1 + 0.012))
    m.box('white', (-1.3, y + 0.2, z0), (1.3, y + 0.225, z1))
    m.box('roof', (-1.25, y + 0.225, z0 + 0.05), (1.25, y + 0.228, z1 - 0.05), 'Y')
    letters(m, 'letters', 'TICKETS', 0, y + 0.125, z1 + 0.016, 0.1)
    # The barriers, up.
    for s in (-1, 1):
        m.box('red', (s * 0.27 - 0.03, 0.04, 3.76), (s * 0.27 + 0.03, 0.2, 3.82), 'xXYzZ')
        a = np.array([s * 0.27, 0.18, 3.79])
        d = np.array([s * np.cos(1.0), np.sin(1.0), 0.0])
        for k in range(5):
            P.beam(m, 'red' if k % 2 else 'white', a + d * 0.11 * k, a + d * 0.11 * (k + 1), 0.024)


def road_sign(m):
    """The tall sign by the street, an arrow to the way in."""
    x, z = -3.45, 4.35
    slab(m, 'paving', x - 0.62, x + 0.62, z - 0.2, z + 0.2, 0.06, 0.15, side='kerb')
    for dx in (-0.42, 0.42):
        m.box('white', (x + dx - 0.05, 0, z - 0.05), (x + dx + 0.05, 1.95, z + 0.05))
        m.box('red', (x + dx - 0.06, 1.95, z - 0.06), (x + dx + 0.06, 2.0, z + 0.06))
    # The arrow: a yellow edge, a red board, the name.
    y0, y1 = 1.32, 1.8
    def arrow(g):
        return [(x - 0.86 - g, y0 - g), (x + 0.8, y0 - g), (x + 1.12 + 1.5 * g, (y0 + y1) / 2), (x + 0.8, y1 + g), (x - 0.86 - g, y1 + g)]
    convex(m, 'yellow', arrow(0.04), z - 0.05, z + 0.075)
    convex(m, 'red', arrow(0.0), z - 0.02, z + 0.085)
    letters(m, 'letters', 'DRIVE-IN', x - 0.02, (y0 + y1) / 2, z + 0.089, 0.235)
    # What is on tonight.
    m.box('steel', (x - 0.66, 0.68, z - 0.04), (x + 0.66, 1.22, z + 0.06))
    P.pane(m, 'window', 'Z', z + 0.06, x - 0.62, x + 0.62, 0.72, 1.18, 0.004)
    letters(m, 'red', 'TONIGHT', x, 1.075, z + 0.068, 0.11)
    letters(m, 'frame', 'SUNSET ROAD', x, 0.865, z + 0.068, 0.12, 0.15)


V.GLYPHS['H'] = [[('M', 0, 0), ('L', 0, 1)], [('M', 0.6, 0), ('L', 0.6, 1)], [('M', 0, 0.5), ('L', 0.6, 0.5)]]


# --- the grass round the field -----------------------------------------------------------------------

def playground(m):
    """Swings and a slide on sand under the screen, as the old drive-ins had."""
    slab(m, 'sand', -1.75, 1.75, -4.22, -3.52, 0.02, 0.3)
    xa, xb, z, h = -1.45, -0.35, -3.9, 0.46
    for x in (xa, xb):
        for s in (-1, 1):
            P.beam(m, 'red', (x, 0, z + s * 0.17), (x, h, z), 0.028)
    P.beam(m, 'red', (xa - 0.03, h, z), (xb + 0.03, h, z), 0.03)
    for i, x in enumerate((-1.2, -0.9, -0.6)):
        sway = (0.07, -0.05, 0.02)[i]
        for dx in (-0.045, 0.045):
            P.beam(m, 'steel', (x + dx, h, z), (x + dx, 0.13, z + sway), 0.009)
        m.box('blue', (x - 0.06, 0.115, z + sway - 0.03), (x + 0.06, 0.135, z + sway + 0.03))
    # The slide: a ladder, a platform, the chute.
    x, zt = 0.55, -3.88
    for dz in (-0.07, 0.07):
        P.beam(m, 'steel', (x - 0.17, 0, zt + dz), (x, 0.42, zt + dz), 0.022)
        P.beam(m, 'steel', (x + 0.13, 0, zt + dz), (x + 0.13, 0.42, zt + dz), 0.022)
        P.beam(m, 'red', (x, 0.42, zt + dz), (x, 0.56, zt + dz), 0.018)
        P.beam(m, 'red', (x, 0.56, zt + dz), (x + 0.15, 0.56, zt + dz), 0.018)
    for k in range(1, 5):
        P.beam(m, 'steel', (x - 0.17 + 0.17 * k / 5, 0.42 * k / 5, zt - 0.07), (x - 0.17 + 0.17 * k / 5, 0.42 * k / 5, zt + 0.07), 0.016)
    m.box('blue', (x, 0.41, zt - 0.08), (x + 0.15, 0.435, zt + 0.08))
    P.quad(m, 'yellow', [(x + 0.15, 0.43, zt - 0.075), (x + 0.15, 0.43, zt + 0.075), (x + 0.72, 0.06, zt + 0.075), (x + 0.72, 0.06, zt - 0.075)],
           np.array([0.37, 0.57, 0]) / np.hypot(0.37, 0.57))
    for dz in (-0.08, 0.08):
        P.beam(m, 'red', (x + 0.15, 0.445, zt + dz), (x + 0.74, 0.07, zt + dz), 0.026)


def fence(m):
    """A low white rail round the lot, from one end of the screen to the other."""
    X, Z, back = 5.4, 4.86, -4.55
    runs = [((-X, back), (-X, Z)), ((X, back), (X, Z)), ((-X, Z), (-1.42, Z)), ((1.42, Z), (X, Z)),
            ((-X, back), (-3.05, back)), ((3.05, back), (X, back))]
    for (ax, az), (bx, bz) in runs:
        L = np.hypot(bx - ax, bz - az)
        n = int(round(L / 0.55))
        for i in range(n + 1):
            px, pz = ax + (bx - ax) * i / n, az + (bz - az) * i / n
            m.box('white', (px - 0.022, 0, pz - 0.022), (px + 0.022, 0.2, pz + 0.022), 'xXYzZ')
        for y in (0.09, 0.165):
            P.beam(m, 'white', (ax, y, az), (bx, y, bz), 0.02)


# --- the film -----------------------------------------------------------------------------------------

def film(path, w=1024, h=448, s=3):
    """A still of a road film: a convertible on a desert road, driving into the sunset."""
    W, H = w * s, h * s
    im = Image.new('RGB', (W, H))
    d = ImageDraw.Draw(im)
    hz = int(H * 0.60)
    stops = [(0.0, (43, 39, 92)), (0.34, (133, 62, 122)), (0.66, (232, 104, 98)), (0.88, (250, 168, 96)), (1.0, (255, 206, 128))]
    for y in range(hz + 1):
        t = y / hz
        for (t0, c0), (t1, c1) in zip(stops, stops[1:]):
            if t <= t1:
                u = (t - t0) / (t1 - t0)
                d.line((0, y, W, y), fill=tuple(int(a + (b - a) * u) for a, b in zip(c0, c1)))
                break
    cx = int(W * 0.5)
    glow = Image.new('L', (W, H), 0)
    R = int(H * 0.27)
    ImageDraw.Draw(glow).ellipse((cx - R * 1.7, hz - R * 2.1, cx + R * 1.7, hz + R * 1.3), fill=120)
    im.paste(Image.new('RGB', (W, H), (255, 214, 140)), mask=glow.filter(ImageFilter.GaussianBlur(R * 0.35)))
    d = ImageDraw.Draw(im)
    d.ellipse((cx - R, hz - int(R * 1.45), cx + R, hz + int(R * 0.55)), fill=(255, 238, 178))
    for fx, fy, fw in ((0.14, 0.2, 0.17), (0.24, 0.245, 0.12), (0.76, 0.14, 0.18), (0.68, 0.185, 0.1), (0.9, 0.3, 0.12)):
        r = H * 0.012
        d.rounded_rectangle((W * fx - W * fw / 2, H * fy - r, W * fx + W * fw / 2, H * fy + r), r, fill=(240, 134, 122))
    def poly(pts, c):
        d.polygon([(W * x, H * y) for x, y in pts], fill=c)
    # Far and near mesas.
    poly([(0, .60), (0, .47), (.05, .465), (.07, .41), (.17, .405), (.19, .47), (.24, .50), (.28, .60)], (150, 66, 104))
    poly([(1, .60), (1, .43), (.95, .425), (.93, .36), (.84, .365), (.82, .45), (.77, .47), (.73, .60)], (150, 66, 104))
    poly([(0, .61), (0, .54), (.10, .53), (.13, .49), (.20, .495), (.23, .56), (.34, .61)], (104, 44, 86))
    poly([(1, .61), (1, .53), (.90, .52), (.88, .485), (.80, .49), (.77, .56), (.66, .61)], (104, 44, 86))
    # The desert and the road.
    for y in range(hz, H):
        t = (y - hz) / (H - hz)
        d.line((0, y, W, y), fill=(int(196 - 104 * t), int(92 - 48 * t), int(84 - 20 * t)))
    poly([(.488, .60), (.512, .60), (.86, 1.0), (.14, 1.0)], (62, 40, 74))
    for x0, x1, a0, a1 in ((.488, .4905, .14, .165), (.5095, .512, .835, .86)):
        poly([(x0, .60), (x1, .60), (a1, 1.0), (a0, 1.0)], (246, 190, 140))
    for a, b in ((.62, .635), (.655, .68), (.71, .75), (.79, .855), (.91, 1.0)):
        wa, wb = (a - .6) * .03, (b - .6) * .03
        poly([(.5 - wa, a), (.5 + wa, a), (.5 + wb, b), (.5 - wb, b)], (255, 220, 150))
    # Cactuses beside the road.
    for x, y, k in ((.115, .88, 1.0), (.27, .70, .42), (.905, .84, .85), (.71, .69, .38)):
        c, r = (44, 26, 60), H * .021 * k
        def bar(x0, y0, x1, y1):
            d.line((W * x0, H * y0, W * x1, H * y1), fill=c, width=int(2 * r))
            for px, py in ((x0, y0), (x1, y1)):
                d.ellipse((W * px - r, H * py - r, W * px + r, H * py + r), fill=c)
        bar(x, y, x, y - .36 * k)
        bar(x, y - .13 * k, x - .034 * k, y - .13 * k); bar(x - .034 * k, y - .13 * k, x - .034 * k, y - .25 * k)
        bar(x, y - .17 * k, x + .032 * k, y - .17 * k); bar(x + .032 * k, y - .17 * k, x + .032 * k, y - .28 * k)
    # The convertible from behind, two heads against the sun.
    q = lambda x: W * (.585 + x)
    ink, body, lip = (34, 20, 48), (206, 48, 58), (238, 104, 96)
    top = H * .745
    d.ellipse((q(-.125), H * .905, q(.125), H * .955), fill=(40, 24, 52))
    for x in (-.098, .066):
        d.rounded_rectangle((q(x), H * .85, q(x + .032), H * .94), W * .006, fill=ink)
    d.rounded_rectangle((q(-.082), H * .655, q(.082), H * .80), W * .012, fill=ink)          # windscreen frame
    d.rounded_rectangle((q(-.075), H * .672, q(.075), H * .80), W * .009, fill=(250, 190, 128))
    for x, hair in ((-.040, (58, 30, 50)), (.040, (120, 52, 48))):
        d.ellipse((q(x) - W * .0165, H * .672, q(x) + W * .0165, H * .756), fill=hair)
        d.rounded_rectangle((q(x) - W * .028, H * .748, q(x) + W * .028, H * .85), W * .012, fill=ink)
    d.polygon([(q(-.112), H * .80), (q(-.12), H * .738), (q(-.098), H * .775), (q(.098), H * .775), (q(.12), H * .738), (q(.112), H * .80)], fill=body)
    d.rounded_rectangle((q(-.114), H * .775, q(.114), H * .892), W * .012, fill=body)
    d.rounded_rectangle((q(-.106), H * .785, q(.106), H * .797), W * .003, fill=lip)
    for x in (-.092, .092):
        d.ellipse((q(x) - W * .0125, H * .812, q(x) + W * .0125, H * .866), fill=(255, 226, 150))
    d.rounded_rectangle((q(-.118), H * .872, q(.118), H * .898), W * .005, fill=(232, 220, 226))
    d.rounded_rectangle((q(-.024), H * .826, q(.024), H * .862), W * .003, fill=(250, 240, 220))
    im.resize((w, h), Image.LANCZOS).save(path, optimize=True)


if __name__ == '__main__':
    m = V.Model('drive_in')
    for part in (field, screen, snack_bar, gate, road_sign, playground, fence):
        part(m)
    V.write_pack([m], os.path.join(V.CUR, 'drive_in.glb'), 'drive_in_pack', {k: v for k, v in MATERIALS.items() if k in m.parts})
    film(os.path.join(V.ROOT, 'textures', 'drive_in_film.png'))
    lo, hi = m.size()
    print('drive_in  min %s  max %s  %d triangles' % (np.round(lo, 2), np.round(hi, 2), sum(len(np.concatenate(p)) for p, _ in m.parts.values())))
    for i in range(len(ROWS)):
        print('row %d: %d bays' % (i, len(bays(i)[0])))
