"""The clubs and casinos of Las Vegas (own models, CC0), built from the architecture parts of
tools/vegas_parts.py: ledges, piers, framed windows, shop fronts, parapets, roof units:

  FREEMODELS/curated/vegas_buildings.glb   one pack, one node per building:
      vegas_casino_a     wide casino, marquee canopy, CASINO in neon on the roof
      vegas_casino_b     casino with a hotel tower above it, CASINO and ROYAL in neon
      vegas_casino_c     purple and gold casino, the four card suits, POKER on the roof
      vegas_club_a       black club, pink neon outline, CLUB
      vegas_club_b       club with a blade sign, DISCO
      vegas_club_c       low red lounge, LOUNGE
      vegas_club_low     one storey, DANCE
      vegas_bar_low      one storey, BAR
  FREEMODELS/curated/vegas_signs.glb       the same signs alone, one node each (vegas_sign_casino,
      _royal, _poker, _club, _disco, _lounge, _dance, _bar), for Chat City's Las Vegas, which puts
      them on Kenney's commercial buildings
  FREEMODELS/curated/vegas_neon.glb        the hosts of the neon signs (VegasNeons): a small building
      with an empty dark board on its roof, one node per style and board shape (vegas_neon_club_tall,
      _square, _wide...). Fronts +Z, unlike the two packs above; the neon is hung by the game

Kenney scale and orientation, like the commercial kit next to them: a storey is about 0.4, a door
0.27, the front faces -Z, every building stands on y = 0 centred on x / z. All four walls and the
roof are finished: half of the buildings are seen from behind. About 2000 to 6000 triangles each,
like the kit's; the game merges the unlit colours into one surface (NightWindows). Plain colours only
(baseColorFactor), the bulbs, neons and lit windows glow with their emissiveFactor, so Godot and
Chat City (whose build script palettes the colours) both read them as they are. The letters are
smooth neon tubes and the bulbs flat round dots of light (owner, 2026-10-30: no little cubes, no
dot-matrix letters).

Usage:  python tools/make_vegas_buildings.py
Needs:  numpy.
"""
import json, os, struct
import numpy as np

import vegas_parts as P

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CUR = os.path.join(ROOT, 'FREEMODELS', 'curated')
PACK = 'vegas_buildings'

def lin(hex_rgb):
    """An sRGB '#rrggbb' as the linear colour glTF stores."""
    c = np.array([int(hex_rgb[i:i + 2], 16) / 255.0 for i in (1, 3, 5)])
    return tuple(float(v) for v in np.round(np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4), 4))


## name: (base colour (linear), emissive, metallic, roughness)
## The walls, roofs and glass in the soft, light colours of the other districts' kits (Kenney's
## commercial and suburban kits, the quarter's buildings): off-white, pastels, mid greys, light
## blue panes (owner, 2026-10-30: the first colours were too cartoonish). Only the bulbs and
## neons stay bright.
MATERIALS = {
    'cream': (lin('#ece4d4'), None, 0.0, 0.85),
    'red': (lin('#c4463f'), None, 0.0, 0.8),
    'rose': (lin('#e6c2bb'), None, 0.0, 0.85),
    'coral': (lin('#dfa592'), None, 0.0, 0.85),
    'purple': (lin('#bcaed3'), None, 0.0, 0.85),
    'black': (lin('#2f3136'), None, 0.0, 0.7),
    'slate': (lin('#6b707a'), None, 0.0, 0.8),
    'steel': (lin('#8193a7'), None, 0.0, 0.8),
    'tower': (lin('#d6dadf'), None, 0.0, 0.85),
    'concrete': (lin('#8e9096'), None, 0.0, 0.9),
    'gold': (lin('#cfae72'), None, 0.2, 0.55),
    'glass': (lin('#8fb0c2'), None, 0.1, 0.3),
    'sign': (lin('#34353a'), None, 0.0, 0.8),
    'window': (lin('#f0dfb8'), (0.16, 0.12, 0.05), 0.0, 0.6),
    'window_cool': (lin('#b6d0de'), (0.04, 0.06, 0.08), 0.0, 0.4),
    'bulb': ((1.0, 0.85, 0.45), (1.0, 0.78, 0.32), 0.0, 0.9),
    'pink': ((1.0, 0.12, 0.6), (1.0, 0.08, 0.5), 0.0, 0.9),
    'cyan': ((0.1, 0.9, 1.0), (0.05, 0.75, 1.0), 0.0, 0.9),
    'neon_red': ((1.0, 0.06, 0.06), (1.0, 0.04, 0.04), 0.0, 0.9),
    'violet': ((0.65, 0.25, 1.0), (0.55, 0.18, 1.0), 0.0, 0.9),
    'green': ((0.2, 1.0, 0.35), (0.12, 0.95, 0.25), 0.0, 0.9),
}

## More materials for the buildings, not in the pack of the signs alone; the ones with the name of
## a material above take its place there. The pale walls stay under pure white in the sun, and the
## neons glow in saturated colours: brighter, NightWindows turns them all white at night.
DETAILS = {
    'cream': (lin('#e2d5bd'), None, 0.0, 0.85),
    'tower': (lin('#c6ccd6'), None, 0.0, 0.85),
    'bulb': ((1.0, 0.85, 0.45), (0.5, 0.36, 0.13), 0.0, 0.9),
    'pink': ((1.0, 0.12, 0.6), (0.42, 0.02, 0.2), 0.0, 0.9),
    'cyan': ((0.1, 0.9, 1.0), (0.01, 0.32, 0.42), 0.0, 0.9),
    'neon_red': ((1.0, 0.06, 0.06), (0.42, 0.012, 0.012), 0.0, 0.9),
    'violet': ((0.65, 0.25, 1.0), (0.1, 0.015, 0.42), 0.0, 0.9),
    'green': ((0.2, 1.0, 0.35), (0.02, 0.38, 0.06), 0.0, 0.9),
    'trim': (lin('#d9d5cd'), None, 0.0, 0.8),          # ledges, frames, columns
    'base': (lin('#5b5f6a'), None, 0.0, 0.85),         # plinths
    'frame': (lin('#3b3f49'), None, 0.0, 0.7),         # window bars, sign legs, tarred bits
    'roof': (lin('#5d616c'), None, 0.0, 0.95),
    'roof_light': (lin('#b9b2a6'), None, 0.0, 0.95),   # paved roof decks
    'hvac': (lin('#bcc1c9'), None, 0.1, 0.6),
    'wood': (lin('#96714f'), None, 0.0, 0.85),
    'brick': (lin('#b57d68'), None, 0.0, 0.9),
    'sand': (lin('#e0cba3'), None, 0.0, 0.85),
    'teal': (lin('#8fbdb8'), None, 0.0, 0.85),
    'blue': (lin('#a3b8d4'), None, 0.0, 0.85),
    'violet_wall': (lin('#9a88bd'), None, 0.0, 0.8),
    'pink_cloth': (lin('#d98bb0'), None, 0.0, 0.85),
    'water': (lin('#5cc4dc'), (0.005, 0.1, 0.16), 0.0, 0.3),
}

## Neon letters: centre lines of tubes, cap height 1, x to the right, y up. Each stroke is a list
## of ('M', x, y) / ('L', x, y) / ('A', cx, cy, rx, ry, from_deg, to_deg); the arcs are sampled
## smooth, the tubes get round ends (owner, 2026-10-30: no more dot-matrix / Minecraft letters).
GLYPHS = {
    'A': [[('M', 0, 0), ('L', 0.33, 1), ('L', 0.66, 0)], [('M', 0.13, 0.36), ('L', 0.53, 0.36)]],
    'B': [[('M', 0, 0.52), ('L', 0.32, 0.52), ('A', 0.32, 0.26, 0.28, 0.26, 90, -90), ('L', 0, 0),
           ('L', 0, 1), ('L', 0.28, 1), ('A', 0.28, 0.76, 0.24, 0.24, 90, -90), ('L', 0, 0.52)]],
    'C': [[('A', 0.37, 0.5, 0.37, 0.5, 48, 312)]],
    'D': [[('M', 0, 0), ('L', 0, 1), ('L', 0.24, 1), ('A', 0.24, 0.5, 0.38, 0.5, 90, -90), ('L', 0, 0)]],
    'E': [[('M', 0.52, 1), ('L', 0, 1), ('L', 0, 0), ('L', 0.52, 0)], [('M', 0, 0.5), ('L', 0.42, 0.5)]],
    'G': [[('A', 0.37, 0.5, 0.37, 0.5, 45, 350), ('L', 0.42, 0.435)]],
    'I': [[('M', 0, 0), ('L', 0, 1)]],
    'K': [[('M', 0, 0), ('L', 0, 1)], [('M', 0.54, 1), ('L', 0, 0.4)], [('M', 0.19, 0.61), ('L', 0.58, 0)]],
    'L': [[('M', 0, 1), ('L', 0, 0), ('L', 0.5, 0)]],
    'N': [[('M', 0, 0), ('L', 0, 1), ('L', 0.6, 0), ('L', 0.6, 1)]],
    'O': [[('A', 0.4, 0.5, 0.4, 0.5, 90, 450)]],
    'P': [[('M', 0, 0), ('L', 0, 1), ('L', 0.3, 1), ('A', 0.3, 0.74, 0.26, 0.26, 90, -90), ('L', 0, 0.48)]],
    'R': [[('M', 0, 0), ('L', 0, 1), ('L', 0.3, 1), ('A', 0.3, 0.74, 0.26, 0.26, 90, -90), ('L', 0, 0.48)],
          [('M', 0.28, 0.48), ('L', 0.58, 0)]],
    'S': [[('A', 0.3, 0.75, 0.28, 0.25, 15, 270), ('A', 0.3, 0.25, 0.3, 0.25, 90, -165)]],
    'U': [[('M', 0, 1), ('L', 0, 0.3), ('A', 0.3, 0.3, 0.3, 0.3, 180, 360), ('L', 0.6, 1)]],
    'Y': [[('M', 0, 1), ('L', 0.3, 0.48), ('L', 0.6, 1)], [('M', 0.3, 0.48), ('L', 0.3, 0)]],
}
TUBE = 0.13          # tube width, in cap heights
LETTER_GAP = 0.26    # space between letters, in cap heights


def _arc(cx, cy, rx, ry, a0, a1):
    n = max(3, int(np.ceil(abs(a1 - a0) / 10.0)))
    t = np.radians(np.linspace(a0, a1, n + 1))
    return np.stack([cx + rx * np.cos(t), cy + ry * np.sin(t)], 1)


def glyph_strokes(ch):
    """The polylines of a letter, its left edge at x = 0."""
    out = []
    for ops in GLYPHS[ch]:
        pts = []
        for op in ops:
            if op[0] in 'ML':
                pts.append(np.array(op[1:], float)[None])
            else:
                pts.append(_arc(*op[1:]))
        pts = np.concatenate(pts)
        keep = np.r_[True, np.linalg.norm(np.diff(pts, axis=0), axis=1) > 1e-6]
        out.append(pts[keep])
    lo = min(p[:, 0].min() for p in out)
    return [p - [lo, 0] for p in out], max(p[:, 0].max() for p in out) - lo


def _disc2d(c, r, seg=10):
    t = np.linspace(0, 2 * np.pi, seg + 1)
    ring = np.stack([c[0] + r * np.cos(t), c[1] + r * np.sin(t)], 1)
    return [(c, ring[i], ring[i + 1]) for i in range(seg)]


def tube_tris(pts, w):
    """Flat triangles of a neon tube of width w along a polyline: mitred where it bends gently,
    broken with a round joint where it turns sharp, round at both ends."""
    h = w / 2.0
    closed = len(pts) > 2 and np.linalg.norm(pts[0] - pts[-1]) < 1e-6
    seg = np.diff(pts, axis=0)
    d = seg / np.linalg.norm(seg, axis=1)[:, None]
    nrm = np.stack([-d[:, 1], d[:, 0]], 1)
    tris, rounds = [], []
    if closed and np.dot(d[-1], d[0]) < 0.6:
        closed = False
    if not closed:
        rounds += [pts[0], pts[-1]]
    left, right = [], []
    for i in range(len(pts)):
        a = i - 1 if i > 0 else (len(seg) - 1 if closed else None)
        b = i if i < len(seg) else (0 if closed else None)
        if a is None or b is None:
            n = nrm[a if b is None else b]
            off = [n * h]
        elif np.dot(d[a], d[b]) < 0.6:      # sharp: end the tube here, then start it again
            off = [nrm[a] * h, nrm[b] * h]
            rounds.append(pts[i])
        else:
            mid = nrm[a] + nrm[b]
            mid /= np.linalg.norm(mid)
            off = [mid * h / max(np.dot(mid, nrm[a]), 0.5)]
        left.append([pts[i] + o for o in off])
        right.append([pts[i] - o for o in off])
    for i in range(len(seg)):
        l0, r0 = left[i][-1], right[i][-1]
        l1, r1 = left[i + 1][0], right[i + 1][0]
        tris += [(r0, r1, l1), (r0, l1, l0)]
    for c in rounds:
        tris += _disc2d(c, h)
    return tris


def word_tris(word, cap):
    """The flat triangles of `word` in neon tubes, cap height `cap`, centred on (0, 0)."""
    tris, x = [], 0.0
    for i, ch in enumerate(word):
        strokes, width = glyph_strokes(ch)
        for p in strokes:
            tris += [tuple(v + [x, 0] for v in t) for t in tube_tris(p, TUBE)]
        x += width + (LETTER_GAP if i < len(word) - 1 else 0)
    a = np.array(tris, float).reshape(-1, 3, 2)
    a -= [x / 2.0, 0.5]
    return a * cap, (x + TUBE) * cap


def word_width(word):
    """Width of `word` for a cap height of 1, tube ends included."""
    return sum(glyph_strokes(c)[1] for c in word) + LETTER_GAP * (len(word) - 1) + TUBE


def suit_tris(suit):
    """A card suit as smooth filled shapes, about 1 tall, centred on (0, 0)."""
    def fan(c, ring):
        return [(c, ring[i], ring[(i + 1) % len(ring)]) for i in range(len(ring))]
    def heart(flip=1.0, dy=0.0, s=1.0):
        t = np.linspace(0, 2 * np.pi, 48, endpoint=False)
        x = 16 * np.sin(t) ** 3
        y = 13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t)
        ring = np.stack([x, (y + 2.5) * flip], 1) / 29.0 * s + [0, dy]
        return fan(np.array([0.0, dy]), ring)
    if suit == 'heart':
        return heart()
    if suit == 'diamond':
        t = np.linspace(0, 1, 7)
        corners = [(0, 0.5), (0.36, 0), (0, -0.5), (-0.36, 0), (0, 0.5)]
        ring = []
        for (x0, y0), (x1, y1) in zip(corners, corners[1:]):
            for u in t[:-1]:      # sides bowed slightly inward
                bow = 0.035 * np.sin(np.pi * u)
                ring.append((x0 + (x1 - x0) * u - np.sign(x0 + x1) * bow * 0.5, y0 + (y1 - y0) * u - np.sign(y0 + y1) * bow))
        return fan(np.zeros(2), np.array(ring))
    stem = [(np.array([0.0, -0.05]), np.array([0.2, -0.5]), np.array([-0.2, -0.5]))]
    if suit == 'spade':
        return heart(flip=-1.0, dy=0.12, s=0.92) + stem
    # club: three round leaves and a stem
    out = stem + _disc2d(np.array([0.0, 0.0]), 0.12, 12)
    for c in ((0.0, 0.25), (-0.23, -0.06), (0.23, -0.06)):
        out += _disc2d(np.array(c), 0.21, 18)
    return out


class Model:
    """Triangles of one building, by material."""

    def __init__(self, name):
        self.name = name
        self.parts = {}

    def tris(self, mat, pos, nrm):
        p, n = self.parts.setdefault(mat, ([], []))
        p.append(np.asarray(pos, float).reshape(-1, 3, 3))
        n.append(np.asarray(nrm, float).reshape(-1, 3, 3))

    def box(self, mat, lo, hi, faces='xXyYzZ'):
        """An axis box from corner `lo` to corner `hi`; `faces` keeps only some sides (x = -X)."""
        (x0, y0, z0), (x1, y1, z1) = lo, hi
        sides = {
            'x': ([(x0, y0, z1), (x0, y1, z1), (x0, y1, z0), (x0, y0, z0)], (-1, 0, 0)),
            'X': ([(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)], (1, 0, 0)),
            'y': ([(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], (0, -1, 0)),
            'Y': ([(x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0)], (0, 1, 0)),
            'z': ([(x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0)], (0, 0, -1)),
            'Z': ([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], (0, 0, 1)),
        }
        for f in faces:
            q, n = sides[f]
            self.tris(mat, [q[0], q[1], q[2], q[0], q[2], q[3]], [n] * 6)

    def front_quad(self, mat, x0, x1, y0, y1, z):
        """A flat panel on a -Z wall (seen from -Z)."""
        self.box(mat, (x0, y0, z), (x1, y1, z), 'z')

    def flat(self, mat, tris2d, origin, u, v):
        """Flat 2D triangles laid on a plane: (a, b) -> origin + a * u + b * v, facing u x v."""
        t = np.asarray(tris2d, float).reshape(-1, 3, 2)
        area = (t[:, 1, 0] - t[:, 0, 0]) * (t[:, 2, 1] - t[:, 0, 1]) - (t[:, 2, 0] - t[:, 0, 0]) * (t[:, 1, 1] - t[:, 0, 1])
        t = t[np.abs(area) > 1e-12]
        flip = area[np.abs(area) > 1e-12] < 0
        t[flip] = t[flip][:, ::-1]           # every triangle counter-clockwise, seen from the front
        o, u, v = (np.asarray(a, float) for a in (origin, u, v))
        n = np.cross(u, v)
        pos = o + t[..., :1] * u + t[..., 1:] * v
        self.tris(mat, pos, np.broadcast_to(n, pos.shape))

    def dot(self, mat, centre, u, v, r, seg=8):
        """One light: a round glowing dot facing u x v, no box round it."""
        self.flat(mat, _disc2d(np.zeros(2), r, seg), centre, u, v)

    def size(self):
        p = np.concatenate([np.concatenate(v[0]) for v in self.parts.values()]).reshape(-1, 3)
        return p.min(0), p.max(0)


## The planes a sign can be laid on: (u, v) for someone looking at that wall, u to their right.
FRONT = ((-1, 0, 0), (0, 1, 0))       # a -Z wall
SIDE = {-1: ((0, 0, 1), (0, 1, 0)),   # a wall facing -X
        1: ((0, 0, -1), (0, 1, 0))}   # a wall facing +X


def neon_word(m, mat, word, centre, plane, cap, max_width=None):
    """`word` in smooth neon tubes, centred on `centre`, on `plane` (FRONT or SIDE[...])."""
    if max_width is not None:
        cap = min(cap, max_width / word_width(word))
    tris, _ = word_tris(word, cap)
    m.flat(mat, tris, centre, *plane)


def border(m, mat, x0, x1, y0, y1, z, pitch, r):
    """Chaser lights round a front sign: round dots of radius r."""
    pts = []
    nx = max(2, int(round((x1 - x0) / pitch)))
    ny = max(2, int(round((y1 - y0) / pitch)))
    for i in range(nx + 1):
        x = x0 + (x1 - x0) * i / nx
        pts += [(x, y0), (x, y1)]
    for j in range(1, ny):
        y = y0 + (y1 - y0) * j / ny
        pts += [(x0, y), (x1, y)]
    for x, y in pts:
        m.dot(mat, (x, y, z), *FRONT, r)


def front_sign(m, word, cx, y0, z, width, letter_mat, panel='sign', frame='gold', chaser='bulb', pad=0.06):
    """A roof or wall sign: a dark panel with a gold frame, `word` in neon tubes, chaser lights
    round it. Same panel as the dot-letter signs it replaces; returns the top of the sign."""
    n = len(word)
    cols = n * 6 - 1
    pitch = (width - 2 * pad) / cols
    height = 7 * pitch + 2 * pad
    x0, x1, y1 = cx - width / 2.0, cx + width / 2.0, y0 + height
    m.box(panel, (x0, y0, z), (x1, y1, z + 0.05))
    t = 0.015
    for a, b in (((x0 - t, y0 - t), (x1 + t, y0)), ((x0 - t, y1), (x1 + t, y1 + t)),
                 ((x0 - t, y0), (x0, y1)), ((x1, y0), (x1 + t, y1))):
        m.box(frame, (a[0], a[1], z - 0.01), (b[0], b[1], z + 0.05))
    inset = 2.2 * pitch if chaser else 1.2 * pitch
    neon_word(m, letter_mat, word, (cx, (y0 + y1) / 2.0, z - 0.003), FRONT,
              height - 2 * pad - (2.0 * pitch if chaser else 0.4 * pitch), max_width=width - 2 * pad - inset)
    if chaser:
        border(m, chaser, x0 + pad * 0.4, x1 - pad * 0.4, y0 + pad * 0.4, y1 - pad * 0.4, z - 0.004, pitch * 1.5, pitch * 0.26)
    return y1


def windows(m, rng, x0, x1, y0, y1, cols, rows, z=0.0, lit=0.6, gap=0.3, face='z', other=0.0):
    """A grid of window panes on a wall (z: the -Z front; x / X: the side walls at `other`)."""
    cw = (x1 - x0) / cols
    rh = (y1 - y0) / rows
    for r in range(rows):
        for c in range(cols):
            a0, a1 = x0 + c * cw + cw * gap / 2.0, x0 + (c + 1) * cw - cw * gap / 2.0
            b0, b1 = y0 + r * rh + rh * gap / 2.0, y0 + (r + 1) * rh - rh * gap / 2.0
            roll = rng.random()
            mat = ('window' if rng.random() < 0.75 else 'window_cool') if roll < lit else 'glass'
            if face == 'z':
                m.box(mat, (a0, b0, z - 0.004), (a1, b1, z), 'z')
            else:
                x = other + (-0.004 if face == 'x' else 0.004)
                lo, hi = sorted((other, x))
                m.box(mat, (lo, b0, a0), (hi, b1, a1), face)


def canopy(m, x0, x1, y, z_wall, depth, top='gold', strip='bulb'):
    """A marquee canopy over a door, round lights along its three outer edges."""
    zf = z_wall - depth
    m.box(top, (x0, y, zf), (x1, y + 0.05, z_wall))
    s = 0.022
    r = s * 0.5
    n = int((x1 - x0) / 0.05)
    for i in range(n + 1):
        x = x0 + (x1 - x0) * i / n
        m.dot(strip, (x, y + 0.025, zf - 0.002), *FRONT, r)
    k = int(depth / 0.05)
    for j in range(k + 1):
        z = zf + depth * j / k
        for x, side in ((x0, -1), (x1, 1)):
            m.dot(strip, (x + side * 0.002, y + 0.025, z), *SIDE[side], r)


def door(m, cx, z, w=0.3, h=0.27, mat='window', frame='gold'):
    m.box(frame, (cx - w / 2 - 0.02, 0.0, z - 0.012), (cx + w / 2 + 0.02, h + 0.02, z))
    m.box(mat, (cx - w / 2, 0.0, z - 0.016), (cx + w / 2, h, z - 0.012), 'z')


def neon_outline(m, mat, x0, x1, y0, y1, z, t=0.018):
    """Neon tubes along the edges of a -Z front."""
    for a, b in (((x0, y0), (x1, y0 + t)), ((x0, y1 - t), (x1, y1)), ((x0, y0), (x0 + t, y1)), ((x1 - t, y0), (x1, y1))):
        m.box(mat, (a[0], a[1], z - t), (b[0], b[1], z))


def roof_sign(m, word, cx, deck, z, width, letter_mat, **kw):
    """A sign standing on legs on a roof, the same word lit on its back (half of the buildings are
    seen from behind)."""
    y0 = deck + 0.05
    y1 = front_sign(m, word, cx, y0, z, width, letter_mat, **kw)
    n = max(2, int(round(width / 0.5)))
    for x in np.linspace(cx - width / 2 + 0.1, cx + width / 2 - 0.1, n):
        m.box('frame', (x - 0.02, deck - 0.05, z + 0.005), (x + 0.02, y0, z + 0.045), 'xXzZ')
        P.beam(m, 'frame', (x, deck - 0.05, z + 0.2), (x, y0 + 0.02, z + 0.04), 0.018)
    neon_word(m, letter_mat, word, (cx, (y0 + y1) / 2, z + 0.053), P.PLANES['Z'], (y1 - y0) * 0.55, max_width=width * 0.82)
    return y1


def marquee(m, x0, x1, y, z, depth, top='gold', strip='bulb', post='gold'):
    """The canopy over an entrance, on two posts, with a sunk top and a second row of lights."""
    canopy(m, x0, x1, y, z, depth, top=top, strip=strip)
    m.box('roof', (x0 + 0.03, y + 0.05, z - depth + 0.03), (x1 - 0.03, y + 0.053, z), 'Y')
    if post:
        P.posts(m, (x0 + 0.03, x1 - 0.03), z - depth + 0.035, y, post)


def neon_line(m, mat, faces, x0, x1, z0, z1, y, d=0.05, t=0.02):
    """A neon tube along the walls of a block, at height y."""
    for f in faces:
        at = {'z': z0, 'Z': z1, 'x': x0, 'X': x1}[f]
        # Round a corner only where the tube goes on along the next wall.
        lo, hi = ('x', 'X') if f in 'zZ' else ('z', 'Z')
        a0, a1 = (x0, x1) if f in 'zZ' else (z0, z1)
        P.wbox(m, mat, f, at, a0 - (d if lo in faces else 0), a1 + (d if hi in faces else 0), y, y + t, d, d - 0.018)


def sides(x0, x1, z0, z1, which='xXZ'):
    """(face, where it stands, start, end) of the walls of a block."""
    table = {'z': (z0, x0, x1), 'Z': (z1, x0, x1), 'x': (x0, z0, z1), 'X': (x1, z0, z1)}
    return [(f, *table[f]) for f in which]


def rope(m, cx, z0, z1, w):
    """The queue in front of a club: gold posts, red ropes, on both sides of the door."""
    for s in (-1, 1):
        x = cx + s * w / 2
        for z in (z0, (z0 + z1) / 2, z1):
            m.box('gold', (x - 0.009, 0, z - 0.009), (x + 0.009, 0.1, z + 0.009), 'xXYzZ')
        P.beam(m, 'red', (x, 0.085, z0), (x, 0.085, z1), 0.012)


def ribs(m, mat, face, at, a0, a1, y0, y1, pitch=0.1, w=0.035, d=0.016):
    """Upright metal cladding."""
    n = int(round((a1 - a0) / pitch))
    for i in range(n + 1):
        a = a0 + (a1 - a0) * i / n
        P.wbox(m, mat, face, at, max(a0, a - w / 2), min(a1, a + w / 2), y0, y1, d)


def mirror_ball(m, x, z, y, r=0.13):
    """A mirror ball on a stand: flat facets, some of them catching the light."""
    P.lathe(m, 'frame', x, z, [(r * 0.75, y), (r * 0.6, y + 0.04), (0.02, y + 0.05), (0.02, y + 0.09)], 8)
    c, seg, rows = y + 0.08 + r, 12, 8
    def at(i, j, k=1.0):
        t, p = 2 * np.pi * i / seg, np.pi * j / rows - np.pi / 2
        return np.array([np.cos(p) * np.cos(t), np.sin(p), np.cos(p) * np.sin(t)]) * r * k + [x, c, z]
    for j in range(rows):
        for i in range(seg):
            q = [at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1)]
            n = np.mean(q, axis=0) - [x, c, z]
            k = (i * 5 + j * 7) % 11
            P.quad(m, 'cyan' if k == 0 else 'pink' if k == 4 else 'bulb' if k == 7 else 'hvac' if (i + j) % 2 else 'trim',
                   q, n / np.linalg.norm(n))


def corner_dome(m, x, z, y, r=0.13, wall='trim', dome='gold'):
    """A small round lantern with a dome and its spike."""
    P.lathe(m, wall, x, z, [(r * 1.12, y), (r * 1.12, y + 0.03), (r * 0.95, y + 0.03), (r * 0.95, y + 0.11), (r * 1.15, y + 0.11), (r * 1.15, y + 0.135)], 12)
    P.lathe(m, dome, x, z, P.dome_profile(r * 1.05, y + 0.135, r * 1.0), 12)
    P.lathe(m, dome, x, z, [(0.014, y + 0.13 + r), (0.0, y + 0.2 + r)], 5)


def terrace(m, x0, x1, z0, z1, y, mats, bulbs=True):
    """A roof terrace: wooden deck, tables under parasols, a string of bulbs round it."""
    m.box('wood', (x0, y, z0), (x1, y + 0.012, z1), 'xXYzZ')
    n = len(mats)
    for i, mat in enumerate(mats):
        x, z = x0 + (x1 - x0) * (i + 0.5) / n, (z0 + z1) / 2 + (0.05 if i % 2 else -0.05)
        P.parasol(m, x, z, y + 0.012, mat)
        P.table(m, x, z, y + 0.012)
        for s in (-1, 1):
            m.box('trim', (x + s * 0.06 - 0.013, y + 0.012, z - 0.013), (x + s * 0.06 + 0.013, y + 0.04, z + 0.013), 'xXYzZ')
    if not bulbs:
        return
    corners = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
    for x, z in corners:
        P.beam(m, 'frame', (x, y, z), (x, y + 0.2, z), 0.014)
    for (xa, za), (xb, zb) in zip(corners, corners[1:] + corners[:1]):
        k = max(2, int(np.hypot(xb - xa, zb - za) / 0.09))
        for i in range(1, k):
            u = i / k
            c = (xa + (xb - xa) * u, y + 0.2 - 0.14 * u * (1 - u), za + (zb - za) * u)
            m.box('bulb', [v - 0.009 for v in c], [v + 0.009 for v in c], 'XYZ')


def casino_a(rng):
    """The palace: a pillared entrance between two wings, a domed pavilion at each front corner."""
    m = Model('vegas_casino_a')
    W, D, H = 2.4, 1.6, 1.0
    X, Z = W / 2, D / 2
    P.walls(m, 'cream', -X, X, -Z, Z, 0, H)
    P.ring(m, 'base', -X, X, -Z, Z, 0, 0.05, 0.018)
    # The wings: shop fronts, then two floors of windows between pale piers.
    for s in (-1, 1):
        a0, a1 = sorted((s * 0.46, s * 0.94))
        P.shopfront(m, rng, 'z', -Z, a0, a1, 0.35, 3)
        P.facade(m, rng, 'z', -Z, a0, a1, 0.42, 0.9, 3, 2, 'cream', 'trim', lit=0.7, panes=1, band=0.05)
        # The corner pavilion and its dome.
        b0, b1 = sorted((s * 0.94, s * X))
        P.wbox(m, 'trim', 'z', -Z, b0, b1, 0, 0.92, 0.06)
        P.window(m, rng, 'z', -Z - 0.06, s * 1.07, 0.1, 0.11, 0.17, arch=True, frame='gold', sill=None, panes=1)
        P.window(m, rng, 'z', -Z - 0.06, s * 1.07, 0.5, 0.11, 0.26, arch=True, frame='gold', sill='gold', panes=1)
        corner_dome(m, s * (X - 0.14), -Z + 0.12, H + 0.08)
    # The entrance: columns the height of the front, tall round-topped windows behind them.
    P.wbox(m, 'trim', 'z', -Z, -0.46, 0.46, 0, 0.92, 0.03)
    for x in (-0.24, 0.0, 0.24):
        P.window(m, rng, 'z', -Z - 0.03, x, 0.48, 0.13, 0.28, lit=1.0, arch=True, frame='gold', sill='gold', panes=1)
    P.columns(m, (-0.4, -0.13, 0.13, 0.4), -Z - 0.1, 0.40, 0.92, r=0.032)
    P.entrance(m, -0.17, -Z - 0.03, 0.24, 0.28, reach=0.0)
    P.entrance(m, 0.17, -Z - 0.03, 0.24, 0.28, reach=0.0)
    m.box('red', (-0.2, 0, -Z - 0.38), (0.2, 0.02, -Z - 0.08), 'xXYz')
    marquee(m, -0.6, 0.6, 0.345, -Z, 0.4)
    # The entablature: a pale frieze with its teeth, the red coping of the roof above.
    P.ring(m, 'trim', -X, X, -Z, Z, 0.9, 0.94, 0.06)
    for f, at, a0, a1 in sides(-X, X, -Z, Z, 'zxXZ'):
        P.dentils(m, 'trim', f, at, a0, a1, 0.94, pitch=0.1, d=0.05)
    m.box('trim', (-0.5, 0.92, -Z - 0.15), (0.5, 0.99, -Z), 'xXyYz')
    neon_line(m, 'pink', 'zxX', -X, X, -Z, Z, 0.385, d=0.07)
    for f, at, a0, a1 in sides(-X, X, -Z, Z, 'xX'):
        P.window_row(m, rng, f, at, a0 + 0.08, a1 - 0.08, 0.1, 5, 0.15, 0.15, arch=True, frame='gold', sill='gold', panes=1)
        P.facade(m, rng, f, at, a0 + 0.06, a1 - 0.06, 0.42, 0.9, 7, 2, 'cream', 'trim', lit=0.55, panes=1, band=0.05)
    P.facade(m, rng, 'Z', Z, -X + 0.06, X - 0.06, 0.42, 0.9, 10, 2, 'cream', 'trim', lit=0.45, panes=1, band=0.05)
    for a, roll in ((-0.8, True), (-0.45, True), (0.3, False), (0.75, False)):
        P.service_door(m, 'Z', Z, a, w=0.26 if roll else 0.14, h=0.28, mat='hvac' if roll else 'steel', roll=roll)
    P.parapet(m, -X, X, -Z, Z, H, h=0.07, wall='cream', cap='red')
    # On the roof: the glass gable of the gaming hall, the plant room, the air conditioning.
    P.skylight(m, -0.5, 0.5, -0.3, 0.14, H, h=0.15, n=6)
    P.bulkhead(m, -0.8, 0.45, H, w=0.42, d=0.34, h=0.24, wall='cream', cap='red')
    P.duct(m, -0.45, 0.25, 0.5, H)
    for x, z in ((0.5, 0.5), (0.85, 0.5), (0.85, 0.2)):
        P.ac_unit(m, x, z, H, 0.24, 0.2, 0.12)
    P.vent(m, -0.85, 0.05, H)
    P.vent(m, -0.72, -0.05, H)
    roof_sign(m, 'CASINO', 0.0, H + 0.02, -Z + 0.08, 1.72, 'bulb')
    return m


def casino_b(rng):
    """The resort: a hotel tower over a casino, a pool on the casino's roof."""
    m = Model('vegas_casino_b')
    W, D, H = 2.0, 1.6, 0.72
    X, Z = W / 2, D / 2
    P.walls(m, 'rose', -X, X, -Z, Z, 0, H)
    P.ring(m, 'base', -X, X, -Z, Z, 0, 0.05, 0.018)
    for a0, a1 in ((-0.95, -0.32), (0.32, 0.95)):
        P.shopfront(m, rng, 'z', -Z, a0, a1, 0.34, 3)
    P.entrance(m, 0.0, -Z, 0.4, 0.29)
    m.box('red', (-0.16, 0, -Z - 0.34), (0.16, 0.02, -Z - 0.05), 'xXYz')
    marquee(m, -0.45, 0.45, 0.345, -Z, 0.35)
    for x in (-X + 0.035, X - 0.035):
        P.wbox(m, 'gold', 'z', -Z, x - 0.035, x + 0.035, 0, H, 0.03)
    front_sign(m, 'CASINO', 0.0, 0.42, -Z - 0.035, 1.42, 'bulb', chaser=None, pad=0.03)
    P.ring(m, 'gold', -X, X, -Z, Z, 0.37, 0.4, 0.024)
    for f, at, a0, a1 in sides(-X, X, -Z, Z):
        n = 6 if f == 'Z' else 5
        P.facade(m, rng, f, at, a0 + 0.06, a1 - 0.06, 0.42, 0.68, n, 1, 'trim', 'trim', lit=0.6, panes=2, band=0.04)
        if f != 'Z':
            P.shopfront(m, rng, f, at, a0 + 0.1, a1 - 0.1, 0.34, 6)
    for a, roll in ((-0.65, True), (-0.3, True), (0.4, False)):
        P.service_door(m, 'Z', Z, a, w=0.26 if roll else 0.14, h=0.27, mat='hvac' if roll else 'steel', roll=roll)
    P.parapet(m, -X, X, -Z, Z, H, h=0.05, wall='rose', cap='gold', roof='roof_light')
    # The pool deck in front of the tower.
    P.pool(m, -0.42, 0.42, -0.66, -0.46, H)
    for x in (-0.86, -0.74, -0.62, 0.62, 0.74, 0.86):
        P.lounger(m, x, -0.55, H)
    P.parasol(m, -0.8, -0.5, H, 'red')
    P.parasol(m, 0.68, -0.5, H, 'red')
    P.ac_unit(m, -0.84, 0.35, H, 0.16, 0.24)
    P.ac_unit(m, 0.84, 0.0, H, 0.16, 0.24)
    P.ac_unit(m, 0.84, 0.35, H, 0.16, 0.24)
    # The tower: corner shafts, windows set back between piers, balconies on the outer rooms.
    tx, z0, z1, top = 0.66, -0.26, 0.6, 3.5
    P.walls(m, 'tower', -tx, tx, z0, z1, H, top)
    P.ring(m, 'base', -tx, tx, z0, z1, H, H + 0.05, 0.03)
    P.facade(m, rng, 'z', z0, -tx + 0.09, tx - 0.09, H + 0.1, top - 0.1, 6, 12, 'tower', 'trim', lit=0.62, panes=2, pier=0.045, band=0.055)
    P.facade(m, rng, 'Z', z1, -tx + 0.09, tx - 0.09, H + 0.1, top - 0.1, 6, 12, 'tower', 'trim', lit=0.5, panes=2, pier=0.045, band=0.055)
    for f, at in (('x', -tx), ('X', tx)):
        P.facade(m, rng, f, at, z0 + 0.09, z1 - 0.09, H + 0.1, top - 0.1, 4, 12, 'tower', 'trim', lit=0.55, panes=2, pier=0.045, band=0.055)
    fh = (top - 0.2 - H) / 12
    for r in range(1, 12):
        for x in (-tx + 0.18, tx - 0.18):
            P.balcony(m, 'z', z0, x, H + 0.1 + r * fh, 0.17, depth=0.1)
            P.balcony(m, 'Z', z1, x, H + 0.1 + r * fh, 0.17, depth=0.1)
    for x in (-tx, tx):                     # the gold shafts at the corners
        for z in (z0, z1):
            m.box('gold', (x - 0.05, H, z - 0.05), (x + 0.05, top + 0.02, z + 0.05), 'xXzZ')
    # The crown: a gold cornice with a violet tube, the plant room, ROYAL both ways.
    P.ring(m, 'gold', -tx, tx, z0, z1, top - 0.04, top + 0.03, 0.07, under=True)
    neon_line(m, 'violet', 'zZxX', -tx, tx, z0, z1, top - 0.02, d=0.09, t=0.03)
    P.parapet(m, -tx, tx, z0, z1, top + 0.03, h=0.06, wall='trim', cap='gold')
    P.bulkhead(m, 0.1, 0.32, top + 0.03, w=0.5, d=0.34, h=0.2, wall='tower', cap='gold')
    P.ac_unit(m, -0.42, 0.3, top + 0.03, 0.22, 0.2)
    P.antenna(m, 0.48, 0.42, top + 0.03, 0.34)
    roof_sign(m, 'ROYAL', 0.0, top + 0.08, z0 + 0.06, 1.2, 'bulb')
    return m


def casino_c(rng):
    """The card palace: two neon pylons, the four suits across the front, POKER on the roof."""
    m = Model('vegas_casino_c')
    W, D, H = 1.92, 1.42, 1.2
    X, Z = W / 2, D / 2
    P.walls(m, 'purple', -X, X, -Z, Z, 0, H)
    P.ring(m, 'base', -X, X, -Z, Z, 0, 0.05, 0.018)
    for a0, a1 in ((-0.78, -0.33), (0.33, 0.78)):
        P.shopfront(m, rng, 'z', -Z, a0, a1, 0.34, 2)
    P.entrance(m, -0.155, -Z, 0.22, 0.28)
    P.entrance(m, 0.155, -Z, 0.22, 0.28)
    m.box('red', (-0.2, 0, -Z - 0.29), (0.2, 0.02, -Z - 0.05), 'xXYz')
    marquee(m, -0.55, 0.55, 0.345, -Z, 0.3)
    P.wbox(m, 'gold', 'z', -Z, -0.8, 0.8, 0.40, 0.44, 0.05)
    # The four suits, each lit in a deep gold frame; +X is on the left seen from the street.
    for k, (suit, mat) in enumerate((('spade', 'cyan'), ('heart', 'neon_red'), ('club', 'green'), ('diamond', 'neon_red'))):
        x = 0.585 - k * 0.39
        P.wbox(m, 'gold', 'z', -Z, x - 0.175, x + 0.175, 0.49, 0.89, 0.045)
        P.wbox(m, 'black', 'z', -Z, x - 0.15, x + 0.15, 0.515, 0.865, 0.052)
        m.flat(mat, np.asarray(suit_tris(suit)) * 0.27, (x, 0.69, -Z - 0.056), *FRONT)
    P.facade(m, rng, 'z', -Z, -0.78, 0.78, 0.94, 1.15, 8, 1, 'purple', 'trim', lit=0.8, panes=1, band=0.035)
    # The pylons at the front corners, stepped at the top, a violet tube up the middle.
    for s in (-1, 1):
        a0, a1 = sorted((s * 0.8, s * (X + 0.05)))
        m.box('trim', (a0, 0, -Z - 0.07), (a1, 1.42, -Z + 0.14), 'xXYzZ')
        m.box('gold', (a0 - 0.02, 1.42, -Z - 0.09), (a1 + 0.02, 1.46, -Z + 0.16))
        m.box('trim', (a0 + 0.04, 1.46, -Z - 0.03), (a1 - 0.04, 1.54, -Z + 0.1), 'xXYzZ')
        m.box('gold', (a0 + 0.025, 1.54, -Z - 0.045), (a1 - 0.025, 1.565, -Z + 0.115))
        c = (a0 + a1) / 2
        for o in (-0.045, 0.0, 0.045):
            P.wbox(m, 'violet', 'z', -Z - 0.07, c + o - 0.009, c + o + 0.009, 0.12, 1.34 if o == 0 else 1.22, 0.02)
            P.wbox(m, 'violet', 'X' if s > 0 else 'x', s * (X + 0.05), -Z + 0.035 + o - 0.009, -Z + 0.035 + o + 0.009, 0.12, 1.34 if o == 0 else 1.22, 0.02)
    for f, at, a0, a1 in sides(-X, X, -Z, Z):
        b0 = a0 + (0.16 if f != 'Z' else 0.06)
        P.facade(m, rng, f, at, b0, a1 - 0.06, 0.42, 1.14, 5 if f != 'Z' else 8, 3, 'purple', 'trim', lit=0.55, panes=2, band=0.05)
        if f == 'Z':
            for a, roll in ((-0.6, True), (-0.25, True), (0.45, False)):
                P.service_door(m, 'Z', Z, a, w=0.26 if roll else 0.14, h=0.27, mat='hvac' if roll else 'steel', roll=roll)
        else:
            P.window_row(m, rng, f, at, b0 + 0.02, a1 - 0.06, 0.1, 4, 0.17, 0.19, frame='gold', sill='gold')
        P.wbox(m, 'gold', f, at, b0, a1, 0.37, 0.41, 0.045)
    P.ring(m, 'gold', -X, X, -Z, Z, 1.16, H, 0.035)
    P.parapet(m, -X, X, -Z, Z, H, h=0.06, wall='purple', cap='gold')
    P.skylight(m, -0.35, 0.35, -0.25, 0.15, H, h=0.13, n=4)
    P.bulkhead(m, -0.62, 0.42, H, w=0.36, d=0.3, wall='purple', cap='gold')
    P.water_tank(m, 0.7, 0.44, H, r=0.12)
    P.ac_unit(m, 0.65, -0.05, H, 0.24, 0.2, 0.12)
    P.ac_unit(m, 0.3, 0.46, H, 0.22, 0.18)
    P.duct(m, -0.38, 0.05, 0.46, H)
    P.vent(m, -0.65, 0.0, H)
    roof_sign(m, 'POKER', 0.0, H + 0.02, -Z + 0.07, 1.46, 'pink')
    return m


def club_a(rng):
    """The warehouse club: ribbed cladding on a dark ground floor, a queue at the door."""
    m = Model('vegas_club_a')
    W, D, H = 1.18, 0.98, 0.85
    X, Z = W / 2, D / 2
    P.walls(m, 'slate', -X, X, -Z, Z, 0, H)
    P.ring(m, 'black', -X, X, -Z, Z, 0, 0.3, 0.012)
    P.ring(m, 'steel', -X, X, -Z, Z, 0.3, 0.335, 0.026)
    P.entrance(m, 0.0, -Z, 0.24, 0.26, leaf='pink', surround='black')
    marquee(m, -0.22, 0.22, 0.33, -Z, 0.2, top='steel', strip='cyan', post=None)
    rope(m, 0.0, -Z - 0.19, -Z - 0.07, 0.36)
    for s in (-1, 1):                       # posters in lit cases
        P.wbox(m, 'gold', 'z', -Z - 0.012, s * 0.4 - 0.08, s * 0.4 + 0.08, 0.06, 0.26, 0.016)
        P.pane(m, 'violet' if s < 0 else 'cyan', 'z', -Z - 0.012, s * 0.4 - 0.062, s * 0.4 + 0.062, 0.078, 0.242, 0.02)
    front_sign(m, 'CLUB', 0.0, 0.43, -Z - 0.03, 0.84, 'pink', panel='black', frame='pink', chaser=None, pad=0.04)
    for f, at, a0, a1 in sides(-X, X, -Z, Z):
        ribs(m, 'steel', f, at, a0, a1, 0.335, H - 0.03)
        n = 3 if f != 'Z' else 4
        P.window_row(m, rng, f, at, a0 + 0.04, a1 - 0.04, 0.53, n, 0.2, 0.13, lit=0.7, frame='black', sill='black')
    P.service_door(m, 'Z', Z + 0.012, -0.3, w=0.3, h=0.24, mat='hvac', roll=True)
    P.service_door(m, 'X', X + 0.012, 0.25, w=0.14, h=0.24, mat='steel')
    for x in (-X + 0.03, X - 0.03):
        P.wbox(m, 'pink', 'z', -Z, x - 0.01, x + 0.01, 0.335, H, 0.03)
    neon_line(m, 'pink', 'zxXZ', -X, X, -Z, Z, H - 0.025, d=0.028)
    P.parapet(m, -X, X, -Z, Z, H, h=0.055, wall='slate', cap='black')
    P.bulkhead(m, -0.33, 0.22, H, w=0.28, d=0.24, h=0.2, wall='slate', cap='black')
    P.duct(m, -0.14, 0.18, 0.28, H)
    P.ac_unit(m, 0.38, 0.25, H, 0.22, 0.18)
    P.ac_unit(m, 0.36, -0.15, H, 0.24, 0.2, 0.12)
    P.vent(m, -0.35, -0.2, H)
    P.vent(m, -0.24, -0.26, H)
    return m


def club_b(rng):
    """The discotheque: three bands of windows, a blade sign, a mirror ball on the roof."""
    m = Model('vegas_club_b')
    W, D, H = 0.96, 0.96, 1.2
    X, Z = W / 2, D / 2
    P.walls(m, 'steel', -X, X, -Z, Z, 0, H)
    P.ring(m, 'slate', -X, X, -Z, Z, 0, 0.34, 0.012)
    P.entrance(m, -0.15, -Z, 0.26, 0.27, leaf='violet', surround='trim')
    marquee(m, -0.36, 0.06, 0.345, -Z, 0.22, top='trim', strip='cyan')
    P.window(m, rng, 'z', -Z - 0.012, 0.2, 0.09, 0.14, 0.19, frame='gold', sill='gold')
    for f, at, a0, a1 in sides(-X, X, -Z, Z, 'zxXZ'):
        P.facade(m, rng, f, at, a0 + 0.05, a1 - 0.05, 0.42, 1.14, 4, 2, 'trim', 'steel', lit=0.65, panes=2, pier=0.03, band=0.08, d=0.028)
        if f in 'xX':
            P.window_row(m, rng, f, at + (0.012 if f == 'X' else -0.012), a0 + 0.04, a1 - 0.04, 0.09, 3, 0.18, 0.18, frame='gold', sill='gold')
    P.service_door(m, 'Z', Z + 0.012, -0.2, w=0.28, h=0.26, mat='hvac', roll=True)
    P.service_door(m, 'Z', Z + 0.012, 0.22, w=0.14, h=0.26)
    for y in (0.36, 0.72, 1.08):            # the cyan bands, on a pale ledge
        P.ring(m, 'trim', -X, X, -Z, Z, y, y + 0.045, 0.036, under=True)
        neon_line(m, 'cyan', 'zxXZ', -X, X, -Z, Z, y + 0.012, d=0.052, t=0.022)
    P.parapet(m, -X, X, -Z, Z, H, h=0.06, wall='steel', cap='trim')
    mirror_ball(m, -0.12, -0.12, H, 0.17)
    P.bulkhead(m, 0.2, 0.28, H, w=0.26, d=0.22, h=0.2, wall='steel', cap='trim')
    P.ac_unit(m, -0.26, 0.3, H, 0.2, 0.16)
    P.vent(m, 0.3, 0.02, H)
    # The blade sign out of the front, at its +X corner: DISCO top to bottom on both faces.
    bx, bz0, bz1, by0, by1 = X - 0.1, -Z - 0.32, -Z - 0.035, 0.4, H + 0.27
    m.box('black', (bx - 0.02, by0, bz0), (bx + 0.02, by1, bz1))
    for y in (0.55, 0.9, 1.17):
        m.box('frame', (bx - 0.012, y, bz1), (bx + 0.012, y + 0.024, -Z), 'xXyY')
    pitch = 0.0265
    for i, ch in enumerate('DISCO'):
        cy = by1 - 0.05 - 3 * pitch - i * 8 * pitch
        for toward in (-1, 1):
            neon_word(m, 'pink', ch, (bx + toward * 0.023, cy, (bz0 + bz1) / 2), SIDE[toward], 6.2 * pitch)
    for toward in (-1, 1):
        x0, x1 = (bx - 0.033, bx - 0.021) if toward < 0 else (bx + 0.021, bx + 0.033)
        for a, b in (((by0, bz0), (by0 + 0.012, bz1)), ((by1 - 0.012, bz0), (by1, bz1)), ((by0, bz0), (by1, bz0 + 0.012))):
            m.box('cyan', (x0, a[0], a[1]), (x1, b[0], b[1]))
    return m


def club_c(rng):
    """The lounge: a gold canopy the whole width, round-topped windows, tables on the roof."""
    m = Model('vegas_club_c')
    W, D, H = 1.36, 0.96, 0.7
    X, Z = W / 2, D / 2
    P.walls(m, 'coral', -X, X, -Z, Z, 0, H)
    P.ring(m, 'base', -X, X, -Z, Z, 0, 0.05, 0.018)
    for a0, a1 in ((-X + 0.06, -0.2), (0.2, X - 0.06)):
        P.shopfront(m, rng, 'z', -Z, a0, a1, 0.31, 3, lit=0.9)
    P.entrance(m, 0.0, -Z, 0.24, 0.26, reach=0.18)
    marquee(m, -X + 0.03, X - 0.03, 0.32, -Z, 0.18)
    front_sign(m, 'LOUNGE', 0.0, 0.41, -Z - 0.03, 1.12, 'cyan', frame='violet', chaser=None, pad=0.035)
    for x in (-X + 0.04, X - 0.04):
        P.wbox(m, 'trim', 'z', -Z, x - 0.04, x + 0.04, 0, H, 0.028)
        P.wbox(m, 'violet', 'z', -Z - 0.028, x - 0.01, x + 0.01, 0.4, H - 0.03, 0.014)
    for f, at, a0, a1 in sides(-X, X, -Z, Z):
        n = 4 if f != 'Z' else 5
        P.wbox(m, 'trim', f, at, a0, a1, 0.33, 0.36, 0.024)
        P.window_row(m, rng, f, at, a0 + 0.05, a1 - 0.05, 0.44, n, 0.13, 0.12, lit=0.7, arch=True, sill='trim', panes=1)
        if f != 'Z':
            P.window_row(m, rng, f, at, a0 + 0.05, a1 - 0.05, 0.1, n, 0.14, 0.17, lit=0.6, sill='trim')
    P.service_door(m, 'Z', Z, 0.35, w=0.14, h=0.26)
    P.service_door(m, 'Z', Z, -0.3, w=0.28, h=0.26, mat='hvac', roll=True)
    P.ring(m, 'gold', -X, X, -Z, Z, H - 0.03, H, 0.03)
    P.parapet(m, -X, X, -Z, Z, H, h=0.05, wall='coral', cap='gold')
    terrace(m, -0.58, 0.26, -0.36, 0.12, H, ('red', 'trim', 'red'))
    P.bulkhead(m, 0.46, 0.22, H, w=0.26, d=0.24, h=0.2, wall='coral', cap='gold')
    P.ac_unit(m, -0.4, 0.3, H, 0.22, 0.16)
    P.ac_unit(m, -0.1, 0.3, H, 0.22, 0.16)
    P.vent(m, 0.5, -0.2, H)
    return m


def club_low(rng):
    """The dance hall: one storey, corner drums, glass bricks, a striped awning."""
    m = Model('vegas_club_low')
    W, D, H = 0.86, 0.84, 0.42
    X, Z = W / 2, D / 2
    P.walls(m, 'purple', -X, X, -Z, Z, 0, H)
    P.ring(m, 'base', -X, X, -Z, Z, 0, 0.05, 0.016)
    P.entrance(m, 0.0, -Z, 0.22, 0.24, leaf='cyan', surround='trim', reach=0.13)
    for s in (-1, 1):
        a0, a1 = sorted((s * 0.18, s * 0.37))
        P.shopfront(m, rng, 'z', -Z, a0, a1, 0.28, 2, frame='trim', lit=1.0)
        P.lathe(m, 'trim', s * (X - 0.03), -Z + 0.03, [(0.055, 0), (0.055, H + 0.1), (0.07, H + 0.1), (0.07, H + 0.125), (0, H + 0.15)], 10)
        P.lathe(m, 'pink', s * (X - 0.03), -Z + 0.03, [(0.06, H + 0.02), (0.06, H + 0.045)], 10)
        P.lathe(m, 'cyan', s * (X - 0.03), -Z + 0.03, [(0.06, 0.32), (0.06, 0.345)], 10)
    P.awning(m, ('pink', 'trim'), 'z', -Z, -0.37, 0.37, 0.35, 0.05, 0.1, 10)
    neon_line(m, 'cyan', 'zxXZ', -X, X, -Z, Z, H - 0.035, d=0.03, t=0.018)
    for f, at, a0, a1 in sides(-X, X, -Z, Z):
        if f == 'Z':                        # the back door between two windows
            P.window(m, rng, f, at, -0.26, 0.13, 0.16, 0.15, lit=0.7)
            P.window(m, rng, f, at, 0.26, 0.13, 0.16, 0.15, lit=0.7)
        else:
            P.window_row(m, rng, f, at, a0 + 0.06, a1 - 0.04, 0.13, 3, 0.16, 0.15, lit=0.7)
    P.service_door(m, 'Z', Z, 0.0, w=0.14, h=0.25)
    P.parapet(m, -X, X, -Z, Z, H, h=0.05, wall='purple', cap='trim')
    P.ac_unit(m, 0.18, 0.18, H, 0.2, 0.16)
    P.duct(m, -0.22, 0.05, 0.18, H, w=0.06, h=0.05)
    P.vent(m, -0.2, -0.08, H)
    roof_sign(m, 'DANCE', 0.0, H + 0.02, -Z + 0.07, 0.68, 'pink', pad=0.03)
    return m


def bar_low(rng):
    """The corner bar: brick, a striped awning, lamps, a chimney."""
    m = Model('vegas_bar_low')
    W, D, H = 0.86, 0.76, 0.42
    X, Z = W / 2, D / 2
    P.walls(m, 'brick', -X, X, -Z, Z, 0, H)
    P.ring(m, 'base', -X, X, -Z, Z, 0, 0.05, 0.016)
    for a0, a1 in ((-0.38, -0.17), (0.17, 0.38)):
        P.shopfront(m, rng, 'z', -Z, a0, a1, 0.28, 2, frame='wood', lit=1.0)
    P.entrance(m, 0.0, -Z, 0.2, 0.24, frame='gold', surround='wood', reach=0.12, carpet=None)
    P.awning(m, ('red', 'trim'), 'z', -Z, -0.4, 0.4, 0.36, 0.06, 0.12, 10)
    for x in (-X + 0.025, X - 0.025):
        P.wbox(m, 'trim', 'z', -Z, x - 0.025, x + 0.025, 0, H, 0.024)
    for f, at, a0, a1 in sides(-X, X, -Z, Z):
        if f == 'Z':                        # room for the back door
            a1 = 0.2
        P.window_row(m, rng, f, at, a0 + 0.04, a1 - 0.04, 0.13, 2 if f == 'Z' else 3, 0.13, 0.13, lit=0.75, arch=True, panes=1)
        for a in ((a0 + a1) / 2,) if f == 'Z' else (a0 + (a1 - a0) / 3, a0 + (a1 - a0) * 2 / 3):
            P.wall_lamp(m, f, at, a, 0.27)
    P.service_door(m, 'Z', Z, 0.31, w=0.12, h=0.25, mat='wood')
    P.ring(m, 'trim', -X, X, -Z, Z, H - 0.03, H, 0.026)
    neon_line(m, 'neon_red', 'zxX', -X, X, -Z, Z, H - 0.024, d=0.04, t=0.016)
    P.parapet(m, -X, X, -Z, Z, H, h=0.05, wall='brick', cap='trim')
    m.box('brick', (-0.32, H, 0.12), (-0.2, H + 0.26, 0.24), 'xXzZ')
    m.box('trim', (-0.335, H + 0.26, 0.105), (-0.185, H + 0.285, 0.255))
    m.box('black', (-0.29, H + 0.286, 0.15), (-0.23, H + 0.287, 0.21), 'Y')
    P.ac_unit(m, 0.2, 0.16, H, 0.2, 0.16)
    for x, z in ((0.0, 0.2), (0.0, 0.1)):
        P.vent(m, x, z, H, h=0.08, r=0.022)
    for z in (0.02, 0.12):                  # barrels by the side wall
        P.lathe(m, 'wood', X + 0.05, z, [(0.034, 0), (0.042, 0.045), (0.034, 0.09), (0, 0.09)], 8)
    roof_sign(m, 'BAR', 0.0, H + 0.02, -Z + 0.06, 0.52, 'neon_red', pad=0.035)
    return m


## The signs alone, for other buildings (Chat City's Las Vegas, owner 2026-10-30: Kenney's
## commercial buildings with these signs on them). Each faces -Z with its back on z = 0, stands on
## y = 0 and is centred on x = 0: a roof sign goes on a roof just behind the front wall, the blade
## sign against a front wall.

def sign_casino():
    m = Model('vegas_sign_casino')
    front_sign(m, 'CASINO', 0.0, 0.0, -0.05, 1.9, 'bulb')
    return m


def sign_royal():
    m = Model('vegas_sign_royal')
    top = front_sign(m, 'ROYAL', 0.0, 0.0, -0.05, 1.1, 'bulb')
    neon_outline(m, 'violet', -0.57, 0.57, top + 0.01, top + 0.04, -0.05, t=0.015)
    return m


def sign_poker():
    """POKER, the four suits in their colours on dark panels above it."""
    m = Model('vegas_sign_poker')
    top = front_sign(m, 'POKER', 0.0, 0.0, -0.05, 1.5, 'pink')
    for k, (suit, mat) in enumerate((('spade', 'cyan'), ('heart', 'neon_red'), ('club', 'green'), ('diamond', 'neon_red'))):
        x = 0.57 - k * 0.38       # left to right seen from the street: +X to -X
        m.box('black', (x - 0.16, top + 0.03, -0.05), (x + 0.16, top + 0.37, 0.0))
        m.flat(mat, np.asarray(suit_tris(suit)) * 0.26, (x, top + 0.2, -0.053), *FRONT)
    return m


def sign_club():
    m = Model('vegas_sign_club')
    front_sign(m, 'CLUB', 0.0, 0.0, -0.05, 0.8, 'pink', panel='black', frame='pink', chaser=None, pad=0.04)
    return m


def sign_disco():
    """The blade sign out of a front wall: DISCO top to bottom on both faces, a cyan tube round it."""
    m = Model('vegas_sign_disco')
    pitch, depth = 0.04, 0.45
    by1 = 0.1 + 38 * pitch
    m.box('black', (-0.025, 0.0, -depth), (0.025, by1, 0.0))
    for i, ch in enumerate('DISCO'):
        cy = by1 - 0.05 - 3 * pitch - i * 8 * pitch
        for toward in (-1, 1):
            neon_word(m, 'pink', ch, (toward * 0.028, cy, -depth / 2), SIDE[toward], 6.2 * pitch)
    for toward in (-1, 1):
        x0, x1 = (-0.041, -0.026) if toward < 0 else (0.026, 0.041)
        for a, b in (((0.0, -depth), (0.015, 0.0)), ((by1 - 0.015, -depth), (by1, 0.0)), ((0.0, -depth), (by1, -depth + 0.015))):
            m.box('cyan', (x0, a[0], a[1]), (x1, b[0], b[1]))
    return m


def sign_lounge():
    m = Model('vegas_sign_lounge')
    front_sign(m, 'LOUNGE', 0.0, 0.0, -0.05, 1.4, 'cyan', frame='violet', chaser=None, pad=0.035)
    return m


def sign_dance():
    m = Model('vegas_sign_dance')
    front_sign(m, 'DANCE', 0.0, 0.0, -0.05, 0.75, 'pink', pad=0.035)
    return m


def sign_bar():
    m = Model('vegas_sign_bar')
    front_sign(m, 'BAR', 0.0, 0.0, -0.05, 0.6, 'neon_red', pad=0.035)
    return m


SIGNS = (sign_casino, sign_royal, sign_poker, sign_club, sign_disco, sign_lounge, sign_dance, sign_bar)


## The hosts of the neon signs. The boards by shape: width, height (scripts/generation/vegas_neons.gd
## BOARDS has the same numbers); the front of every board is at BOARD_Z, its top is the top of the model.
BOARDS = {'tall': (0.98, 1.28), 'square': (1.2, 1.12), 'wide': (1.35, 0.79)}
HOST_W, HOST_D, BOARD_Z = 1.7, 1.5, -0.7


## Every style comes in three looks, one per board shape: other colours, another roof.
LOOKS = ('tall', 'square', 'wide')


def host_block(m, wall, H, z):
    x = HOST_W / 2 - 0.03
    P.walls(m, wall, -x, x, z, -z, 0, H)
    return x, -z


def host_club(m, rng, z, look):
    H = 0.75
    wall, clad, neon, strip = (('slate', 'steel', 'pink', 'cyan'), ('purple', 'violet_wall', 'cyan', 'pink'),
                               ('steel', 'slate', 'violet', 'cyan'))[look]
    X, Z = host_block(m, wall, H, z)
    P.ring(m, 'black', -X, X, z, Z, 0, 0.32, 0.012)
    P.ring(m, 'trim', -X, X, z, Z, 0.32, 0.355, 0.03, under=True)
    P.entrance(m, 0.0, z, 0.3, 0.26, leaf=neon, surround='black')
    marquee(m, -0.32, 0.32, 0.345, z, 0.15, top=clad, strip=strip, post=None)
    for s in (-1, 1):
        for a in (0.42, 0.64):
            P.wbox(m, 'gold', 'z', z - 0.012, s * a - 0.085, s * a + 0.085, 0.06, 0.27, 0.016)
            P.pane(m, strip if (a < 0.5) == (s < 0) else 'window', 'z', z - 0.012, s * a - 0.066, s * a + 0.066, 0.08, 0.25, 0.02)
    for f, at, a0, a1 in sides(-X, X, z, Z, 'zxXZ'):
        ribs(m, clad, f, at, a0, a1, 0.355, H - 0.03, pitch=0.105)
        P.window_row(m, rng, f, at, a0 + 0.06, a1 - 0.06, 0.48, 5 if f in 'zZ' else 4, 0.21, 0.13, lit=0.65, frame='black', sill='black')
    P.service_door(m, 'Z', Z + 0.012, -0.35, w=0.3, h=0.26, mat='hvac', roll=True)
    for f, at in (('x', -X - 0.012), ('X', X + 0.012)):
        P.service_door(m, f, at, 0.35, w=0.15, h=0.25)
        P.service_door(m, f, at, -0.2, w=0.32, h=0.25, mat='hvac', roll=True)
    for x in (-X + 0.02, X - 0.02):
        P.wbox(m, neon, 'z', z, x - 0.011, x + 0.011, 0.36, H, 0.032)
    neon_line(m, neon, 'zxXZ', -X, X, z, Z, H - 0.03, d=0.032, t=0.022)
    P.parapet(m, -X, X, z, Z, H, h=0.055, wall=wall, cap='black')
    if look == 1:
        mirror_ball(m, 0.35, 0.25, H, 0.17)
        P.bulkhead(m, -0.45, 0.35, H, wall=wall, cap='black')
        P.ac_unit(m, -0.45, -0.1, H, 0.24, 0.2)
    else:
        s = 1 if look == 0 else -1
        P.bulkhead(m, -s * 0.5, 0.4, H, wall=wall, cap='black')
        P.duct(m, -0.25, 0.2, 0.45, H)
        P.ac_unit(m, s * 0.52, 0.4, H, 0.26, 0.22, 0.13)
        P.ac_unit(m, s * 0.52, 0.02, H, 0.26, 0.22, 0.13)
        P.ac_unit(m, s * 0.15, 0.08, H, 0.22, 0.18)
    P.vent(m, -0.1, -0.2, H)
    P.vent(m, -0.58, -0.3, H)
    return H


def host_casino(m, rng, z, look):
    H = 0.95
    wall, cap, neon = (('cream', 'red', 'pink'), ('sand', 'gold', 'violet'), ('teal', 'red', 'cyan'))[look]
    X, Z = host_block(m, wall, H, z)
    P.ring(m, 'base', -X, X, z, Z, 0, 0.05, 0.018)
    for a0, a1 in ((-X + 0.1, -0.22), (0.22, X - 0.1)):
        P.shopfront(m, rng, 'z', z, a0, a1, 0.33, 3)
    P.entrance(m, 0.0, z, 0.32, 0.28)
    marquee(m, -0.5, 0.5, 0.345, z, 0.15)
    for f, at, a0, a1 in sides(-X, X, z, Z, 'zxXZ'):
        P.facade(m, rng, f, at, a0 + 0.1, a1 - 0.1, 0.42, 0.88, 6 if f in 'zZ' else 5, 2, wall, 'trim', lit=0.6, panes=2 if f in 'xX' else 1, band=0.055)
        P.dentils(m, 'trim', f, at, a0, a1, 0.915, pitch=0.11)
    for f, at, a0, a1 in sides(-X, X, z, Z, 'xX'):
        P.window_row(m, rng, f, at, a0 + 0.1, a1 - 0.1, 0.1, 5, 0.15, 0.14, arch=True, frame='gold', sill='gold', panes=1)
    for x in (-X + 0.035, X - 0.035):       # gold shafts at the four corners
        for zz, f in ((z, 'z'), (Z, 'Z')):
            m.box('gold', (x - 0.05, 0, zz - 0.045), (x + 0.05, 0.88, zz + 0.045), 'xXzZ')
    P.service_door(m, 'Z', Z, -0.4, w=0.28, h=0.27, mat='hvac', roll=True)
    P.service_door(m, 'Z', Z, 0.3)
    P.ring(m, 'trim', -X, X, z, Z, 0.88, 0.92, 0.055)
    neon_line(m, neon, 'zxX', -X, X, z, Z, 0.385, d=0.055)
    P.parapet(m, -X, X, z, Z, H - 0.02, h=0.07, wall=wall, cap=cap)
    y = H - 0.02
    if look == 0:
        P.skylight(m, -0.4, 0.4, -0.15, 0.25, y, h=0.14, n=5)
        P.ac_unit(m, 0.55, 0.5, y, 0.24, 0.2)
        P.bulkhead(m, -0.5, 0.52, y, wall=wall, cap=cap)
        P.duct(m, -0.2, 0.3, 0.52, y)
    elif look == 1:
        for x in (-X + 0.15, X - 0.15):
            corner_dome(m, x, Z - 0.15, y + 0.03, 0.12)
        P.lathe(m, 'trim', 0, 0.12, [(0.3, y), (0.3, y + 0.12), (0.33, y + 0.12), (0.33, y + 0.15)], 16)
        P.lathe(m, 'window', 0, 0.12, [(0.302, y + 0.035), (0.302, y + 0.1)], 16)
        P.lathe(m, 'gold', 0, 0.12, P.dome_profile(0.31, y + 0.15, 0.22, 5), 16)
        P.lathe(m, 'gold', 0, 0.12, [(0.03, y + 0.36), (0.03, y + 0.4), (0, y + 0.48)], 6)
        P.ac_unit(m, -0.55, 0.05, y, 0.22, 0.2)
    else:
        P.bulkhead(m, 0.45, 0.4, y, w=0.4, d=0.34, wall=wall, cap=cap)
        P.water_tank(m, -0.5, 0.42, y, r=0.13)
        P.ac_unit(m, 0.0, 0.42, y, 0.26, 0.22, 0.12)
        P.ac_unit(m, -0.1, 0.05, y, 0.26, 0.22, 0.12)
        P.vent(m, 0.5, -0.05, y)
    return H + 0.05


def host_hotel(m, rng, z, look):
    H = 1.35
    wall, cap, fabric = (('rose', 'gold', 'red'), ('sand', 'steel', 'teal'), ('blue', 'trim', 'red'))[look]
    X, Z = host_block(m, wall, H, z)
    P.walls(m, 'trim', -X - 0.012, X + 0.012, z - 0.012, Z + 0.012, 0, 0.35, top=True)
    P.ring(m, 'base', -X, X, z, Z, 0, 0.05, 0.03)
    zf = z - 0.012
    for a0, a1 in ((-X + 0.05, -0.24), (0.24, X - 0.05)):
        P.shopfront(m, rng, 'z', zf, a0, a1, 0.3, 3)
        P.awning(m, (fabric, 'trim'), 'z', zf, a0, a1, 0.36, 0.06, 0.12, 6)
    P.entrance(m, 0.0, zf, 0.32, 0.28)
    marquee(m, -0.24, 0.24, 0.345, z, 0.15)
    P.ring(m, cap, -X, X, z, Z, 0.36, 0.395, 0.03)
    fl = (0.47, 0.78, 1.09)
    for k, y in enumerate(fl):              # three floors of framed windows, a ledge under each
        if k:
            P.ring(m, 'trim', -X, X, z, Z, y - 0.075, y - 0.05, 0.02)
        for f, at, a0, a1 in sides(-X, X, z, Z, 'zxXZ'):
            n = 6 if f in 'zZ' else 5
            P.window_row(m, rng, f, at, a0 + 0.05, a1 - 0.05, y, n, 0.135, 0.165, lit=0.6, sill='trim',
                         hood=cap if look == 0 else None)
            if f in 'zX' and look != 1:
                step = (a1 - a0 - 0.1) / n
                for i in ((1, 4) if f == 'z' else (2,)):
                    P.balcony(m, f, at, a0 + 0.05 + step * (i + 0.5), y - 0.06, 0.24, depth=0.09, rail='gold' if look == 0 else 'glass')
    if look == 1:                           # corner stones
        for f, at, a0, a1 in sides(-X, X, z, Z, 'zxXZ'):
            for i, y in enumerate(np.arange(0.41, H - 0.1, 0.09)):
                w = 0.075 if i % 2 else 0.045
                P.wbox(m, 'trim', f, at, a0, a0 + w, y, y + 0.07, 0.014)
                P.wbox(m, 'trim', f, at, a1 - w, a1, y, y + 0.07, 0.014)
    for f, at in (('x', -X - 0.012), ('X', X + 0.012)):
        P.window_row(m, rng, f, at, z + 0.08, Z - 0.08, 0.1, 5, 0.17, 0.17, frame=cap, sill=cap, lit=0.7)
    P.service_door(m, 'Z', Z + 0.012, 0.35)
    P.service_door(m, 'Z', Z + 0.012, -0.35, w=0.28, h=0.27, mat='hvac', roll=True)
    P.ring(m, cap, -X, X, z, Z, H - 0.05, H - 0.02, 0.045, under=True)
    P.parapet(m, -X, X, z, Z, H - 0.02, h=0.05, wall=wall, cap=cap)
    y = H - 0.02
    if look == 1:                           # a pool deck
        P.pool(m, -0.45, 0.25, 0.1, 0.38, y)
        for x in (-0.4, -0.27, -0.14, 0.0):
            P.lounger(m, x, 0.52, y)
        P.parasol(m, -0.33, 0.52, y, 'teal')
        P.parasol(m, -0.05, 0.52, y, 'teal')
        P.bulkhead(m, 0.55, 0.4, y, w=0.3, d=0.4, h=0.24, wall=wall, cap=cap)
        P.ac_unit(m, 0.52, -0.05, y, 0.24, 0.2)
    else:                                   # a set-back top floor
        x0, x1, z0, z1 = -0.55, 0.55 if look == 0 else 0.2, -0.1, 0.5
        P.walls(m, wall, x0, x1, z0, z1, y, y + 0.27)
        for f, at, a0, a1 in sides(x0, x1, z0, z1, 'xXZ'):
            P.window_row(m, rng, f, at, a0 + 0.03, a1 - 0.03, y + 0.07, 4 if f == 'Z' and look == 0 else 3, 0.12, 0.13, lit=0.8)
        P.parapet(m, x0, x1, z0, z1, y + 0.27, h=0.03, wall=wall, cap=cap, t=0.035)
        P.ac_unit(m, -0.25, 0.2, y + 0.27, 0.22, 0.2)
        if look == 0:
            P.vent(m, 0.2, 0.25, y + 0.27)
        else:
            P.water_tank(m, 0.52, 0.42, y, r=0.13)
            P.ac_unit(m, 0.5, 0.0, y, 0.24, 0.2)
    return H + 0.04


def host_disco(m, rng, z, look):
    H = 1.1
    wall, neon, leaf = (('steel', 'cyan', 'violet'), ('tower', 'pink', 'cyan'), ('teal', 'violet', 'pink'))[look]
    X, Z = host_block(m, wall, H, z)
    P.ring(m, 'slate', -X, X, z, Z, 0, 0.35, 0.012)
    zf = z - 0.012
    P.entrance(m, 0.0, zf, 0.32, 0.27, leaf=leaf)
    marquee(m, -0.28, 0.28, 0.33, z, 0.15, top='trim', strip=neon, post=None)
    for a0, a1 in ((-X + 0.08, -0.27), (0.27, X - 0.08)):
        P.shopfront(m, rng, 'z', zf, a0, a1, 0.3, 3, frame='trim')
    for f, at in (('x', -X - 0.012), ('X', X + 0.012)):
        P.window_row(m, rng, f, at, z + 0.06, Z - 0.06, 0.09, 4, 0.22, 0.18, frame='trim')
    P.service_door(m, 'Z', Z + 0.012, -0.3, w=0.3, h=0.27, mat='hvac', roll=True)
    P.service_door(m, 'Z', Z + 0.012, 0.35)
    for f, at, a0, a1 in sides(-X, X, z, Z, 'zxXZ'):
        P.facade(m, rng, f, at, a0 + 0.06, a1 - 0.06, 0.42, 1.04, 5 if f in 'zZ' else 4, 2, wall, wall, lit=0.65, panes=3, pier=0.05, band=0.07, d=0.028)
    for y in (0.355, 0.715, 1.045):
        P.ring(m, 'trim', -X, X, z, Z, y, y + 0.045, 0.034, under=True)
        neon_line(m, neon, 'zxXZ', -X, X, z, Z, y + 0.011, d=0.05, t=0.023)
    P.parapet(m, -X, X, z, Z, H - 0.005, h=0.055, wall=wall, cap='trim')
    y = H - 0.005
    if look == 0:
        mirror_ball(m, 0.0, 0.1, y, 0.2)
        P.bulkhead(m, -0.52, 0.45, y, wall=wall, cap='trim')
        P.ac_unit(m, 0.52, 0.45, y, 0.26, 0.22, 0.12)
        P.ac_unit(m, 0.52, 0.1, y, 0.26, 0.22, 0.12)
    elif look == 1:                         # a round glass bar
        P.lathe(m, 'window', 0.1, 0.2, [(0.3, y), (0.3, y + 0.2)], 18)
        for t in np.linspace(0, 2 * np.pi, 13)[:-1]:
            P.beam(m, 'trim', (0.1 + 0.305 * np.cos(t), y, 0.2 + 0.305 * np.sin(t)), (0.1 + 0.305 * np.cos(t), y + 0.2, 0.2 + 0.305 * np.sin(t)), 0.02)
        P.lathe(m, 'trim', 0.1, 0.2, [(0.36, y + 0.2), (0.36, y + 0.235), (0.0, y + 0.29)], 18)
        P.lathe(m, neon, 0.1, 0.2, [(0.366, y + 0.208), (0.366, y + 0.228)], 18)
        P.bulkhead(m, -0.55, 0.45, y, w=0.26, wall=wall, cap='trim')
        P.ac_unit(m, -0.52, 0.05, y, 0.24, 0.2)
    else:
        P.skylight(m, -0.5, 0.3, -0.1, 0.3, y, h=0.14, n=5, mat='window_cool')
        P.bulkhead(m, 0.55, 0.45, y, w=0.28, wall=wall, cap='trim')
        P.duct(m, -0.5, 0.1, 0.52, y)
        P.antenna(m, 0.6, 0.0, y, 0.4)
    return H


def host_lounge(m, rng, z, look):
    H = 0.7
    wall, neon, leaf, fabric = (('purple', 'violet', 'cyan', 'pink_cloth'), ('coral', 'cyan', 'window', 'red'),
                                ('brick', 'neon_red', 'window', 'red'))[look]
    X, Z = host_block(m, wall, H, z)
    P.ring(m, 'base', -X, X, z, Z, 0, 0.05, 0.018)
    for a0, a1 in ((-X + 0.09, -0.23), (0.23, X - 0.09)):
        P.shopfront(m, rng, 'z', z, a0, a1, 0.3, 4, frame='gold' if look < 2 else 'wood', lit=0.95)
    P.entrance(m, 0.0, z, 0.3, 0.27, leaf=leaf)
    if look == 0:
        marquee(m, -X + 0.03, X - 0.03, 0.335, z, 0.14)
    else:
        P.awning(m, (fabric, 'trim'), 'z', z, -X + 0.02, X - 0.02, 0.385, 0.07, 0.14, 14)
    for f, at, a0, a1 in sides(-X, X, z, Z, 'zxXZ'):
        n = 6 if f in 'zZ' else 5
        P.window_row(m, rng, f, at, a0 + 0.08, a1 - 0.08, 0.455, n, 0.13, 0.1, lit=0.7, arch=True, panes=1)
        if f != 'z':
            P.wbox(m, 'trim', f, at, a0, a1, 0.35, 0.38, 0.024)
        if f in 'xX':
            P.window_row(m, rng, f, at, a0 + 0.08, a1 - 0.08, 0.11, n, 0.15, 0.16, lit=0.6)
    for x in (-X + 0.035, X - 0.035):
        for zz in (z, Z):
            m.box('trim', (x - 0.05, 0, zz - 0.03), (x + 0.05, H - 0.03, zz + 0.03), 'xXzZ')
    P.service_door(m, 'Z', Z, -0.35, w=0.28, h=0.26, mat='hvac', roll=True)
    P.service_door(m, 'Z', Z, 0.35)
    P.ring(m, 'gold' if look < 2 else 'trim', -X, X, z, Z, H - 0.03, H, 0.036, under=True)
    neon_line(m, neon, 'zxXZ', -X, X, z, Z, H - 0.055, d=0.04, t=0.02)
    P.parapet(m, -X, X, z, Z, H, h=0.05, wall=wall, cap='gold' if look < 2 else 'trim')
    if look == 2:
        P.skylight(m, -0.45, 0.15, -0.15, 0.2, H, h=0.13, n=4)
        P.ac_unit(m, 0.52, 0.0, H, 0.24, 0.2)
        P.bulkhead(m, 0.5, 0.45, H, wall=wall, cap='trim')
        P.vent(m, 0.0, 0.48, H)
        m.box('brick', (-0.55, H, 0.38), (-0.4, H + 0.26, 0.53), 'xXzZ')
        m.box('trim', (-0.57, H + 0.26, 0.36), (-0.38, H + 0.29, 0.55))
    else:
        s = 1 if look == 0 else -1
        x0, x1 = sorted((s * 0.25, -s * 0.68))
        terrace(m, x0, x1, -0.12, 0.5, H, (fabric, 'trim', fabric))
        P.bulkhead(m, s * 0.52, 0.45, H, wall=wall, cap='gold')
        P.ac_unit(m, s * 0.52, 0.02, H, 0.24, 0.2)
    return H + 0.04


HOSTS = {'club': host_club, 'casino': host_casino, 'hotel': host_hotel, 'disco': host_disco, 'lounge': host_lounge}


def neon_host(style, shape, rng, plain=False):
    """A building with the empty board of a neon sign on its roof (none when `plain`), turned to face +Z."""
    m = Model('vegas_neon_%s_%s%s' % (style, shape, '_plain' if plain else ''))
    roof = HOSTS[style](m, rng, -HOST_D / 2, LOOKS.index(shape))
    bw, bh = BOARDS[shape]
    y0, t = roof + 0.1, 0.03
    if not plain:
        neon_board(m, bw, bh, roof, y0, t)
    turn = np.array([-1.0, 1.0, -1.0])
    m.parts = {k: ([p * turn for p in P], [n * turn for n in N]) for k, (P, N) in m.parts.items()}
    return m


def neon_board(m, bw, bh, roof, y0, t):
    for x in (-bw / 2 + 0.15, bw / 2 - 0.15):       # two posts, and their struts behind
        m.box('slate', (x - 0.03, roof, BOARD_Z + 0.02), (x + 0.03, y0, BOARD_Z + 0.08))
        m.box('slate', (x - 0.02, roof, BOARD_Z + 0.08), (x + 0.02, y0 + bh * 0.5, BOARD_Z + 0.16))
    m.box('gold', (-bw / 2, y0, BOARD_Z + 0.01), (bw / 2, y0 + bh, BOARD_Z + 0.09))
    m.box('black', (-bw / 2 + t, y0 + t, BOARD_Z), (bw / 2 - t, y0 + bh - t, BOARD_Z + 0.01))
    e = t / 2
    border(m, 'bulb', -bw / 2 + e, bw / 2 - e, y0 + e, y0 + bh - e, BOARD_Z + 0.006, 0.09, 0.013)


def write_pack(models, path, pack=PACK, materials=MATERIALS):
    """One glTF binary: a root node `pack` (GODOT_single_root) with one node and mesh per model,
    one primitive per material, the corners of each welded."""
    names = list(materials)
    j = {'asset': {'version': '2.0', 'generator': 'tools/make_vegas_buildings.py'},
         'extensionsUsed': ['GODOT_single_root'], 'scene': 0,
         'scenes': [{'nodes': [0]}], 'nodes': [{'name': pack, 'children': list(range(1, len(models) + 1))}],
         'meshes': [], 'materials': [], 'accessors': [], 'bufferViews': []}
    for n in names:
        rgb, em, metal, rough = materials[n]
        mat = {'name': n, 'pbrMetallicRoughness': {'baseColorFactor': list(rgb) + [1.0],
                                                   'metallicFactor': metal, 'roughnessFactor': rough}}
        if em:
            mat['emissiveFactor'] = list(em)
        j['materials'].append(mat)
    blob = bytearray()

    def add(arr, kind, target, minmax=False):
        while len(blob) % 4:
            blob.append(0)
        j['bufferViews'].append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': arr.nbytes, 'target': target})
        blob.extend(arr.tobytes())
        acc = {'bufferView': len(j['bufferViews']) - 1, 'componentType': 5126 if arr.dtype == np.float32 else 5125,
               'count': len(arr), 'type': kind}
        if minmax:
            acc['min'] = arr.min(0).tolist()
            acc['max'] = arr.max(0).tolist()
        j['accessors'].append(acc)
        return len(j['accessors']) - 1

    for m in models:
        prims = []
        for mat, (P, N) in m.parts.items():
            pos = np.concatenate(P).reshape(-1, 3)
            nrm = np.concatenate(N).reshape(-1, 3)
            uniq, idx = np.unique(np.round(np.hstack([pos, nrm]), 5), axis=0, return_inverse=True)
            prims.append({'attributes': {'POSITION': add(uniq[:, :3].astype(np.float32), 'VEC3', 34962, True),
                                         'NORMAL': add(uniq[:, 3:].astype(np.float32), 'VEC3', 34962)},
                          'indices': add(idx.reshape(-1).astype(np.uint32), 'SCALAR', 34963),
                          'material': names.index(mat)})
        j['meshes'].append({'name': m.name, 'primitives': prims})
        j['nodes'].append({'name': m.name, 'mesh': len(j['meshes']) - 1})
    while len(blob) % 4:
        blob.append(0)
    j['buffers'] = [{'byteLength': len(blob)}]
    js = json.dumps(j, separators=(',', ':')).encode()
    js += b' ' * (-len(js) % 4)
    out = struct.pack('<III', 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(blob))
    out += struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(blob), 0x004E4942) + bytes(blob)
    with open(path, 'wb') as f:
        f.write(out)


## Model -> catalog category (scripts/assets/model_catalog.gd).
CATS = {'vegas_casino_a': 'VEGAS_CASINO', 'vegas_casino_b': 'VEGAS_CASINO', 'vegas_casino_c': 'VEGAS_CASINO',
        'vegas_club_a': 'VEGAS_CLUB', 'vegas_club_b': 'VEGAS_CLUB', 'vegas_club_c': 'VEGAS_CLUB',
        'vegas_club_low': 'VEGAS_CLUB', 'vegas_bar_low': 'VEGAS_CLUB'}


if __name__ == '__main__':
    rng = np.random.default_rng(2026)
    models = [f(rng) for f in (casino_a, casino_b, casino_c, club_a, club_b, club_c, club_low, bar_low)]
    everything = {**MATERIALS, **DETAILS}
    write_pack(models, os.path.join(CUR, PACK + '.glb'), materials=everything)
    with open(os.path.join(CUR, PACK + '.models.json'), 'w', newline='\n') as f:
        json.dump({'file': PACK + '.glb', 'models': [{'cat': CATS[m.name], 'node': m.name} for m in models]}, f, indent='\t')
        f.write('\n')
    for m in models:
        lo, hi = m.size()
        tris = sum(len(np.concatenate(p)) for p, _ in m.parts.values())
        print('%-16s size %.3f x %.3f x %.3f  min x %.3f z %.3f  %5d triangles' % (m.name, *(hi - lo), lo[0], lo[2], tris))
    # The signs alone (no .models.json: not buildings of the game's own map).
    signs = [f() for f in SIGNS]
    write_pack(signs, os.path.join(CUR, 'vegas_signs.glb'), 'vegas_signs')
    for m in signs:
        lo, hi = m.size()
        tris = sum(len(np.concatenate(p)) for p, _ in m.parts.values())
        print('%-18s size %.3f x %.3f x %.3f  min x %.3f z %.3f  %5d triangles' % (m.name, *(hi - lo), lo[0], lo[2], tris))
    # The hosts of the neon signs (placed by name, VegasNeons: no .models.json either).
    rng = np.random.default_rng(1224)
    hosts = [neon_host(style, shape, rng) for style in HOSTS for shape in BOARDS]
    # Those whose neon was taken down by hand (VegasNeons.TAKEN_DOWN).
    hosts += [neon_host(style, shape, rng, plain=True) for style, shape in
              (('hotel', 'tall'), ('casino', 'wide'), ('club', 'square'), ('casino', 'square'))]
    write_pack(hosts, os.path.join(CUR, 'vegas_neon.glb'), 'vegas_neon', everything)
    for m in hosts:
        lo, hi = m.size()
        tris = sum(len(np.concatenate(p)) for p, _ in m.parts.values())
        print('%-26s size %.3f x %.3f x %.3f  %5d triangles' % (m.name, *(hi - lo), tris))
