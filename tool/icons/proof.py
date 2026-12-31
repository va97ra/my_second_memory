"""Render the actual TrueType file at UI sizes using Pillow and FreeType."""
from pathlib import Path

from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).resolve().parents[2]
source = root / 'assets/fonts/DiaryIcons.ttf'
font = TTFont(source)
symbols = sorted(font.getBestCmap().items())
palette = [('#fff8ea', '#442914'), ('#322520', '#fff0cc')]
sizes = [20, 24, 44]
fonts = {size: ImageFont.truetype(str(source), size) for size in sizes}
label = ImageFont.truetype(str(root / 'assets/fonts/PTSans-Regular.ttf'), 14)
width, height = 256, 81
sheet = Image.new('RGB', (4 * width, ((len(symbols) + 3) // 4) * height), '#322520')
draw = ImageDraw.Draw(sheet)
for i, (code, name) in enumerate(symbols):
    x, y = i % 4 * width, i // 4 * height
    for side, (paper, ink) in enumerate(palette):
        left = x + side * width // 2
        draw.rectangle((left, y, left + width // 2, y + height), fill=paper)
        for size, offset in zip(sizes, [19, 54, 97]):
            draw.text((left + offset, y + 30), chr(code), font=fonts[size],
                      anchor='mm', fill=ink)
        draw.text((left + width // 4, y + 65), name, anchor='mm', font=label, fill=ink)

output = root / 'output/icons.png'
output.parent.mkdir(exist_ok=True)
sheet.save(output)
print(output)
