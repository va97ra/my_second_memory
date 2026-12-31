#version 460 core

// Выпуклое стекло, лежащее на странице. Середина прозрачная, к краю стекло
// скругляется: там изображение сжимается, белый свет расходится на цвета, а
// огранка пояска ловит лампу, как у бриллианта.

#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;     // стекло целиком, dp
uniform float uRadius;  // скругление углов, dp
uniform float uPixel;   // точка экрана, dp
uniform float uLamp;    // лампа слева (-1) или справа (1)
uniform float uGleam;   // где бегущий блик: 0 до стекла, 1 за ним
uniform float uDark;    // 1 на тёмной бумаге
uniform float uZoom;    // во сколько раз крупнее видно то, на что смотрят
uniform vec4 uSpot;     // место стекла на снимке: угол и размер, доли сторон
uniform vec2 uFocus;    // куда смотрят сквозь стекло, доли сторон
uniform sampler2D uPage;

out vec4 fragColor;

// Расстояние до края стекла, внутри отрицательное.
float edge(vec2 p) {
  vec2 q = abs(p) - uSize * 0.5 + uRadius;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - uRadius;
}

// Выпуклость: вокруг места, куда смотрят, страница крупнее, а к дальнему краю
// сжимается и сходится со своим местом, поэтому на стекле помещается весь день.
vec2 dome(vec2 p) {
  vec2 v = p / uSize + 0.5 - uFocus;
  vec2 span = mix(uFocus, 1.0 - uFocus, step(0.0, v));
  vec2 far = min(abs(v) / max(span, 0.001), 1.0);
  return uFocus + v * mix(vec2(1.0 / uZoom), vec2(1.0), far * far * far);
}

vec4 page(vec2 p) {
  vec2 spot = uSpot.xy + clamp(dome(p), 0.004, 0.996) * uSpot.zw;
#ifdef IMPELLER_TARGET_OPENGLES
  // Снимок страницы в OpenGL лежит вверх ногами.
  spot.y = 1.0 - spot.y;
#endif
  return texture(uPage, spot);
}

vec3 spectrum(float hue) {
  return clamp(abs(mod(hue * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

float chance(float n) {
  return fract(sin(n * 91.7 + 4.1) * 4375.5);
}

// Прошедший путь вдоль края: на прямой по прямой, на углу по дуге.
float walk(vec2 p) {
  vec2 q = abs(p);
  vec2 side = uSize * 0.5 - uRadius;
  if (q.x < side.x && q.y - side.y > q.x - side.x) return q.x;
  if (q.y < side.y) return side.x + uRadius * 1.5708 + side.y - q.y;
  return side.x + uRadius * atan(q.x - side.x, max(q.y - side.y, 0.001));
}

// Свет поверх стекла: прибавляется и к цвету, и к плотности.
vec4 shine(vec4 base, vec3 light) {
  float most = max(light.r, max(light.g, light.b));
  return vec4(base.rgb + light, min(base.a + most, 1.0));
}

// Искра: крестик лучей вокруг точки.
float star(vec2 v, float size) {
  v /= size;
  return exp(-abs(v.x) * 1.7 - v.y * v.y * 26.0) +
         exp(-abs(v.y) * 1.7 - v.x * v.x * 26.0) +
         exp(-dot(v, v) * 5.0);
}

void main() {
  vec2 p = FlutterFragCoord().xy - uSize * 0.5;
  float depth = -edge(p);
  float cover = clamp(depth / uPixel + 0.5, 0.0, 1.0);
  if (cover <= 0.0) {
    fragColor = vec4(0.0);
    return;
  }

  // Поясок: чем ближе к краю, тем круче стекло.
  float t = clamp(depth / (uRadius * 1.1), 0.0, 1.0);
  float steep = 1.0 - t;
  float rise = sqrt(max(1.0 - steep * steep, 0.0));
  const float e = 0.35;
  vec2 away = normalize(vec2(
      edge(p + vec2(e, 0.0)) - edge(p - vec2(e, 0.0)),
      edge(p + vec2(0.0, e)) - edge(p - vec2(0.0, e))) + 1e-5);

  // Преломление отодвигает страницу от края: у самой кромки виден её обрез, а
  // число в углу дня остаётся целым. Свет разных цветов гнётся по-разному.
  vec2 bend = -away * steep * rise * uRadius * 0.24;
  vec4 middleInk = page(p - bend);
  vec4 color = vec4(
      page(p - bend * 0.84).r,
      middleInk.g,
      page(p - bend * 1.16).b,
      middleInk.a);

  // Стекло холодное и чуть светлее бумаги под ним.
  color.rgb = color.rgb * vec3(0.97, 0.992, 1.0) +
      color.a * vec3(0.0, 0.010, 0.026) * (1.0 + uDark);

  vec2 middle = uSize * 0.5;
  vec2 lamp = normalize(vec2(uLamp * 0.9 - 0.15, -1.0));
  float facing = dot(away, lamp);

  // Толщина: у края стекло темнее, с дальней от лампы стороны заметнее.
  float wall = smoothstep(0.0, 0.14, t) * smoothstep(0.62, 0.14, t);
  color.rgb *= 1.0 - wall * (0.20 - 0.12 * facing) * (1.0 - 0.55 * uDark);

  // Огранка: два ряда треугольных граней, каждая наклонена по-своему.
  float around = walk(p) / (uRadius * 0.62);
  float corner = step(0.0, p.x) * 3.0 + step(0.0, p.y) * 7.0;
  float slant = t * 1.9;
  float up = floor(around + slant);
  float down = floor(around - slant);
  float luck = chance(up * 3.1 + down * 7.7 + corner);
  float glint = pow(luck, 3.0) * (0.30 + 0.70 * abs(facing));
  float belt = smoothstep(0.02, 0.12, t) * smoothstep(0.56, 0.30, t);
  vec3 fire = mix(vec3(1.0), spectrum(luck * 1.7 + t * 0.9), 0.55);
  color = mix(color, vec4(fire, 1.0), belt * glint * 0.85);

  // Радуга призмы вдоль самой кромки.
  float prism = smoothstep(0.0, 0.05, t) * smoothstep(0.34, 0.06, t);
  color = shine(color, spectrum(0.62 - t * 1.9 + walk(p) * 0.004) * prism *
      (0.13 + 0.16 * uDark));

  // Светлый ободок по кромке: у лампы и напротив неё ярче.
  float rim = smoothstep(0.13, 0.0, t);
  color = mix(color, vec4(0.94, 0.985, 1.0, 1.0),
      rim * (0.45 + 0.5 * max(abs(facing) - 0.1, 0.0)));

  // Узкий блик лампы на выпуклости и свет, собранный у дальнего края.
  float glare = smoothstep(0.55, 1.0, facing) *
      smoothstep(0.16, 0.26, t) * smoothstep(0.46, 0.28, t);
  color = shine(color, vec3(1.0) * glare * 0.75);
  float caustic = smoothstep(0.45, 1.0, -facing) *
      smoothstep(0.14, 0.40, t) * steep;
  color = shine(color, vec3(0.70, 0.90, 1.0) * caustic * (0.42 - 0.1 * uDark));

  // Блик, пробегающий по стеклу, и искры, которые он зажигает по углам.
  float reach = dot(vec2(0.86, 0.5), middle) + 18.0;
  float beam = dot(p, vec2(0.86, 0.5)) - mix(-reach, reach, uGleam);
  float gleam = exp(-beam * beam / 90.0);
  color = shine(color, mix(vec3(1.0), spectrum(beam * 0.02 + 0.5), 0.35) *
      gleam * 0.5 * color.a);
  float pace = mix(-reach, reach, uGleam);
  for (int i = 0; i < 2; i++) {
    float hand = i == 0 ? 1.0 : -1.0;
    vec2 at = vec2(sign(lamp.x + 0.001), -1.0) * hand * (middle - uRadius * 0.46);
    float near = (dot(at, vec2(0.86, 0.5)) - pace) / 26.0;
    float lit = 0.55 + 0.75 * exp(-near * near);
    color = shine(color, vec3(0.93, 0.98, 1.0) *
        star(p - at, uRadius * (i == 0 ? 0.42 : 0.26)) * lit);
  }

  color = clamp(color, 0.0, 1.0);
  fragColor = color * cover;
}
