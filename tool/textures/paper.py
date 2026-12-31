"""Бумага больших листов: волокно со снимка, без сгибов и общего света.

Своего цвета у плитки нет: светлые бугорки — прозрачный белый, тени —
прозрачный чёрный. Поэтому одна картинка годится светлой бумаге и тёмной.

Запуск из корня проекта: python tool/textures/paper.py
Берёт tool/textures/paper_photo_4.jpg, пишет assets/textures/paper_grain.webp
"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

HERE = Path(__file__).parent
SIZE = 416
# Край плитки растворяется в противоположном на такой ширине.
SEAM = 96


def seamless(field):
    """Плитка SIZE×SIZE из куска, который шире её на SEAM."""
    ramp = np.linspace(0, 1, SEAM)
    # Два разных куска шума, смешанные поровну, бледнее каждого из них.
    new, old = np.sqrt(ramp), np.sqrt(1 - ramp)
    for _ in range(2):
        field = field.T.copy()
        field[:SEAM] = (field[:SEAM].T * new + field[SIZE:SIZE + SEAM].T * old).T
        field = field[:SIZE]
    return field


def main():
    # Вдвое мельче снимка: волокно у бумаги тонкое, крупное похоже на штукатурку.
    photo = Image.open(HERE / 'paper_photo_4.jpg').convert('L')
    photo = photo.resize((photo.width // 2, photo.height // 2), Image.LANCZOS)
    photo = np.asarray(photo).astype(float)
    # Заломы и свет с окна — крупное, волокно — мелкое.
    fibre = gaussian_filter(photo, 0.5) - gaussian_filter(photo, 4)
    cloud = gaussian_filter(photo, 4) - gaussian_filter(photo, 24)
    light = fibre / fibre.std() + 0.35 * cloud / cloud.std()
    top, left = 0, 180
    side = SIZE + SEAM
    light = seamless(light[top:top + side, left:left + side])
    light = np.clip(light / (3.0 * light.std()), -1, 1)
    out = np.zeros((SIZE, SIZE, 4))
    out[..., :3] = np.where(light > 0, 255, 0)[..., None]
    out[..., 3] = np.abs(light) * 255
    target = Path(sys.argv[1] if len(sys.argv) > 1 else 'assets/textures') / 'paper_grain.webp'
    Image.fromarray(out.round().astype(np.uint8)).save(
        target, quality=60, alpha_quality=35, method=6, exact=True)
    print(target.name, target.stat().st_size // 1024, 'KB')


if __name__ == '__main__':
    main()
