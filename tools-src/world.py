"""Builds the landscape: heights, masks and plant positions. Run: python world.py <walk/data dir>

Coordinates: x is right, s is distance ahead of the start. In Godot, z = -s.
"""
import json
import sys

import numpy as np

out = sys.argv[1]
R = np.random.default_rng(7)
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


def height(x, s):
    d = x - road_x(s)
    fd = x - fence_x(s)
    base = 0.9 * np.sin(s / 58) + sm(230, 620, s) * 26 + 1.2 * np.sin(s / 33 + 2) * sm(10, 60, s)
    base = base - 2.3 * np.exp(-(((s - 152 - 0.25 * d) / 9.0) ** 2))  # the wash
    left, right = np.clip(-d - 7, 0, None), np.clip(fd - 3, 0, None)
    hill = sm(0, 95, left) * (9 + 13 * fbm(x / 90, s / 90, 4)) + left * 0.012 - sm(0, 120, right) * 4 + sm(120, 420, right) * 20 * fbm(x / 140, s / 140, 4)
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


near = (-36, 44, -24, 232)
meta = dict(near=grid("near", *near, 0.4), far=grid("far", -440, 360, -240, 860, 4, near))

A = np.linspace(0, 2 * np.pi, 721)[:-1]
meta["rings"] = []
for r, h in ((1500, 95), (2600, 230), (4200, 420)):
    p = np.stack([np.cos(A), np.sin(A)], -1) * r / 900
    soft = fbm(p[:, 0] + r, p[:, 1] + r, 4)
    prof = h * (0.35 + 1.5 * np.clip(soft - 0.30, 0, None) + 0.22 * fbm(p[:, 0] * 3 + r, p[:, 1] * 3, 5, True))
    meta["rings"].append(dict(r=r, h=[round(float(v), 1) for v in prof]))

pts = []
KEEP = [(-9.5, 13, 5.0), (10, 138, 4.5)]  # clearings: the parked SUV, and the find in the wash


def h1(x, s):
    return float(height(np.array(float(x)), np.array(float(s))))


def put(kind, x, s, sc, sinkd=0.0):
    pts.append([kind, round(float(x), 2), round(h1(x, s) - sinkd, 3), round(float(-s), 2), round(float(R.random() * 6.283), 2), round(float(sc), 2)])


def scatter(kinds, n, xr, sr, m, sc, clump=0.0, sinkd=0.05, fm=0.8):
    c = t = 0
    while c < n and t < n * 30:
        t += 1
        s = R.uniform(*sr)
        x = float(road_x(s)) + R.uniform(*xr)
        if abs(x - road_x(s)) < m or abs(x - fence_x(s)) < fm:
            continue
        if any((x - a) ** 2 + (s - b) ** 2 < q * q for a, b, q in KEEP):
            continue
        if clump and vn(np.array(x / 7 + 50), np.array(s / 7 + 9)) < clump + 0.18 * (R.random() - 0.5):
            continue
        put(kinds[R.integers(len(kinds))], x, s, R.uniform(*sc), sinkd)
        c += 1


sr = (-20, 240)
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
# placed by hand for the opening view: kind, distance from road, distance ahead, scale
for k, dx, s, sc in [
    ("saguaro_a", -12, 38, 1.05), ("cholla_a", -6.4, 21, 1.35), ("pear_a", 5.6, 7.0, 1.3), ("pear_b", 6.4, 5.2, 1.0),
    ("boulder_5", 6.3, 8.6, 1.2), ("boulder_6", -5.2, 6.5, 1.5), ("lucida_d", 6.9, 17, 1.0), ("rooibos_a", 5.4, 13, 1.8),
    ("boulder_3", -16, 27, 1.0),
]:
    put(k, float(road_x(s)) + dx, s, sc, 0.06)

# fence panels, 2.5 m each, laid end to end along the curve
pan, s = [], -150.0
while s < 640:
    dx = float(fence_x(s + 0.01) - fence_x(s)) / 0.01
    L = (1 + dx * dx) ** 0.5
    mid = s + 1.25 / L
    xm = float(fence_x(mid))
    pan.append([round(xm, 3), round(h1(xm, mid), 3), round(-mid, 3), round(float(np.arctan2(-dx, 1)), 4)])
    s += 2.5 / L

# boot prints follow the road edge, then turn to the fence in the wash
END = 141.0


def print_x(s):
    side = 1.75 + 0.35 * np.sin(s / 11)
    turn = sm(END - 16, END, s)
    return float(road_x(s) + side * (1 - turn) + turn * (fence_x(s) - road_x(s) - 1.0))


steps, s, foot = [], 2.0, 0
while s < END:
    dx = (print_x(s + 0.2) - print_x(s - 0.2)) / 0.4
    a = float(np.arctan2(-dx, 1))  # heading, as a Godot y rotation
    o = 0.10 if foot else -0.10
    steps.append([round(print_x(s) + o * np.cos(a), 3), round(-s + -o * np.sin(a), 3), round(a + (-0.1 if foot else 0.1) + R.normal(0, 0.05), 3), foot])
    foot ^= 1
    s += (0.74 + R.normal(0, 0.03)) / (1 + dx * dx) ** 0.5

tw = [[float(road_x(q)) + ox, h1(float(road_x(q)) + ox, q), -q] for q, ox in ((95.0, -46), (330.0, -60))]
meta.update(
    points=pts, panels=pan, steps=steps, towers=tw,
    path=[[round(float(q), 2), round(float(road_x(q)), 3), round(float(fence_x(q)), 3)] for q in np.arange(-30, 240, 1.0)],
    suv=[-9.5, min(h1(a, b) for a in (-10.4, -8.6) for b in (11.5, 14.5)), -13.0],
    find=[float(fence_x(END)) - 1.0, h1(float(fence_x(END)) - 1.0, END), -END],
)
json.dump(meta, open(f"{out}/world.json", "w"), separators=(",", ":"))
q = np.arange(0, 220.0)
print(len(pts), "things", len(pan), "panels", len(steps), "prints; steepest road step per meter", np.abs(np.diff(height(road_x(q), q))).max().round(3))
