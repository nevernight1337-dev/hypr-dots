#version 440
// Волна по экрану: всё вокруг точки стягивается к ней, отпускает, и по экрану бежит гребень.
// Перенос FRAGMENT из glass-gather.ts (liquid-glass, MIT © 2026 Bilal Abdullah Gürşen),
// который сам взят из GlimmScope (glimm.dev, MIT, Noman Ijaz). Числа — оттуда же.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2  uRes;      // поле, px
    float uDpr;
    vec2  uO;        // точка, px от левого верхнего угла
    float uSpan;
    float uReach;
    float uScale;
    float uGather;
    float uHaze;
    float uFront;
    float uWidth;
    float uRing;
    vec2  uLean;
    vec4  uWave;     // дымка, гребень, впадина, след (px)
    float uSplit;
    vec4  uKeep;     // что оставить живым: центр и полуразмер (px); без размера — ничего
    float uKeepR;
};
layout(binding = 1) uniform sampler2D uPage;

vec4 page(vec2 p, float lod) {
    return textureLod(uPage, clamp(p / uRes, vec2(0.0), vec2(1.0)), lod);
}

vec4 soft(vec2 p, float r) {
    if (r < 0.4) return page(p, 0.0);
    float lod = max(0.0, log2(r * uDpr / 5.0));
    vec4 acc = page(p, lod);
    for (int i = 1; i < 16; i++) {
        float fi = float(i);
        float a = fi * 2.39996;
        acc += page(p + vec2(cos(a), sin(a)) * sqrt(fi / 16.0) * r, lod);
    }
    return acc / 16.0;
}

void main() {
    vec2 px = qt_TexCoord0 * uRes;
    vec2 d = px - uO;
    float dist = length(d);
    vec2 dir = dist > 0.001 ? d / dist : vec2(0.0);
    float within = 1.0 - smoothstep(0.6 * uReach, uReach, dist);

    float near = exp(-dist / (uLean.y * uSpan));
    vec2 move = d * uGather * uLean.x * near;
    float blur = uHaze * uWave.x * uScale * near * near * smoothstep(48.0, 48.0 + 0.22 * uSpan, dist);

    float u = (dist - uFront) / uWidth;
    float crest = exp(-u * u);
    float trough = exp(-pow(abs((u + 2.6) / 1.4), 2.0));
    move -= dir * (crest * uWave.y - trough * uWave.z) * uRing * uScale;
    blur += uWave.w * uScale * uRing * exp(-pow(abs((u * 0.5 + 0.2) / 0.9), 2.0));

    move *= within;
    blur *= within;

    float shown = smoothstep(0.2, 1.2, length(move) + blur);
    if (uKeep.z > 0.0) {
        vec2 q = abs(px - uKeep.xy) - uKeep.zw + uKeepR;
        shown *= smoothstep(-0.5, 0.5, length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - uKeepR);
    }
    if (shown <= 0.0) { fragColor = vec4(0.0); return; }

    vec2 sp = px + move;
    vec4 col = soft(sp, blur);
    float split = crest * uRing * uSplit * uScale * within;
    if (split > 0.3) {
        float lod = max(0.0, log2(blur * uDpr / 5.0));
        col.r = page(sp + dir * split, lod).r;
        col.b = page(sp - dir * split, lod).b;
    }
    fragColor = vec4(col.rgb * shown, shown) * qt_Opacity;
}
