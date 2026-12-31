#version 460 core

// Клавиша в гнезде: щель вокруг, бортик спереди, скруглённая кромка и
// вогнутая под палец шапка. Окно слева сверху, как и у бумаги с кожей.

#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;     // гнездо целиком, dp
uniform float uReach;   // поле вокруг гнезда для тени, dp
uniform float uRadius;  // скругление крышки, dp
uniform float uGap;     // щель между крышкой и гнездом, dp
uniform float uDepth;   // ход клавиши, dp
uniform float uPixel;   // точка экрана, dp
uniform float uTravel;  // поднята 0, утоплена 1
uniform float uAlive;   // погашенная клавиша 0: плоская и матовая
uniform vec3 uFace;     // цвет крышки

out vec4 fragColor;

const vec3 WINDOW = vec3(-0.40, -0.66, 0.64);

float box(vec2 p, vec2 middle, vec2 half_, float r) {
  vec2 q = abs(p - middle) - half_ + r;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// Куда от середины смотрит ближайший край.
vec2 outward(vec2 p, vec2 middle, vec2 half_, float r) {
  vec2 v = p - middle;
  vec2 q = abs(v) - half_ + r;
  vec2 way = max(q.x, q.y) > 0.0 ? normalize(max(q, 0.0) + 1e-4)
                                 : (q.x > q.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0));
  return way * vec2(v.x < 0.0 ? -1.0 : 1.0, v.y < 0.0 ? -1.0 : 1.0);
}

float cover(float distance) { return clamp(0.5 - distance / uPixel, 0.0, 1.0); }

float grain(vec2 p) {
  return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
}

vec4 lay(vec4 under, vec3 color, float alpha) {
  return vec4(color * alpha, alpha) + under * (1.0 - alpha);
}

void main() {
  vec2 p = FlutterFragCoord().xy - uReach;
  vec2 middle = uSize * 0.5;
  float up = 1.0 - uTravel;

  // Утопленная крышка чуть дальше от глаза, поэтому чуть меньше.
  vec2 cap = middle - uGap - vec2(0.0, uDepth * 0.5) - 0.5 * uTravel;
  vec2 at = vec2(middle.x, uGap + middle.y - uGap - uDepth * 0.5 + uTravel * uDepth);
  float top = box(p, at, cap, uRadius);
  float head = at.y - cap.y;
  float foot = uSize.y - uGap;
  float body = box(p, vec2(middle.x, (head + foot) * 0.5),
                   vec2(cap.x, (foot - head) * 0.5), uRadius);
  float seat = box(p, middle, middle, uRadius + uGap);

  vec4 color = vec4(0.0);

  // Тень поднятой крышки на том, во что она вставлена.
  float gloom = box(p - vec2(1.4, 2.6) * up, middle, middle - 1.0, uRadius + uGap);
  color = lay(color, vec3(0.0),
              0.46 * up * uAlive * (1.0 - smoothstep(-1.5, 5.0, gloom)));
  // Нижняя кромка гнезда ловит свет.
  float lip = cover(abs(seat - 0.5) - 0.5) * smoothstep(0.0, 1.0, (p.y - middle.y) / middle.y);
  color = lay(color, vec3(1.0), 0.16 * lip);
  color = lay(color, vec3(0.015), 0.86 * cover(seat));

  // Бортик спереди: в тени и темнее ко дну.
  float down = clamp((p.y - at.y - cap.y) / max(uDepth, 0.1), 0.0, 1.0);
  color = lay(color, uFace * (0.60 - 0.22 * down), cover(body));

  // Крышка.
  float edge = clamp(min(cap.x, cap.y) * 0.2, 2.5, 6.0);
  float flat_ = clamp(-top / edge, 0.0, 1.0);
  float slope = pow(1.0 - flat_, 1.7) * 1.05;
  // Вогнутость не зависит от длины клавиши: палец везде один.
  vec2 dish = clamp((p - at) / min(cap, vec2(30.0)), -1.0, 1.0);
  dish *= -0.20 * smoothstep(0.3, 1.0, flat_);
  vec3 normal = normalize(vec3(outward(p, at, cap, uRadius) * slope + dish, 1.0));
  normal = normalize(mix(vec3(0.0, 0.0, 1.0), normal, 0.35 + 0.65 * uAlive));

  vec3 window = normalize(WINDOW);
  float light = 0.34 + 0.66 * max(dot(normal, window), 0.0) / window.z;
  vec3 glance = normalize(window + vec3(0.0, 0.0, 1.0));
  float sheen = pow(max(dot(normal, glance), 0.0), 22.0) - pow(glance.z, 22.0);
  // Белой крышке светлее бумаги не стать: её середина чуть темнее кромки.
  float bright = dot(uFace, vec3(0.3, 0.59, 0.11));
  vec3 face = uFace * mix(1.0, 0.94, bright) * light;
  face += max(sheen, 0.0) * mix(0.17, 0.12, bright) * uAlive;
  face += grain(p / max(uPixel * 1.5, 0.4)) * 0.018;
  // Край гнезда затеняет утопленную крышку сверху и слева.
  float shade = min((p.y - uGap) / 6.5, (p.x - uGap) / 4.0 + 0.35);
  face *= 1.0 - uTravel * (0.05 + 0.38 * (1.0 - smoothstep(0.0, 1.0, shade)));
  color = lay(color, clamp(face, 0.0, 1.0), cover(top));

  fragColor = color;
}
