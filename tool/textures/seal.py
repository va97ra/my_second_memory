"""Печать «Выполнено», которая прилетает на листок, — съёмка в Blender.

    blender -b --factory-startup -P tool/textures/seal.py -- <куда>

Камера смотрит на листок прямо, но стоит в стороне от печати, поэтому подошва
остаётся ровным кругом, как её оттиск, а ручка уходит вправо и вверх. Из той же
точки приложение считает и полёт: печать, поднятая к глазу, растёт и отходит от
неё. Числа отсюда повторены в `SealFlight`. В приложение снимок складывает
`pack_sheets.py`.
"""
import math
import os
import sys

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pinned_sheet as studio  # noqa: E402

FRAME = 160                 # сторона снимка в точках листка
MIDDLE = (22, 6)            # его середина, считая от середины оттиска
EYE = (-150, -185, 430)     # откуда смотрят
SOLE = 37                   # радиус подошвы

studio.DENSITY = 4
scene, eye, wall = studio.stage(FRAME, FRAME)
lens = eye.data
lens.type, lens.sensor_width, lens.lens = 'PERSP', 36, 36 * EYE[2] / FRAME
lens.shift_x, lens.shift_y = ((MIDDLE[k] - EYE[k]) / FRAME for k in (0, 1))
eye.location = EYE
scene.cycles.samples = 256
studio.softbox(scene, (-150, 130, 210), (70, 110), 620000)
studio.softbox(scene, (190, -40, 170), (24, 150), 260000)


def wood():
    """Точёная вишня под лаком: слои тянутся вдоль ручки."""
    material, shader = studio.principled('wood', Roughness=0.34)
    shader.inputs['Coat Weight'].default_value = 1.0
    shader.inputs['Coat Roughness'].default_value = 0.06
    tree = material.node_tree
    spot = studio.node(tree, 'ShaderNodeTexCoord')
    stretch = studio.node(tree, 'ShaderNodeMapping')
    stretch.inputs['Scale'].default_value = (0.34, 0.34, 0.010)
    stretch.inputs['Rotation'].default_value = (0.06, 0.09, 0)
    layers = studio.node(tree, 'ShaderNodeTexNoise', Scale=1.0, Detail=7.0, Roughness=0.62, Distortion=0.25)
    dye = studio.node(tree, 'ShaderNodeValToRGB')
    dye.color_ramp.elements[0].position, dye.color_ramp.elements[0].color = 0.30, (0.10, 0.018, 0.006, 1)
    dye.color_ramp.elements[1].position, dye.color_ramp.elements[1].color = 0.72, (0.30, 0.070, 0.020, 1)
    middle = dye.color_ramp.elements.new(0.5)
    middle.color = (0.185, 0.038, 0.011, 1)
    pores = studio.node(tree, 'ShaderNodeBump', Strength=0.12, Distance=0.4)
    links = tree.links
    links.new(spot.outputs['Object'], stretch.inputs['Vector'])
    links.new(stretch.outputs[0], layers.inputs['Vector'])
    links.new(layers.outputs[0], dye.inputs[0])
    links.new(dye.outputs[0], shader.inputs['Base Color'])
    links.new(layers.outputs[0], pores.inputs['Height'])
    links.new(pores.outputs[0], shader.inputs['Normal'])
    return material


rubber, _ = studio.principled('rubber', Base_Color=(0.36, 0.012, 0.012, 1), Roughness=0.5)
mount, shine = studio.principled('mount', Base_Color=(0.012, 0.012, 0.014, 1), Roughness=0.24)
shine.inputs['Coat Weight'].default_value = 0.8
brass, _ = studio.principled('brass', Base_Color=(0.86, 0.56, 0.20, 1), Metallic=1.0, Roughness=0.17)

parts = [
    studio.lathe([(0.02, SOLE - 0.7), (2.6, SOLE - 0.7)], rubber),
    studio.lathe(studio.rounded([(2.6, 0.01), (2.6, SOLE), (12.5, SOLE), (15.5, SOLE - 9), (15.5, 0.01)], 2.2), mount),
    studio.lathe(studio.rounded([(15, 0.01), (15, 17), (19.5, 17), (19.5, 14), (23, 14), (23, 0.01)], 1.1), brass),
    studio.lathe(studio.rounded([(22.6, 0.01), (22.6, 12.4), (30, 9.6), (41, 9.4), (56, 15.6), (70, 21.5), (84, 21),
                                 (95, 14), (99, 4), (99.2, 0.01)], 9, 14), wood(), turns=160),
]
for part in parts:
    wide = part.modifiers.new('bevel', 'WEIGHTED_NORMAL')
    wide.keep_sharp = True
studio.split(scene, wall, parts, 'seal')
