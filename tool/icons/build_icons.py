"""Build the diary's original monochrome icons. See tool/icons/README.md."""
from pathlib import Path
from functools import reduce

import pathops as sk
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.svgLib.path import parse_path

# Units in the drawing are 1/24 em. Work in font units during path operations
# so Skia's curve flattening stays far below the size of a screen pixel.
GRID = 50
EM = 24 * GRID
ASCENT = 21 * GRID
FAMILY = 'DiaryIcons'
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]


def path(d):
    p = sk.Path()
    parse_path(d, p.getPen())
    return p.transform(GRID, 0, 0, GRID)


def line(d, weight=1.8):
    p = path(d)
    p.stroke(weight * GRID, sk.LineCap.ROUND_CAP, sk.LineJoin.ROUND_JOIN, 4)
    p.convertConicsToQuads(0.2)
    return sk.simplify(p)


def circle(x, y, r):
    return f'M{x-r} {y}a{r} {r} 0 1 0 {2*r} 0a{r} {r} 0 1 0 {-2*r} 0Z'


def dot(x, y, r=1):
    return path(circle(x, y, r))


def box(x, y, w, h, r):
    a = f'a{r} {r} 0 0 1 '
    return (f'M{x+r} {y}h{w-2*r}{a}{r} {r}v{h-2*r}{a}{-r} {r}'
            f'h{-w+2*r}{a}{-r} {-r}v{-h+2*r}{a}{r} {-r}Z')


def union(*parts):
    return reduce(lambda p, q: sk.op(p, q, sk.PathOp.UNION), parts)


def cut(p, *holes):
    return sk.op(p, union(*holes), sk.PathOp.DIFFERENCE)


def solid(d, weight=1.8):
    return union(path(d), line(d, weight))


def navigation():
    # A date tile with two broad binding loops and a two-by-three grid.
    page = box(3.2, 5.1, 17.6, 15.5, 3.25)
    rings = line('M7.7 3v3.9 M16.3 3v3.9', 2.1)
    marks = union(*(dot(x, y, 1.03) for x in (7.8, 12, 16.2)
                    for y in (13.35, 17.1)))
    yield 'calendar', union(line(page + 'M3.7 9.7h16.6'), rings, marks), cut(
        union(solid(page), rings), line('M4.1 9.6h15.8', 1.45), marks)

    # Offset shoulders and the small binding dot repeat in the notes icon.
    strips = box(3.2, 3.7, 17.6, 7.1, 2.55) + box(3.2, 13.55, 17.6, 6.8, 2.5)
    writing = line('M10.3 7.25h6.5 M10.3 16.95h4.6', 1.65)
    bullets = union(dot(7, 7.25), dot(7, 16.95))
    yield 'feed', union(line(strips), writing, bullets), cut(solid(strips), writing, bullets)

    page = ('M4.6 6.4Q4.6 3.3 7.8 3.3H16Q19.4 3.3 19.4 6.6V13.5'
            'Q19.4 14.6 18.55 15.45L14.1 19.9Q13.2 20.8 12 20.8H7.7'
            'Q4.6 20.8 4.6 17.7Z')
    fold = 'M13 20.45V16.65Q13 14.15 15.5 14.15H19.1'
    writing = line('M8.35 8.1H15.55 M8.35 11.6H12', 1.75)
    yield 'notes', union(line(page + fold), writing), cut(
        solid(page), line(fold, 1.6), writing)

    base = ('M3.45 9.25H20.55L19.05 17.65Q18.5 20.1 16 20.1H8'
            'Q5.5 20.1 4.95 17.65Z')
    handles = line('M6.05 9.1L9.9 3.65 M17.95 9.1L14.1 3.65 M2.65 9.25H21.35', 2)
    slats = line('M9.45 13.3l.35 3.05 M14.55 13.3l-.35 3.05', 1.9)
    yield 'shopping', union(line(base), handles, slats), cut(
        union(solid(base), handles), slats)

    tracks = 'M3.15 7H12 M18 7H20.85 M3.15 17H6 M12 17H20.85'
    knobs = circle(15, 7, 3.1) + circle(9, 17, 3.1)
    yield 'settings', line(tracks + knobs), union(line(tracks, 2.2), solid(knobs))

    case = box(4.25, 2.8, 15.5, 18.4, 3.25)
    screen = line('M8.2 7.2H15.8', 2.1)
    keys = union(*(dot(x, y, 1.05) for x in (8.15, 12, 15.85)
                   for y in (11.5, 14.75, 18) if x != 15.85 or y == 11.5),
                 line('M15.85 14.75V18', 2.1))
    yield 'calculator', union(line(case), screen, keys), cut(solid(case), screen, keys)

    wallet = ('M3 8.2Q3 5.8 5.5 5.25L15.6 3.25Q17.65 2.9 17.65 5.1V7.6H18.5'
              'Q21 7.6 21 10.1V17.7Q21 20.25 18.4 20.25H6.1Q3 20.25 3 17.15Z')
    pocket = 'M20.8 11.55H16.4a2.45 2.45 0 0 0 0 4.9H20.8'
    seam = 'M3.3 7Q3.8 7.6 5.6 7.6H17.65'
    yield 'finance', line(wallet + seam + pocket), cut(
        solid(wallet), line('M4.45 7.6H17.9', 1.55), path(pocket + 'Z'))

    arrows = 'M3.4 8.3H19.6L15.6 4.3 M20.6 15.7H4.4L8.4 19.7'
    heads = 'M14.3 3.35L20.6 8.3L14.3 11.3Z M9.7 12.7L3.4 15.7L9.7 20.65Z'
    yield 'converter', line(arrows, 2), union(solid(heads, 1.1), line('M3.4 8.3H16 M8 15.7H20.6', 2.5))

    ring = circle(7.85, 11.55, 4.95)
    shaft = 'M12.8 11.55H21V15.5 M17 11.55V14.6'
    yield 'accounts', line(ring + shaft, 2), cut(
        union(solid(ring), line(shaft, 2.6)), dot(7.25, 11.55, 1.65))

    lens = circle(10.55, 10.55, 6.9)
    handle = 'M15.65 15.65L20.8 20.8'
    yield 'search', union(line(lens, 2), line(handle, 2.4)), cut(
        union(solid(lens, 2), line(handle, 3.1)),
        line('M6.9 10.55A3.65 3.65 0 0 1 10.55 6.9', 1.65))


def settings():
    latch = box(4.7, 10.3, 14.6, 10.2, 2.8)
    yield 'pin', line(latch + 'M7.9 10.1V7.35a4.1 4.1 0 0 1 8.2 0V10.1 M12 14.5V16.8')
    yield 'cloud', line(
        'M7 19a4.8 4.8 0 0 1-.7-9.55a6.05 6.05 0 0 1 11.8-.45A5 5 0 0 1 17 19'
        'M9.45 14.15L12 11.6L14.55 14.15 M12 11.8V20.25')
    yield 'backup', line(
        'M4.05 9.2A8.42 8.42 0 1 1 4.8 16.55M3.25 4.9L3.5 9.8L8.3 9.55'
        'M12 7.75V12.2L15.05 14.15')
    yield 'font', line(
        'M2.75 18.9L7.9 5.1L13 18.9M4.4 14.35H11.3'
        'M15.15 11.2Q16.5 10.35 18.2 10.75Q20.35 11.2 20.35 13.7V18.9'
        'M20.35 14.15H18.2Q14.9 14.15 14.9 16.75Q14.9 19 17.35 19Q19 19 20.35 17.5')
    globe = circle(12, 12, 8.9)
    yield 'language', line(
        globe + 'M3.4 12H20.6 M12 3.2C6.8 7 6.8 17 12 20.8C17.2 17 17.2 7 12 3.2Z')
    yield 'hints', line(
        'M9.05 16.55C9.05 14.1 5.7 13.15 5.7 9.05a6.3 6.3 0 0 1 12.6 0'
        'C18.3 13.15 14.95 14.1 14.95 16.55ZM10 20H14')
    yield 'windowsStart', union(line(box(3, 3.8, 18, 16.4, 3) + 'M3.25 8.1H20.75'),
                                solid('M10.4 11.5L15 14.1L10.4 16.7Z', 1.25))
    yield 'holidays', line(
        box(3.4, 9, 17.2, 4.25, 1.35) + 'M5 13.3V19Q5 20.7 6.7 20.7H17.3Q19 20.7 19 19V13.3M12 9V20.7'
        'M12 9C12 2 6.2 1.55 6.2 5.45Q6.2 8.7 12 9C12 2 17.8 1.55 17.8 5.45Q17.8 8.7 12 9')
    yield 'observances', line(
        'M4.85 21V5.4Q8.1 2.65 12.55 4.5Q16.75 6.35 19.3 4.5V14.05'
        'Q16.05 15.95 12 14.15Q8 12.45 4.85 14.9')
    yield 'productionCalendar', line(
        box(3.2, 5.1, 17.6, 15.5, 3.25) +
        'M7.7 3V6.8M16.3 3V6.8M3.4 9.7H20.6M8.3 14.9L10.85 17.25L15.8 12.75')
    yield 'shifts', line(
        box(3.1, 7.6, 17.8, 12.55, 2.7) +
        'M8.15 7.5V5.6Q8.15 3.85 10 3.85H14Q15.85 3.85 15.85 5.6V7.5'
        'M3.5 12Q12 15.15 20.5 12M12 13.7V15.9')
    yield 'archive', line(
        box(3.15, 4, 17.7, 4.85, 1.3) +
        'M4.9 9V17.7Q4.9 20 7.2 20H16.8Q19.1 20 19.1 17.7V9M9.55 13H14.45')
    yield 'errorJournal', union(
        line(box(5.3, 3.25, 14.85, 17.5, 2.75) +
             'M3.3 8.5H7.15M3.3 15.5H7.15M12.95 7.8V12.45'), dot(12.95, 16.1, 1.15))
    yield 'rate', line(
        'M11.2 3.85Q12 2.45 12.8 3.85L15.1 8.1L20.05 9Q21.65 9.25 20.55 10.5'
        'L17.1 14.15L17.85 19.1Q18.1 20.75 16.6 20.05L12 17.8L7.4 20.05'
        'Q5.9 20.75 6.15 19.1L6.9 14.15L3.45 10.5Q2.35 9.25 3.95 9L8.9 8.1Z')


def controls():
    yield 'back', line('M10.45 5.7L4.1 12L10.45 18.3M4.35 12H20.15', 2)
    yield 'prev', line('M14.8 5.75L8.55 12L14.8 18.25', 2.1)
    yield 'next', line('M9.2 5.75L15.45 12L9.2 18.25', 2.1)
    yield 'add', line('M12 4.75V19.25M4.75 12H19.25', 2.15)
    yield 'remove', line('M4.75 12H19.25', 2.15)
    yield 'filter', line('M3.5 6H20.5M6.55 12H17.45M9.55 18H14.45', 2)
    yield 'today', union(line(circle(12, 12, 7) + 'M12 2.4V5M12 19V21.6M2.4 12H5M19 12H21.6'),
                         dot(12, 12, 2.5))
    yield 'help', union(line(circle(12, 12, 8.9) +
                             'M9.55 9.1C9.8 5.95 14.8 6.05 14.8 9.15C14.8 11.4 12 11.15 12 13.5'),
                        dot(12, 16.95, 1.1))
    yield 'check', line('M4.1 12.25L9.55 17.55L20 6.45', 2.3)
    yield 'chevron', line('M9.9 6.85L15 12L9.9 17.15', 1.9)
    yield 'scan', line(
        'M3.35 8.4V6.15Q3.35 3.35 6.15 3.35H8.4M15.6 3.35H17.85Q20.65 3.35 20.65 6.15V8.4'
        'M3.35 15.6V17.85Q3.35 20.65 6.15 20.65H8.4M15.6 20.65H17.85Q20.65 20.65 20.65 17.85V15.6'
        'M6.25 12H17.75')
    yield 'tag', line('M10.05 3.75L6.8 20.25 M17.2 3.75L13.95 20.25 M4.8 8.7H20.45M3.55 15.3H19.2', 2)
    yield 'limit', union(line('M4.6 18.6A9 9 0 1 1 19.4 18.6'), line('M12 13.5L16.1 8.7', 2),
                         dot(12, 13.5, 1.9))
    yield 'computer', line(box(2.9, 3.9, 18.2, 12.6, 2.5) + 'M12 16.6V20M7.9 20.3H16.1')


def symbols():
    for name, regular, selected in navigation():
        yield name, regular
        yield f'{name}Selected', selected
    yield from settings()
    yield from controls()


def glyph(shape):
    pen = TTGlyphPen(None)
    if shape is not None:
        # SVG's vertical direction is opposite to the font baseline.
        shape.transform(1, 0, 0, -1, 0, ASCENT).draw(
            Cu2QuPen(pen, max_err=0.45, reverse_direction=False))
    return pen.glyph()


def build():
    shapes = list(symbols())
    cmap = {0xE000 + i: name for i, (name, _) in enumerate(shapes)}
    glyphs = {'.notdef': glyph(None)}
    metrics = {'.notdef': (EM, 0)}
    for name, shape in shapes:
        if name in glyphs:
            raise ValueError(f'Duplicate symbol {name}')
        g = glyph(shape)
        g.recalcBounds(None)
        if not (0 <= g.xMin < g.xMax <= EM and
                ASCENT - EM <= g.yMin < g.yMax <= ASCENT):
            raise ValueError(f'Out of bounds: {name}')
        glyphs[name] = g
        metrics[name] = (EM, g.xMin)

    font = FontBuilder(EM, isTTF=True)
    font.font.recalcTimestamp = False
    font.font['head'].created = font.font['head'].modified = 3800000000
    font.setupGlyphOrder(list(glyphs))
    font.setupCharacterMap(cmap)
    font.setupGlyf(glyphs)
    font.setupHorizontalMetrics(metrics)
    font.setupHorizontalHeader(ascent=ASCENT, descent=ASCENT - EM, lineGap=0)
    font.setupNameTable(dict(familyName=FAMILY, styleName='Regular',
                             uniqueFontIdentifier=FAMILY + '-Regular-1.0',
                             fullName=FAMILY + ' Regular',
                             psName=FAMILY + '-Regular', version='Version 1.0'))
    font.setupOS2(version=4, sTypoAscender=ASCENT, sTypoDescender=ASCENT - EM,
                  sTypoLineGap=0, usWinAscent=ASCENT, usWinDescent=EM - ASCENT,
                  fsSelection=0xC0)
    font.setupPost()
    font.setupMaxp()
    font.save(ROOT / 'assets' / 'fonts' / f'{FAMILY}.ttf')

    lines = ['// Generated by tool/icons/build_icons.py. Do not edit.',
             "import 'package:flutter/widgets.dart';", '',
             '@staticIconProvider', 'abstract final class AppIcons {',
             f"  static const _family = '{FAMILY}';", '']
    for code, name in cmap.items():
        lines.append(f'  static const {name} = IconData(0x{code:x}, fontFamily: _family);')
    lines.append('}')
    dart = ROOT / 'packages/ez_design/lib/src/tokens/app_icons.dart'
    dart.write_text('\n'.join(lines) + '\n', encoding='utf-8', newline='\n')
    print(f'Generated {len(cmap)} symbols for {FAMILY}.')


if __name__ == '__main__':
    build()
