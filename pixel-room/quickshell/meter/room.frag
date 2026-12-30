#version 440
// Lights a skin exactly like the room in the wallpaper: the indoor part of ~/.config/cute/daynight/dn.frag.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity; float monitor; float mode;
    vec4 intMul; vec4 winAdd; vec4 place;       // place = x, y, w, h of this skin inside the whole video frame, 0..1
    vec4 bright;                                // light mode's morning light: x = how much, y = 1 for paints taken from the picture itself, 2 = morning colours, as they are
};
layout(binding = 1) uniform sampler2D source;
layout(binding = 2) uniform sampler2D light;
layout(binding = 3) uniform sampler2D day;      // the wallpaper's day.png (400x450: morning light on top, the video's still below)
vec3 paper(float t) {                           // plum ink to warm white paper
    vec3 a = vec3(0.35, 0.18, 0.34), b = vec3(0.60, 0.38, 0.53), c = vec3(0.95, 0.80, 0.85), d = vec3(0.97, 0.91, 0.92);
    return t < 0.35 ? mix(a, b, t / 0.35) : t < 0.62 ? mix(b, c, (t - 0.35) / 0.27) : mix(c, d, (t - 0.62) / 0.38);
}
vec3 calm(vec3 c) {                             // the same soft curve as the room picture (scenes/pink/build-day.py): no glare, no near-black
    vec3 W = vec3(0.3, 0.59, 0.11);
    float v = dot(c, W), mx = max(c.r, max(c.g, c.b)), s = (mx - min(c.r, min(c.g, c.b))) / max(mx, 0.004);
    float n = v < 0.12 ? mix(0.165, 0.235, v / 0.12) : v < 0.3 ? mix(0.235, 0.37, (v - 0.12) / 0.18) : v < 0.6 ? mix(0.37, 0.585, (v - 0.3) / 0.3)
            : v < 0.85 ? mix(0.585, 0.785, (v - 0.6) / 0.25) : mix(0.785, 0.83, (v - 0.85) / 0.15);
    c = (v + (c - v) * (s > 0.30 ? 1.0 - (s - 0.30) * 0.80 : 1.0)) * (n / max(v, 0.03));
    vec3 blush = vec3(1.0, 0.824, 0.863); float b = clamp(1.0 - s / 0.26, 0.0, 1.0) * smoothstep(0.55, 0.82, v) * 0.8;
    return clamp(mix(c, n * blush / dot(blush, W), b), 0.0, 1.0);
}
// light mode: the original pixels in my panels' own colours (berry ink, rose, strawberry milk), each thing keeps its hue. Same in dn.frag and room.frag
vec3 ladder(float t) {
    return t < 0.20 ? mix(vec3(0.290, 0.102, 0.235), vec3(0.541, 0.227, 0.400), (t - 0.00) / 0.20) :
        t < 0.42 ? mix(vec3(0.541, 0.227, 0.400), vec3(0.812, 0.420, 0.588), (t - 0.20) / 0.22) :
        t < 0.66 ? mix(vec3(0.812, 0.420, 0.588), vec3(0.961, 0.624, 0.745), (t - 0.42) / 0.24) :
        t < 0.86 ? mix(vec3(0.961, 0.624, 0.745), vec3(1.000, 0.812, 0.875), (t - 0.66) / 0.20) :
        t < 1.00 ? mix(vec3(1.000, 0.812, 0.875), vec3(1.000, 0.918, 0.945), (t - 0.86) / 0.14) :
        vec3(1.000, 0.918, 0.945);
}
vec3 milk(vec3 c, float gain) {
    vec3 W = vec3(0.3, 0.59, 0.11); c = clamp(c, 0.0, 1.0);
    float v = dot(c, W), n = clamp(v * gain / (1.0 + v * (gain - 1.0)), 0.0, 1.0);
    n = mix(n, smoothstep(0.0, 1.0, n), 0.38);                               // a little contrast: both ends stay put, so it never gets harsh
    vec3 p = ladder(n); float pv = dot(p, W);
    vec3 own = pv + (c - v) / max(max(c.r, max(c.g, c.b)), 0.10) * pv * 1.14;       // its own hue, as deep as the panel colour
    return clamp(mix(own, p, 0.29), 0.0, 1.0);
}
void main() {
    vec4 s = texture(source, qt_TexCoord0);
    if (s.a < 0.01) { fragColor = vec4(0.0); return; }
    vec3 c = s.rgb / s.a;
    vec3 L = texture(light, place.xy + qt_TexCoord0 * place.zw).rgb;
    vec3 ci = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))), intMul.a);
    vec3 col;
    if (mode > 0.5) {                                   // the blue room (dn-blue.frag's indoor part)
        vec3 mul = 1.0 + (intMul.rgb - 1.0) * (1.0 - L.g * 0.55);
        col = ci * mul * (1.0 + winAdd.a * L.r) + winAdd.rgb * L.r;
        col = mix(col, 0.72 + 0.28 * (1.0 - exp(-(col - 0.72) / 0.28)), step(0.72, col));
    } else {
        vec3 mon = vec3(0.45, 0.65, 1.5);
        col = ci * intMul.rgb * (1.0 + winAdd.a * L.r) + winAdd.rgb * L.r;
        col += ci * L.g * mon * monitor + L.g * L.g * mon * monitor * 0.04;
    }
    if (bright.x > 0.001) {
        vec3 d;
        float l = dot(c, vec3(0.3, 0.59, 0.11));
        if (bright.y > 1.5) d = calm(c);                    // already painted in its morning colours
        else if (bright.y > 0.5) {                           // a colour from the picture: the light of the most alike pixel around here
            vec2 px = vec2(1.0 / 400.0, 1.0 / 450.0), a = floor((place.xy + qt_TexCoord0 * place.zw) * vec2(400.0, 225.0));
            float best = 9.0; vec2 to = a;
            for (int j = -6; j <= 6; j++) for (int i = -6; i <= 6; i++) {
                vec2 q = clamp(a + vec2(float(i), float(j)), vec2(0.0), vec2(399.0, 224.0));
                vec3 e = abs(texture(day, (q + 0.5) * px + vec2(0.0, 0.5)).rgb - c);
                float s2 = e.r + e.g + e.b + 0.002 * float(i * i + j * j);
                if (s2 < best) { best = s2; to = q; }
            }
            d = texture(day, (to + 0.5) * px).rgb;
        } else {
            d = paper(clamp((l - 0.09) / 0.24, 0.0, 1.0));
            d = calm(clamp(d + (c - l) * 0.55, 0.0, 1.0));   // it keeps a little of its own hue
        }
        col = mix(col, d, bright.x);
    }
    if (bright.z > 0.001) col = mix(col, milk(col, 4.1), bright.z);      // light mode: brighter, like the room in the wallpaper
    fragColor = vec4(clamp(col, 0.0, 1.0) * s.a, s.a) * qt_Opacity;
}
