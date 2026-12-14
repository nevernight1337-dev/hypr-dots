#version 440
// Точки рабочих столов и «капля» активного стола одним шейдером: капля — капсула, точки — круги,
// а склеены они мягким минимумом (smooth min) — проходя мимо точки, капля перетекает в неё,
// как жидкость, и отрывается обратно.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2  uSize;     // размер, px
    float uDpr;
    float uCount;    // сколько точек
    float uStep;     // расстояние между центрами, px
    float uR;        // радиус точки, px
    float uLeft;     // капля: левый край, px
    float uRight;    // правый край, px
    float uThin;     // 0…1 — насколько капля истончилась в пути
    float uK;        // мягкость склейки, px
    float uHover;    // точка под мышью (−1 — нет)
    float uPad;      // отступ первой точки от края, px
    vec4  uUsed0;    // 1 — на столе есть окна (по точке на компоненту)
    vec4  uUsed1;
    vec4  uUsed2;
    vec4  uColor;    // цвет капли
};

float usedAt(int i) {
    vec4 v = i < 4 ? uUsed0 : (i < 8 ? uUsed1 : uUsed2);
    int j = i - (i / 4) * 4;
    return j == 0 ? v.x : (j == 1 ? v.y : (j == 2 ? v.z : v.w));
}

void main() {
    vec2 p = qt_TexCoord0 * uSize;
    float cy = uSize.y * 0.5;

    // Ближайшая точка
    float dd = 1e5;
    float dotA = 0.0;
    int n = int(uCount + 0.5);
    for (int i = 0; i < 12; i++) {
        if (i >= n) break;
        vec2 c = vec2(uPad + uR + float(i) * uStep, cy);
        float d = length(p - c) - uR;
        if (d < dd) {
            dd = d;
            float a = usedAt(i) > 0.5 ? 0.5 : 0.2;
            if (abs(float(i) - uHover) < 0.5) a += 0.25;
            dotA = a;
        }
    }

    // Капля: капсула от левого края до правого
    float r = uR * (1.0 - 0.28 * uThin);
    float ax = uLeft + r, bx = max(uRight - r, ax);
    float dc = length(p - vec2(clamp(p.x, ax, bx), cy)) - r;

    // Мягкая склейка: где капля рядом с точкой, между ними натягивается перемычка.
    float k = max(uK, 0.001);
    float h = clamp(0.5 + 0.5 * (dd - dc) / k, 0.0, 1.0);
    float d = mix(dd, dc, h) - k * h * (1.0 - h);

    float cover = clamp(0.5 - d * uDpr, 0.0, 1.0);
    // Цвет: капля белая, точки полупрозрачные; в перемычке — переход.
    // Внутри капли — только её цвет (точка под ней не просвечивает), в перемычке — переход.
    float w = max(clamp(1.0 - dc / (k + 1.0), 0.0, 1.0), smoothstep(0.0, 1.0, h));
    float a = mix(dotA, uColor.a, w);
    fragColor = vec4(uColor.rgb, 1.0) * a * cover * qt_Opacity;
}
