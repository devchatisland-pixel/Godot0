"""Architecture parts for the buildings of Las Vegas (tools/make_vegas_buildings.py): what the
Kenney kits have and plain boxes lack. Thick parapets round a recessed roof, ledges between the
storeys, piers, framed windows with sills, shop fronts, porticos, balconies, awnings, roof units.

Every part takes the Model it draws into. Walls are named like the sides of Model.box: 'z' the -Z
front, 'Z' the back, 'x' / 'X' the side walls; `at` is where the wall stands on its axis, `a` runs
along it (x for the front and the back, z for the sides), `d` is how far a part comes out of it.
Details are chunky on purpose: at the closest zoom 0.01 is one pixel.
"""
import numpy as np

PLANES = {'z': ((-1, 0, 0), (0, 1, 0)), 'Z': ((1, 0, 0), (0, 1, 0)),
          'x': ((0, 0, 1), (0, 1, 0)), 'X': ((0, 0, -1), (0, 1, 0))}
OPPOSITE = {'z': 'Z', 'Z': 'z', 'x': 'X', 'X': 'x'}


# --- shapes -------------------------------------------------------------------------------------

def quad(m, mat, pts, n):
    """A quad with one normal (or one per corner), its corners in order round it either way."""
    p = np.asarray(pts, float)
    n = np.broadcast_to(np.asarray(n, float), (4, 3))
    if np.dot(np.cross(p[1] - p[0], p[2] - p[0]) + np.cross(p[2] - p[0], p[3] - p[0]), n.mean(0)) < 0:
        p, n = p[::-1], n[::-1]
    for t in ((0, 1, 2), (0, 2, 3)):
        a, b, c = p[list(t)]
        if np.linalg.norm(np.cross(b - a, c - a)) > 1e-10:
            m.tris(mat, [a, b, c], n[list(t)])


def lathe(m, mat, cx, cz, profile, seg=10):
    """A profile of (radius, y) points turned round the vertical at (cx, cz), smooth round it."""
    t = np.linspace(0, 2 * np.pi, seg + 1)
    ring = np.stack([np.cos(t), np.sin(t)], 1)
    for (r0, y0), (r1, y1) in zip(profile, profile[1:]):
        k = np.array([y1 - y0, r0 - r1])
        k = k / np.linalg.norm(k)
        for (ca, sa), (cb, sb) in zip(ring, ring[1:]):
            pts = [(cx + r0 * ca, y0, cz + r0 * sa), (cx + r0 * cb, y0, cz + r0 * sb),
                   (cx + r1 * cb, y1, cz + r1 * sb), (cx + r1 * ca, y1, cz + r1 * sa)]
            na, nb = (ca * k[0], k[1], sa * k[0]), (cb * k[0], k[1], sb * k[0])
            quad(m, mat, pts, [na, nb, nb, na])


def dome_profile(r, y, h, n=4):
    a = np.linspace(0, np.pi / 2, n + 1)
    return [(r * np.cos(t), y + h * np.sin(t)) for t in a]


def beam(m, mat, p, q, w):
    """A square bar of width w from p to q."""
    p, q = np.asarray(p, float), np.asarray(q, float)
    d = (q - p) / np.linalg.norm(q - p)
    u = np.cross(d, (0, 1, 0) if abs(d[1]) < 0.9 else (1, 0, 0))
    u /= np.linalg.norm(u)
    v = np.cross(d, u)
    c = [(u + v) * w / 2, (v - u) * w / 2, (-u - v) * w / 2, (u - v) * w / 2]
    for a, b in zip(c, c[1:] + c[:1]):
        quad(m, mat, [p + a, p + b, q + b, q + a], (a + b) / np.linalg.norm(a + b))


def wbox(m, mat, face, at, a0, a1, y0, y1, d1, d0=0.0):
    """A box on a wall, from d0 to d1 out of it; the side against the wall is left out."""
    s = -1.0 if face in 'zx' else 1.0
    p0, p1 = sorted((at + s * d0, at + s * d1))
    lo, hi = ((a0, y0, p0), (a1, y1, p1)) if face in 'zZ' else ((p0, y0, a0), (p1, y1, a1))
    m.box(mat, lo, hi, 'xXyYzZ'.replace(OPPOSITE[face], ''))


def pane(m, mat, face, at, a0, a1, y0, y1, d):
    """A flat panel on a wall."""
    p = at + (-d if face in 'zx' else d)
    lo, hi = ((a0, y0, p), (a1, y1, p)) if face in 'zZ' else ((p, y0, a0), (p, y1, a1))
    m.box(mat, lo, hi, face)


def on_wall(m, mat, tris2d, face, at, a, y, d):
    """Flat 2D triangles laid on a wall, their origin at (a, y)."""
    p = at + (-d if face in 'zx' else d)
    m.flat(mat, tris2d, (a, y, p) if face in 'zZ' else (p, y, a), *PLANES[face])


def ring(m, mat, x0, x1, z0, z1, y0, y1, d, under=False):
    """A ledge all round a block, coming out of it by d."""
    m.box(mat, (x0 - d, y0, z0 - d), (x1 + d, y1, z1 + d), 'xXYzZ' + ('y' if under else ''))


def walls(m, mat, x0, x1, z0, z1, y0, y1, top=False):
    m.box(mat, (x0, y0, z0), (x1, y1, z1), 'xXzZ' + ('Y' if top else ''))


# --- windows and doors ----------------------------------------------------------------------------

def glass(rng, lit):
    if rng.random() >= lit:
        return 'glass'
    return 'window' if rng.random() < 0.75 else 'window_cool'


def facade(m, rng, face, at, a0, a1, y0, y1, bays, floors, pier_mat, band_mat, lit=0.6, panes=2,
           pier=0.05, band=0.07, d=0.035, ends=True):
    """A wall of windows set back between piers and floor bands."""
    pane(m, 'frame', face, at, a0, a1, y0, y1, 0.004)
    bw, fh = (a1 - a0) / bays, (y1 - y0) / floors
    for r in range(floors):
        b = y0 + r * fh
        wbox(m, band_mat, face, at, a0, a1, b, b + band, d + 0.008)
        for c in range(bays):
            o0, o1 = a0 + c * bw + pier / 2 + 0.01, a0 + (c + 1) * bw - pier / 2 - 0.01
            w = (o1 - o0) / panes
            mat = glass(rng, lit)
            for k in range(panes):
                pane(m, mat, face, at, o0 + k * w + 0.006, o0 + (k + 1) * w - 0.006, b + band + 0.014, b + fh - 0.014, 0.009)
    for c in range(bays + 1):
        if ends or 0 < c < bays:
            a = a0 + c * bw
            wbox(m, pier_mat, face, at, max(a - pier / 2, a0 - pier / 2), a + pier / 2, y0, y1, d)


def window(m, rng, face, at, a, y0, w, h, lit=0.6, frame='trim', sill='trim', panes=2, arch=False, hood=None):
    """One framed window: a raised frame, its panes, a sill; `arch` gives it a round top."""
    f = 0.022
    mat = glass(rng, lit)
    if arch:
        r = w / 2
        t = np.linspace(0, np.pi, 9)
        for rr, mt, d in ((r + f, frame, 0.014), (r, mat, 0.02)):
            arc = [np.array([rr * np.cos(k), rr * np.sin(k)]) for k in t]
            on_wall(m, mt, [(np.zeros(2), p, q) for p, q in zip(arc, arc[1:])], face, at, a, y0 + h, d)
    wbox(m, frame, face, at, a - w / 2 - f, a + w / 2 + f, y0 - f, y0 + h + (0 if arch else f), 0.014)
    pw = w / panes
    for k in range(panes):
        pane(m, mat, face, at, a - w / 2 + k * pw + (0.005 if k else 0), a - w / 2 + (k + 1) * pw - (0.005 if k < panes - 1 else 0),
             y0, y0 + h, 0.02)
    if sill:
        wbox(m, sill, face, at, a - w / 2 - 0.035, a + w / 2 + 0.035, y0 - f - 0.022, y0 - f, 0.04)
    if hood:
        wbox(m, hood, face, at, a - w / 2 - 0.035, a + w / 2 + 0.035, y0 + h + f, y0 + h + f + 0.026, 0.045)


def window_row(m, rng, face, at, a0, a1, y0, n, w, h, **kw):
    for i in range(n):
        window(m, rng, face, at, a0 + (a1 - a0) * (i + 0.5) / n, y0, w, h, **kw)


def shopfront(m, rng, face, at, a0, a1, y1, n, frame='gold', base='base', lit=0.8, y0=0.0):
    """Big ground-floor panes over a low plinth, between mullions, a header above them."""
    pane(m, 'frame', face, at, a0, a1, y0, y1, 0.004)
    wbox(m, base, face, at, a0, a1, y0, y0 + 0.06, 0.03)
    wbox(m, frame, face, at, a0, a1, y1 - 0.035, y1, 0.03)
    w = (a1 - a0) / n
    for i in range(n):
        pane(m, glass(rng, lit), face, at, a0 + i * w + 0.02, a0 + (i + 1) * w - 0.02, y0 + 0.075, y1 - 0.05, 0.009)
    for i in range(n + 1):
        a = a0 + i * w
        wbox(m, frame, face, at, a - 0.012, a + 0.012, y0 + 0.06, y1 - 0.035, 0.024)


def entrance(m, cx, z, w, h, leaf='window', frame='gold', surround='trim', carpet='red', reach=0.0, d=0.05):
    """The way in on the front: a deep surround, two door leaves under a lit transom, a step, a
    carpet running out by `reach`."""
    wbox(m, surround, 'z', z, cx - w / 2 - 0.05, cx + w / 2 + 0.05, 0, h + 0.05, d)
    zz = z - d
    pane(m, 'frame', 'z', zz, cx - w / 2, cx + w / 2, 0, h, 0.003)
    for s in (-1, 1):
        a0, a1 = sorted((cx + s * 0.008, cx + s * (w / 2 - 0.012)))
        pane(m, leaf, 'z', zz, a0, a1, 0.035, h * 0.76, 0.007)
        pane(m, leaf, 'z', zz, a0, a1, h * 0.76 + 0.02, h - 0.014, 0.007)
        wbox(m, frame, 'z', zz, cx + s * 0.03 - 0.007, cx + s * 0.03 + 0.007, h * 0.3, h * 0.52, 0.018)
    if reach > 0:
        m.box('base', (cx - w / 2 - 0.06, 0, z - d - 0.06), (cx + w / 2 + 0.06, 0.03, z - d), 'xXYz')
        if carpet:
            m.box(carpet, (cx - w / 2 + 0.02, 0, z - reach), (cx + w / 2 - 0.02, 0.036, z - d), 'xXYz')


def service_door(m, face, at, a, w=0.16, h=0.27, mat='steel', roll=False):
    """A back door, or a roller shutter with its slats."""
    wbox(m, 'frame', face, at, a - w / 2 - 0.02, a + w / 2 + 0.02, 0, h + 0.02, 0.014)
    pane(m, mat, face, at, a - w / 2, a + w / 2, 0.01, h, 0.02)
    if roll:
        for y in np.arange(0.05, h - 0.02, 0.05):
            wbox(m, mat, face, at, a - w / 2, a + w / 2, y, y + 0.014, 0.032)
    else:
        wbox(m, 'trim', face, at, a - w / 2 - 0.05, a + w / 2 + 0.05, h + 0.04, h + 0.06, 0.055)


def awning(m, mats, face, at, a0, a1, y, drop, depth, n):
    """A sloped fabric awning in stripes of `mats`, with its hanging edge."""
    s = -1.0 if face in 'zx' else 1.0
    def p(a, yy, d):
        return (a, yy, at + s * d) if face in 'zZ' else (at + s * d, yy, a)
    out = np.array(p(0, 0, 1)) - np.array(p(0, 0, 0))
    slope = np.array(out) * drop + np.array([0, depth, 0])
    slope = slope / np.linalg.norm(slope)
    w = (a1 - a0) / n
    for i in range(n):
        mat, b0, b1 = mats[i % len(mats)], a0 + i * w, a0 + (i + 1) * w
        quad(m, mat, [p(b0, y, 0), p(b1, y, 0), p(b1, y - drop, depth), p(b0, y - drop, depth)], slope)
        quad(m, mat, [p(b0, y - drop, depth), p(b1, y - drop, depth), p(b1, y - drop - 0.035, depth), p(b0, y - drop - 0.035, depth)], out)
    along = np.array(p(1, 0, 0)) - np.array(p(0, 0, 0))
    for a, sign in ((a0, -1), (a1, 1)):
        tri = np.array([p(a, y, 0), p(a, y - drop, depth), p(a, y - drop, 0)], float)
        n_ = along * sign
        if np.dot(np.cross(tri[1] - tri[0], tri[2] - tri[0]), n_) < 0:
            tri = tri[::-1]
        m.tris(mats[0], tri, [n_] * 3)


def balcony(m, face, at, a, y, w, depth=0.1, slab='trim', rail='glass'):
    wbox(m, slab, face, at, a - w / 2, a + w / 2, y, y + 0.025, depth)
    wbox(m, rail, face, at, a - w / 2 + 0.01, a + w / 2 - 0.01, y + 0.025, y + 0.085, depth - 0.012, depth - 0.03)


def columns(m, xs, z, y0, y1, r=0.035, mat='trim', seg=8):
    """Round columns with a square foot and head."""
    for x in xs:
        m.box(mat, (x - r * 1.45, y0, z - r * 1.45), (x + r * 1.45, y0 + 0.03, z + r * 1.45), 'xXYzZ')
        m.box(mat, (x - r * 1.45, y1 - 0.03, z - r * 1.45), (x + r * 1.45, y1, z + r * 1.45), 'xXyzZ')
        lathe(m, mat, x, z, [(r, y0 + 0.03), (r * 0.85, y1 - 0.03)], seg)


def posts(m, xs, z, y1, mat='gold', w=0.028):
    for x in xs:
        m.box(mat, (x - w / 2, 0, z - w / 2), (x + w / 2, y1, z + w / 2), 'xXzZ')


def dentils(m, mat, face, at, a0, a1, y, pitch=0.09, w=0.04, h=0.035, d=0.045):
    n = int(round((a1 - a0) / pitch))
    for i in range(n):
        a = a0 + (a1 - a0) * (i + 0.5) / n
        wbox(m, mat, face, at, a - w / 2, a + w / 2, y, y + h, d)


def wall_lamp(m, face, at, a, y, mat='bulb'):
    wbox(m, 'frame', face, at, a - 0.012, a + 0.012, y - 0.045, y, 0.03)
    wbox(m, mat, face, at, a - 0.018, a + 0.018, y, y + 0.04, 0.036)


# --- roofs ----------------------------------------------------------------------------------------

def parapet(m, x0, x1, z0, z1, y, h=0.07, t=0.05, wall='trim', cap='trim', roof='roof', over=0.02, cap_h=0.03):
    """The roof: a recessed deck at y inside a low wall, capped by an overhanging coping."""
    m.box(roof, (x0 + t, y, z0 + t), (x1 - t, y + 0.004, z1 - t), 'Y')
    for a, b, inner in (((x0, z0), (x1, z0 + t), 'Z'), ((x0, z1 - t), (x1, z1), 'z'),
                        ((x0, z0 + t), (x0 + t, z1 - t), 'X'), ((x1 - t, z0 + t), (x1, z1 - t), 'x')):
        m.box(wall, (a[0], y, a[1]), (b[0], y + h, b[1]), inner + OPPOSITE[inner])
    X0, X1, Z0, Z1, T = x0 - over, x1 + over, z0 - over, z1 + over, t + over + 0.008
    for x, X, z, Z, f in ((X0, X1, Z0, Z0 + T, 'xXyYzZ'), (X0, X1, Z1 - T, Z1, 'xXyYzZ'),
                          (X0, X0 + T, Z0 + T, Z1 - T, 'xXyY'), (X1 - T, X1, Z0 + T, Z1 - T, 'xXyY')):
        m.box(cap, (x, y + h, z), (X, y + h + cap_h, Z), f)
    return y + h + cap_h


def ac_unit(m, x, z, y, w=0.2, d=0.16, h=0.1):
    """An air conditioner on its feet: grilles on the sides, a round fan on top."""
    m.box('base', (x - w / 2 + 0.015, y, z - d / 2 + 0.015), (x + w / 2 - 0.015, y + 0.02, z + d / 2 - 0.015), 'xXzZ')
    m.box('hvac', (x - w / 2, y + 0.02, z - d / 2), (x + w / 2, y + 0.02 + h, z + d / 2), 'xXYzZ')
    for f, at, c, half in (('Z', z + d / 2, x, w / 2), ('X', x + w / 2, z, d / 2)):
        pane(m, 'frame', f, at, c - half + 0.02, c + half - 0.02, y + 0.04, y + h, 0.003)
    r = min(w, d) * 0.36
    t = np.linspace(0, 2 * np.pi, 11)
    for rr, mat, dy in ((r, 'frame', 0.003), (r * 0.35, 'hvac', 0.006)):
        arc = [np.array([rr * np.cos(k), rr * np.sin(k)]) for k in t]
        m.flat(mat, [(np.zeros(2), p, q) for p, q in zip(arc, arc[1:])], (x, y + 0.02 + h + dy, z), (1, 0, 0), (0, 0, -1))


def vent(m, x, z, y, h=0.11, r=0.028):
    lathe(m, 'hvac', x, z, [(r, y), (r, y + h), (r * 1.7, y + h), (r * 1.7, y + h + 0.025), (0, y + h + 0.045)], 7)


def duct(m, x0, x1, z, y, w=0.07, h=0.07):
    """A run of duct along x, turned down into the roof at its end, with its joints."""
    m.box('hvac', (x0, y + 0.03, z - w / 2), (x1, y + 0.03 + h, z + w / 2), 'xXYzZ')
    m.box('hvac', (x1, y, z - w / 2), (x1 + w, y + 0.03 + h, z + w / 2), 'XYzZ')
    for x in np.linspace(x0 + 0.05, x1 - 0.02, max(2, int((x1 - x0) / 0.16))):
        m.box('steel', (x - 0.008, y + 0.024, z - w / 2 - 0.007), (x + 0.008, y + 0.037 + h, z + w / 2 + 0.007), 'xXYzZ')


def bulkhead(m, x, z, y, w=0.3, d=0.26, h=0.24, wall='trim', cap='base'):
    """The top of the stairs: a small room on the roof with its door."""
    walls(m, wall, x - w / 2, x + w / 2, z - d / 2, z + d / 2, y, y + h)
    m.box(cap, (x - w / 2 - 0.02, y + h, z - d / 2 - 0.02), (x + w / 2 + 0.02, y + h + 0.03, z + d / 2 + 0.02))
    m.box('roof', (x - w / 2 + 0.025, y + h + 0.03, z - d / 2 + 0.025), (x + w / 2 - 0.025, y + h + 0.033, z + d / 2 - 0.025), 'Y')
    wbox(m, 'frame', 'Z', z + d / 2, x - 0.055, x + 0.055, y, y + 0.17, 0.01)
    pane(m, 'steel', 'Z', z + d / 2, x - 0.04, x + 0.04, y, y + 0.155, 0.014)
    pane(m, 'frame', 'X', x + w / 2, z - 0.06, z + 0.06, y + h - 0.09, y + h - 0.03, 0.006)


def skylight(m, x0, x1, z0, z1, y, h=0.1, n=4, mat='window'):
    """A glazed gable over a hall, lit from below, with its glazing bars."""
    zc = (z0 + z1) / 2
    m.box('trim', (x0 - 0.02, y, z0 - 0.02), (x1 + 0.02, y + 0.03, z1 + 0.02), 'xXYzZ')
    b = y + 0.03
    for z in (z0, z1):
        n_ = np.array([0, abs(zc - z0), h * (1 if z == z1 else -1)], float)
        n_ /= np.linalg.norm(n_)
        quad(m, mat, [(x0, b, z), (x1, b, z), (x1, b + h, zc), (x0, b + h, zc)], n_)
        for i in range(n + 1):
            x = x0 + (x1 - x0) * i / n
            beam(m, 'trim', (x, b, z), (x, b + h, zc), 0.018)
    for x, s in ((x0, -1), (x1, 1)):
        p = [(x, b, z0), (x, b, z1), (x, b + h, zc)]
        m.tris(mat, p if s < 0 else p[::-1], [(s, 0, 0)] * 3)
    beam(m, 'trim', (x0, b + h, zc), (x1, b + h, zc), 0.022)


def water_tank(m, x, z, y, r=0.1, h=0.18, mat='wood'):
    for sx in (-1, 1):
        for sz in (-1, 1):
            beam(m, 'frame', (x + sx * r * 0.65, y, z + sz * r * 0.65), (x + sx * r * 0.65, y + 0.1, z + sz * r * 0.65), 0.018)
    lathe(m, mat, x, z, [(0, y + 0.1), (r, y + 0.1), (r, y + 0.1 + h)], 10)
    lathe(m, 'base', x, z, [(r * 1.12, y + 0.1 + h), (0, y + 0.1 + h + r * 0.7)], 10)
    for k in (0.25, 0.75):
        lathe(m, 'frame', x, z, [(r * 1.03, y + 0.1 + h * k), (r * 1.03, y + 0.112 + h * k)], 10)


def antenna(m, x, z, y, h=0.4):
    beam(m, 'hvac', (x, y, z), (x, y + h, z), 0.016)
    for k, w in ((0.6, 0.07), (0.78, 0.05)):
        beam(m, 'hvac', (x - w, y + h * k, z), (x + w, y + h * k, z), 0.01)
    m.box('neon_red', (x - 0.014, y + h, z - 0.014), (x + 0.014, y + h + 0.028, z + 0.014))


def parasol(m, x, z, y, mat='red', r=0.085, h=0.15):
    beam(m, 'trim', (x, y, z), (x, y + h, z), 0.012)
    lathe(m, mat, x, z, [(r, y + h - 0.02), (0, y + h + 0.03)], 8)
    lathe(m, 'trim', x, z, [(r * 1.02, y + h - 0.032), (r * 1.02, y + h - 0.018)], 8)


def lounger(m, x, z, y, mat='trim'):
    m.box(mat, (x - 0.022, y + 0.012, z - 0.055), (x + 0.022, y + 0.028, z + 0.04), 'xXYzZ')
    m.box(mat, (x - 0.022, y + 0.012, z - 0.075), (x + 0.022, y + 0.055, z - 0.055), 'xXYzZ')


def table(m, x, z, y, r=0.035):
    beam(m, 'frame', (x, y, z), (x, y + 0.05, z), 0.012)
    lathe(m, 'trim', x, z, [(r, y + 0.05), (r, y + 0.062), (0, y + 0.0621)], 8)


def pool(m, x0, x1, z0, z1, y):
    """A pool sunk in its pale surround, glowing at night."""
    m.box('trim', (x0 - 0.035, y, z0 - 0.035), (x1 + 0.035, y + 0.022, z1 + 0.035), 'xXYzZ')
    m.box('water', (x0, y + 0.02, z0), (x1, y + 0.026, z1), 'Y')
    for x in (x1 - 0.05, x1 - 0.085):       # the ladder
        beam(m, 'hvac', (x, y + 0.02, z0), (x, y + 0.06, z0), 0.008)
