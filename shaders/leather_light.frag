#version 460 core

// Свет раздела на коже. Кожа под ним та же, что на странице: рельеф читается
// из её карты высот, поэтому загорается каждый бугорок, а не пятно поверх.

#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uLight;     // где лампа, dp
uniform vec2 uReach;     // докуда достаёт, dp
uniform vec3 uColor;
uniform float uStrength;
uniform float uTile;     // сторона плитки кожи, dp
uniform float uMultiply; // 1 на светлой коже: цвет ложится краской
uniform sampler2D uRelief;

out vec4 fragColor;

float relief(vec2 point) {
  return texture(uRelief, fract(point / uTile)).r;
}

void main() {
  vec2 point = FlutterFragCoord().xy;
  float fall = 1.0 - smoothstep(0.0, 1.0, length((point - uLight) / uReach));
  if (fall <= 0.0) {
    fragColor = vec4(uMultiply);
    return;
  }
  fall *= fall;

  const float step = 0.45;
  vec2 slope = vec2(
      relief(point + vec2(step, 0.0)) - relief(point - vec2(step, 0.0)),
      relief(point + vec2(0.0, step)) - relief(point - vec2(0.0, step)));
  vec3 normal = normalize(vec3(-slope * 3.2, 1.0));
  vec3 toLight = normalize(vec3(uLight - point, 130.0));
  float diffuse = max(dot(normal, toLight), 0.0);
  float glint = pow(max(dot(normal, normalize(toLight + vec3(0.0, 0.0, 1.0))), 0.0), 26.0);

  float power = fall * uStrength;
  if (uMultiply > 0.5) {
    float tint = clamp(power * (0.45 + 0.75 * diffuse), 0.0, 1.0);
    fragColor = vec4(mix(vec3(1.0), uColor, tint), 1.0);
    return;
  }
  vec3 light = uColor * diffuse * power * 0.62 +
               mix(uColor, vec3(1.0), 0.35) * glint * power * 0.30;
  fragColor = vec4(light, max(light.r, max(light.g, light.b)));
}
