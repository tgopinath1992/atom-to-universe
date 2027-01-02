"""The 3D models of Atom to Universe.  Blender -b --factory-startup -P tools/build_models.py"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE + "/../addons/bt_engine/tools")
from models_common import *

bit(); cloud(); star()
free = lambda n, ao=.5: Model(n, ground=False, ao=ao)
def noise(p, k=1.0): return (math.sin(p[0] * 3.1 * k + 1.3) * math.cos(p[1] * 2.7 * k - .4) + math.sin(p[2] * 3.7 * k + p[0] * 1.9 * k) * .7 + math.sin((p[1] + p[2]) * 6.3 * k) * .35) / 2.05
def painted(m, r, n, color, lift=None, mat=MATTE, joint=None):
    """A ball where a function gives each point its colour and its height."""
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=n, radius=1.0); cols = []
    for v in bm.verts:
        p = v.co.normalized(); cols.append(lin(color(p)) if isinstance(color(p), str) else color(p)); v.co = p * r * (1 + (lift(p) if lift else 0))
    m._put(bm, (0, 0, 0), (0, 0, 0), (1, 1, 1), cols, mat, joint, 180, raw=True)
mix = lambda a, b, t: tuple(x + (y - x) * min(max(t, 0), 1) for x, y in zip(lin(a), lin(b)))

# ---- every object fits into a ball of radius 2 ----
m = free('atom', .2); m.ball(.62, (0, 0, 0), ('#c41818', '#ff6a5a'), n=3, mat=SHINY); m.ball((.2, .13, .1), (-.2, .32, .48), '#ffd0c8', mat=GLOW)
m = free('electron', 0); m.ball(.2, (0, 0, 0), ('#1f6ae8', '#8ad0ff'), n=3, mat=SHINY); m.ball(.07, (.05, .08, .16), '#ffffff', mat=GLOW, n=1)
m = free('path', 0); m.ring(1.75, .028, (0, 0, 0), '#ffe08a', r=(90, 0, 0), n=64, m=6, mat=GLOW)
def water(n, d):
    m = free(n); m.ball(.95, (0, .25, 0), ('#b01818', '#ff5548'), n=d, mat=SHINY); m.ball((.26, .16, .1), (-.36, .78, .68), '#ffd0c8', mat=GLOW, n=2)
    for k in (-1, 1): a = math.radians(52); m.cyl(.16, .7, (.7 * k, -.25, 0), '#e8d0b0', r=(0, 0, (180 - 52) * -k), n=14); m.ball(.58, (1.28 * k, -.76, 0), ('#a8b4cc', '#ffffff'), n=d, mat=SHINY)
water('water', 4)
m = free('dna'); W = 11
for k in (0, math.pi): m.tube([(.82 * math.cos(y * 1.9 + k), y, .82 * math.sin(y * 1.9 + k)) for y in [-2 + i * 4 / 56 for i in range(57)]], .15, ('#1f5ad8', '#7ac0ff') if k == 0 else ('#2a7ae8', '#9adcff'), n=10, mat=SHINY)
for i in range(15):
    y = -1.86 + i * .265; a = y * 1.9; c = (('#e8423a', '#5ac84a'), ('#ffc62e', '#a84ad8'))[i % 2]; c = c if i % 3 else c[::-1]; p = lambda d: (d * math.cos(a), y, d * math.sin(a))
    m.tube([p(-.8), p(-.03)], .085, c[0], n=8, mat=SHINY); m.tube([p(.03), p(.8)], .085, c[1], n=8, mat=SHINY); m.ball(.11, p(0), '#ffffff', n=1)
m = free('cell'); P = [(0, -.2), (.5, -.22), (.9, -.38), (1.3, -.5), (1.68, -.44), (1.86, -.22), (1.92, 0)]; P = P + [(r, -y) for r, y in P[::-1][1:]]
m.lathe(P, (0, 0, 0), ('#a8101c', '#ff5a50'), n=44, mat=SHINY)
m = Model('tardigrade', ground=False); B, L = '#d8b48a', '#f2dcb8'
m.blob([((0, .25 + .1 * math.cos(z * 1.2), z), (.72 - .1 * abs(z), .68 - .1 * abs(z), .42), B if i % 2 else L) for i, z in enumerate((-1.3, -.85, -.35, .15, .65, 1.1))] + [((0, .3, 1.5), (.45, .44, .36), L), ((0, .22, 1.8), (.24, .22, .2), '#e8c49a')], voxel=.07, ratio=.45, edge=.5)
m.ring(.13, .05, (0, .22, 1.98), '#8a5a3a', n=14, m=6); m.ball(.1, (0, .22, 1.96), '#3a2420', n=2); m.eyes(.27, .5, 1.72, .07)
for i, z in enumerate((-1.25, -.5, .3, 1.0)):
    for k in (-1, 1):
        j = leg(k * (1 if i % 2 else -1) * .7, .1, z); m.ball((.22, .42, .24), (.5 * k, -.28, z), B, joint=j, r=(0, 0, 14 * k)); m.ball((.16, .14, .18), (.58 * k, -.62, z + .05), L, joint=j); [m.cyl(.03, .18, (.58 * k + x, -.68, z + .16), '#7a4a30', top=.004, n=5, r=(120, 0, 0), joint=j) for x in (-.08, 0, .08)]
m = Model('moss', ground=False); m.ball((2.2, .5, 2.0), (0, -1.2, 0), ('#1f5a34', '#5aa84a'), n=3, lumps=.2); R = random.Random(2)
for i in range(44): a = i * 2.4; r = .3 * math.sqrt(i); m.cyl(.07, .3 + .25 * R.random(), (r * math.cos(a), -.86 - .03 * r * r, r * math.sin(a)), ('#2f7a3a', '#a4e06a'), top=.01, n=6, bevel=0, joint=sway(1.5, -1), r=(R.uniform(-14, 14), 0, R.uniform(-14, 14)))
m = free('butterfly', .3); K, O = '#2a1a14', '#ff8a1e'
m.ball((.13, .52, .13), (0, -.3, 0), K, r=(0, 0, 0)); m.ball((.17, .28, .17), (0, .25, 0), '#4a3020'); m.ball(.17, (0, .6, 0), K); m.eyes(.1, .64, .12, .06, '#1b1512', white=True); [m.tube([(.05 * k, .72, .04), (.2 * k, 1.05, .1), (.36 * k, 1.2, .1)], [.025, .02, .04], K, n=6) for k in (-1, 1)]
for k in (-1, 1):
    for up, pts in ((1, [(0, .05), (.35, .75), (.95, 1.35), (1.55, 1.5), (1.78, 1.2), (1.6, .55), (1.2, .05), (.5, -.12)]), (0, [(0, -.05), (.6, -.1), (1.2, -.2), (1.45, -.6), (1.25, -1.1), (.8, -1.3), (.4, -.95), (.1, -.4)])):
        j = wing(k, .08 * k, .1); cx, cy = (sum(p[0] for p in pts) / 8, sum(p[1] for p in pts) / 8); f = lambda q, s: [((cx + (x - cx) * s) * k, cy + (y - cy) * s) for x, y in (q if k < 0 else q[::-1])]
        m.poly(f(pts, 1), .05, (.08 * k, .1, -.02 * (2 - up)), K, joint=j, bevel=.015); n = len(pts)
        for i in range(1, n - 1): t = [pts[0], pts[i], pts[i + 1]]; c = (sum(p[0] for p in t) / 3, sum(p[1] for p in t) / 3); m.poly([((c[0] + (x - c[0]) * .74) * k, c[1] + (y - c[1]) * .74) for x, y in (t if k < 0 else t[::-1])], .075, (.08 * k, .1, -.02 * (2 - up)), (O, '#ffb03a', '#f07014')[i % 3], joint=j, mat=SHINY)
        for i in range(1, n): q = (cx + (pts[i][0] - cx) * .9, cy + (pts[i][1] - cy) * .9); m.ball((.05, .05, .05), ((.08 + q[0]) * k, .1 + q[1], -.02 * (2 - up)), '#ffffff', n=1, joint=j)
m = Model('bloom', ground=False); m.tube([(0, -3.2, 0), (.15, -2.4, 0), (0, -1.5, 0)], [.1, .09, .1], '#4a9a3a', joint=sway(1, -3)); [m.ball((.62, .1, .3), (.72 * math.cos(a), -1.42, .72 * math.sin(a)), ('#ff5a9a', '#ffa8cc'), r=(0, -math.degrees(a), 14), joint=sway(1, -3)) for a in [i * math.tau / 9 for i in range(9)]]; m.ball((.36, .24, .36), (0, -1.38, 0), '#ffc62e', lumps=.1, joint=sway(1, -3)); [m.ball((.6, .05, .24), (.5 * k, -2.3, 0), '#58ab45', r=(0, 0, 26 * k), joint=sway(1, -3)) for k in (-1, 1)]
m = Model('whale', ground=False); D, W = '#1f5aa8', '#dce8f0'
m.blob([((0, .1, .7), (.68, .6, .95), D), ((0, .05, -.1), (.66, .58, .9), D), ((0, .1, -.9), (.4, .38, .7), D), ((0, -.22, .75), (.58, .42, .9), W), ((0, -.2, 0), (.5, .4, .7), W), ((0, .08, 1.45), (.5, .36, .36), D)], voxel=.08, ratio=.5, edge=.35)
m.tube([(0, .12, -1.2), (0, .16, -1.7), (0, .2, -2.1)], [.28, .15, .08], D, joint=tail(.35, 0, -1.0)); [m.ball((.5, .05, .24), (.4 * k, .22, -2.2), D, r=(0, 32 * k, 0), joint=tail(.35, 0, -1.0)) or m.ball((.62, .06, .24), (.95 * k, -.25, .45), '#2a6ac0', r=(0, 30 * k, -24 * k), joint=wing(k * .6, .5 * k, -.1)) for k in (-1, 1)]; m.ball((.05, .16, .2), (0, .5, -.75), D, r=(-30, 0, 0))
m.eyes(.6, .02, 1.12, .065); [m.tube([(.42 * math.sin(a), -.25 - .36 * math.cos(a), 1.35), (.5 * math.sin(a), -.24 - .42 * math.cos(a), .7), (.4 * math.sin(a), -.18 - .4 * math.cos(a), .0)], .018, '#a8bccc', n=5) for a in [-1.0 + i * .33 for i in range(7)]]; [m.ball(.04, (.5 * math.sin(a), .2 + .44 * math.cos(a), z), '#6aa0e0', n=1) for a, z in ((.5, .6), (-.6, .3), (.3, -.1), (-.3, .9), (.8, 0), (-.9, .7))]
m = free('fish', .2); m.ball((.07, .11, .2), (0, 0, 0), '#ffd24a', mat=SHINY); m.ball((.02, .11, .09), (0, 0, -.22), '#ff9a3a', joint=tail(1, 0, -.1)); m.eyes(.05, .03, .11, .022)
m = Model('everest', ground=False, ao=.8)
def hill(p):
    a = math.atan2(p.x, p.z); return a
bm = bmesh.new(); N, M = 96, 20; rows = []; cols = []
for j in range(M + 1):
    t = j / M; row = []
    for i in range(N):
        a = math.tau * i / N; rid = abs(math.sin(a * 2.5 + .6 + .5 * math.sin(a * 2))) ; rad = 2.15 * t * (1 - .17 * rid * math.sin(t * math.pi) + .05 * math.sin(a * 11 + t * 7)); h = 2.3 * (1 - t) ** 1.25 * (1 + .28 * (1 - rid) * math.sin(t * math.pi)) - 1.15 + .07 * math.sin(a * 17 + t * 21) * (t > .05)
        row.append(bm.verts.new((rad * math.sin(a), h, rad * math.cos(a)))); snow = (h + .35 + .5 * (1 - rid) + .16 * math.sin(a * 9 + t * 12)); cols.append(mix('#5f6a80', '#ffffff', snow * 2.2) if snow > 0 else mix('#4a7a4a', '#6f7a88', (h + 1.1) * 2))
    rows.append(row)
for p, q in zip(rows, rows[1:]):
    for i in range(N): bm.faces.new((p[i], q[i], q[(i + 1) % N], p[(i + 1) % N]))
m._put(bm, (0, 0, 0), (0, 0, 0), (1, 1, 1), cols, MATTE, None, 38, raw=True)
m.lathe([(0, -2.3), (.7, -2.1), (1.6, -1.65), (2.14, -1.15), (2.0, -1.1), (0, -1.1)], (0, 0, 0), ('#4a3a34', '#8a7464'), n=28); m.cyl(.02, .4, (0, 1.12, 0), '#8a5a34', n=6, bevel=0); m.poly([(0, 0), (.3, .09), (0, .18)], .02, (.01, 1.34, 0), '#e8384a', joint=sway(6, 1.1)); R = random.Random(5)
for i in range(26): a, r = i * 2.4, 1.72 + .3 * R.random(); m.cyl(.09, .26, (r * math.cos(a), -1.02, r * math.sin(a)), ('#1f5a34', '#3f8a4a'), top=.005, n=7, bevel=0)
# ---- the Earth, with its real continents in simple shapes ----
LAND = [(50, -100, 20, 30), (35, -96, 12, 18), (63, -110, 11, 38), (20, -101, 8, 7), (65, -150, 7, 14), (13, -86, 5, 5), (48, -70, 9, 12), (-8, -58, 14, 17), (-25, -61, 14, 10), (-42, -69, 12, 5), (4, -68, 8, 11), (12, 6, 9, 21), (23, 12, 12, 24), (-4, 23, 15, 13), (-22, 24, 13, 9), (8, 43, 6, 7), (-19, 47, 6, 3), (47, 12, 7, 17), (62, 17, 9, 8), (40, -4, 5, 5), (54, -2, 5, 3), (55, 42, 13, 22), (58, 90, 15, 50), (42, 90, 15, 34), (66, 130, 9, 42), (30, 106, 12, 15), (23, 79, 8, 9), (14, 77, 7, 5), (17, 102, 8, 6), (24, 46, 9, 9), (34, 56, 8, 14), (37, 138, 6, 3), (3, 102, 5, 3), (0, 114, 5, 6), (-5, 140, 4, 8), (-7, 110, 2, 6), (62, 165, 6, 14), (-25, 134, 11, 19), (-42, 172, 5, 3), (65, -18, 3, 5)]
SAND = [(23, 12, 9, 26), (24, 46, 9, 9), (-25, 132, 8, 14), (42, 96, 6, 20), (34, 58, 5, 9), (-22, 20, 6, 5), (34, -110, 5, 7)]
def near(p, L): la, lo = math.degrees(math.asin(max(-1, min(1, p.y)))), math.degrees(math.atan2(p.x, p.z)); return min(math.hypot((la - a) / c, ((lo - b + 180) % 360 - 180) / d) for a, b, c, d in L) + .13 * noise(p, 3.1), la
def earth(p):
    d, la = near(p, LAND); ice, _ = near(p, [(73, -40, 10, 15)])
    if la < -71 + 4 * noise(p, 4) or la > 83 or ice < 1: return lin('#f4fbff')
    if d > 1: return mix('#3aa8d8', '#1450a8', (d - 1) * 3)
    s, _ = near(p, SAND); g = mix('#2f8a3a', '#7ab84a', .5 + noise(p, 5))
    if s < 1.15: g = tuple(x + (y - x) * min((1.15 - s) * 4, 1) for x, y in zip(g, lin('#e0b86a')))
    return tuple(x + (y - x) * min(max((abs(la) - 58) / 14, 0), .8) for x, y in zip(g, lin('#dfe8e4')))
m = free('earth', 0); painted(m, 1.75, 6, earth, lambda p: .016 if near(p, LAND)[0] < 1 or near(p, LAND)[1] < -71 else 0, mat=SHINY)
m = free('clouds', 0); R = random.Random(11)
for i in range(30):
    y = R.uniform(-.85, .85); a = R.uniform(0, 6.28); q = math.sqrt(1 - y * y)
    for j in range(R.randint(2, 4)): b = a + j * .13; m.ball((.24 - .04 * j, .035, .17), (1.83 * q * math.sin(b), 1.83 * y + .03 * j, 1.83 * q * math.cos(b)), '#ffffff', r=(90 - math.degrees(math.asin(y)), math.degrees(b), 0), n=2)
m = free('moon', .2); painted(m, .42, 4, lambda p: mix('#9a9aa8', '#e8e6e0', .55 + noise(p, 1.6)), lambda p: -.03 * (noise(p, 3.1) > .35))
m = free('sun', 0); painted(m, 1.45, 5, lambda p: mix('#ff5a0a', '#ffe06a', .5 + .75 * noise(p, 2.2)), lambda p: .03 * noise(p, 3), mat=GLOW); R = random.Random(8)
for i in range(16):
    d = Vector((R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 1))).normalized(); e = d.orthogonal().normalized(); m.tube([d * 1.42 + e * -.22, d * (1.8 + .2 * R.random()) + e * -.12, d * (1.82 + .2 * R.random()) + e * .14, d * 1.42 + e * .26], [.07, .05, .045, .07], ('#ff7a1a', '#ffd24a'), n=6, mat=GLOW)
def planet(n, c, ring=None): m = free(n, .2); m.ball(.3, (0, 0, 0), c, n=3); ring and m.ring(.46, .05, (0, 0, 0), ring, r=(78, 0, 14), n=28, m=4)
planet('planet1', ('#a8482a', '#f08a5a')); planet('planet2', ('#c89a5a', '#f4dca8'), '#e8cfa0'); planet('planet3', ('#2a5ad8', '#8ad0ff'))
m = free('galaxy', 0); R = random.Random(3); m.ball((.34, .2, .34), (0, 0, 0), '#ffe08a', mat=GLOW, n=3); m.ball((.56, .1, .56), (0, 0, 0), '#ff9a4a', mat=GLOW, n=3)
for i in range(680):
    t = R.random() ** .75; arm = R.choice((0, 1, 0, 1, 2)) * math.pi * (1 if i % 5 else .5); a = arm + t * 5.2 + R.gauss(0, .2 + .12 * t); r = .32 + 1.65 * t + R.gauss(0, .05); z = R.gauss(0, .07 * (1.3 - t)); s = R.uniform(.03, .075); c = R.choice(('#e8f0ff', '#5a9aff', '#b05aff', '#6a5aff', '#ff5ab8', '#ffc050', '#3ad0ff', '#ff7a9a'))
    m.box((s, s, s), (r * math.cos(a), z, r * math.sin(a)), c, bevel=0, r=(R.uniform(0, 90), R.uniform(0, 90), 0), mat=GLOW)
m = free('web', 0); R = random.Random(12); N = []
for i in range(26): y = 1 - (i + .5) / 13; a = i * 2.4; q = math.sqrt(max(0, 1 - y * y)); k = R.uniform(.5, 1.62); N.append(Vector((q * math.cos(a), y, q * math.sin(a))) * k)
for i, p in enumerate(N):
    m.ball(R.uniform(.05, .1), p, R.choice(('#ff9ae0', '#8ad0ff', '#ffe08a', '#c89aff')), mat=GLOW, n=2)
    for q in sorted(N, key=lambda v: (v - p).length)[1:4]: h = (p + q) / 2 * .92; m.tube([p, h, q], [.028, .014, .028], '#7a5ae0', n=5, mat=GLOW)
m = free('orb', 0); m.ball(.1, (0, 0, 0), '#c8f0ff', mat=GLOW, n=2)
m = free('mote', 0); m.ball(.09, (0, 0, 0), '#ffffff', mat=GLOW, n=2); [m.cyl(.03, .22, (0, 0, 0), '#ffffff', top=.002, n=5, bevel=0, r=r, mat=GLOW) for r in ((0, 0, 0), (180, 0, 0), (0, 0, 90), (0, 0, -90), (90, 0, 0), (-90, 0, 0))]
m = free('bubble', 0); m.ball(.12, (0, 0, 0), '#bfeaff', mat=SHINY, n=2); m.ball(.03, (.04, .05, .09), '#ffffff', mat=GLOW, n=1)
m = free('halo', 0); m.ring(1.0, .02, (0, 0, 0), '#ffffff', r=(90, 0, 0), n=56, m=5, mat=GLOW)
# ---- the explorer who comes along through all sizes ----
def bell(m): m.ring(.24, .03, (0, 1.03, 0), '#ffc83a', r=(90, 0, 0), n=20); m.box((.3, .4, .16), (0, .52, -.24), '#dfe6f0', bevel=.06)
human('explorer', '#c98a5a', '#2a1a14', '#ffffff', '#ffffff', 'bun', hat='visor', hatc='#8fe8ff', hold=bell, shoes='#ffc83a')
save(HERE + '/../assets/models.bin')
