"""Мишура, серпантин и конфетти на листке дня рождения — съёмка в Blender.

    blender -b --factory-startup -P tool/textures/party_trim.py -- <куда>

Сцена, свет и мера длины те же, что у самого листка в `pinned_sheet.py`: снимок
кладут на него теми же полями. В приложение его складывает `pack_sheets.py`.
"""
import math
import os
import random
import sys

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pinned_sheet as studio  # noqa: E402

W = H = 120
PAPER = 4.2  # насколько лист в среднем отстоит от стены
r = random.Random(7)

GOLD, ROSE, SILVER = (1.0, 0.80, 0.34), (1.0, 0.24, 0.52), (0.98, 0.97, 0.95)
PAPERS = [(0.95, 0.10, 0.36), (0.02, 0.62, 0.80), (1.0, 0.62, 0.03), (0.42, 0.14, 0.85), (0.08, 0.66, 0.28)]


def mesh(name, verts, faces, material):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    data.polygons.foreach_set('use_smooth', [True] * len(faces))
    thing = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(thing)
    thing.data.materials.append(material)
    return thing


def along(points, step):
    """Точки через равные промежутки вдоль ломаной, сглаженной по дороге."""
    curve = []
    n = len(points)
    for i in range(n - 1):
        a, b, c, d = (Vector(points[k]) for k in (max(i - 1, 0), i, i + 1, min(i + 2, n - 1)))
        for k in range(60):
            t = k / 60
            curve.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t
                                + (3 * b - a - 3 * c + d) * t ** 3))
    out, left = [curve[0]], step
    for a, b in zip(curve, curve[1:]):
        while (b - a).length >= left:
            a = a + (b - a).normalized() * left
            out.append(a)
            left = step
        left -= (b - a).length
    return out


def tinsel(path, foils):
    """Гирлянда: вокруг нити торчат тысячи узких полосок фольги."""
    bunches = {color: ([], []) for color, _ in foils}
    colors, weights = zip(*foils)
    threads = along(path, 0.052)
    for i, base in enumerate(threads):
        ahead = threads[min(i + 1, len(threads) - 1)] - threads[max(i - 1, 0)]
        ahead = ahead.normalized() if ahead.length else Vector((1, 0, 0))
        side = ahead.cross(Vector((0, 0, 1))).normalized()
        turn = i * 2.39996 + r.uniform(-0.5, 0.5)
        out = side * math.cos(turn) + Vector((0, 0, 1)) * math.sin(turn)
        way = (out + ahead * r.uniform(-0.55, 0.55)).normalized()
        # У концов гирлянды полоски короче.
        end = min(i, len(threads) - 1 - i) / 120
        reach = r.uniform(3.2, 5.7) * min(1, 0.45 + 0.55 * end)
        flat = way.cross(Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1, 1)))).normalized()
        twist = r.uniform(-1.6, 1.6)
        verts, faces = bunches[r.choices(colors, weights)[0]]
        first = len(verts)
        for k in range(6):
            t = k / 5
            spot = base + way * reach * t + Vector((0, -0.9 * t * t, -0.5 * t * t))
            angle = twist * t
            wide = (flat * math.cos(angle) + way.cross(flat) * math.sin(angle)) * 0.24 * (1 - 0.35 * t)
            for edge in (spot - wide, spot + wide):
                edge.z = max(edge.z, 0.5)
                verts.append(edge)
        for k in range(5):
            a = first + 2 * k
            faces.append((a, a + 1, a + 3, a + 2))
    for color, (verts, faces) in bunches.items():
        foil, _ = studio.principled('foil', Base_Color=(*color, 1), Metallic=1.0, Roughness=0.2)
        mesh('tinsel', verts, faces, foil)


def paper_dye(color):
    dyed, _ = studio.principled('dyed', Base_Color=(*color, 1), Roughness=0.42)
    return dyed


def streamer(top, length, turns, color, lean):
    """Серпантин: бумажная лента, которая держит завивку и висит вниз."""
    verts, faces, steps = [], [], turns * 40
    for i in range(steps + 1):
        t = i / steps
        angle = math.tau * turns * t
        radius = 1.5 + 0.9 * t
        x = top[0] + lean * t * t + radius * math.sin(angle)
        z = top[2] + radius * (1 + math.cos(angle))
        y = top[1] - length * t ** 1.08
        for dy in (0, -1.7):
            verts.append((x, y + dy, z))
    for i in range(steps):
        a = 2 * i
        faces.append((a, a + 1, a + 3, a + 2))
    mesh('streamer', verts, faces, paper_dye(color))


def confetti(places):
    for n, (x, y) in enumerate(places):
        size = r.uniform(1.5, 2.1)
        sides = r.choice((4, 24))
        tilt = Vector((r.uniform(-0.5, 0.5), r.uniform(-0.5, 0.5), 1)).normalized()
        a = tilt.orthogonal().normalized()
        a.rotate(__import__('mathutils').Quaternion(tilt, r.uniform(0, math.tau)))
        b = tilt.cross(a)
        middle = Vector((x, y, PAPER + 0.75))
        ring = [middle + size * (a * math.cos(math.tau * k / sides) + b * math.sin(math.tau * k / sides) * 0.8)
                for k in range(sides)]
        thing = mesh('confetti', ring, [tuple(range(sides))], paper_dye(PAPERS[n % len(PAPERS)]))
        thing.modifiers.new('thick', 'SOLIDIFY').thickness = 0.12


studio.DENSITY = 4
scene, eye, wall = studio.stage(W + 2 * studio.PAD, H + 2 * studio.PAD)
eye.location = (0, -H / 2, 400)
scene.cycles.samples = 256
studio.softbox(scene, (-120, 160, 170), (90, 60), 520000)
studio.softbox(scene, (150, 60, 120), (30, 120), 150000)

# Сам лист: на снимок не попадает, но тень мишуры на него ложится.
bpy.ops.mesh.primitive_plane_add(size=1, location=(0, -H / 2, PAPER))
sheet = bpy.context.object
sheet.scale = (W, H, 1)
sheet.data.materials.append(wall.data.materials[0])

e, z = W / 2, PAPER + 4.4
tinsel(
    [(-e - 3.4, -86, 4.5), (-e - 1.6, -66, 6), (-e - 2.9, -44, z), (-e - 1.8, -22, z),
     (-e - 1.0, 0.9, z), (-e + 22, 2.9, z), (-22, 1.0, z), (0, 2.0, z), (22, 1.2, z), (e - 22, 3.0, z),
     (e + 1.0, 0.9, z), (e + 2.6, -20, z), (e + 1.5, -40, 6.5), (e + 3.0, -60, 4.5)],
    [(GOLD, 0.70), (ROSE, 0.14), (SILVER, 0.16)],
)
streamer((-e - 1.8, -50, PAPER + 0.6), 58, 9, PAPERS[1], -1.5)
streamer((e + 1.6, -34, PAPER + 0.6), 66, 10, PAPERS[0], 1.8)
# Конфетти только у самых краёв: под ним текст, возраст и отметка о выполнении.
confetti([(-e + 4.5, -96), (-e + 3.4, -109), (-e + 10, -116.5), (-e + 23, -117.4), (-21, -116.4), (-8, -117.6),
          (7, -116.2), (21, -117.4), (e - 25, -116.3), (e - 9, -117.2), (e - 3.6, -98), (e - 4.4, -84),
          (e - 3.4, -71), (-e + 3.8, -30)])

# Листку и стене видна только тень.
things = [o for o in scene.objects if o.type == 'MESH' and o not in (wall, sheet)]
sheet.visible_camera = wall.visible_camera = False
studio.shoot(scene, 'party_trim')
sheet.visible_camera = wall.visible_camera = True
sheet.is_shadow_catcher = wall.is_shadow_catcher = True
# Собственная тень листа уже есть на его снимке.
sheet.visible_shadow = False
for thing in things:
    thing.visible_camera = False
studio.shoot(scene, 'party_trim_shadow')
