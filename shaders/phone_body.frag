#version 460 core

// Корпус телефона вокруг окна на Windows: матовый металл, чёрное стекло, вырез
// под камеру и боковые кнопки. Экран внутри прозрачный, приложение под ним.

#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;     // окно целиком, dp
uniform float uPixel;   // точка экрана, dp
uniform float uOutset;  // насколько кнопки выступают за корпус
uniform float uRadius;  // скругление корпуса
uniform float uRim;     // ширина металла спереди
uniform float uBorder;  // металл и стекло вместе, до самого экрана
uniform vec4 uIsland;   // вырез: середина и половины сторон
uniform vec3 uMetal;    // цвет металла

out vec4 fragColor;

// Углы круче круга: прямая переходит в дугу плавно, без видимой точки.
const float CURVE = 2.35;

// Расстояние до края корпуса, внутри отрицательное.
float shell(vec2 p) {
  vec2 q = abs(p - uSize * 0.5) - uSize * 0.5 + vec2(uOutset + uRadius, uRadius);
  if (min(q.x, q.y) <= 0.0) return max(q.x, q.y) - uRadius;
  return pow(pow(q.x, CURVE) + pow(q.y, CURVE), 1.0 / CURVE) - uRadius;
}

float slab(vec2 p, vec2 middle, vec2 half_, float r) {
  vec2 q = abs(p - middle) - half_ + r;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float cover(float distance) { return clamp(0.5 - distance / uPixel, 0.0, 1.0); }

// Колокол вокруг нуля. Не через pow: от отрицательного он не определён, и
// видеокарта Windows возвращает там пустоту.
float bell(float x) { return exp(-x * x); }

float grain(vec2 p) {
  return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
}

vec4 lay(vec4 under, vec3 color, float alpha) {
  return vec4(color * alpha, alpha) + under * (1.0 - alpha);
}

// Матовый металл под двумя мягкими лампами: главной слева сверху и слабой
// справа. Между ними по кромке остаётся тень.
vec3 metal(vec3 normal, vec2 p) {
  float key = max(dot(normal, normalize(vec3(-0.62, -0.58, 0.53))), 0.0);
  float fill = max(dot(normal, normalize(vec3(0.86, 0.12, 0.50))), 0.0);
  float bright = dot(uMetal, vec3(0.3, 0.59, 0.11));
  float light = 0.36 + 0.60 * key * key + 0.30 * fill * fill;
  float sheen = pow(key, 12.0) * 0.62 + pow(fill, 14.0) * 0.44;
  // Длинное окно отражается в стенке корпуса и гаснет к её концам.
  float far = p.y / uSize.y;
  light *= 0.86 + 0.24 * bell((far - 0.30) / 0.24)
                + 0.14 * bell((far - 0.86) / 0.10);
  vec3 color = uMetal * light * 1.12 + sheen * mix(0.62, 0.30, bright);
  return color + grain(p / max(uPixel, 0.5)) * 0.016;
}

// Кнопка торчит сбоку: видна её узкая грань, щели по концам и блик вдоль.
vec4 key(vec4 under, vec2 p, float side, float top, float tall) {
  float edge = side < 0.0 ? uOutset : uSize.x - uOutset;
  vec2 middle = vec2(edge + side * (uOutset * 0.5 - 1.0), top + tall * 0.5);
  float d = slab(p, middle, vec2(uOutset * 0.5 + 1.0, tall * 0.5), 1.6);
  float across = clamp((p.x - edge) * side / uOutset, 0.0, 1.0);
  vec3 normal = normalize(vec3(side * (0.35 + across), 0.0, 1.15 - across));
  vec3 color = metal(normal, p) * mix(0.62, 1.05, smoothstep(0.0, 0.5, across));
  float ends = min(p.y - top, top + tall - p.y);
  color *= 0.55 + 0.45 * smoothstep(0.0, 3.0, ends);
  return lay(under, color, cover(d));
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  float d = shell(p);
  vec4 color = vec4(0.0);

  if (d > -2.0) {
    color = key(color, p, -1.0, 196.0, 42.0);
    color = key(color, p, -1.0, 268.0, 72.0);
    color = key(color, p, -1.0, 356.0, 72.0);
    color = key(color, p, 1.0, 296.0, 112.0);
  }

  if (d < 1.0) {
    const float e = 0.4;
    vec2 away = normalize(vec2(
        shell(p + vec2(e, 0.0)) - shell(p - vec2(e, 0.0)),
        shell(p + vec2(0.0, e)) - shell(p - vec2(0.0, e))) + 1e-5);

    // Металл заворачивается с боковой стенки на лицо.
    float t = clamp(-d / uRim, 0.0, 1.0);
    float turn = 0.12 + 1.38 * pow(t, 0.75);
    vec3 normal = vec3(away * cos(turn), sin(turn));
    vec3 body = metal(normalize(normal), p);
    body *= smoothstep(-0.25, 0.22, t);
    // Фаска у самого стекла: тонкая линия света там, где она к лампе.
    float lamp = 0.5 + 0.5 * dot(away, normalize(vec2(-0.7, -0.72)));
    body += (0.10 + 0.34 * lamp) * mix(0.55, 0.9, dot(uMetal, vec3(0.33)))
        * bell((t - 0.86) / 0.07);

    // Пластиковые вставки антенн поперёк ободка.
    float along = min(p.y, uSize.y - p.y);
    float band = abs(along - 104.0) - 2.2;
    float side = step(0.8, abs(away.x));
    body = mix(body, uMetal * 0.62 + 0.02, 0.75 * side * cover(band));
    body *= 1.0 - 0.35 * side * cover(abs(band) - 0.3);
    color = lay(color, body, cover(d));

    // Щель между металлом и стеклом, само стекло и волосяной блик его кромки.
    float inner = d + uRim;
    color = lay(color, vec3(0.0), cover(inner - 0.7));
    vec3 glass = vec3(0.012, 0.012, 0.014);
    glass += 0.30 * pow(lamp, 2.0) * (1.0 - smoothstep(0.0, 1.1, abs(inner + 0.9)));
    glass += 0.045 * pow(lamp, 3.0) * smoothstep(-uBorder + uRim, 0.0, inner);
    color = lay(color, glass, cover(inner));
  }

  // Экран прозрачный.
  color *= 1.0 - cover(d + uBorder);

  // Вырез с камерой лежит поверх экрана.
  vec2 island = p - uIsland.xy;
  float pill = slab(island, vec2(0.0), uIsland.zw, uIsland.w);
  if (pill < 1.0) {
    vec3 hole = vec3(0.004);
    hole += 0.05 * (1.0 - smoothstep(0.0, 1.0, abs(pill + 0.7)));
    vec2 eye = island - vec2(uIsland.z - uIsland.w, 0.0);
    float r = length(eye) / (uIsland.w * 0.60);
    vec3 lens = mix(vec3(0.030, 0.034, 0.045), vec3(0.010, 0.012, 0.020),
                    smoothstep(1.0, 0.78, r));
    // Просветление объектива: синий отлив снизу, фиолетовый сверху.
    float glow = exp(-dot(eye - vec2(0.8, 2.2), eye - vec2(0.8, 2.2)) / 9.0);
    float violet = exp(-dot(eye + vec2(1.4, 2.4), eye + vec2(1.4, 2.4)) / 7.0);
    lens += vec3(0.05, 0.14, 0.42) * glow + vec3(0.18, 0.09, 0.30) * violet;
    lens += 0.55 * exp(-dot(eye + vec2(2.0, 2.6), eye + vec2(2.0, 2.6)) / 0.7);
    lens += 0.06 * (1.0 - smoothstep(0.0, 0.10, abs(r - 0.92)));
    hole = mix(hole, lens, clamp((1.0 - r) * uIsland.w * 0.6 / uPixel + 0.5, 0.0, 1.0));
    color = lay(color, hole, cover(pill));
  }

  fragColor = color;
}
