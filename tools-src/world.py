"""Builds the landscape of one area: heights, masks and plant positions. Run: python world.py <walk/data dir> <ca|tx|fl>

Coordinates: x is right, s is distance ahead of the start. In Godot, z = -s.
"""
import json
import os
import sys

import numpy as np

AREA = sys.argv[2]
out = f"{sys.argv[1]}/{AREA}"
os.makedirs(out, exist_ok=True)
GATE = 60.0  # how far along the crossing is
R = np.random.default_rng({"tx": 7, "ca": 11, "fl": 15}[AREA])
LAT = R.random((512, 512))


def vn(x, y):
    xi, yi = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - xi, y - yi
    fx = fx**3 * (fx * (fx * 6 - 15) + 10)
    fy = fy**3 * (fy * (fy * 6 - 15) + 10)
    g = lambda a, b: LAT[a % 512, b % 512]
    return (g(xi, yi) * (1 - fx) + g(xi + 1, yi) * fx) * (1 - fy) + (g(xi, yi + 1) * (1 - fx) + g(xi + 1, yi + 1) * fx) * fy


def fbm(x, y, o=5, ridge=False):
    s, a = 0, 0.5
    for i in range(o):
        n = vn(x + i * 37.3, y + i * 91.7)
        if ridge:
            n = 1 - abs(2 * n - 1)
        s = s + a * n
        a *= 0.5
        x, y = x * 2.03, y * 2.03
    return s


def sm(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def road_x(s):
    return 5 * np.sin(s / 62) + 3 * np.sin(s / 27 + 1) - 3 * np.sin(1.0) + sm(60, 200, s) * 6 - np.clip(s - 260, 0, None) ** 2 * 0.0007


def fence_x(s):
    return road_x(s) + 9.5 + 1.5 * np.sin(s / 48) - sm(300, 500, s) * 2


def pad(x, s):
    """1 on the level ground of the crossing, 0 away from it."""
    u, v = x - fence_x(s), s - GATE
    return sm(-34, -24, u) * (1 - sm(34, 62, u)) * sm(-24, -13, v) * (1 - sm(19, 31, v))


def height(x, s):
    h = land(x, s)
    level = {"tx": 0.55, "ca": 0.6, "fl": 0.0}[AREA]
    k = pad(x, s)
    return h * (1 - k) + (level + 0.02 * (fbm(x / 1.7, s / 1.7, 3) - 0.45)) * k


def land(x, s):
    if AREA == "fl":  # reclaimed harbor land: flat, with a quay wall past the fence
        d, fd = x - road_x(s), x - fence_x(s)
        lawn = sm(13, 30, -d) * (0.5 * fbm(x / 22, s / 22, 3) + 0.10 * (fbm(x / 2.5, s / 2.5, 3) - 0.45))
        return lawn - sm(35.6, 36.4, fd) * 7.0
    h = hills(x, s)
    if AREA == "ca":  # the land breaks off to a beach and the ocean on the left
        e = x - road_x(s) + 40 + 9 * np.sin(s / 41) + 16 * (fbm(x / 31, s / 31, 3) - 0.5)
        keep = sm(-26, 0, e)
        beach = -15.2 + 4.2 * sm(-75, -22, e) + 0.5 * fbm(x / 12, s / 12, 3)
        h = h * keep + beach * (1 - keep)
    return h


def hills(x, s):
    d = x - road_x(s)
    fd = x - fence_x(s)
    base = 0.9 * np.sin(s / 58) + sm(230, 620, s) * 26 + 1.2 * np.sin(s / 33 + 2) * sm(10, 60, s)
    base = base - 2.3 * np.exp(-(((s - 152 - 0.25 * d) / 9.0) ** 2))  # a dry wash
    if AREA == "ca":
        base = base - sm(230, 620, s) * 18
    left, right = np.clip(-d - 7, 0, None), np.clip(fd - 3, 0, None)
    up = 0.35 if AREA == "ca" else 1.0
    hill = up * sm(0, 95, left) * (9 + 13 * fbm(x / 90, s / 90, 4)) + left * 0.012 - sm(0, 120, right) * 4 + sm(120, 420, right) * 20 * fbm(x / 140, s / 140, 4)
    rough = sm(2.6, 14, np.abs(d)) * (fbm(x / 9, s / 9, 4) - 0.45) * 1.1 + sm(2, 5, np.abs(d)) * (fbm(x / 1.7, s / 1.7, 3) - 0.45) * 0.22
    rough = rough * (1 - 0.75 * np.exp(-((fd / 2.2) ** 2)))
    ad = np.abs(d)
    rut = -0.055 * np.exp(-(((ad - 0.82) / 0.2) ** 2)) + 0.035 * np.exp(-((d / 0.35) ** 2)) + 0.07 * np.exp(-(((ad - 2.5) / 0.35) ** 2))
    return base + hill + rough + rut * (1 - sm(600, 700, s)) + 0.03 * (fbm(x / 0.8, s / 0.8, 3) - 0.45)


def grid(name, x0, x1, s0, s1, st, sink=None):
    """Writes per vertex: height, normal xyz, distance from road, distance from fence."""
    xs, ss = np.arange(x0, x1 + 1e-6, st), np.arange(s0, s1 + 1e-6, st)
    X, S = np.meshgrid(xs, ss)
    H = height(X, S)
    e = 0.2
    nx = (height(X - e, S) - height(X + e, S)) / (2 * e)
    ns = (height(X, S - e) - height(X, S + e)) / (2 * e)
    n = np.stack([nx, np.ones_like(nx), -ns], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    if sink:
        a, b, c, d = sink
        H = np.where((X > a + st) & (X < b - st) & (S > c + st) & (S < d - st), H - 3, H)
    lat, fd = X - road_x(S), X - fence_x(S)
    np.concatenate([H[..., None], n, lat[..., None], fd[..., None]], -1).astype("<f4").tofile(f"{out}/{name}.bin")
    return dict(x0=x0, s0=s0, step=st, nx=len(xs), ns=len(ss))


near = (-44, 72, -24, 232)
meta = dict(near=grid("near", *near, 0.4), far=grid("far", -440, 360, -240, 860, 4, near))

A = np.linspace(0, 2 * np.pi, 721)[:-1]
meta["rings"] = []
for r, h in ((1500, 95), (2600, 230), (4200, 420)):
    p = np.stack([np.cos(A), np.sin(A)], -1) * r / 900
    soft = fbm(p[:, 0] + r, p[:, 1] + r, 4)
    prof = h * (0.35 + 1.5 * np.clip(soft - 0.30, 0, None) + 0.22 * fbm(p[:, 0] * 3 + r, p[:, 1] * 3, 5, True))
    if AREA == "ca":  # open ocean to the left, hills to the right
        prof = prof * (0.04 + 0.75 * sm(-0.35, 0.35, np.sin(A)))
    if AREA == "fl":
        prof = prof * 0.0 + 6 * (np.sin(A) < 0.1)
    meta["rings"].append(dict(r=r, h=[round(float(v), 1) for v in prof]))

pts = []
PARK = (-13.2, 50.0)  # the parked SUV: distance from fence, distance ahead


def h1(x, s):
    return float(height(np.array(float(x)), np.array(float(s))))


def put(kind, x, s, sc, sinkd=0.0):
    pts.append([kind, round(float(x), 2), round(h1(x, s) - sinkd, 3), round(float(-s), 2), round(float(R.random() * 6.283), 2), round(float(sc), 2)])


def busy(x, s):
    """Places people use: the crossing, and the way up to it."""
    u, v = x - float(fence_x(s)), s - GATE
    return (-23 < u < 27 and -13 < v < 20) or (0 < u < 60 and -13 < v < 8) or (-2.9 < u < 0 and -24 < v < 44) or (-11.5 < u < -7.5 and -60 < v < 75)


def scatter(kinds, n, xr, sr, m, sc, clump=0.0, sinkd=0.05, fm=0.8):
    c = t = 0
    while c < n and t < n * 30:
        t += 1
        s = R.uniform(*sr)
        x = float(road_x(s)) + R.uniform(*xr)
        if abs(x - road_x(s)) < m or abs(x - fence_x(s)) < fm:
            continue
        if busy(x, s) or (AREA == "ca" and h1(x, s) < -9):
            continue
        if clump and vn(np.array(x / 7 + 50), np.array(s / 7 + 9)) < clump + 0.18 * (R.random() - 0.5):
            continue
        put(kinds[R.integers(len(kinds))], x, s, R.uniform(*sc), sinkd)
        c += 1


sr = (-20, 240)
if AREA == "tx":
    scatter(["rooibos_a", "rooibos_b", "rooibos_c", "rooibos_d"], 1500, (-46, 40), sr, 3.4, (0.9, 2.0), 0.42)
    scatter(["lucida_c", "lucida_d", "lucida_e", "lucida_f"], 330, (-60, 44), sr, 5, (0.8, 1.35), 0.45)
    scatter(["othonna_d", "othonna_e", "othonna_f"], 260, (-60, 44), sr, 5, (0.8, 1.4), 0.4)
    scatter(["burchellii_small", "burchellii_medium"], 62, (-75, -8), sr, 8, (0.7, 1.15), 0, 0.1)
    scatter(["burchellii_small"], 16, (17, 48), sr, 8, (0.7, 1.1), 0, 0.1)
    scatter(["grass_c", "grass_d", "grass_e"], 6500, (-30, 20), sr, 2.7, (1.0, 2.2), 0.47, 0.02, 0.3)
    scatter(["grass_c", "grass_d", "grass_e"], 4200, (-7, 9.3), sr, 2.4, (0.9, 2.0), 0.40, 0.02, 0.2)
    scatter(["rooibos_a", "rooibos_b", "rooibos_c"], 260, (3.6, 8.8), sr, 3.4, (0.9, 2.1), 0.3, 0.05, 0.5)
    scatter(["lucida_e", "lucida_f", "othonna_f"], 70, (4.2, 8.4), sr, 4.2, (0.8, 1.3), 0, 0.05, 0.8)
    scatter(["rock_a", "rock_b", "rock_c"], 600, (-34, 26), sr, 2.7, (0.6, 1.7), 0, 0.04, 0.4)
    scatter(["stone_a", "stone_b", "stone_c", "stone_d"], 5200, (-9, 9.2), sr, 0.35, (0.35, 1.3), 0, 0.008, 0.2)
    scatter(["stone_a", "stone_b", "stone_c"], 2600, (-3.2, 3.2), sr, 1.15, (0.3, 0.9), 0, 0.006, 0.2)
    scatter(["boulder_5", "boulder_6"], 95, (-42, 26), sr, 4.2, (0.6, 1.5), 0, 0.15, 1.2)
    scatter(["boulder_3", "boulder_2"], 30, (-60, -9), sr, 9, (0.7, 1.4), 0, 0.3, 1.2)
    scatter(["saguaro_a", "saguaro_b", "saguaro_c"], 34, (-85, -12), (5, 260), 12, (0.75, 1.2), 0, 0.1)
    scatter(["saguaro_a", "saguaro_b"], 10, (22, 80), (20, 260), 12, (0.8, 1.1), 0, 0.1)
    scatter(["cholla_a", "cholla_b"], 80, (-34, 24), sr, 4.6, (0.8, 1.35), 0, 0.04, 1.2)
    scatter(["pear_a", "pear_b"], 75, (-26, 24), sr, 4.0, (0.8, 1.4), 0, 0.03, 1.0)
    scatter(["branch_a", "branch_b", "branch_c"], 110, (-22, 9), sr, 3.2, (0.6, 1.3), 0, -0.03, 0.6)
    # far hills, simple versions only
    scatter(["lucida_e", "othonna_e", "rooibos_a"], 2600, (-190, 150), (240, 620), 6, (1.2, 2.6), 0.35)
    scatter(["burchellii_small"], 240, (-200, 150), (240, 620), 9, (0.7, 1.4))
    scatter(["saguaro_a", "saguaro_b", "saguaro_c"], 60, (-200, 150), (240, 600), 12, (0.8, 1.2))
    scatter(["lucida_e", "rooibos_a"], 900, (-190, -60), (-60, 240), 6, (1.3, 2.4), 0.35)
elif AREA == "ca":
    scatter(["lucida_c", "lucida_d", "lucida_e", "lucida_f"], 620, (-60, 44), sr, 4, (0.7, 1.3), 0.42)
    scatter(["othonna_d", "othonna_e", "othonna_f"], 700, (-60, 44), sr, 4, (0.8, 1.5), 0.4)
    scatter(["burchellii_small", "burchellii_medium"], 90, (-60, 44), sr, 7, (0.7, 1.1), 0, 0.1)
    scatter(["grass_c", "grass_d", "grass_e"], 9500, (-40, 24), sr, 2.7, (1.0, 2.4), 0.42, 0.02, 0.3)
    scatter(["rock_a", "rock_b", "rock_c"], 420, (-50, 30), sr, 2.7, (0.6, 1.9), 0, 0.04, 0.4)
    scatter(["stone_a", "stone_b", "stone_c", "stone_d"], 3000, (-9, 9.2), sr, 0.35, (0.35, 1.2), 0, 0.008, 0.2)
    scatter(["boulder_5", "boulder_6", "boulder_3"], 90, (-60, 30), sr, 4.2, (0.6, 1.6), 0, 0.15, 1.2)
    scatter(["pear_a", "pear_b"], 45, (-30, 26), sr, 4.0, (0.8, 1.4), 0, 0.03, 1.0)
    scatter(["palm_a", "palm_b"], 34, (-36, -9), sr, 5, (0.8, 1.2), 0, 0.1)
    scatter(["palm_a", "palm_b"], 26, (18, 90), (-20, 260), 5, (0.8, 1.2), 0, 0.1)
    scatter(["lucida_e", "othonna_e"], 2600, (-60, 260), (240, 620), 6, (1.2, 2.6), 0.35)
    scatter(["burchellii_small"], 260, (-50, 260), (240, 620), 9, (0.7, 1.4))
    scatter(["lucida_e", "othonna_e"], 900, (44, 170), (-60, 240), 6, (1.3, 2.4), 0.35)
else:
    lawn = (-75, -15)
    scatter(["grass_c", "grass_d", "grass_e"], 9000, (-40, -14), sr, 14, (0.9, 1.7), 0.30, 0.02)
    scatter(["lucida_c", "lucida_d", "lucida_e", "lucida_f"], 260, lawn, sr, 16, (0.8, 1.4), 0.4)
    scatter(["burchellii_small", "burchellii_medium"], 60, lawn, sr, 17, (0.8, 1.2), 0, 0.1)
    scatter(["palm_a", "palm_b"], 60, lawn, (-20, 260), 15, (0.85, 1.25), 0, 0.1)
    for k, q in enumerate(range(-16, 236, 13)):  # a row of palms along the harbor road
        if not 44 < q < 82:
            put(["palm_a", "palm_b"][k % 2], float(road_x(q)) - 6.5, q, 1.0 + 0.1 * (k % 3), 0.1)
    scatter(["palm_a", "palm_b", "lucida_e"], 700, (-300, -75), (-60, 620), 9, (0.9, 1.5), 0.3)

# fence panels, 2.5 m each, laid end to end along the curve
pan, s = [], -150.0
while s < 640:
    dx = float(fence_x(s + 0.01) - fence_x(s)) / 0.01
    L = (1 + dx * dx) ** 0.5
    mid = s + 1.25 / L
    xm = float(fence_x(mid))
    if abs(mid - GATE) > 4.7:  # the gate goes here
        pan.append([round(xm, 3), round(h1(xm, mid), 3), round(-mid, 3), round(float(np.arctan2(-dx, 1)), 4)])
    s += 2.5 / L

tw = [[float(road_x(q)) + ox, h1(float(road_x(q)) + ox, q), -q] for q, ox in ({"tx": ((95.0, -46), (330.0, -60)), "ca": ((104.0, -24), (330.0, 40)), "fl": ((112.0, -30),)}[AREA])]
px = float(fence_x(PARK[1])) + PARK[0]
meta.update(
    points=pts, panels=pan, gate=GATE, towers=tw,
    path=[[round(float(q), 2), round(float(road_x(q)), 3), round(float(fence_x(q)), 3)] for q in np.arange(-30, 240, 1.0)],
    suv=[px, h1(px, PARK[1]), -PARK[1]],
)
json.dump(meta, open(f"{out}/world.json", "w"), separators=(",", ":"))
q = np.arange(0, 220.0)
print(len(pts), "things", len(pan), "panels; steepest road step per meter", np.abs(np.diff(height(road_x(q), q))).max().round(3))
