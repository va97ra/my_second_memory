"""Листок бумаги, пришпиленный к стене, и сама булавка — съёмка в Blender.

    blender -b --factory-startup -P tool/textures/pinned_sheet.py -- <куда>

Для каждого листка выходит два снимка: белый лист с прозрачностью (цвет ему
даёт приложение) и его тень на стене. Мера длины — логический пиксель экрана.
В картинки приложения их складывает `pack_sheets.py`.
"""
import math
import os
import random
import sys

import bpy
import mathutils

OUT = sys.argv[sys.argv.index('--') + 1]
ONLY = sys.argv[sys.argv.index('--') + 2:]
HERE = os.path.dirname(os.path.abspath(__file__))
PAD = 32          # поля вокруг листа под тень
DENSITY = 3.0     # точек снимка на логический пиксель
PIN = (0.0, -5.0)  # куда воткнута булавка, как в StickerPaper


def smooth(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


class Waves:
    """Плавный шум: сумма косых волн."""

    def __init__(self, seed, length, count=7):
        r = random.Random(seed)
        self.parts = []
        for _ in range(count):
            a = r.uniform(0, math.tau)
            k = math.tau / (length * r.uniform(0.7, 1.6))
            self.parts.append((math.cos(a) * k, math.sin(a) * k, r.uniform(0, math.tau)))

    def __call__(self, x, y):
        return sum(math.sin(a * x + b * y + c) for a, b, c in self.parts) / len(self.parts) ** 0.5


def curl(x, y, corner, reach, radius, angle):
    """Угол, отогнутый от стены по цилиндру вокруг косой линии."""
    cx, cy, dx, dy = corner
    n = math.hypot(dx, dy)
    dx, dy = dx / n, dy / n
    along = (x - cx) * dx + (y - cy) * dy + reach  # сколько за линией сгиба
    if along <= 0:
        return 0.0, 0.0, 0.0
    bend = min(along / radius, angle)
    rest = along - bend * radius
    flat = radius * math.sin(bend) + rest * math.cos(bend)
    lift = radius * (1 - math.cos(bend)) + rest * math.sin(bend)
    return (flat - along) * dx, (flat - along) * dy, lift


def sheet(w, h, photo, seed, folds, left, right):
    r = random.Random(seed)
    wide, small, dent = Waves(seed, w * 0.9), Waves(seed + 1, 34, 9), Waves(seed + 2, 13, 9)
    step = 1.0
    nx, ny = round(w / step), round(h / step)
    verts, faces, uvs = [], [], []
    top = r.uniform(0.6, 1.4)
    # Мелкие заломы: лист держали в руках.
    marks = [(r.uniform(-0.42, 0.42) * w, -r.uniform(0.3, 0.95) * h,
              r.uniform(0, math.pi), r.choice((-1, 1)) * r.uniform(0.05, 0.1))
             for _ in range(3)]
    for j in range(ny + 1):
        y = -h * j / ny
        for i in range(nx + 1):
            x = w * (i / nx - 0.5)
            far = math.hypot(x - PIN[0], y - PIN[1])
            held = smooth(2, 46, far)          # у булавки лист прижат
            down = -y / h
            z = 0.4 + held * (3.0 + 3.6 * down ** 1.6)
            z += held * (1.0 * wide(x, y) + 0.12 * small(x, y) + 0.02 * dent(x, y))
            # Плечи по сторонам от булавки чуть отходят от стены.
            z += top * 2.4 * smooth(0.25, 1, abs(x) / (w / 2)) * (1 - down) ** 2
            # Складки лучами от булавки.
            turn = math.atan2(y - PIN[1], x - PIN[0])
            z += 0.5 * math.sin(5 * turn + seed) * smooth(1, 9, far) * (1 - smooth(12, 40, far))
            for vertical, at, slope in folds:
                d = (x - at * w / 2) if vertical else (y + at * h)
                fade = 1 - smooth(0.0, 0.62 * (w if vertical else h), abs(d))
                z += slope * (d * d + 0.5) ** 0.5 * fade * held
                # Сам сгиб смят: узкий валик вдоль линии.
                z -= math.copysign(0.2, slope) * math.exp(-(d / 0.9) ** 2) * held
            for (cx, cy, turn_c, slope) in marks:
                dx, dy = x - cx, y - cy
                across = dx * math.sin(turn_c) - dy * math.cos(turn_c)
                along = dx * math.cos(turn_c) + dy * math.sin(turn_c)
                near = (1 - smooth(4, 26, abs(along))) * (1 - smooth(0, 22, abs(across)))
                z += slope * (across * across + 0.3) ** 0.5 * near * held
            px, py = x, y
            for side, (reach, radius, angle) in ((-1, left), (1, right)):
                ox, oy, up = curl(x, y, (side * w / 2, -h, side * 0.8, -1), reach, radius, angle)
                px, py, z = px + ox, py + oy, z + up
            verts.append((px, py, max(0.25, z)))
            # Снимок не растягивается: у квадратного листа видна его середина.
            uvs.append((0.5 + (i / nx - 0.5) * min(1, w / h / 1.5), 1 - j / ny))
    for j in range(ny):
        for i in range(nx):
            a = j * (nx + 1) + i
            faces.append((a, a + nx + 1, a + nx + 2, a + 1))
    mesh = bpy.data.meshes.new('sheet')
    mesh.from_pydata(verts, [], faces)
    layer = mesh.uv_layers.new()
    for loop in mesh.loops:
        layer.data[loop.index].uv = uvs[loop.vertex_index]
    mesh.polygons.foreach_set('use_smooth', [True] * len(faces))
    obj = bpy.data.objects.new('sheet', mesh)
    bpy.context.collection.objects.link(obj)
    thick = obj.modifiers.new('thick', 'SOLIDIFY')
    thick.thickness, thick.offset = 0.28, 1
    obj.data.materials.append(paper(photo))
    return obj


def node(tree, kind, **values):
    n = tree.nodes.new(kind)
    for k, v in values.items():
        if k in n.inputs:
            n.inputs[k].default_value = v
        else:
            setattr(n, k, v)
    return n


def principled(name, **values):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    shader = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    for k, v in values.items():
        shader.inputs[k.replace('_', ' ')].default_value = v
    return m, shader


def paper(photo):
    """Офисная бумага: сгибы и волокно со снимка, матовая."""
    m, shader = principled('paper', Base_Color=(0.9, 0.9, 0.9, 1), Roughness=0.85)
    shader.inputs['Specular IOR Level'].default_value = 0.25
    t = m.node_tree
    picture = node(t, 'ShaderNodeTexImage', interpolation='Cubic')
    picture.image = bpy.data.images.load(f'{HERE}/paper_photo_{photo}.jpg')
    picture.image.colorspace_settings.name = 'Non-Color'
    bump = node(t, 'ShaderNodeBump', Strength=0.35, Distance=1.2)
    t.links.new(picture.outputs[0], shader.inputs['Base Color'])
    t.links.new(picture.outputs[0], bump.inputs['Height'])
    t.links.new(bump.outputs[0], shader.inputs['Normal'])
    return m


def lathe(profile, material, turns=96):
    verts, faces = [], []
    for z, r in profile:
        verts += [(r * math.cos(math.tau * k / turns), r * math.sin(math.tau * k / turns), z)
                  for k in range(turns)]
    for j in range(len(profile) - 1):
        for k in range(turns):
            n = (k + 1) % turns
            faces.append((j * turns + k, j * turns + n, (j + 1) * turns + n, (j + 1) * turns + k))
    faces.append(tuple(reversed(range(turns))))
    faces.append(tuple((len(profile) - 1) * turns + k for k in range(turns)))
    mesh = bpy.data.meshes.new('part')
    mesh.from_pydata(verts, [], faces)
    mesh.polygons.foreach_set('use_smooth', [True] * len(faces))
    obj = bpy.data.objects.new('part', mesh)
    bpy.context.collection.objects.link(obj)
    edge = obj.modifiers.new('edge', 'EDGE_SPLIT')
    edge.split_angle = math.radians(50)
    obj.data.materials.append(material)
    return obj


def rounded(points, radius=0.5, steps=6):
    """Скруглить углы профиля: у литого пластика острых кромок нет."""
    out = [points[0]]
    for a, b, c in zip(points, points[1:], points[2:]):
        def toward(p):
            d = math.hypot(p[0] - b[0], p[1] - b[1])
            k = min(radius, d / 2) / d
            return b[0] + (p[0] - b[0]) * k, b[1] + (p[1] - b[1]) * k
        s, e = toward(a), toward(c)
        for i in range(steps + 1):
            t = i / steps
            out.append(tuple((1 - t) ** 2 * s[n] + 2 * t * (1 - t) * b[n] + t * t * e[n] for n in (0, 1)))
    return out + [points[-1]]


def pin(color):
    plastic, shader = principled('plastic', Base_Color=(*color, 1), Roughness=0.12)
    shader.inputs['Coat Weight'].default_value = 0.6
    shader.inputs['Coat Roughness'].default_value = 0.05
    shader.inputs['Subsurface Weight'].default_value = 0.12
    steel, _ = principled('steel', Base_Color=(0.75, 0.76, 0.78, 1), Metallic=1.0, Roughness=0.22)
    body = rounded([(3.2, 0.01), (3.2, 4.4), (4.3, 4.4), (5.2, 2.5), (9.6, 2.0),
                    (10.8, 3.7), (12.2, 3.9), (12.2, 0.01)], 0.55)
    parts = [lathe(body, plastic), lathe([(-4, 0.2), (-1, 0.42), (3.4, 0.42)], steel)]
    hold = bpy.data.objects.new('pin', None)
    bpy.context.collection.objects.link(hold)
    for p in parts:
        p.parent = hold
    # Воткнута наискось: видно и шляпку, и бок.
    hold.rotation_euler = (math.radians(-42), math.radians(21), 0)
    hold.scale = (1.15, 1.15, 1.15)
    return parts


def graphics_card():
    """На видеокарте снимок готов за секунду, на процессоре — за полминуты."""
    settings = bpy.context.preferences.addons['cycles'].preferences
    for kind in ('OPTIX', 'CUDA', 'HIP', 'ONEAPI'):
        try:
            settings.compute_device_type = kind
        except TypeError:
            continue
        settings.refresh_devices()
        found = [d for d in settings.devices if d.type == kind]
        for d in settings.devices:
            d.use = d in found
        if found:
            return 'GPU'
    return 'CPU'


def softbox(scene, place, size, power):
    """Окно, которое отражается в пластике."""
    lamp = bpy.data.lights.new('softbox', 'AREA')
    lamp.shape, lamp.size, lamp.size_y, lamp.energy = 'RECTANGLE', *size, power
    box = bpy.data.objects.new('softbox', lamp)
    box.location = place
    box.rotation_euler = (-mathutils.Vector(place)).to_track_quat('-Z', 'Y').to_euler()
    scene.collection.objects.link(box)


def stage(w, h):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    s.cycles.samples, s.cycles.use_denoising = 128, True
    s.cycles.use_adaptive_sampling = True
    s.cycles.device = graphics_card()
    s.render.film_transparent = True
    s.view_settings.view_transform = 'Standard'
    s.render.image_settings.file_format = 'PNG'
    s.render.image_settings.color_mode = 'RGBA'
    s.render.resolution_x, s.render.resolution_y = round(w * DENSITY), round(h * DENSITY)
    s.render.resolution_percentage = 100
    camera = bpy.data.cameras.new('camera')
    camera.type, camera.ortho_scale = 'ORTHO', max(w, h)
    camera.clip_end = 1000
    eye = bpy.data.objects.new('camera', camera)
    eye.location = (0, 0, 400)
    s.collection.objects.link(eye)
    s.camera = eye
    world = bpy.data.worlds.new('world')
    s.world = world
    world.use_nodes = True
    sky = next(n for n in world.node_tree.nodes if n.type == 'BACKGROUND')
    sky.inputs[0].default_value, sky.inputs[1].default_value = (0.93, 0.96, 1, 1), 0.36
    lamp = bpy.data.lights.new('window', 'SUN')
    lamp.energy, lamp.angle = 1.75, math.radians(19)
    sun = bpy.data.objects.new('window', lamp)
    # Окно слева сверху, как и у остальных поверхностей приложения.
    sun.rotation_euler = (math.radians(-48), math.radians(-30), 0)
    s.collection.objects.link(sun)
    bpy.ops.mesh.primitive_plane_add(size=2000)
    wall = bpy.context.object
    m, _ = principled('wall', Base_Color=(0.5, 0.5, 0.5, 1), Roughness=0.9)
    wall.data.materials.append(m)
    return s, eye, wall


def shoot(scene, name):
    scene.render.filepath = f'{OUT}/{name}.png'
    bpy.ops.render.render(write_still=True)


def split(scene, wall, things, name):
    """Вещь без стены и тень без вещи."""
    wall.visible_camera = False
    shoot(scene, name)
    wall.visible_camera = True
    wall.is_shadow_catcher = True
    for t in things:
        t.visible_camera = False
    shoot(scene, f'{name}_shadow')


# Размер, снимок бумаги, зерно, сгибы (вертикальный ли, где, наклон) на тех же
# местах, что и на снимке, и нижние углы: вылет, радиус, поворот.
SHEETS = {
    'wide_1': (164, 112, 1, 11, [(False, 0.59, -0.1)], (20, 26, 0.35), (34, 24, 0.59)),
    'wide_2': (164, 112, 2, 23, [(True, -0.24, -0.08), (False, 0.505, -0.07)], (36, 26, 0.56), (16, 24, 0.28)),
    'wide_3': (164, 112, 3, 37, [(True, 0.01, -0.1)], (22, 22, 0.42), (27, 26, 0.49)),
    'square_1': (120, 120, 4, 41, [], (18, 22, 0.35), (32, 22, 0.59)),
    'square_2': (120, 120, 1, 53, [(False, 0.59, -0.1)], (32, 24, 0.56), (15, 22, 0.32)),
    'square_3': (120, 120, 3, 67, [(True, 0.015, -0.09)], (22, 22, 0.42), (26, 24, 0.52)),
}
PINS = {'red': (0.8, 0.018, 0.014), 'white': (0.86, 0.86, 0.87)}


def main():
    global DENSITY
    for name, (w, h, *shape) in SHEETS.items():
        if ONLY and name not in ONLY:
            continue
        scene, eye, wall = stage(w + 2 * PAD, h + 2 * PAD)
        obj = sheet(w, h, *shape)
        eye.location = (0, -h / 2, 400)
        split(scene, wall, [obj], name)

    DENSITY = 8
    for name, color in PINS.items():
        if ONLY and f'pin_{name}' not in ONLY:
            continue
        scene, eye, wall = stage(40, 40)
        softbox(scene, (-26, 40, 40), (26, 16), 15000)
        softbox(scene, (44, 10, 30), (10, 30), 2600)
        split(scene, wall, pin(color), f'pin_{name}')


if __name__ == '__main__':
    main()
