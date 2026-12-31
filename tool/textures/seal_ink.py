"""Как чернила ложатся на бумагу под печатью: где гуще, где не пропечаталось.

    python tool/textures/seal_ink.py

Рисунок печати приложение рисует само, а эта картинка его проедает: сплошной
цвет выглядел бы напечатанным на принтере. Пишет assets/textures/seal_ink.webp.
"""

from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

SIDE = 384


def cloud(rng, size, grain):
    """Пятна размером с grain точек, от 0 до 1."""
    spots = gaussian_filter(rng.standard_normal((size, size)), grain, mode='wrap')
    return np.argsort(np.argsort(spots.ravel())).reshape(size, size) / size ** 2


rng = np.random.default_rng(30)
y, x = np.mgrid[-1:1:SIDE * 1j, -1:1:SIDE * 1j]

# Рука давит неровно: слева внизу сильнее, справа вверху слабее.
pressure = 0.90 + 0.12 * (y - x) / 2 + 0.16 * (cloud(rng, SIDE, 46) - 0.5)
# Краска собралась в мелкие лужицы.
puddles = 0.86 + 0.14 * cloud(rng, SIDE, 5)
# Волокно бумаги: в ямках краски нет, и там, где нажали слабее, ямок больше.
fibre = 0.62 * cloud(rng, SIDE, 1.1) + 0.38 * cloud(rng, SIDE, 3.2)
bare = np.clip((fibre - (0.055 + 0.5 * np.clip(0.93 - pressure, 0, 1))) / 0.07, 0, 1)
# Несколько соринок, к которым резина не прижалась.
lint = np.ones((SIDE, SIDE))
for _ in range(6):
    cx, cy, r = *rng.uniform(-0.8, 0.8, 2), rng.uniform(0.012, 0.035)
    lint *= np.clip((np.hypot(x - cx, (y - cy) * rng.uniform(0.6, 1.6)) - r) / 0.012, 0, 1) * 0.85 + 0.15

ink = np.clip(pressure * puddles * (0.22 + 0.78 * bare) * lint, 0, 1)
alpha = (ink * 255).round().astype('uint8')
image = Image.fromarray(np.dstack([np.full_like(alpha, 255)] * 3 + [alpha]))
path = Path('assets/textures/seal_ink.webp')
image.save(path, quality=60, alpha_quality=82, method=6)
print(path.name, image.size, path.stat().st_size // 1024, 'KB', 'в среднем', round(float(ink.mean()), 2))
