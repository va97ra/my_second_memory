"""Кожа приложения, посчитанная кодом.

Считает рельеф: крупные складки, мелкую сетку внутри них, поры и зерно, и
освещает его. Плитка бесшовная, одна единица — `PX_PER_DP` пикселей на точку
экрана, поэтому зерно одного размера на телефоне и на компьютере.

Запуск из корня проекта: python tool/textures/leather.py
Пишет assets/textures/{black_leather,silver_leather,leather_relief}.webp
"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

SIZE = 1024
PX_PER_DP = 3.0
GRAIN_DP = 6.4  # средняя «чешуйка»: около миллиметра на телефоне


def noise(rng, sigma):
    """Гладкий бесшовный шум со средним 0 и разбросом 1."""
    field = gaussian_filter(rng.standard_normal((SIZE, SIZE)), sigma, mode='wrap')
    return (field - field.mean()) / field.std()


def cells(rng, step, warp, x, y, jitter=0.46):
    """Расстояния до ближайшей и второй точки на бесшовной сетке."""
    count = int(round(SIZE / step))
    pitch = SIZE / count
    row, column = np.mgrid[0:count, 0:count]
    shift = (row % 2) * 0.5
    points = np.stack([
        (column + 0.5 + shift + rng.uniform(-jitter, jitter, row.shape)) * pitch,
        (row + 0.5 + rng.uniform(-jitter, jitter, row.shape)) * pitch,
    ], axis=-1).reshape(-1, 2) % SIZE
    tree = cKDTree(points, boxsize=SIZE)
    sample = np.stack([(x + warp[0]) % SIZE, (y + warp[1]) % SIZE], axis=-1)
    distance, index = tree.query(sample.reshape(-1, 2), k=3, workers=-1)
    shape = (SIZE, SIZE)
    return (distance[:, 0].reshape(shape), distance[:, 1].reshape(shape),
            distance[:, 2].reshape(shape), index[:, 0].reshape(shape), pitch, len(points))


def smooth(low, high, value):
    t = np.clip((value - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def relief(seed=7):
    """Высота поверхности от 0 (дно складки) до 1 и маска складок."""
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:SIZE, 0:SIZE].astype(float)
    grain = GRAIN_DP * PX_PER_DP

    bend = [noise(rng, grain * 1.1) * grain * 0.30 + noise(rng, grain * 0.35) * grain * 0.10
            for _ in range(2)]
    f1, f2, f3, index, pitch, count = cells(rng, grain, bend, x, y)
    edge = (f2 - f1) / pitch
    # Складка не везде одинаково глубокая: местами две чешуйки почти слиты.
    # Меняется она от чешуйки к чешуйке: шире — и на коже выйдут пятна.
    depth = np.clip(0.74 + 0.24 * noise(rng, grain * 0.5), 0.22, 1.1)
    crease = 1 - smooth(0.0, 0.34, edge)
    knot = 1 - smooth(0.0, 0.42, (f3 - f1) / pitch)
    dome = np.sqrt(np.clip(edge / 0.95, 0, 1))
    tone = rng.uniform(-1, 1, count)[index]

    fine = [b * 0.6 + noise(rng, grain * 0.25) * grain * 0.08 for b in bend]
    g1, g2, _, _, fine_pitch, _ = cells(rng, grain * 0.42, fine, x, y)
    fine_crease = 1 - smooth(0.0, 0.40, (g2 - g1) / fine_pitch)

    # Тонкие морщинки вдоль натяжения кожи.
    stretch = gaussian_filter(rng.standard_normal((SIZE, SIZE)), (1.0, 5.5), mode='wrap')
    stretch /= stretch.std()

    height = (0.62 * dome
              - 0.95 * crease * depth
              - 0.45 * knot * depth
              - 0.20 * fine_crease * (0.7 + 0.3 * np.clip(noise(rng, grain * 0.5), -1, 1))
              + 0.10 * tone
              + 0.028 * stretch
              + 0.030 * noise(rng, 0.9))

    # Поры: редкие точки, гуще в складках.
    pores = np.zeros((SIZE, SIZE))
    amount = int(SIZE * SIZE / (grain * grain) * 0.9)
    px, py = rng.integers(0, SIZE, amount), rng.integers(0, SIZE, amount)
    pores[py, px] = rng.uniform(0.4, 1.0, amount)
    pores = gaussian_filter(pores, 1.15, mode='wrap')
    pores /= pores.max()
    height -= 0.55 * pores

    height = gaussian_filter(height, 0.85, mode='wrap')
    low, high = np.percentile(height, [0.5, 99.5])
    return np.clip((height - low) / (high - low), 0, 1), crease * depth


def normals(height, strength):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    length = np.sqrt(dx * dx + dy * dy + 1)
    return -dx / length, -dy / length, 1 / length


def lit(height, crease, base, light, gloss, spread, strength, hollows):
    """Кожа цвета [base] под мягким светом сверху."""
    nx, ny, nz = normals(height, strength)
    lx, ly, lz = np.array([-0.32, -0.62, 0.72]) / np.linalg.norm([-0.32, -0.62, 0.72])
    diffuse = np.clip(nx * lx + ny * ly + nz * lz, 0, 1) / lz
    hx, hy, hz = np.array([lx, ly, lz + 1]) / np.linalg.norm([lx, ly, lz + 1])
    shine = np.clip(nx * hx + ny * hy + nz * hz, 0, 1) ** spread
    hollow = gaussian_filter(height, 5, mode='wrap') - height
    shade = 1 - hollows * (0.55 * np.clip(hollow * 2.2, 0, 1) + 0.20 * np.clip(crease, 0, 1))
    color = np.array(base, float)[None, None, :]
    out = color * (light[0] + light[1] * diffuse)[..., None] * shade[..., None]
    return np.clip(out + gloss * (shine * shade)[..., None] * np.array([1, 1, 1.03]), 0, 255)


def save(array, name, quality):
    target = Path(sys.argv[1] if len(sys.argv) > 1 else 'assets/textures') / name
    Image.fromarray(array.round().astype(np.uint8)).save(target, quality=quality, method=6)
    print(name, target.stat().st_size // 1024, 'KB')


def main():
    height, crease = relief()
    save(lit(height, crease, (17, 17, 20), (0.25, 0.85), 30, 26, 5.0, 1.0), 'black_leather.webp', 86)
    # Светлая кожа мягче: на ней видны бугорки, а не обводка вокруг них.
    soft = gaussian_filter(height, 2.0, mode='wrap')
    save(lit(soft, crease, (186, 190, 202), (0.68, 0.32), 9, 22, 3.4, 0.10), 'silver_leather.webp', 86)
    # Для движущегося света: высота. Наклон из неё считает сам шейдер.
    save(np.repeat((height * 255)[..., None], 3, -1), 'leather_relief.webp', 80)


if __name__ == '__main__':
    main()
