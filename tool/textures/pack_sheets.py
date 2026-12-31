"""Складывает снимки `pinned_sheet.py`, `party_trim.py` и `seal.py` в картинки приложения.

    python tool/textures/pack_sheets.py <папка со снимками>

Листок и его тень — две картинки: снятый со стены листок тень на ней оставляет.
Ровная бумага всегда светится одинаково, 0.6: от этого числа приложение считает
свет и тени на сгибах.
"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

FLAT = 0.6
SHOTS = Path(sys.argv[1])
TARGET = Path('assets/textures')


def read(name):
    return np.asarray(Image.open(SHOTS / f'{name}.png').convert('RGBA')).astype(float) / 255


def over(name):
    """Вещь поверх своей тени."""
    thing, shadow = read(name), read(f'{name}_shadow')
    a, s = thing[..., 3:], shadow[..., 3:]
    alpha = a + s * (1 - a)
    color = np.where(alpha > 0, thing[..., :3] * a / np.maximum(alpha, 1e-6), 0)
    return color, alpha


def save(name, color, alpha, size=None):
    image = Image.fromarray((np.clip(np.dstack([color, alpha]), 0, 1) * 255).round().astype('uint8'))
    if size:
        image = image.resize(size, Image.LANCZOS)
    path = TARGET / f'{name}.webp'
    image.save(path, quality=88, alpha_quality=80, method=6)
    print(path.name, image.size, path.stat().st_size // 1024, 'KB')


for shot in sorted(SHOTS.glob('*_shadow.png')):
    name = shot.stem.removesuffix('_shadow')
    if name.startswith('pin'):
        save(name, *over(name), size=(160, 160))
        continue
    if name == 'party_trim':
        save(name, *over(name))
        continue
    thing, shade = read(name), read(f'{name}_shadow')
    if name == 'seal':
        save(name, thing[..., :3], thing[..., 3:])
        # Печать летит отдельно от тени. Под поднятой вещью тень мягкая и не
        # чёрная, а у краёв снимка сходит на нет.
        side = np.linspace(-1, 1, shade.shape[0])
        edge = np.clip((1 - np.maximum(*np.abs(np.meshgrid(side, side)))) / 0.32, 0, 1)[..., None]
        soft = 0.62 * gaussian_filter(shade[..., 3], 16)[..., None]
        fade = soft * edge * edge * (3 - 2 * edge)
        save('seal_shadow', np.zeros_like(shade[..., :3]), fade, size=(shade.shape[1] // 2, shade.shape[0] // 2))
        continue
    # Ровное место — середина листа; цвета у белой бумаги нет.
    grey = thing[..., :3].mean(-1, keepdims=True)
    flat = np.median(grey[thing[..., 3] > 0.99])
    save(f'sheet_{name}', np.repeat(grey * FLAT / flat, 3, -1), thing[..., 3:])
    # Тень мягкая: ей хватает половины точек.
    size = (shade.shape[1] // 2, shade.shape[0] // 2)
    save(f'shade_{name}', np.zeros_like(shade[..., :3]), shade[..., 3:], size=size)
