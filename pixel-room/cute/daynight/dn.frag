#version 440
// Day/night grading for wallpaper-wallsflow-com.mp4 (pixel art window scene).
// Sky is re-coloured with a gradient map (keeps the cloud shapes), the city gets daylight or goes dark with
// its lights on, the room is lit by the window by day and by the monitor/phone at night.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 vidScale;
    vec4 zen;        // sky top, a = New Year fireworks 0..1
    vec4 hor;        // sky near the horizon
    vec4 cShade;     // cloud shadow side
    vec4 cLit;       // cloud lit side
    vec4 skyMul;     // rgb multiplier on the original sky, a = origW (how much of the original sky)
    vec4 cityMul;    // rgb, a = desaturation
    vec4 intMul;     // rgb, a = desaturation
    vec4 winAdd;     // rgb added where daylight falls, a = how much the window light boosts
    vec4 misc;       // x = city lights on, y = monitor glow, z = stars, w = window activity (by hour)
    vec4 clock;      // desk clock digits HHMM, x < 0 = keep the clock as drawn in the video
    vec4 blinds;     // x = how far the window blinds are down (0 open .. 1 closed, focus mode), y = time in seconds (rain), z = focus pose on, w = hand frame 0..9 (6-9 = putting the phone down)
    vec4 weather;    // x = rain 0..1, y = clouds 0..1, z = fog 0..1, w = lightning flash 0..1 (real weather, cute-weather)
    vec4 bright;     // x = light mode's painted morning light 0..1 (scenes/pink/day.png), y = light mode's glow 0..1 (0 = as painted)
    vec4 song;       // her phone while music plays: the song's colour, a = how much of it
    vec4 beat;       // x = the phone's flash on a beat 0..1
};
layout(binding = 1) uniform sampler2D src;
layout(binding = 2) uniform sampler2D mask;    // nearest: r sky, g outside, b lights
layout(binding = 3) uniform sampler2D light;   // linear: r daylight, g monitor glow, b city bloom
layout(binding = 4) uniform sampler2D pose;    // nearest, 400x2250: the girl with her phone put down (focus mode), ten frames stacked; a = replace

layout(binding = 5) uniform sampler2D day;     // nearest, 400x450: top the room in morning light, bottom the video's own still
layout(binding = 6) uniform sampler2D poseDay; // nearest: the focus pose in the same light

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

// 3x5 pixel digits, one bit per pixel, top-left first
float glyph(float d) {
    if (d < 0.5) return 31599.0;
    if (d < 1.5) return 11415.0;
    if (d < 2.5) return 29671.0;
    if (d < 3.5) return 29647.0;
    if (d < 4.5) return 23497.0;
    if (d < 5.5) return 31183.0;
    if (d < 6.5) return 31215.0;
    if (d < 7.5) return 29257.0;
    if (d < 8.5) return 31727.0;
    return 31695.0;
}
float digitPx(float d, vec2 q) {   // q = pixel inside the 3x5 box
    if (q.x < 0.0 || q.x > 2.0 || q.y < 0.0 || q.y > 4.0) return 0.0;
    float bit = 14.0 - (q.y * 3.0 + q.x);
    return mod(floor(glyph(d) / floor(exp2(bit) + 0.5)), 2.0);
}
// The little clock on the desk, redrawn with the real time. a = native art pixel (400x225).
// The case is 3 px wider than in the video so any HH:MM fits; the right half sits 1 px higher (perspective).
// New Year's Eve over the city: rockets go up, burst into a ring of pixel sparks that falls and fades (zen.a = how many, 0..1)
vec2 cellA(vec2 vp) { return floor(vp * vec2(400.0, 225.0)); }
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

void deskClock(vec2 a, inout vec3 c, inout float lb) {
    if (a.x < 173.0 || a.x > 195.0 || a.y < 154.0 || a.y > 164.0) return;
    if (a.x < 176.0) {                                        // wider case: rim, side, shelf highlight
        c = a.y < 155.0 ? vec3(0.455, 0.322, 0.353) : (a.y < 164.0 ? vec3(0.204, 0.165, 0.173) : vec3(0.643, 0.302, 0.396));
        lb = 0.0;
        return;
    }
    float top = a.x < 188.0 ? 155.0 : 154.0;
    float bot = a.x < 187.0 ? 162.0 : (a.x < 193.0 ? 161.0 : 160.0);
    if (a.x < 177.0 || a.y < top || a.y > bot) return;
    float y = a.y - (a.x < 188.0 ? 156.0 : 155.0);
    float on = digitPx(clock.x, vec2(a.x - 178.0, y)) + digitPx(clock.y, vec2(a.x - 182.0, y))
             + digitPx(clock.z, vec2(a.x - 188.0, y)) + digitPx(clock.w, vec2(a.x - 192.0, y));
    if (a.x == 186.0 && (a.y == 157.0 || a.y == 159.0)) on = 1.0;
    c = on > 0.5 ? vec3(0.345, 0.451, 0.718) : vec3(0.067, 0.067, 0.075);
    lb = on > 0.5 ? 1.0 : 0.0;
}

// the room in morning light. The picture hardly moves, so a pixel is simply looked up; one that moved (hair, phone, city lamps)
// takes the light of the most alike pixel close by
vec3 morning(vec2 a, vec3 c) {
    vec2 px = vec2(1.0 / 400.0, 1.0 / 450.0), at = (a + 0.5) * px, low = vec2(0.0, 0.5);
    vec3 d0 = abs(texture(day, at + low).rgb - c);
    if (max(d0.r, max(d0.g, d0.b)) < 0.075) return texture(day, at).rgb;
    float best = 9.0; vec2 to = vec2(0.0);
    for (int j = -4; j <= 4; j++) for (int i = -4; i <= 4; i++) {
        vec2 o = vec2(float(i), float(j)), q = a + o;
        if (q.x < 0.0 || q.y < 0.0 || q.x > 399.0 || q.y > 224.0) continue;
        vec3 d = abs(texture(day, at + o * px + low).rgb - c);
        float s = d.r + d.g + d.b + 0.004 * dot(o, o);
        if (s < best) { best = s; to = o; }
    }
    vec3 near = texture(day, at + to * px).rgb;
    return mix(near, c * 0.8 + 0.2, smoothstep(0.35, 0.8, best));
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
    vec2 uv = qt_TexCoord0;
    vec3 c = texture(src, uv).rgb;
    vec2 vp = 0.5 + (uv - 0.5) * vidScale;
    vec3 m = texture(mask, vp).rgb;
    vec3 L = texture(light, vp).rgb;
    float lb = m.b;
    bool posed = false;
    if (blinds.z > 0.5) {
        vec4 p = texture(pose, vec2(vp.x, (vp.y + floor(blinds.w + 0.5)) / 10.0));
        if (p.a > 0.5) { c = p.rgb; posed = true; }
    }
    if (clock.x >= 0.0) deskClock(floor(vp * vec2(400.0, 225.0)), c, lb);
    float l = dot(c, vec3(0.3, 0.59, 0.11));
    float lights = misc.x;
    vec3 col;

    if (m.r > 0.5) {
        float t = clamp((c.r - 0.40) / 0.47, 0.0, 1.0);
        float gy = floor(clamp((vp.y - 0.04) / 0.6, 0.0, 1.0) * 6.0) / 5.0;   // banded like pixel-art skies
        vec3 base = mix(zen.rgb, hor.rgb, gy);
        vec3 cloud = mix(cShade.rgb, cLit.rgb, smoothstep(0.3, 1.0, t));
        vec3 g = mix(base, cloud, smoothstep(0.12, 0.45, t));
        col = mix(g, c * skyMul.rgb, skyMul.a);
        if (zen.a > 0.01) col += fireworks(cellA(vp), blinds.y, zen.a, vec4(135.0, 18.0, 125.0, 45.0));
        vec2 cell = floor(vp * vec2(400.0, 225.0));
        float hs = hash(cell);
        if (hs > 0.992 && t < 0.2 && gy < 0.75)
            col += misc.z * (1.0 - weather.y) * (0.35 + 0.65 * fract(hs * 37.0)) * vec3(0.9, 0.9, 1.0) * (1.0 - gy);
        float sl = dot(col, vec3(0.3, 0.59, 0.11));                                          // clouds: a flatter, greyer, dimmer sky
        col = mix(col, vec3(sl) * vec3(0.86, 0.88, 0.96) * 0.85, weather.y * 0.65);
    } else if (m.g > 0.5) {
        vec3 f = mix(c, vec3(l), cityMul.a) * cityMul.rgb;
        col = f;
        if (lb > 0.95) {
            bool warmWin = c.r > c.b + 0.25 && c.g > c.b + 0.05;
            vec3 off = warmWin ? mix(vec3(l * 0.5), vec3(0.30, 0.34, 0.44), 0.5) * cityMul.rgb : f;
            col = mix(off, c * 1.08, lights);
        } else if (lb > 0.07 && lb < 0.5) {
            float th = (lb * 255.0 - 20.0) / 100.0;
            float pick = fract(th * 7.3);
            vec3 wc = pick < 0.45 ? vec3(0.96, 0.62, 0.36) : (pick < 0.8 ? vec3(0.96, 0.80, 0.50) : vec3(0.92, 0.86, 0.70));
            if (th < lights * misc.w) col = wc;
        }
        col += L.b * vec3(1.0, 0.62, 0.45) * lights * 0.30;
        col *= 1.0 - weather.y * 0.18;
    } else {
        vec3 ci = mix(c, vec3(l), intMul.a);
        col = ci * intMul.rgb * (1.0 + winAdd.a * L.r) + winAdd.rgb * L.r;
        vec3 mon = vec3(0.45, 0.65, 1.5);
        col += ci * L.g * mon * misc.y + L.g * L.g * mon * misc.y * 0.04;
        bool phone = !posed && lb > 0.5 && lb < 0.7 && c.b > c.r + 0.12 && c.b > 0.45;
        if (lb > 0.95 || phone) col = c;
        col *= 1.0 - weather.y * 0.12 * (1.0 - misc.y);                                    // a grey day dims the room a little
    }
    if (bright.x > 0.001) {
        vec2 a = floor(vp * vec2(400.0, 225.0));
        vec3 d = morning(a, texture(src, uv).rgb);
        if (posed) d = texture(poseDay, vec2(vp.x, (vp.y + floor(blinds.w + 0.5)) / 10.0)).rgb;
        else if (clock.x >= 0.0) {
            vec3 k = vec3(-1.0); float kl = 0.0;
            deskClock(a, k, kl);
            if (k.r >= 0.0) d = a.x < 176.0 ? vec3(0.62, 0.45, 0.50) : (kl > 0.5 ? vec3(0.55, 0.70, 1.0) : vec3(0.20, 0.18, 0.30));
        }
        if (m.r > 0.5) {                                                   // clouds: a soft pale lilac sky, never a grey one
            d = mix(d, mix(vec3(0.70, 0.74, 0.93), vec3(0.93, 0.85, 0.92), vp.y * 1.7), weather.y * 0.3);
            if (zen.a > 0.01) d += fireworks(a, blinds.y, zen.a, vec4(135.0, 18.0, 125.0, 45.0)) * 0.8;
        }
        d *= 1.0 - weather.y * 0.04;
        col = mix(col, d, bright.x);
    }
    // outside the window: fog, rain and lightning
    if (m.r > 0.5 || m.g > 0.5) {
        vec3 haze = mix(hor.rgb, vec3(0.75, 0.76, 0.82), 0.5) * (0.55 + 0.45 * (1.0 - misc.x * 0.5));
        float far = m.r > 0.5 ? 1.0 : 0.75;
        col = mix(col, haze, weather.z * 0.6 * far);
        col += weather.w * vec3(0.55, 0.58, 0.75) * (m.r > 0.5 ? 0.9 : 0.45);
        if (weather.x > 0.01) {
            vec2 a = floor(vp * vec2(400.0, 225.0));
            float lane = a.x + floor(a.y / 6.0);                     // drops fall slightly slanted
            float h1 = hash(vec2(lane, 7.0)), sp = 0.8 + 0.5 * h1;
            float cyc = a.y / 225.0 * 3.0 - blinds.y * sp * 1.4 + h1 * 10.0;      // three drops per column, each its own speed
            float on = step(1.0 - weather.x * 0.45, hash(vec2(lane, floor(cyc))));
            if (on > 0.5 && fract(cyc) < 0.05) col = mix(col, vec3(0.72, 0.80, 0.95), 0.5);
        }
    }
    // window blinds (focus mode): slats inside the window, following its perspective (top edge slopes, bottom is flat)
    if (blinds.x > 0.001 && (m.r > 0.5 || m.g > 0.5)) {
        vec2 a = floor(vp * vec2(400.0, 225.0));
        float top = 0.2267 * a.x - 17.37 - 1.0, bot = 150.0 - 0.03 * a.x;
        float v = (a.y - top) / max(1.0, bot - top);
        if (v < blinds.x) {
            float n = 26.0, k = fract(v * n), edge = (blinds.x - v) * n;
            vec3 slat = k < 0.72 ? vec3(0.93, 0.80, 0.85) : (k < 0.86 ? vec3(0.80, 0.62, 0.71) : vec3(0.62, 0.45, 0.56));
            if (edge < 1.0) slat = vec3(0.86, 0.66, 0.76);                       // the bottom rail
            vec3 room = slat * mix(intMul.rgb * 1.08, vec3(0.97), bright.x);                                 // lit like the room around it
            room += c * 0.10 * (1.0 - smoothstep(0.6, 0.72, k));                  // a little of the outside glows through the slats
            col = mix(col, room, 0.97);
        }
    }
    if (bright.y > 0.001) col = mix(col, milk(col, m.r > 0.5 || m.g > 0.5 ? 2.4 : 4.1), bright.y);      // light mode: the original room, brighter; the window needs less
    // her phone plays along: the screen takes the song's colour and flashes on the beat, and lights her fingers a bit.
    // Looked up per art pixel in the video itself, so it moves with her hand; nothing happens while the phone is down.
    if (!posed && lb > 0.5 && lb < 0.7 && (song.a > 0.001 || beat.x > 0.001)) {
        vec2 res = vec2(400.0, 225.0);
        vec3 s = texture(src, 0.5 + ((floor(vp * res) + 0.5) / res - 0.5) / vidScale).rgb;
        float hi = max(s.r, max(s.g, s.b)), lo = min(s.r, min(s.g, s.b));
        if (hi > 0.5 && hi - lo > 0.26) {                          // the screen
            vec3 own = mix(s, song.rgb, song.a);
            col = mix(own * 0.86, mix(own, vec3(1.0), 0.62), beat.x);
        } else if (hi > 0.36 && s.r > s.g + 0.10) {                // her fingers
            col += col * mix(s, song.rgb, song.a) * beat.x * 0.55;
        }
    }
    fragColor = vec4(clamp(col, 0.0, 1.0), 1.0) * qt_Opacity;
}
