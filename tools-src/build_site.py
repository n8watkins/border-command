"""The crossing and its surroundings: gatehouse, gate, tent, water stand, rails, palms, ferry, containers and skies.
Run: blender -b --factory-startup -P build_site.py -- <walk dir> <assets-src dir> [name filter]
Blender is z-up; +y here becomes -z (along the fence) in Godot, +x is toward the far side of the border."""
import math
import os
import random
import runpy
import sys

import bpy
from mathutils import Matrix, Vector

WALK, SRC, *ONLY = sys.argv[sys.argv.index("--") + 1 :]
# the shape tools live in build_props.py; run it with a filter that matches nothing
sys.argv = ["build_props.py", "--", f"{WALK}/models", "nothing"]
kit = runpy.run_path(os.path.join(os.path.dirname(os.path.abspath(__file__)), "build_props.py"))
mat, Build, export = kit["mat"], kit["Build"], kit["export"]
rnd = random.Random(3)


def paints():
    return dict(
        teal=mat("teal", (0.02, 0.20, 0.21), 0.45, 0.2), wall=mat("wall", (0.62, 0.56, 0.46), 0.85), navy=mat("navy", (0.015, 0.03, 0.06), 0.5),
        steel=mat("steel", (0.32, 0.33, 0.34), 0.42, 0.8), dark=mat("dark", (0.03, 0.032, 0.035), 0.6), amber=mat("amber", (0.85, 0.42, 0.02), 0.5),
        white=mat("white", (0.78, 0.77, 0.73), 0.8), glass=mat("carglass", (0.02, 0.05, 0.055), 0.08), lamp=mat("lamp", (1, 0.95, 0.85), 0.4, emit=(1.0, 0.86, 0.62)),
        concrete=mat("pale", (0.45, 0.43, 0.40), 0.95), wood=mat("wood", (0.30, 0.19, 0.10), 0.8), blue=mat("blue", (0.03, 0.14, 0.42), 0.35),
        water=mat("jugwater", (0.35, 0.62, 0.78), 0.1), red=mat("red", (0.45, 0.03, 0.02), 0.5), canvas=mat("canvas", (0.70, 0.68, 0.62), 0.95),
    )


def gatehouse(walk=False):
    """Origin at the gate, on the fence line. Our side is -x. walk: with one desk, for the few who come on foot beside the car lanes."""
    p = paints()
    b = Build("walkway" if walk else "gatehouse")
    # canopy over both lanes
    for x in (-6.3, -0.9):
        for y in (-4.9, 0.0, 4.9):
            if y == 0.0 and x == -0.9:
                continue
            b.box((x, y, 1.85), (0.24, 0.24, 3.7), p["steel"], bevel=0.015)
            b.box((x, y, 0.35), (0.5, 0.5, 0.7), p["concrete"], bevel=0.03)
    roof = Build("walkroof" if walk else "roof")  # its own piece, so the view from above can look through it
    roof.box((-3.6, 0, 3.86), (6.6, 11.0, 0.32), p["white"], bevel=0.02)
    for s in (-1, 1):  # two roof slopes with standing seams
        t = Matrix.Rotation(s * math.radians(13), 3, "Y")
        roof.box((-3.6 + s * 1.78, 0, 4.42), (3.72, 11.4, 0.09), p["teal"], t)
        for k in range(20):
            roof.box((-3.6 + s * 1.78, -5.5 + k * 0.58, 4.49), (3.72, 0.035, 0.06), p["teal"], t)
    roof.box((-3.6, 0, 4.84), (0.3, 11.44, 0.1), p["teal"])
    for y in (-1.7, 1.7):
        roof.box((-3.6, y, 3.68), (1.5, 0.22, 0.05), p["lamp"])
        roof.box((-0.28, y, 3.86), (0.04, 0.5, 0.26), p["dark"])
    roof.box((-0.27, 0, 4.0), (0.05, 5.4, 0.62), p["navy"])
    # desks: one per lane, with a screen, a scanner and a sneeze guard
    if walk:  # a steel table for bags instead of the second one
        b.box((-3.5, 2.0, 0.80), (1.9, 0.62, 0.05), p["steel"], bevel=0.01)
        for x in (-4.3, -2.7):
            for y in (1.76, 2.24):
                b.tube((x, y, 0), (x, y, 0.79), 0.022, p["steel"])
        b.box((-3.5, 2.0, 0.28), (1.7, 0.5, 0.03), p["steel"])
        for x in (-5.4, -4.2, -3.0, -1.8):
            b.tube((x, 2.75, 0), (x, 2.75, 1.05), 0.025, p["steel"])
        for z in (0.55, 1.05):
            b.tube((-5.4, 2.75, z), (-1.8, 2.75, z), 0.025, p["steel"])
    for s in (-1,) if walk else (-1, 1):
        y = 1.0 * s
        b.box((-3.35, y, 0.52), (0.55, 1.25, 1.04), p["white"], bevel=0.02)
        b.box((-3.35, y, 1.07), (0.68, 1.36, 0.05), p["teal"], bevel=0.01)
        b.box((-3.45, y + 0.36 * s, 1.30), (0.04, 0.42, 0.28), p["dark"], Matrix.Rotation(math.radians(10), 3, "Y"), bevel=0.006)
        b.tube((-3.43, y + 0.36 * s, 1.09), (-3.43, y + 0.36 * s, 1.2), 0.02, p["dark"])
        b.box((-3.25, y - 0.25 * s, 1.12), (0.22, 0.30, 0.06), p["dark"], bevel=0.01)
        # lane rails lead people past the desk
        for yy in (y * 2.75,):
            for x in (-5.4, -4.2, -3.0, -1.8):
                b.tube((x, yy, 0), (x, yy, 1.05), 0.025, p["steel"])
            for z in (0.55, 1.05):
                b.tube((-5.4, yy, z), (-1.8, yy, z), 0.025, p["steel"])
    # the booth beside the lanes
    b.box((-4.4, -7.1, 1.35), (3.0, 2.6, 2.7), p["wall"], bevel=0.03)
    b.box((-4.4, -7.1, 2.78), (3.5, 3.1, 0.16), p["teal"], bevel=0.02)
    b.box((-2.89, -7.1, 1.65), (0.04, 1.8, 0.95), p["glass"])
    b.box((-4.4, -5.79, 1.65), (1.6, 0.04, 0.95), p["glass"])
    b.box((-5.0, -8.42, 1.05), (0.95, 0.05, 2.1), p["teal"], bevel=0.01)
    b.box((-4.8, -7.1, 3.1), (0.9, 0.8, 0.5), p["steel"], bevel=0.03)
    # where the fence stops
    for y in (-4.85, 4.85):
        b.box((0, y, 2.0), (0.32, 0.32, 5.6), p["steel"], bevel=0.02)
    if walk:
        return [b.done(), roof.done()]
    leaf = Build("leaf")  # one sliding half, closed when centered on 0
    for k in range(17):
        leaf.box((0, -2.2 + k * 0.275, 1.35), (0.04, 0.04, 2.4), p["steel"])
    for z in (0.16, 1.3, 2.55):
        leaf.box((0, 0, z), (0.08, 4.7, 0.09), p["teal"])
    for y in (-2.32, 2.32):
        leaf.box((0, y, 1.35), (0.09, 0.09, 2.5), p["teal"])
    leaf.box((0.05, 0, 1.75), (0.03, 0.9, 0.5), p["amber"])
    export("gatehouse", [b.done(), roof.done(), leaf.done()])


def crossing():
    """The car lanes, in pieces that world.gd puts in place. +x is toward Mexico, +y along the fence toward the people on foot."""
    p = paints()
    obs = gatehouse(True)
    # what stands beside each lane: the origin is the middle of the lane on the fence line, the driver's side is -y
    i = Build("island")
    out = [(-5.6, -2.05), (2.6, -2.05), (3.3, -2.35), (3.3, -3.2), (2.6, -3.5), (-5.6, -3.5), (-6.0, -3.2), (-6.0, -2.35)]
    n = len(out)
    for k in range(n):
        (x0, y0), (x1, y1) = out[k], out[(k + 1) % n]
        i.face([(x0, y0, 0), (x0, y0, 0.15), (x1, y1, 0.15), (x1, y1, 0)], p["amber"])
    i.face([(x, y, 0.15) for x, y in out][::-1], p["concrete"])
    # the booth: 2.7 by 1.15 m, glass all around above the counter, a door to the lane
    cx, cy = -2.85, -2.76
    x0, x1, y0, y1 = cx - 1.35, cx + 1.35, cy - 0.575, cy + 0.575
    i.box((cx, y0, 0.70), (2.7, 0.06, 1.1), p["wall"], bevel=0.01)
    i.box((x0, cy, 0.70), (0.06, 1.15, 1.1), p["wall"], bevel=0.01)
    i.box((x1, cy, 0.70), (0.06, 1.15, 1.1), p["wall"], bevel=0.01)
    i.box((cx - 0.93, y1, 0.70), (0.84, 0.06, 1.1), p["wall"], bevel=0.01)
    i.box((cx + 0.93, y1, 0.70), (0.84, 0.06, 1.1), p["wall"], bevel=0.01)
    for x in (x0, x1):
        for y in (y0, y1):
            i.box((x, y, 1.45), (0.09, 0.09, 2.6), p["dark"], bevel=0.01)
    for x in (cx - 0.5, cx + 0.5):
        i.box((x, y1, 1.45), (0.06, 0.07, 2.6), p["dark"], bevel=0.008)
        i.box((x, y0, 1.45), (0.05, 0.06, 2.6), p["dark"], bevel=0.008)
    for z in (1.25, 2.42):
        i.box((cx, y0, z), (2.7, 0.07, 0.06), p["dark"])
        if z > 2:  # the door is open below that
            i.box((cx, y1, z), (2.7, 0.07, 0.06), p["dark"])
        for x in (x0, x1):
            i.box((x, cy, z), (0.07, 1.15, 0.06), p["dark"])
    i.box((cx, cy, 2.62), (3.05, 1.42, 0.16), p["white"], bevel=0.03)
    i.box((cx, cy, 2.62), (3.09, 1.46, 0.07), p["teal"])
    i.box((cx, cy, 2.525), (1.4, 0.18, 0.03), p["lamp"])
    i.box((x1 - 0.32, cy, 1.02), (0.5, 1.05, 0.04), p["steel"])  # counter with a screen, and a stool
    i.box((x1 - 0.28, cy - 0.1, 1.28), (0.05, 0.46, 0.30), p["dark"], Matrix.Rotation(math.radians(-8), 3, "Y"), bevel=0.006)
    i.box((x1 - 0.48, cy + 0.05, 1.05), (0.16, 0.40, 0.02), p["dark"])
    i.tube((cx, cy, 0.15), (cx, cy, 0.78), 0.03, p["steel"])
    i.tube((cx, cy, 0.78), (cx, cy, 0.84), 0.18, p["dark"], 16)
    # posts of the canopy, bollards, and the reader on the way in
    for x in (-5.0, 1.0):
        i.box((x, cy, 2.45), (0.26, 0.26, 4.9), p["steel"], bevel=0.02)
        i.box((x, cy, 0.62), (0.42, 0.42, 0.95), p["amber"], bevel=0.03)
    for x, y in ((3.05, -2.45), (3.05, -3.1), (2.2, -2.3), (-0.2, -2.3), (-5.55, -2.3), (-5.55, -3.2)):
        i.tube((x, y, 0.1), (x, y, 1.1), 0.075, p["amber"], 14)
        i.ball((x, y, 1.1), (0.15, 0.15, 0.09), p["amber"], 14)
        i.tube((x, y, 0.80), (x, y, 0.90), 0.078, p["white"], 14, None, False)
    i.box((1.9, -2.42, 0.85), (0.10, 0.10, 1.4), p["steel"])
    i.box((1.9, -2.36, 1.55), (0.34, 0.20, 0.30), p["dark"], bevel=0.03)
    i.box((-6.0 + 0.32, -2.76, 0.62), (0.40, 0.34, 0.95), p["wall"], bevel=0.03)  # what moves the barrier
    i.box((-6.0 + 0.32, -2.76, 1.12), (0.44, 0.38, 0.06), p["teal"], bevel=0.01)
    obs.append(i.done())
    a = Build("arm")  # turns around its origin, over the lane toward +y
    a.tube((-0.06, 0, 0), (0.12, 0, 0), 0.07, p["dark"], 14)
    a.box((0, -0.45, 0), (0.07, 0.5, 0.16), p["dark"], bevel=0.02)
    for k in range(9):
        a.box((0, 0.10 + 0.21 + k * 0.42, 0), (0.05, 0.42, 0.10), p["red"] if k % 2 else p["white"])
    obs.append(a.done())
    r = Build("plazaroof")  # a flat canopy over the booths; origin in the middle of the lanes, on the fence line
    X0, X1, Y = -7.4, 2.6, 8.7
    r.box(((X0 + X1) / 2, 0, 5.18), (X1 - X0, Y * 2, 0.55), p["white"], bevel=0.03)
    for x, d in ((X0 - 0.02, 0.05), (X1 + 0.02, 0.05)):
        r.box((x, 0, 5.02), (d, Y * 2 + 0.06, 0.16), p["teal"])
    for y in (-Y - 0.02, Y + 0.02):
        r.box(((X0 + X1) / 2, y, 5.02), (X1 - X0, 0.05, 0.16), p["teal"])
    for lane in (5.1, 0.1, -4.9):
        for x in (-5.2, -2.4, 0.6):
            r.box((x, lane, 4.89), (1.3, 0.26, 0.05), p["lamp"])
        r.box((X1 + 0.10, lane, 5.45), (0.10, 1.9, 0.72), p["dark"], bevel=0.02)  # the sign of the lane
    for x in (X0 + 0.8, X1 - 0.8):
        r.box((x, 0, 4.86), (0.16, Y * 2 - 0.4, 0.10), p["steel"])
    obs.append(r.done())
    # secondary inspection: cars drive in from the road (+x) and out at the far end
    s = Build("bays")
    t = Build("bayroof")
    lines = [6.8, 3.4, 0.0, -3.4, -6.8]
    for y in lines:
        for x in (-5.7, 5.7):
            s.box((x, y, 1.6), (0.18, 0.18, 3.2), p["steel"], bevel=0.015)
            s.box((x, y, 0.45), (0.30, 0.30, 0.9), p["amber"], bevel=0.02)
    t.box((0, 0, 3.32), (13.2, 14.6, 0.26), p["white"], bevel=0.03)
    for x in (-6.62, 6.62):
        t.box((x, 0, 3.32), (0.05, 14.66, 0.14), p["teal"])
    for y in (-7.32, 7.32):
        t.box((0, y, 3.32), (13.2, 0.05, 0.14), p["teal"])
    for y in lines[:-1]:
        for x in (-3.4, 3.4):
            t.box((x, y - 1.7, 3.17), (1.4, 0.22, 0.05), p["lamp"])
    obs += [s.done(), t.done()]
    w = Build("bench")  # with some shade, for whoever waits; looks toward +y
    for x in (-3.3, 0, 3.3):
        w.box((x, -0.75, 1.25), (0.09, 0.09, 2.5), p["steel"], bevel=0.01)
    w.box((0, -0.35, 2.52), (7.4, 1.7, 0.06), p["teal"], Matrix.Rotation(math.radians(6), 3, "X"))
    for x in (-2.2, 0, 2.2):
        for k in range(4):
            w.box((x, -0.62 + k * 0.11, 0.45), (1.9, 0.09, 0.035), p["wood"], bevel=0.008)
        for k in range(3):
            w.box((x, -0.72, 0.62 + k * 0.12), (1.9, 0.03, 0.09), p["wood"], bevel=0.008)
        for e in (-0.7, 0.7):
            w.box((x + e, -0.45, 0.22), (0.05, 0.42, 0.44), p["steel"])
            w.box((x + e, -0.74, 0.62), (0.05, 0.03, 0.50), p["steel"])
    obs.append(w.done())
    d = Build("delineator")
    d.tube((0, 0, 0), (0, 0, 0.05), 0.17, p["dark"], 14)
    d.tube((0, 0, 0.05), (0, 0, 1.0), 0.045, p["amber"], 10, 0.04)
    for z in (0.70, 0.86):
        d.tube((0, 0, z), (0, 0, z + 0.08), 0.047, p["white"], 10, None, False)
    obs.append(d.done())
    c = Build("closed")  # what shuts a lane nobody works yet: a board on legs with two lamps
    for y in (-1.0, 1.0):
        c.box((0, y, 0.55), (0.06, 0.06, 1.1), p["steel"])
        c.box((0, y, 0.03), (0.75, 0.07, 0.06), p["dark"])
        c.ball((0.0, y, 1.2), (0.16, 0.16, 0.18), p["amber"], 12)
    for z in (0.52, 0.95):
        for k in range(8):
            c.box((0, -1.05 + 0.15 + k * 0.30, z), (0.04, 0.30, 0.22), p["red"] if k % 2 else p["white"])
    obs.append(c.done())
    g = Build("gatepost")
    g.box((0, 0, 2.0), (0.32, 0.32, 5.6), p["steel"], bevel=0.02)
    obs.append(g.done())
    export("crossing", obs)


def camp():
    p = paints()
    t = Build("tent")  # 8 x 6 m, open toward the road (+x here)
    for x in (-3, 3):
        for y in (-4, 0, 4):
            t.tube((x, y, 0), (x, y, 2.4), 0.045, p["steel"])
    for y in (-4, 0, 4):
        for s in (-1, 1):
            t.tube((s * 3, y, 2.4), (0, y, 3.7), 0.04, p["steel"])
    n = 10
    for s in (-1, 1):
        for k in range(n):
            y0, y1 = -4.15 + 8.3 * k / n, -4.15 + 8.3 * (k + 1) / n
            sag = lambda y: 0.05 * math.sin((y + 4.15) / 4.15 * math.pi) ** 2
            t.face([(s * 3.25, y0, 2.3), (s * 3.25, y1, 2.3), (0, y1, 3.74 - sag(y1)), (0, y0, 3.74 - sag(y0))], p["canvas"], smooth=True)
            t.face([(s * 3.25, y0, 2.02), (s * 3.25, y1, 2.02), (s * 3.25, y1, 2.3), (s * 3.25, y0, 2.3)], p["canvas"])
    t.face([(-3.05, -4.1, 0.03), (-3.05, 4.1, 0.03), (-3.05, 4.1, 2.3), (-3.05, -4.1, 2.3)], p["canvas"])
    for y in (-4.1, 4.1):
        t.face([(-3.05, y, 0.03), (0.4, y, 0.03), (0.4, y, 3.5), (-3.05, y, 2.3)], p["canvas"])
    for y in (-2.6, 0, 2.6):  # benches along the back
        t.box((-2.3, y, 0.45), (0.45, 2.0, 0.06), p["wood"], bevel=0.01)
        for yy in (-0.8, 0.8):
            t.box((-2.3, y + yy, 0.21), (0.4, 0.06, 0.42), p["steel"])
    t.box((3.27, 0, 2.16), (0.03, 3.0, 0.24), p["navy"])
    w = Build("waterstand")
    w.box((0, 0, 0.76), (0.75, 2.0, 0.05), p["white"], bevel=0.01)
    for x in (-0.3, 0.3):
        for y in (-0.9, 0.9):
            w.tube((x, y, 0), (x, y, 0.75), 0.02, p["steel"])
    for y in (-0.55, 0.05):  # drink coolers
        w.tube((0, y, 0.79), (0, y, 1.24), 0.17, p["amber"], 20)
        w.tube((0, y, 1.24), (0, y, 1.33), 0.18, p["white"], 20)
        w.box((0.19, y, 0.86), (0.06, 0.04, 0.05), p["white"])
    for i in range(4):
        for j in range(3):
            w.tube((-0.18 + j * 0.11, 0.5 + i * 0.1, 0.79), (-0.18 + j * 0.11, 0.5 + i * 0.1, 0.98), 0.033, p["water"], 10)
            w.tube((-0.18 + j * 0.11, 0.5 + i * 0.1, 0.98), (-0.18 + j * 0.11, 0.5 + i * 0.1, 1.01), 0.016, p["blue"], 8)
    for k in range(3):
        w.box((-0.1, -0.5 + k * 0.52, 0.14), (0.42, 0.46, 0.27), p["water"], bevel=0.02)
    w.tube((-0.45, 0, 0), (-0.45, 0, 2.5), 0.03, p["steel"])
    for k in range(8):  # umbrella
        a, c = TAU * k / 8, TAU * (k + 1) / 8
        q = lambda e, r, z: (-0.45 + math.cos(e) * r, math.sin(e) * r, z)
        w.face([q(a, 1.55, 2.12), q(c, 1.55, 2.12), (-0.45, 0, 2.62)], p["teal"] if k % 2 else p["white"])
    r = Build("rail")  # one 2 m length of queue rail
    for y in (-1, 1):
        r.tube((y, 0, 0), (y, 0, 1.05), 0.022, p["steel"])
        r.box((y, 0, 0.012), (0.3, 0.3, 0.024), p["dark"])
    for z in (0.55, 1.03):
        r.tube((-1, 0, z), (1, 0, z), 0.018, p["amber"] if z > 1 else p["steel"])
    m = Build("mast")  # floodlights
    m.box((0, 0, 0.3), (0.7, 0.7, 0.6), p["concrete"], bevel=0.04)
    m.tube((0, 0, 0.5), (0, 0, 9), 0.09, p["steel"], 10, 0.055)
    m.box((0, 0, 8.9), (0.1, 1.9, 0.1), p["steel"])
    for y in (-0.8, -0.27, 0.27, 0.8):
        m.box((0.12, y, 8.75), (0.14, 0.42, 0.34), p["dark"], Matrix.Rotation(math.radians(35), 3, "Y"), bevel=0.02)
        m.box((0.18, y, 8.70), (0.02, 0.36, 0.28), p["lamp"], Matrix.Rotation(math.radians(35), 3, "Y"))
    f = Build("flag")
    f.tube((0, 0, 0), (0, 0, 8), 0.05, p["white"], 12, 0.035)
    f.ball((0, 0, 8.04), (0.14, 0.14, 0.14), p["amber"], 12)
    N = 14
    pt = lambda i, z: (0.05 + 0.0 + i / N * 2.0, 0.13 * math.sin(i * 0.75 + z) * min(1, i / 4), 7.75 - z * 1.2 - 0.10 * (i / N) ** 2)
    for i in range(N):
        for j in range(6):
            a, c = j / 6, (j + 1) / 6
            u, z = (i + 0.5) / N, (j + 0.5) / 6  # two amber chevrons on navy
            h = abs(u - 0.5) * 1.7 + 0.18
            gold = 0.16 < u < 0.84 and (h < z < h + 0.17 or h + 0.27 < z < h + 0.44)
            f.face([pt(i, a), pt(i + 1, a), pt(i + 1, c), pt(i, c)], p["amber"] if gold else p["navy"], smooth=True)
    j = Build("barrier")  # concrete road barrier with a painted top
    prof = [(-0.30, 0), (-0.30, 0.10), (-0.13, 0.34), (-0.09, 0.82), (0.09, 0.82), (0.13, 0.34), (0.30, 0.10), (0.30, 0)]
    for k in range(len(prof) - 1):
        (x0, z0), (x1, z1) = prof[k], prof[k + 1]
        for e in range(6):
            y0, y1 = -1.5 + e * 0.5, -1.0 + e * 0.5
            j.face([(x0, y0, z0), (x0, y1, z0), (x1, y1, z1), (x1, y0, z1)], p["amber"] if z0 > 0.3 and e % 2 else p["concrete"])
    for s in (-1, 1):
        j.face([(x, s * 1.5, z) for x, z in prof][:: s], p["concrete"])
    export("camp", [x.done() for x in (t, w, r, m, f, j)])


TAU = math.tau


def palm():
    """Two palms. The trunk leans a little; the crown is a ring of bent, feathered leaves."""
    for name, h, lean, seed in (("palm_a", 8.5, 0.9, 1), ("palm_b", 6.2, 0.4, 2)):
        rr = random.Random(seed)
        obs = []
        for kind, leaves, cuts in (("near_palm", 26, 22), ("far_palm", 13, 7)):
            bark = mat("palmbark", (0.17, 0.12, 0.08), 0.95)
            green = mat("palmleaf", (0.055, 0.105, 0.025), 0.6)
            dry = mat("palmdry", (0.23, 0.15, 0.06), 0.9)
            b = Build(kind)
            seg = 14 if kind[0] == "n" else 5
            at = lambda t: Vector((lean * t * t, 0.15 * math.sin(t * 3), h * t))
            for i in range(seg):
                t0, t1 = i / seg, (i + 1) / seg
                b.tube(at(t0) - Vector((0, 0, 0.3 if i == 0 else 0)), at(t1), 0.20 - 0.06 * t0 + (0.07 if i == 0 else 0), bark, 9 if kind[0] == "n" else 6, 0.185 - 0.06 * t1 + 0.012, False)
            top = at(1.0)
            b.ball(top, (0.42, 0.42, 0.5), bark, 8)
            rr.seed(seed)
            for k in range(leaves):
                ring = k / leaves
                a = k * 2.399 + rr.uniform(-0.15, 0.15)
                up = 1.15 - ring * 1.95  # young leaves stand, old ones hang
                L = rr.uniform(2.3, 2.9) * (0.85 if ring < 0.2 else 1)
                m = dry if ring > 0.9 else green
                d = Vector((math.cos(a), math.sin(a), 0))
                side = Vector((-math.sin(a), math.cos(a), 0))
                spine = []
                p, e = top + Vector((0, 0, 0.12)), up
                for q in range(cuts + 1):
                    spine.append((p.copy(), e))
                    p += (d * math.cos(e) + Vector((0, 0, math.sin(e)))) * (L / cuts)
                    e -= 1.75 / cuts * (0.5 + q / cuts)
                for q in range(1, cuts):
                    f = q / cuts
                    (p0, e0), (p1, _) = spine[q], spine[q + 1]
                    w = 0.62 * math.sin(min(1, f * 1.25 + 0.12) * math.pi * 0.86) ** 0.7
                    along = (p1 - p0).normalized()
                    for s in (-1, 1):
                        out = side * s * w + along * w * 0.45 - Vector((0, 0, w * 0.45))
                        th = (p1 - p0) * (0.55 if kind[0] == "n" else 1.0)
                        b.face([p0, p0 + th, p0 + th * 0.6 + out], m)
            obs.append(b.done(80))
        export(name, obs)


def harbor():
    p = paints()
    hull = mat("hull", (0.02, 0.055, 0.12), 0.4)
    b = Build("ferry")  # lies along y, its gangway side toward -x at x=0
    L, W = 46.0, 11.0
    ribs = 22
    def ring(k):
        t = k / ribs * 2 - 1
        w = W / 2 * (1 - max(0, t - 0.45) ** 2 * 3.0) if t > 0 else W / 2 * (1 - max(0, -t - 0.8) ** 2 * 3)
        y = t * L / 2
        sheer = 0.9 * max(0, t) ** 2
        return [(W / 2 - w * 0.78, y * 0.965, -1.6), (W / 2 - w, y, 1.2 + sheer), (W / 2 - w, y, 2.4 + sheer), (W / 2 + w, y, 2.4 + sheer), (W / 2 + w, y, 1.2 + sheer), (W / 2 + w * 0.78, y * 0.965, -1.6)]
    for k in range(ribs):
        a, c = ring(k), ring(k + 1)
        for i, m in ((0, hull), (1, p["white"]), (3, p["white"]), (4, hull)):
            b.face([a[i], c[i], c[i + 1], a[i + 1]], m, smooth=True)
        b.face([a[2], c[2], c[3], a[3]], p["teal"])
    for r in (ring(0), ring(ribs)):
        b.face(r, hull)
    for z, y0, y1, w in ((3.7, -20, 13, 9.4), (6.2, -18, 10, 8.6)):
        b.box((W / 2, (y0 + y1) / 2, z), (w, y1 - y0, 2.5), p["white"], bevel=0.06)
        for s in (-1, 1):
            for q in range(int((y1 - y0) / 1.6)):
                b.box((W / 2 + s * w / 2, y0 + 1.0 + q * 1.6, z + 0.2), (0.04, 1.1, 0.95), p["glass"])
        b.box((W / 2, (y0 + y1) / 2, z + 1.3), (w + 0.7, y1 - y0 + 0.9, 0.14), p["teal"])
    b.box((W / 2, 6, 8.7), (6.4, 5, 2.3), p["white"], bevel=0.08)
    b.box((W / 2, 8.52, 9.0), (5.8, 0.05, 1.0), p["glass"])
    for s in (-1, 1):
        b.box((W / 2 + s * 3.21, 6.4, 9.0), (0.04, 3.4, 1.0), p["glass"])
        b.tube((W / 2 + s * 1.6, -9, 7.4), (W / 2 + s * 1.6, -9.5, 11), 0.65, p["amber"], 16)
        b.tube((W / 2 + s * 1.6, -9.5, 11), (W / 2 + s * 1.6, -9.6, 11.7), 0.66, p["dark"], 16)
    b.tube((W / 2, 5.4, 9.8), (W / 2, 5.4, 14), 0.09, p["steel"])
    for k in range(9):  # life rings
        b.ball((W / 2 - 4.75, -18 + k * 3.6, 4.9), (0.08, 0.6, 0.6), p["amber"], 10)
    g = Build("gangway")  # from the quay (0,0,0) up to the deck at x=6
    for s in (-1, 1):
        for q in range(7):
            g.tube((q, s * 0.9, q * 0.36), (q, s * 0.9, q * 0.36 + 1.05), 0.025, p["steel"])
        g.tube((0, s * 0.9, 1.05), (6, s * 0.9, 3.21), 0.03, p["amber"])
    g.face([(-0.4, -0.9, 0.03), (6, -0.9, 2.2), (6, 0.9, 2.2), (-0.4, 0.9, 0.03)], p["steel"])
    obs = [b.done(), g.done()]
    c = Build("container")  # 6 m, ribbed; color comes from the game
    paint = mat("boxpaint", (0.8, 0.8, 0.8), 0.6)
    c.box((0, 0, 1.3), (2.34, 6.0, 2.5), paint)
    for s in (-1, 1):
        for k in range(20):
            c.box((s * 1.19, -2.8 + k * 0.295, 1.3), (0.06, 0.15, 2.3), paint)
        for y in (-2.96, 2.96):
            c.box((s * 1.16, y, 1.3), (0.16, 0.16, 2.6), paint)
        c.tube((s * 0.45, 3.04, 0.2), (s * 0.45, 3.04, 2.45), 0.025, p["steel"])
    for z in (0.08, 2.54):
        for s in (-1, 1):
            c.box((s * 1.16, 0, z), (0.14, 6.05, 0.14), paint)
    obs.append(c.done())
    k = Build("crane")  # ship-to-shore gantry
    for x in (-7, 7):
        for y in (-6, 6):
            k.box((x, y, 12), (0.9, 0.9, 24), p["amber"], bevel=0.05)
            k.box((x, y, 0.4), (1.5, 2.6, 0.8), p["dark"], bevel=0.05)
        k.box((x, 0, 9), (0.7, 12, 0.8), p["amber"])
    for y in (-6, 6):
        k.box((0, y, 23.6), (15, 0.9, 1.1), p["amber"])
        k.tube((-7, y, 9), (7, y, 23), 0.22, p["amber"])
    for y in (-2, 2):
        k.box((10, y, 25), (56, 0.6, 1.3), p["amber"])
    for q in range(28):
        k.tube((-17 + q * 2, -2, 25), (-15 + q * 2, 2, 25), 0.1, p["amber"], 6)
    k.box((-10, 0, 27), (7, 4.4, 3), p["white"], bevel=0.05)
    for y in (-2, 2):
        k.tube((-2, y, 25), (5, y, 38), 0.25, p["amber"])
        k.tube((12, y, 25), (5, y, 38), 0.25, p["amber"])
        k.tube((5, y, 38), (36, y, 25.5), 0.09, p["steel"], 6)
    k.box((18, 0, 23.4), (2.2, 2.4, 2.2), p["white"], bevel=0.05)
    obs.append(k.done())
    q = Build("bollard")
    q.tube((0, 0, 0), (0, 0, 0.45), 0.2, p["dark"], 14, 0.16)
    q.ball((0, 0, 0.48), (0.52, 0.52, 0.24), p["dark"], 14)
    obs.append(q.done())
    for name, near in (("near_mesh", True), ("far_mesh", False)):  # chain-link panel, 2.5 m; the mesh is a texture-free lattice
        f = Build(name)
        f.box((0, 0, 1.6), (0.07, 0.07, 3.3), p["steel"])
        for z in (0.12, 2.95):
            f.tube((-1.25, 0, z), (1.25, 0, z), 0.024, p["steel"], 6)
        if near:
            for s in (-1, 1):
                for i in range(-18, 19):
                    a, c0 = i * 0.14, 2.8
                    x0, z0, x1, z1 = a - s * c0 / 2, 0.14, a + s * c0 / 2, 2.94
                    lo, hi = sorted(((-1.25 - x0) / (x1 - x0), (1.25 - x0) / (x1 - x0)))
                    lo, hi = max(0, lo), min(1, hi)
                    if hi - lo > 0.01:
                        A, B = Vector((x0, 0, z0)), Vector((x1, 0, z1))
                        f.tube(A.lerp(B, lo), A.lerp(B, hi), 0.0035, p["steel"], 3, None, False)
        for z in (3.08, 3.2, 3.32):
            f.tube((-1.25, 0.08 + (z - 3.08), z), (1.25, 0.08 + (z - 3.08), z), 0.006, p["steel"], 4)
        obs.append(f.done())
    export("harbor", obs)


def skies():
    """Half-size skies, and where the sun is in each."""
    import numpy as np

    for src, dst in (("evening_road_01_puresky", None), ("qwantani_sunset_puresky", "sky_ca"), ("citrus_orchard_puresky", "sky_fl")):
        im = bpy.data.images.load(f"{SRC}/{src}.hdr")
        w, h = im.size
        a = np.empty(w * h * 4, np.float32)
        im.pixels.foreach_get(a)
        a = a.reshape(h, w, 4)[..., :3].sum(-1)
        y, x = np.unravel_index(a.argmax(), a.shape)
        print(f"SKY {src} {w}x{h} sun at azimuth {(x / w - 0.5) * 360:.1f}, height {(y / h - 0.5) * 180:.1f}, brightest {a.max():.0f}, mean {a.mean():.2f}", flush=True)
        if dst:
            im.scale(2048, 1024)
            im.filepath_raw = f"{WALK}/tex/{dst}.hdr"
            im.file_format = "HDR"
            im.save()


for fn in (gatehouse, crossing, camp, palm, harbor, skies):
    if ONLY and fn.__name__ not in ONLY:
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    fn()
