#version 440
// How the lock comes in: the desktop screenshot leaves and the room shows behind it. mode 0 melt: it slides down in pixel
// columns, each a little later than its neighbours. 1 curtain: it opens in the middle. 2 blocks: squares pop away.
// 3 iris: a hole opens in the middle. 4 fade. With a candy-pink edge.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;          // 0 → 1
    float cols;       // how many columns
    float rim;        // height of the pink edge (0..1 of the screen)
    vec4 rimCol;
    float mode;
    float aspect;     // width / height
};
layout(binding = 1) uniform sampler2D shot;

float h(float n) { return fract(sin(n * 91.345) * 47453.21); }
float wave(float x) { float i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h(i), h(i + 1.0), f); }

void main() {
    vec2 uv = qt_TexCoord0;
    vec4 pink = vec4(rimCol.rgb, 1.0);
    if (mode < 0.5) {
        float c = floor(uv.x * cols);
        float d = 0.26 * wave(c * 0.12) + 0.09 * h(c + 7.0);     // when this column starts (at most 0.35)
        float p = clamp((t - d) / 0.65, 0.0, 1.0);
        float off = p * p * 1.03;                                // falls faster and faster
        float y = uv.y - off;
        if (y < 0.0) { fragColor = vec4(0.0); return; }
        vec4 col = texture(shot, vec2(uv.x, y));
        if (p > 0.0 && y < rim) col = pink;
        fragColor = col * qt_Opacity;
    } else if (mode < 1.5) {
        float p = floor(t * t * (3.0 - 2.0 * t) * 0.52 * cols) / cols;
        float x = uv.x < 0.5 ? uv.x + p : uv.x - p;
        if (uv.x < 0.5 ? x > 0.5 : x < 0.5) { fragColor = vec4(0.0); return; }
        vec4 col = texture(shot, vec2(x, uv.y));
        if (p > 0.0 && abs(x - 0.5) < rim * 2.0 / aspect) col = pink;
        fragColor = col * qt_Opacity;
    } else if (mode < 2.5) {
        float n = floor(cols / 4.0);
        vec2 cell = floor(uv * vec2(n, n / aspect));
        float r = 0.55 * h(cell.x * 1.7 + cell.y * 31.3) + 0.35 * uv.y;
        if (t > r + 0.09) { fragColor = vec4(0.0); return; }
        fragColor = (t > r && t > 0.0 ? pink : texture(shot, uv)) * qt_Opacity;
    } else if (mode < 3.5) {
        vec2 g = vec2(cols, cols / aspect);
        vec2 q = ((floor(uv * g) + 0.5) / g - 0.5) * vec2(aspect, 1.0);
        float d = length(q), R = t * t * (0.52 * length(vec2(aspect, 1.0)) + 0.03);
        if (d < R) { fragColor = vec4(0.0); return; }
        fragColor = (t > 0.0 && d < R + rim * 3.0 ? pink : texture(shot, uv)) * qt_Opacity;
    } else {
        fragColor = texture(shot, uv) * qt_Opacity * (1.0 - floor(t * 8.0) / 8.0);
    }
}
