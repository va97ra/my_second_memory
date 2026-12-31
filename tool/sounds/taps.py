"""Звуки нажатий: настоящие записи, смягчённые и выровненные.

Звук подобран по смыслу кнопки: прибор стучит механической клавиатурой, панель
и тумблеры щёлкают выключателями, монета ложится на стол. Любой звук человек
может поставить на любое место в настройках. Откуда взята каждая запись,
сказано в `takes/README.md`. Бумагу и две ноты готового дела считает код.

Правила одни на все звуки: коротко, тихо, без паузы в начале и одинаковая
громкость на слух. Полоса 2000-5000 Гц раздражает сильнее всего, там скрип мела
по доске, поэтому верх у записей приглушён. Доля этой полосы печатается при
запуске и не должна уходить дальше 10 %, у монеты и бумаги дальше 25 %. У
каждого звука несколько исполнений: одно и то же подряд быстро надоедает.

Готовые файлы записаны с частотой 48000 Гц: на ней работает звуковой выход
телефона. Звук с другой частотой, как и звук с изменённой скоростью, Android
пускает в обход быстрой дорожки, и кнопку слышно вдвое позже.

Запуск из корня проекта: python tool/sounds/taps.py
Пишет assets/sounds/*.wav
"""

import sys
import wave
from pathlib import Path

import numpy as np
from scipy.signal import butter, resample, resample_poly, sosfilt

# С такой частотой сделаны записи, и так их обрабатывает код.
RATE = 44100

# А так готовый звук ложится в приложение.
PHONE_RATE = 48000
TAKES = Path(__file__).parent / 'takes'
VARIANTS = 3

# Клавиатура щёлкает подряд, и три повтора в ней слышны. А у нот пять голосов
# одного лада: в любом порядке они складываются в мелодию.
MANY_VARIANTS = 5


def time(ms):
    return np.arange(int(RATE * ms / 1000)) / RATE


def low(signal, hz, order=2):
    return sosfilt(butter(order, hz, 'low', fs=RATE, output='sos'), signal)


def band(signal, bottom, top, order=2):
    return sosfilt(butter(order, [bottom, top], 'band', fs=RATE, output='sos'), signal)


def modes(ms, partials, pitch=1.0):
    """Тело предмета: (частота, громкость, затухание в мс)."""
    t = time(ms)
    return sum(gain * np.sin(2 * np.pi * hz * pitch * t) * np.exp(-t * 1000 / decay)
               for hz, gain, decay in partials)


def touch(rng, ms, top, decay, gain):
    """Касание пальца: короткий мягкий шорох в самом начале."""
    t = time(ms)
    noise = low(rng.standard_normal(len(t)), top)
    return gain * noise / np.abs(noise).max() * np.exp(-t * 1000 / decay)


def check(rng, pitch, variant):
    """Дело сделано: две мягкие ноты вверх, квинта."""
    out = np.zeros(int(RATE * 0.34))
    for start, hz, gain in [(0.0, 523.25, 0.75), (0.075, 783.99, 1.0)]:
        note = modes(250, [(hz, 1, 58), (hz * 2, 0.16, 26), (hz * 3.9, 0.05, 9)], pitch)
        begin = int(start * RATE)
        out[begin:begin + len(note)] += gain * note
    return out


def page(rng, pitch, variant):
    """Лист бумаги: мягкий шорох, который разгоняется и опадает."""
    t = time(430)
    body = band(rng.standard_normal(len(t)), 420, 1250 * pitch)
    flow = low(np.abs(rng.standard_normal(len(t))), 26)
    flow = flow / flow.max()
    envelope = np.sin(np.pi * np.clip(t / 0.43, 0, 1) ** 0.62) ** 1.7
    return body * envelope * (0.35 + 0.65 * flow)


def card(rng, pitch, variant):
    """Листок сняли со стены: бумага коротко хлопнула и прошуршала."""
    t = time(190)
    snap = modes(190, [(520, 0.7, 9), (940, 0.35, 6)], pitch) + touch(rng, 190, 2600, 5, 0.8)
    rustle = band(rng.standard_normal(len(t)), 620, 2100 * pitch)
    crackle = low(np.abs(rng.standard_normal(len(t))) ** 3, 90)
    rustle *= crackle / crackle.max() * np.sin(np.pi * np.clip(t / 0.19, 0, 1) ** 0.5) ** 2
    return snap + 1.5 * rustle


def loudness(signal):
    """Громкость на слух: спектр с поправкой А."""
    f = np.fft.rfftfreq(RATE, 1 / RATE)
    spectrum = np.abs(np.fft.rfft(signal, RATE)) ** 2
    f2 = f ** 2
    weight = (12194 ** 2 * f2 ** 2) / ((f2 + 20.6 ** 2) * np.sqrt((f2 + 107.7 ** 2) * (f2 + 737.9 ** 2)) * (f2 + 12194 ** 2) + 1e-9)
    return np.sqrt((spectrum * weight ** 2).sum())


def finish(signal, level):
    signal = band(signal, 180, 4200)
    # Удар в самом начале: пауза перед ним слышна как опоздание кнопки.
    heard = np.argmax(np.abs(signal) > 0.05 * np.abs(signal).max())
    signal = signal[max(0, heard - int(RATE * 0.0005)):].copy()
    rise = int(RATE * 0.0012)
    signal[:rise] *= np.sin(np.linspace(0, np.pi / 2, rise)) ** 2
    fall = int(RATE * 0.012)
    signal[-fall:] *= np.linspace(1, 0, fall) ** 2
    signal = signal * level / loudness(signal)
    return np.clip(signal, -0.9, 0.9)


def harsh(signal):
    """Какая доля звука лежит в полосе, которая раздражает."""
    f = np.fft.rfftfreq(RATE, 1 / RATE)
    power = np.abs(np.fft.rfft(signal, RATE)) ** 2
    return power[(f > 2000) & (f < 5000)].sum() / power.sum()


def take(name, body=1.0, limit=0.06):
    """Настоящая запись из `takes/`: середина поднята, верх приглушён.

    body — во сколько раз громче середина: глухой удар приятнее сухого щелчка.
    limit — сколько раздражающей полосы можно оставить. Верх убирают ровно
    настолько, поэтому исполнения одного звука похожи по тембру.
    """
    def recipe(rng, pitch, variant):
        return softened(recorded(f'{name}_{variant + 1}'), body, limit)
    return recipe


def softened(signal, body, limit):
    signal = signal + (body - 1) * band(signal, 250, 900)
    top = 3600
    soft = low(signal, top)
    while harsh(soft) > limit and top > 900:
        top *= 0.93
        soft = low(signal, top)
    return soft


def recorded(name):
    with wave.open(str(TAKES / f'{name}.wav')) as source:
        return np.frombuffer(source.readframes(source.getnframes()), '<i2') / 32768


def higher(recipe):
    """Отпускание той же вещи: палец ушёл, она вернулась."""
    def released(rng, pitch, variant):
        signal = recipe(rng, pitch, variant)
        return resample(signal, int(len(signal) / 1.28))
    return released


def light(recipe):
    """Лёгкий удар: клавиша не дошла до дна, и слышно её глуше и короче."""
    def struck(rng, pitch, variant):
        signal = low(recipe(rng, pitch, variant), 1100)
        fade = np.exp(-np.arange(len(signal)) / RATE / 0.022)
        # Лёгкий удар звучит чуть выше.
        return resample(signal * fade, int(len(signal) / 1.03))
    return struck


def notes(name, steps, decay=130):
    """Инструмент: одна запись, сыгранная на ступенях пентатоники."""
    def recipe(rng, pitch, variant):
        signal = recorded(name)
        signal = resample(signal, int(len(signal) / 2 ** (steps[variant] / 12)))
        signal = signal[:int(RATE * 0.42)]
        return signal * np.exp(-np.arange(len(signal)) * 1000 / RATE / decay)
    return recipe


def together(*parts):
    """Звуки, начатые разом: (звук, громкость)."""
    size = max(len(part) for part, _ in parts)
    return sum(np.pad(part / np.abs(part).max(), (0, size - len(part))) * gain
               for part, gain in parts)


def typing(rng, pitch, variant):
    """Клавиша дошла до дна: щелчок записан вместе со стуком корпуса."""
    return together((take('typing', 1.5, 0.12)(rng, pitch, variant), 1.0),
                    (take('thock')(rng, pitch, variant), 0.55))


def seal(rng, pitch, variant):
    """Печать ударила по столу, и резина прилипла к бумаге."""
    thud = recorded('thud_1')
    thud = softened(resample(thud, int(len(thud) / pitch)), 1.7, 0.08)
    return together((thud, 1.0), (take('rubber', 1.3, 0.1)(rng, pitch, variant), 0.4))


SOUNDS = {
    # имя: (рецепт, громкость, рецепт отпускания, сколько исполнений)
    'soft': (take('soft'), 170.0, take('soft_up'), VARIANTS),
    'wood': (take('wood'), 170.0, take('wood_up'), VARIANTS),
    'bubble': (take('bubble'), 175.0, higher(take('bubble')), VARIANTS),
    'drop': (take('drop'), 165.0, higher(take('drop')), VARIANTS),
    'typing': (typing, 175.0, higher(typing), MANY_VARIANTS),
    'latch': (take('latch', 1.6, 0.05), 170.0, take('latch_up', 1.5), VARIANTS),
    'toggle': (take('switch_on', 1.6, 0.08), 170.0, take('switch_off', 1.6, 0.08), VARIANTS),
    'toggle_off': (take('switch_off', 1.6, 0.08), 170.0, None, VARIANTS),
    'tap': (take('tap', 1.2), 165.0, higher(take('tap')), VARIANTS),
    'stone': (take('stone', 1.3), 160.0, higher(take('stone', 1.3)), VARIANTS),
    'typewriter': (take('typewriter', 1.8, 0.12), 170.0, take('typewriter_up', 1.5, 0.1), VARIANTS),
    'pen': (take('pen', 1.8, 0.14), 160.0, take('pen_up', 1.8, 0.14), VARIANTS),
    'pop': (take('pop', 1.4, 0.08), 165.0, higher(take('pop', 1.4, 0.08)), VARIANTS),
    'cork': (take('cork'), 170.0, higher(take('cork')), VARIANTS),
    'cup': (take('cup'), 160.0, higher(take('cup')), VARIANTS),
    'glass': (take('glass', limit=0.05), 150.0, None, VARIANTS),
    'kalimba': (notes('kalimba', [0, 4, 7, -3, 2]), 165.0, None, MANY_VARIANTS),
    'marimba': (notes('marimba', [-7, -3, 0, -10, -5]), 165.0, None, MANY_VARIANTS),
    'music_box': (notes('music_box', [0, 5, 9, -3, 2]), 150.0, None, MANY_VARIANTS),
    'harp': (notes('harp', [0, 4, 7, -5, -3]), 165.0, None, MANY_VARIANTS),
    'coin': (take('coin', 1.3, 0.10), 150.0, None, VARIANTS),
    'crumple': (take('crumple', limit=0.14), 135.0, None, VARIANTS),
    'card': (card, 165.0, None, VARIANTS),
    'check': (check, 200.0, None, VARIANTS),
    'seal': (seal, 215.0, None, VARIANTS),
    'page': (page, 170.0, None, VARIANTS),
}

# Высота исполнений: соседние чуть отличаются.
PITCHES = [1.0, 0.965, 1.04, 0.985, 1.02]


def report(name, signal):
    peak = np.abs(signal).argmax() / RATE * 1000
    print(f'{name:14} {len(signal) / RATE * 1000:4.0f} мс  удар через {peak:3.0f} мс  '
          f'в полосе 2-5 кГц {harsh(signal) * 100:4.1f} %')


def main():
    # Телефон почти не играет ниже 400 Гц, поэтому тело звука лежит выше.
    target = Path(sys.argv[1] if len(sys.argv) > 1 else 'assets/sounds')
    for name, (recipe, level, release, variants) in SOUNDS.items():
        for variant in range(variants):
            rng = np.random.default_rng(100 * variant + sum(map(ord, name)))
            takes = {'': (recipe, level)}
            # Отпускание втрое тише: палец ушёл, клавиша вернулась.
            if release:
                takes['_up'] = (release, level * 0.34)
                takes['_light'] = (light(recipe), level * 0.72)
            for suffix, (play, play_level) in takes.items():
                signal = finish(play(rng, PITCHES[variant], variant), play_level)
                path = target / f'{name}{suffix}_{variant + 1}.wav'
                played = np.clip(resample_poly(signal, PHONE_RATE // 300, RATE // 300), -0.95, 0.95)
                with wave.open(str(path), 'wb') as out:
                    out.setnchannels(1)
                    out.setsampwidth(2)
                    out.setframerate(PHONE_RATE)
                    out.writeframes((played * 32767).astype('<i2').tobytes())
                report(path.stem, signal)


if __name__ == '__main__':
    main()
