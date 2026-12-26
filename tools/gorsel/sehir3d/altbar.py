"""The menu bar under the thumb and its pictures, modelled and rendered.
Units are the screen's; everything is seen straight from above, lit from the upper left.
Usage: bpy-python altbar.py <out dir> [piece ...]"""
import math
import sys
import bpy
import bmesh

OUT = sys.argv[1]
WANT = sys.argv[2:]
SCALE = 3


def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.cycles.samples = 96
    s.cycles.use_denoising = True
    s.render.film_transparent = True
    s.view_settings.view_transform = "Khronos PBR Neutral"
    s.render.image_settings.color_mode = "RGBA"
    w = bpy.data.worlds.new("w")
    s.world = w
    w.use_nodes = True
    n, l = w.node_tree.nodes, w.node_tree.links
    # A sky with bright and dark bands, so gilding has something to mirror.
    co = n.new("ShaderNodeTexCoord")
    mp = n.new("ShaderNodeMapping")
    mp.inputs["Rotation"].default_value = (0.5, 0.9, 0.3)
    gr = n.new("ShaderNodeTexWave")
    gr.inputs["Scale"].default_value = 0.55
    gr.inputs["Distortion"].default_value = 1.5
    ra = n.new("ShaderNodeValToRGB")
    ra.color_ramp.elements[0].color = (0.05, 0.07, 0.11, 1)
    ra.color_ramp.elements[1].color = (0.95, 0.88, 0.76, 1)
    l.new(co.outputs["Generated"], mp.inputs[0])
    l.new(mp.outputs[0], gr.inputs[0])
    l.new(gr.outputs["Color"], ra.inputs[0])
    l.new(ra.outputs[0], n["Background"].inputs[0])
    n["Background"].inputs[1].default_value = 0.55


def lamp(at, size, power, tint=(1, 0.93, 0.82)):
    d = bpy.data.lights.new("a", "AREA")
    d.size = size
    d.energy = power
    d.color = tint
    o = bpy.data.objects.new("a", d)
    o.location = at
    bpy.context.collection.objects.link(o)
    c = o.constraints.new("TRACK_TO")
    t = bpy.data.objects.new("t", None)
    bpy.context.collection.objects.link(t)
    c.target = t


def shoot(name, w, h, tilt=0.0, scale=SCALE):
    cam = bpy.data.cameras.new("c")
    cam.type = "ORTHO"
    cam.ortho_scale = max(w, h)
    cam.clip_end = 5000
    o = bpy.data.objects.new("c", cam)
    r = 900
    o.location = (0, -r * math.sin(tilt), r * math.cos(tilt))
    o.rotation_euler = (tilt, 0, 0)
    bpy.context.collection.objects.link(o)
    s = bpy.context.scene
    s.camera = o
    s.render.resolution_x = int(w * scale)
    s.render.resolution_y = int(h * scale)
    lamp((-260, 330, 420), 160, 4.2e6)
    lamp((300, 60, 300), 260, 0.7e6, (0.6, 0.78, 1.0))
    s.render.filepath = "%s/%s.png" % (OUT, name)
    bpy.ops.render.render(write_still=True)


def stuff(name, color, metal=0.0, rough=0.4, coat=0.0, grain=0.0, size=0.05, tint2=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    b = n["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    b.inputs["Coat Weight"].default_value = coat
    b.inputs["Coat Roughness"].default_value = 0.12
    if grain or tint2:
        co = n.new("ShaderNodeTexCoord")
        no = n.new("ShaderNodeTexNoise")
        no.inputs["Scale"].default_value = size
        no.inputs["Detail"].default_value = 6
        l.new(co.outputs["Object"], no.inputs["Vector"])
        if grain:
            bu = n.new("ShaderNodeBump")
            bu.inputs["Strength"].default_value = grain
            bu.inputs["Distance"].default_value = 1.0
            l.new(no.outputs["Fac"], bu.inputs["Height"])
            l.new(bu.outputs[0], b.inputs["Normal"])
        if tint2:
            mx = n.new("ShaderNodeMix")
            mx.data_type = "RGBA"
            mx.inputs[6].default_value = (*color, 1)
            mx.inputs[7].default_value = (*tint2, 1)
            l.new(no.outputs["Fac"], mx.inputs[0])
            l.new(mx.outputs[2], b.inputs["Base Color"])
    return m


def gold():
    return stuff("gold", (0.83, 0.52, 0.16), 1.0, 0.24, grain=0.05, size=0.12)


def navy():
    return stuff("navy", (0.007, 0.020, 0.050), 0.0, 0.5, 0.2, 0.05, 0.08, (0.011, 0.030, 0.070))


def rounded(w, h, r, x=0.0, y=0.0, n=10):
    out = []
    for cx, cy, a in [(w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)]:
        for i in range(n + 1):
            t = math.radians(a + 90 * i / n)
            out.append((x + cx + r * math.cos(t), y + cy + r * math.sin(t)))
    return out


def curve(loops, mat, z=0.0, depth=0.0, bevel=0.0, fill=True):
    """Flat shape with holes, raised and softened; or (fill False) a round moulding along the loop."""
    c = bpy.data.curves.new("k", "CURVE")
    c.dimensions = "2D" if fill else "3D"
    if fill:
        c.fill_mode = "BOTH"
        c.extrude = depth
    c.bevel_depth = bevel
    c.bevel_resolution = 6
    for pts in loops:
        s = c.splines.new("POLY")
        s.points.add(len(pts) - 1)
        for p, q in zip(s.points, pts):
            p.co = (q[0], q[1], 0, 1)
        s.use_cyclic_u = True
    o = bpy.data.objects.new("k", c)
    o.location.z = z
    o.data.materials.append(mat)
    bpy.context.collection.objects.link(o)
    return o


def lathe(profile, mat, at=(0, 0, 0), steps=96, wave=None):
    """Turned piece: [(radius, height)]; wave(angle, radius) adds to the height."""
    bm = bmesh.new()
    rows = []
    for r, z in profile:
        row = []
        for i in range(steps):
            a = math.tau * i / steps
            row.append(bm.verts.new((r * math.cos(a), r * math.sin(a), z + (wave(a, r) if wave else 0))))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        for i in range(steps):
            bm.faces.new((a[i], a[(i + 1) % steps], b[(i + 1) % steps], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("l")
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    o = bpy.data.objects.new("l", me)
    o.location = at
    me.materials.append(mat)
    bpy.context.collection.objects.link(o)
    return o


def ball(x, y, z, r, mat, squash=1.0):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=(x, y, z), segments=24, ring_count=14)
    o = bpy.context.object
    o.scale.z = squash
    bpy.ops.object.shade_smooth()
    o.data.materials.append(mat)
    return o


def box(x, y, z, w, d, h, mat, bevel=0.0, turn=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z + h / 2), rotation=(0, 0, turn))
    o = bpy.context.object
    o.scale = (w, d, h)
    if bevel:
        bpy.ops.object.transform_apply(location=False, rotation=False)
        m = o.modifiers.new("b", "BEVEL")
        m.width = bevel
        m.segments = 3
    o.data.materials.append(mat)
    return o


# --- The bar: everything that stretches is the same along its stretch.

def zemin():
    """The tray: lacquered wood under a gilt cornice. 60 wide, 116 high; stretched sideways."""
    na, go = navy(), gold()
    box(0, -8, -8, 400, 116, 8, na)
    for y, z, r in [(50, 4, 4.6), (43.4, 1.5, 1.7)]:
        bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=400, location=(0, y, z), rotation=(0, math.pi / 2, 0), vertices=48)
        bpy.ops.object.shade_smooth()
        bpy.context.object.data.materials.append(go)
    shoot("alt_zemin", 60, 116)


def goz():
    """One tab: a panel sunk into the tray behind a thin gilt bead. 132 x 104, corners 26."""
    na, go = navy(), gold()
    deep = stuff("deep", (0.012, 0.050, 0.105), 0.0, 0.5, 0.2, 0.04, 0.05, (0.008, 0.036, 0.078))
    curve([rounded(127, 99, 17), rounded(119, 91, 14)], na, 1, 3, 2.0)
    curve([rounded(123, 95, 15)], deep, -5, 1)
    curve([rounded(120, 92, 14.5)], go, 5.2, bevel=1.3, fill=False)
    shoot("alt_goz", 132, 104)


def madalyon(name="alt_madalyon", dark=False):
    """The seat of the map button: a turned gilt ring with flutes round a dish of teal enamel. 156 x 156."""
    go = gold()
    teal = stuff("teal", (0.0, 0.17, 0.18), 0.0, 0.25, 0.8, 0.03, 0.06, (0.01, 0.30, 0.29))
    if dark:
        teal = stuff("deep", (0.010, 0.045, 0.100), 0.0, 0.3, 0.6, 0.03, 0.06, (0.018, 0.075, 0.15))
    na = navy()
    lathe([(74, -6), (75, 2), (73, 6), (70, 8), (68, 6)], go)
    lathe([(70, 0), (69, 8), (62, 8), (60, 0)], na)
    lathe([(68.5, 6), (66, 10.5), (62.5, 11.5), (59, 9), (57.5, 4)], go, steps=288, wave=lambda a, r: 1.7 * abs(math.sin(a * 18)) if 59 < r < 68 else 0)
    lathe([(58, 4), (56, 7.5), (53.5, 7), (52.5, 3)], go)
    lathe([(54, 5), (48, 0), (38, -4), (22, -6.5), (0.001, -7)], teal)
    shoot(name, 156, 156)


def sikke():
    """The same in navy, for the round buttons that float over the map."""
    madalyon("alt_sikke", True)


def kunye():
    """The name plate over the medallion's foot. 100 x 32, corners 15."""
    na, go = navy(), gold()
    curve([rounded(94, 27, 13)], na, 0, 2, 1.0)
    curve([rounded(93, 26, 12.6)], go, 3, bevel=1.6, fill=False)
    shoot("alt_kunye", 100, 32)


# --- Pictures: small models seen from the front and above.

def sehir():
    """Our town: walls with towers, clay roofs, a keep with a banner. No mosque."""
    stone = stuff("stone", (0.62, 0.52, 0.38), 0, 0.8, 0, 0.35, 0.5, (0.42, 0.34, 0.25))
    clay = stuff("clay", (0.52, 0.13, 0.05), 0, 0.65, 0.1, 0.4, 0.6, (0.36, 0.09, 0.04))
    lead = stuff("lead", (0.10, 0.15, 0.20), 0.3, 0.45, 0.2, 0.2, 0.4)
    lime = stuff("lime", (0.78, 0.70, 0.56), 0, 0.8, 0, 0.2, 0.5)
    dark = stuff("dark", (0.05, 0.025, 0.015), 0, 0.7)
    red = stuff("red", (0.62, 0.02, 0.015), 0, 0.5, 0.2)
    grass = stuff("grass", (0.10, 0.20, 0.04), 0, 0.9, 0, 0.5, 0.5, (0.20, 0.26, 0.07))
    go = gold()
    lathe([(47, -9), (50, -2), (47, 1), (0.001, 1)], grass)
    spots = []
    for i in range(6):
        a = math.radians(60 * i)
        spots.append((41 * math.cos(a), 36 * math.sin(a)))
    for i in range(6):
        (x0, y0), (x1, y1) = spots[i], spots[(i + 1) % 6]
        n = math.hypot(x1 - x0, y1 - y0)
        t = math.atan2(y1 - y0, x1 - x0)
        box((x0 + x1) / 2, (y0 + y1) / 2, 0, n, 5, 14, stone, 0.5, t)
        for k in range(5):
            f = (k + 0.5) / 5
            box(x0 + (x1 - x0) * f, y0 + (y1 - y0) * f, 13.5, n / 9, 5.4, 4, stone, 0.5, t)
    for x, y in spots:
        lathe([(8.5, 0), (7.5, 20), (9, 21), (9, 25), (0.001, 25)], stone, (x, y, 0), 28)
        for k in range(8):
            t = math.radians(45 * k)
            box(x + 7.6 * math.cos(t), y + 7.6 * math.sin(t), 24.5, 3, 3.6, 4, stone, 0.4, t)
    # The gate in the front wall, between two towers with leaden caps.
    box(0, -33, 0, 16, 9, 21, stone, 0.6)
    for k in (-5, 0, 5):
        box(k, -33, 20.5, 3.4, 9.4, 4, stone, 0.4)
    for x in (-12.5, 12.5):
        lathe([(6.5, 0), (6, 29), (7.4, 30), (7.4, 33), (0.001, 33)], lime, (x, -34, 0), 8)
        lathe([(8, 32.5), (4.4, 42), (0.001, 53)], lead, (x, -34, 0), 32)
        ball(x, -34, 53.5, 1.4, go)
    box(0, -37.3, 0, 9, 1.4, 11, dark)
    bpy.ops.mesh.primitive_cylinder_add(radius=4.5, depth=1.4, location=(0, -37.3, 11), rotation=(math.pi / 2, 0, 0))
    bpy.context.object.data.materials.append(dark)

    def house(x, y, w, d, h, t=0.0):
        box(x, y, 0, w, d, h, lime, 0.4, t)
        bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=1, radius2=0.28, depth=1, location=(x, y, h + 3.5), rotation=(0, 0, t + math.pi / 4))
        o = bpy.context.object
        o.scale = (w * 0.86, d * 0.86, 8)
        o.data.materials.append(clay)
    house(-20, -10, 17, 14, 12)
    house(20, -11, 17, 14, 13)
    house(-22, 11, 15, 13, 15)
    house(22, 11, 15, 13, 15)
    # The keep.
    box(0, 6, 0, 22, 20, 34, lime, 0.7)
    for x in (-5, 5):
        box(x, -4.4, 20, 3.6, 1, 7, dark)
    box(0, 6, 34, 26, 24, 3.5, stone, 0.6)
    house(0, 6, 21, 19, 37)
    bpy.ops.mesh.primitive_cylinder_add(radius=0.8, depth=26, location=(0, 6, 58))
    bpy.context.object.data.materials.append(go)
    ball(0, 6, 71.5, 1.8, go)
    bm = bmesh.new()
    rows = []
    for i in range(13):
        f = i / 12
        rows.append([bm.verts.new((0.8 + f * 21, 6 + 2.4 * math.sin(f * 6), z - f * 1.5)) for z in (70, 57)])
    for a, b in zip(rows, rows[1:]):
        bm.faces.new((a[0], b[0], b[1], a[1]))
    me = bpy.data.meshes.new("f")
    bm.to_mesh(me)
    for p in me.polygons:
        p.use_smooth = True
    o = bpy.data.objects.new("f", me)
    me.materials.append(red)
    bpy.context.collection.objects.link(o)
    for ob in bpy.context.scene.objects:
        ob.location.y -= 24
    shoot("sehir", 112, 112, math.radians(56), 256 / 112)


def soft(pts, times=3):
    """Corners cut round (Chaikin)."""
    for _ in range(times):
        out = []
        for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
            out += [(ax * 0.75 + bx * 0.25, ay * 0.75 + by * 0.25), (ax * 0.25 + bx * 0.75, ay * 0.25 + by * 0.75)]
        pts = out
    return pts


def muhur():
    """A seal of red wax: the pressed face with a tulip in a ring, the wax squeezed out round it."""
    wax = stuff("wax", (0.50, 0.012, 0.010), 0, 0.33, 0.45, 0.10, 0.09, (0.36, 0.006, 0.008))

    edge = lambda a: 46 + 1.9 * math.sin(3 * a + 0.6) + 1.5 * math.sin(5 * a + 2.1) + 0.9 * math.sin(9 * a)
    bm = bmesh.new()
    rows = []
    for f, z in [(1.0, -4), (1.03, 1), (1.0, 5.5), (0.93, 8.6), (0.86, 9.0)]:
        rows.append([bm.verts.new((edge(math.tau * i / 160) * f * math.cos(math.tau * i / 160), edge(math.tau * i / 160) * f * math.sin(math.tau * i / 160), z)) for i in range(160)])
    for r, z in [(37.5, 8.4), (35.6, 6.0), (34.6, 3.4), (33.6, 3.0), (0.01, 3.0)]:
        rows.append([bm.verts.new((r * math.cos(math.tau * i / 160), r * math.sin(math.tau * i / 160), z)) for i in range(160)])
    for a, b in zip(rows, rows[1:]):
        for i in range(160):
            bm.faces.new((a[i], a[(i + 1) % 160], b[(i + 1) % 160], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("w")
    bm.to_mesh(me)
    for q in me.polygons:
        q.use_smooth = True
    o = bpy.data.objects.new("w", me)
    me.materials.append(wax)
    bpy.context.collection.objects.link(o)
    ring = [(29.5 * math.cos(math.tau * i / 90), 29.5 * math.sin(math.tau * i / 90)) for i in range(90)]
    curve([ring], wax, 3.4, bevel=1.5, fill=False)
    for i in range(24):
        a = math.tau * i / 24
        ball(25 * math.cos(a), 25 * math.sin(a), 3.2, 1.3, wax)
    # The tulip.
    mid = [(0, 17), (4.5, 8), (4.5, 0), (0, -5), (-4.5, 0), (-4.5, 8)]
    side = [(2, -7), (9, -4), (12, 4), (13.5, 14), (7.5, 7), (6.5, -1)]
    leaf = [(1, -18), (8, -15), (14, -6), (7, -10), (1.5, -13)]
    for shape in [mid, side, [(-x, y) for x, y in reversed(side)], leaf, [(-x, y) for x, y in reversed(leaf)], [(-1.2, -19), (1.2, -19), (1.2, -5), (-1.2, -5)]]:
        curve([soft(shape, 3)], wax, 3.2, 1.0, 1.0)
    shoot("muhur", 104, 104, math.radians(8), 256 / 104)


def bubble(w, h, r, mat, rim, x, y, z, side):
    pts = rounded(w, h, r, x, y)
    # The tail grows out of the lower edge.
    base = y - h / 2
    tail = [(x + side * w * 0.10, base), (x + side * w * 0.36, base - 15), (x + side * w * 0.33, base)]
    if side < 0:
        tail.reverse()
    pts = soft(pts[:33] + tail + pts[33:])
    curve([pts], mat, z, 2.5, 2.0)
    curve([pts], rim, z + 4.4, bevel=1.5, fill=False)


def sohbet():
    """Two people talking: a parchment bubble over a lacquered one."""
    go = gold()
    paper = stuff("paper", (0.86, 0.70, 0.44), 0, 0.6, 0.1, 0.12, 0.12, (0.93, 0.82, 0.60))
    teal = stuff("teal", (0.0, 0.20, 0.21), 0, 0.3, 0.7, 0.03, 0.06, (0.01, 0.32, 0.31))
    ink = stuff("ink", (0.16, 0.05, 0.02), 0, 0.5)
    bubble(58, 42, 14, teal, go, 17, -11, 0, 1)
    bubble(66, 48, 15, paper, go, -11, 16, 14, -1)
    for i in range(3):
        ball(-27 + i * 16, 16, 20, 4.6, ink, 0.6)
    shoot("sohbet", 104, 104, math.radians(14), 256 / 104)


def ilan():
    """The island's notice board: planks on two posts, papers and a red seal under a small roof."""
    wood = stuff("wood", (0.24, 0.10, 0.035), 0, 0.6, 0.15, 0.4, 0.3, (0.14, 0.055, 0.02))
    pale = stuff("pale", (0.38, 0.19, 0.075), 0, 0.65, 0.1, 0.4, 0.3, (0.28, 0.13, 0.05))
    paper = stuff("paper", (0.86, 0.72, 0.47), 0, 0.7, 0, 0.1, 0.2, (0.93, 0.83, 0.62))
    clay = stuff("clay", (0.55, 0.13, 0.05), 0, 0.6, 0.1, 0.3, 0.5, (0.38, 0.09, 0.04))
    ink = stuff("ink", (0.2, 0.08, 0.04), 0, 0.6)
    red = stuff("red", (0.62, 0.02, 0.015), 0, 0.35, 0.5)
    go = gold()
    for x in (-35, 35):
        box(x, -4, 0, 9, 84, 9, wood, 1.5)
    for i in range(4):
        box(0, 21 - i * 13.6, 3, 66, 13, 5, pale, 1)
    curve([rounded(70, 57, 4, 0, 0.5)], wood, 9, bevel=2.8, fill=False)
    for x, y, w, h, t in [(-16, 9, 25, 32, 0.07), (14, 13, 27, 22, -0.06), (15, -14, 25, 21, 0.05), (-15, -17, 20, 15, -0.05)]:
        box(x, y, 8.6, w, h, 1, paper, 0.3, t)
        for k in range(int(h / 6) - 1):
            box(x, y + h / 2 - 6 - k * 5.5, 9.5, w * 0.68, 1.5, 0.4, ink, 0, t)
        ball(x, y + h / 2 - 2.5, 10, 2, go)
    ball(-9, -2, 10.5, 5, red, 0.5)
    for side in (-1, 1):
        for i in range(6):
            x = side * (5 + i * 8.2)
            box(x, 41 - abs(x) * 0.36, 11, 8.8, 13, 6, clay, 2, -side * 0.34)
    ball(0, 47, 15, 4.5, go)
    shoot("ilan", 104, 104, math.radians(10), 256 / 104)


for f in [zemin, goz, madalyon, sikke, kunye, sehir, sohbet, ilan, muhur]:
    if not WANT or f.__name__ in WANT:
        clear()
        f()
