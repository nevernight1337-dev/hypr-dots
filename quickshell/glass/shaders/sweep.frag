#version 440
// Sweep: кольцо волны выходит из точки (нажатой кнопки) и переворачивает экран — впереди
// старая картинка, за фронтом новая. По мотивам glass-sweep из liquid-glass (MIT © 2026
// Bilal Abdullah Gürşen) и Distortion Waves 0.1.0 (MIT © 2026 Jakub Antalik): поле кольца
// с «дыханием» края, линза у фронта, прогрессивное размытие, цветная полоса с белым гребнем,
// светлая кайма впереди и глубокая позади. Числа — стиль "center" из glass-wave-model.ts.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2  uRes;       // экран, px
    vec2  uO;         // откуда идёт волна, px
    float uRadius;    // радиус фронта, px
    float uEnergy;    // сила линзы и размытия у фронта (0…1)
    float uGravity;   // втягивание к точке, px (пока волна набирает силу)
    float uGlow;      // яркость цветной полосы (0…1)
    float uTime;      // с
    float uDim;       // затемнение старой картинки вокруг (0…1)
    vec4  uNew;       // новый экран за фронтом (цвет, премультиплицирован)
    vec4  uPal0; vec4 uPal1; vec4 uPal2; vec4 uPal3; vec4 uPal4; vec4 uPal5; vec4 uPal6;
    vec4  uAhead;     // кайма впереди
    vec4  uBehind;    // кайма позади
};
layout(binding = 1) uniform sampler2D uPage;

const float PI = 3.14159265;
const float AMP = 20.4, LENS = 90.0, BLUR = 10.8, BLUR_AHEAD = 54.0, BLUR_BEHIND = 144.0;
const float LEAD = 120.0, TAIL = 280.0, STRENGTH = 1.0, SWELL = 13.2, COVER = 6.0;

// без int: в GLSL ES 1.00 нет min() для целых
vec3 pal(float i) {
    return i < 0.5 ? uPal0.rgb : i < 1.5 ? uPal1.rgb : i < 2.5 ? uPal2.rgb : i < 3.5 ? uPal3.rgb
         : i < 4.5 ? uPal4.rgb : i < 5.5 ? uPal5.rgb : uPal6.rgb;
}
vec3 paletteAt(float u) {
    float x = fract(u) * 7.0;
    float i = min(floor(x), 6.0);
    float j = i > 5.5 ? 0.0 : i + 1.0;
    float m = x - i;
    m = m * m * (3.0 - 2.0 * m);
    return mix(pal(i), pal(j), m);
}
vec3 page(vec2 p, float lod) {
    return textureLod(uPage, clamp(p / uRes, vec2(0.0), vec2(1.0)), lod).rgb;
}

void main() {
    vec2 p = qt_TexCoord0 * uRes;
    vec2 raw = p - uO;
    float r = max(length(raw), 1.0);
    vec2 n = raw / r;
    float turn = atan(raw.y, raw.x);
    // край кольца «дышит»: две гармоники по углу, бегущие во времени
    float bend = 0.62 * sin(2.0 * turn + uTime * 1.1) + 0.38 * sin(3.0 * turn - uTime * 1.5 + 1.7);
    float d = r - uRadius + SWELL * bend * uEnergy;

    // линза у фронта и втягивание к точке
    float u = d / (LENS * (d > 0.0 ? 0.85 : 1.5));
    float lift = exp(-u * u);
    vec2 s = p - n * uEnergy * AMP * lift + n * uGravity * exp(-r / 900.0);

    // прогрессивное размытие: сильнее у фронта, длиннее позади
    float bu = d / (d > 0.0 ? BLUR_AHEAD : BLUR_BEHIND);
    float br = uEnergy * BLUR * exp(-bu * bu);
    float lod = log2(1.0 + br) * 1.15;

    float cover = smoothstep(-COVER, COVER, d);         // 1 — ещё старая картинка
    vec3 old = page(s, lod) * (1.0 - uDim * smoothstep(0.0, 900.0, r) * 0.6);
    vec4 col = mix(uNew, vec4(old, 1.0), cover);

    // цветная полоса
    float lobes = 0.5 + 0.5 * sin(2.0 * turn + uTime * 1.4) * cos(turn - uTime * 0.7 + 1.2);
    float bandA = 0.0;
    if (uGlow > 0.0 && d < LEAD) {
        if (d >= 0.0) { float k = 1.0 - d / LEAD; bandA = k * k * k * (k * (k * 6.0 - 15.0) + 10.0); }
        else bandA = pow(1.0 - clamp(-d / (TAIL * mix(0.6, 1.3, lobes)), 0.0, 1.0), 2.3);
        bandA *= uGlow * STRENGTH;
    }
    if (bandA > 0.0005) {
        float flow = 0.62 + turn / (2.0 * PI) + uTime * 0.13 + d * 0.0015;
        vec3 c = paletteAt(flow);
        c = mix(c, uAhead.rgb, 0.5 * exp(-pow(abs((d - 30.0) / 50.0), 2.0)));
        c = mix(c, uBehind.rgb, 0.5 * exp(-pow(abs((d + 84.0) / 72.0), 2.0)));
        c = mix(c, vec3(1.0), 0.45 * exp(-pow(abs((d + 8.0) / 26.0), 2.0)));   // белый гребень
        col = vec4(mix(col.rgb, c, bandA), max(col.a, bandA));
    }
    fragColor = col * qt_Opacity;
}
