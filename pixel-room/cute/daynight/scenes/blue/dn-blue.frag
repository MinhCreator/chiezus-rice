#version 440
// Day/night for the blue night room ("cat girl blue.mp4", pixel art 400x225). The art is the night look;
// the day is made from it: the sky becomes a gradient map of its own brightness (keeps its bands and cloud streaks),
// the city gets daylight and its lights go out, the room brightens with light from the big window.
// Screens, LEDs, the hexagon lamps and the wall clock keep shining. The wall clock shows the real time.
// Same uniforms as dn.frag (DayNight.qml feeds both); blinds.x/w are not used here, blinds.z = misty glass; zen.a = fireworks.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 vidScale;
    vec4 zen;
    vec4 hor;
    vec4 cShade;
    vec4 cLit;
    vec4 skyMul;     // rgb, a = origW (how much of the original sky)
    vec4 cityMul;    // rgb, a = desaturation
    vec4 intMul;     // rgb, a = desaturation
    vec4 winAdd;     // rgb added where daylight falls, a = how much the window light boosts
    vec4 misc;       // x = city lights on, y = screens' glow, z = stars, w = window activity
    vec4 clock;      // wall clock digits HHMM, x < 0 = as drawn
    vec4 blinds;     // y = time in seconds (rain)
    vec4 weather;    // x = rain, y = clouds, z = fog, w = lightning flash
};
layout(binding = 1) uniform sampler2D src;
layout(binding = 2) uniform sampler2D mask;    // nearest: r sky, g outside, b lights
layout(binding = 3) uniform sampler2D light;   // linear: r daylight, g screens' glow, b city bloom
layout(binding = 4) uniform sampler2D pose;    // not used

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

// 4x7 digits like the wall clock's own, one bit per pixel, top-left first
const int G[10] = int[](0x6999996, 0x2622222, 0x691248F, 0xE11611E, 0x999F111, 0xF88E11E, 0x688E996, 0xF112244, 0x6996996, 0x6997116);
float dig(int d, vec2 q) {
    if (q.x < 0.0 || q.x > 3.0 || q.y < 0.0 || q.y > 6.0) return 0.0;
    int bit = 27 - int(q.y) * 4 - int(q.x);
    return float((G[d] >> bit) & 1);
}
// the clock on the wall by the desk: a small dark panel that leans down to the right. a = art pixel
// New Year's Eve over the city: rockets go up, burst into a ring of pixel sparks that falls and fades (zen.a = how many, 0..1)
vec3 fireworks(vec2 a, float t, float amt, vec4 box) {      // box = sky x0, y0, width, height (art px) where bursts open
    vec3 add = vec3(0.0);
    for (int k = 0; k < 5; k++) {
        float fk = float(k), per = 2.4 + fk * 0.41, ph = t / per + fk * 0.23, cyc = floor(ph), f = fract(ph);
        if (hash(vec2(fk + 0.5, cyc)) > 0.25 + amt * 0.75) continue;           // calmer evening: fewer of them
        vec2 c0 = floor(box.xy + vec2(hash(vec2(cyc, fk + 1.0)), hash(vec2(fk + 3.0, cyc))) * box.zw);
        float hc = hash(vec2(cyc, fk + 7.0));
        vec3 tint = hc < 0.3 ? vec3(1.0, 0.35, 0.72) : hc < 0.55 ? vec3(0.35, 0.75, 1.0) : hc < 0.8 ? vec3(1.0, 0.8, 0.35) : vec3(0.75, 0.5, 1.0);
        if (f < 0.2) {                                                        // the rocket on its way up
            float y = floor(mix(c0.y + 55.0, c0.y, f / 0.2));
            if (a.x == c0.x && (a.y == y || a.y == y + 1.0)) add += vec3(1.0, 0.92, 0.8) * (a.y == y ? 0.9 : 0.4);
            continue;
        }
        float e = (f - 0.2) / 0.8, rad = 2.0 + 15.0 * (1.0 - (1.0 - e) * (1.0 - e)), fall = e * e * 5.0, fade = pow(1.0 - e, 1.4);
        for (int j = 0; j < 14; j++) {
            float an = float(j) * 0.4488 + hc * 3.0;
            vec2 p = floor(c0 + vec2(cos(an), sin(an)) * rad + vec2(0.0, fall) + 0.5);
            vec2 q = floor(c0 + vec2(cos(an), sin(an)) * (rad - 2.0) + vec2(0.0, fall * 0.8) + 0.5);
            if (a == p) add += tint * fade * (1.6 + 0.8 * step(0.5, fract(t * 7.0 + float(j) * 0.37)));      // twinkle
            else if (a == q && e < 0.7) add += tint * fade * 0.7;            // its short trail
        }
    }
    return add;
}

void wallClock(vec2 a, inout vec3 c, inout float lb) {
    if (a.x < 327.0 || a.x > 347.0 || a.y < 133.0 || a.y > 143.0) return;
    bool digitPx = c.b > 0.6, panelPx = c.b > 0.3 && c.b < 0.45 && c.r < 0.16;
    if (!digitPx && !panelPx) return;                         // the wall around it stays as it is
    float on = dig(int(clock.x), vec2(a.x - 327.0, a.y - 134.0)) + dig(int(clock.y), vec2(a.x - 331.0, a.y - 134.0))
             + dig(int(clock.z), vec2(a.x - 337.0, a.y - 135.0)) + dig(int(clock.w), vec2(a.x - 342.0, a.y - 136.0));
    if (a.x == 335.0 && (a.y == 137.0 || a.y == 140.0)) on = 1.0;
    c = on > 0.5 ? vec3(0.404, 0.706, 0.890) : vec3(0.133, 0.200, 0.376);
    lb = 1.0;
}

vec3 roll(vec3 x) {                                            // bright things roll off instead of burning white
    vec3 k = 0.72 + 0.28 * (1.0 - exp(-(x - 0.72) / 0.28));
    return mix(x, k, step(0.72, x));
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec3 c = texture(src, uv).rgb;
    vec2 vp = 0.5 + (uv - 0.5) * vidScale;
    vec3 m = texture(mask, vp).rgb;
    vec3 L = texture(light, vp).rgb;
    vec2 a = floor(vp * vec2(400.0, 225.0));
    float lb = m.b;
    if (clock.x >= 0.0) wallClock(a, c, lb);
    float l = dot(c, vec3(0.3, 0.59, 0.11));
    vec3 col;

    if (m.r > 0.5) {
        float t = clamp((l - 0.24) / 0.36, 0.0, 1.0);
        vec3 ramp = t < 0.6 ? mix(zen.rgb, hor.rgb, t / 0.6) : mix(hor.rgb, cLit.rgb, (t - 0.6) / 0.4);
        col = mix(ramp, c * skyMul.rgb, skyMul.a);
        float hs = hash(a);
        if (hs > 0.993 && t < 0.35)
            col += misc.z * (1.0 - weather.y) * (0.3 + 0.6 * fract(hs * 37.0)) * vec3(0.85, 0.9, 1.0) * (1.0 - t);
        float sl = dot(col, vec3(0.3, 0.59, 0.11));
        col = mix(col, vec3(sl) * vec3(0.86, 0.9, 0.98) * 0.88, weather.y * 0.6);       // a cloudy day: flatter and greyer
        if (zen.a > 0.01) col += fireworks(a, blinds.y, zen.a, vec4(28.0, 30.0, 178.0, 40.0));
    } else if (m.g > 0.5) {
        vec3 f = mix(c, vec3(l), cityMul.a) * cityMul.rgb;
        if (lb > 0.95) {
            vec3 off = mix(vec3(l * 0.55), vec3(0.30, 0.36, 0.48), 0.5) * cityMul.rgb * 0.8;
            col = mix(off, c, misc.x);
        } else col = f;
        col *= 1.0 - weather.y * 0.15;
    } else {
        vec3 ci = mix(c, vec3(l), intMul.a);
        vec3 mul = 1.0 + (intMul.rgb - 1.0) * (1.0 - L.g * 0.55);   // the lamp-lit wall was already bright in the art
        col = ci * mul * (1.0 + winAdd.a * L.r) + winAdd.rgb * L.r;
        col = roll(col);
        if (lb > 0.95) col = c;
        col *= 1.0 - weather.y * 0.1 * (1.0 - misc.y);
    }
    if (m.r > 0.5 || m.g > 0.5) {
        vec3 haze = mix(hor.rgb, vec3(0.75, 0.78, 0.86), 0.5);
        col = mix(col, haze, weather.z * 0.55 * (m.r > 0.5 ? 1.0 : 0.75));
        col += weather.w * vec3(0.55, 0.6, 0.78) * (m.r > 0.5 ? 0.9 : 0.45);
        if (weather.x > 0.01) {
            float lane = a.x + floor(a.y / 6.0);
            float h1 = hash(vec2(lane, 7.0)), sp = 0.8 + 0.5 * h1;
            float cyc = a.y / 225.0 * 3.0 - blinds.y * sp * 1.4 + h1 * 10.0;
            float on = step(1.0 - weather.x * 0.45, hash(vec2(lane, floor(cyc))));
            if (on > 0.5 && fract(cyc) < 0.05) col = mix(col, vec3(0.72, 0.82, 0.96), 0.5);
        }
        // on the glass itself: beads that slide slowly down, a short wet trail above each, and a few that just sit there
        if (weather.x > 0.01) {
            float lane = floor(a.x / 5.0), hx = hash(vec2(lane, 3.0)), dx = lane * 5.0 + floor(hx * 4.0);
            float sp = 0.012 + 0.03 * hash(vec2(lane, 9.0));
            float run = blinds.y * sp + hash(vec2(lane, 5.0));
            float yd = 12.0 + fract(run) * 180.0;
            float live = step(1.0 - weather.x * 0.7, hash(vec2(lane, floor(run))));
            if (live > 0.5 && a.x == dx) {
                float d = yd - a.y;
                if (d >= 0.0 && d < 2.0) col = mix(col, col * 1.35 + vec3(0.1, 0.12, 0.16), 0.85);
                else if (d >= 2.0 && d < 7.0) col = mix(col, col * 1.15 + vec3(0.04, 0.05, 0.07), 0.5 * (1.0 - (d - 2.0) / 5.0));
            }
            if (hash(a * 0.731 + 4.0) > 1.0 - 0.012 * weather.x) col = mix(col, col * 1.3 + vec3(0.08, 0.1, 0.13), 0.7);
        }
        // a misty window on humid mornings (blinds.z, from DayNight): softer, paler, more of it low on the glass
        if (blinds.z > 0.01) {
            float lo = clamp((a.y - 30.0) / 150.0, 0.0, 1.0);
            col = mix(col, vec3(dot(col, vec3(0.3, 0.59, 0.11))) * 0.6 + vec3(0.36, 0.4, 0.46), blinds.z * (0.25 + 0.35 * lo));
        }
    }
    fragColor = vec4(clamp(col, 0.0, 1.0), 1.0) * qt_Opacity;
}
