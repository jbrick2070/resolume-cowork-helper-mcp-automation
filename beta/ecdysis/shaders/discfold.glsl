// name: Imaginal Disc
// params: Organ=0.20 Evert=0.50 Rings=0.55 Axes=0.60 Cells=0.45 Tone=0.45 Scale=0.50 Speed=0.45
// memory: off

uniform float Organ;
uniform float Evert;
uniform float Rings;
uniform float Axes;
uniform float Cells;
uniform float Tone;
uniform float Scale;
uniform float Speed;

out vec4 fragColor;

void main() {
    float aspect = Size.x / Size.y;
    vec2 p = (uv - 0.5) * vec2(aspect, 1.0);
    float zoom = mix(1.35, 0.68, Scale);
    vec2 sp = p * zoom;

    vec3 c0 = vec3(0.0);
    vec3 c1 = mix(vec3(0.04, 0.25, 0.58), vec3(0.03, 0.36, 0.52), Tone);
    vec3 c2 = mix(vec3(0.08, 0.68, 0.78), vec3(0.14, 0.80, 0.72), Tone);
    vec3 c3 = mix(vec3(0.38, 0.94, 1.00), vec3(0.55, 0.98, 0.92), Tone);
    vec3 c4 = vec3(0.92, 1.00, 1.00);

    float w0 = 1.0 - smoothstep(0.16, 0.30, Organ);
    float w1 = smoothstep(0.16, 0.30, Organ) * (1.0 - smoothstep(0.45, 0.58, Organ));
    float w2 = smoothstep(0.45, 0.58, Organ) * (1.0 - smoothstep(0.72, 0.84, Organ));
    float w3 = smoothstep(0.72, 0.84, Organ);

    float nRings = mix(5.0, 15.0, Rings);
    float ev = mix(0.25, 1.0, Evert) * (0.75 + 0.45 * Drive);
    float lum = 0.0;
    float hi = 0.0;

    // 0: Leg imaginal disc telescopic concentric eversion (distal Dll core -> proximal thorax)
    if (w0 > 0.005) {
        float r = length(sp);
        float a = atan(sp.y, sp.x);
        float flute = 0.025 * sin(a * 7.0 + T * 0.5) * r + 0.015 * flow(sp * 4.0, T * 0.25);
        float rt = r + flute;
        // Telescopic radial compression toward distal core
        float warpR = pow(max(rt, 0.001), mix(1.0, 0.68, Evert));
        float fold = 0.5 + 0.5 * cos(warpR * nRings * TAU - T * (1.4 + 0.8 * Evert));
        float ridge = pow(fold, 2.6);
        float outerMask = smoothstep(0.56, 0.38, rt);
        // Distal-less glowing core + orthogonal compartment boundary ticks
        float core = exp(-rt * (11.0 - 4.0 * Drive)) * (0.7 + 0.6 * Drive);
        float apAxis = exp(-abs(sp.x) * 42.0) * outerMask * Axes;
        float dvAxis = exp(-abs(sp.y) * 42.0) * outerMask * Axes * 0.75;
        float cellTex = (0.5 + 0.5 * sin(a * 36.0) * cos(rt * 72.0)) * Cells * 0.25;

        lum += w0 * (ridge * outerMask * (0.75 + cellTex) * (0.75 + 0.4 * ev) + (apAxis + dvAxis) * 0.65);
        hi  += w0 * (core + (apAxis * dvAxis) * 1.4 + pow(fold, 6.0) * outerMask * 0.45 * Drive);
    }

    // 1: Wing imaginal pouch with orthogonal Dpp (A/P) & Wg (D/V) morphogen organizer stripes
    if (w1 > 0.005) {
        vec2 wp = sp + 0.025 * curl(sp * 2.5, T * 0.25);
        vec2 ell = wp * vec2(0.88, 1.25);
        float r = length(ell);
        float pouch = smoothstep(0.54, 0.42, r);
        float pouchRim = smoothstep(0.022, 0.003, abs(r - 0.46));
        float folds = pow(0.5 + 0.5 * cos(r * nRings * 5.2 - T * 1.2), 2.4) * pouch;
        // Dpp vertical stripe & Wg horizontal margin stripe
        float dpp = exp(-abs(wp.x - 0.03 * sin(wp.y * 5.0 + T * 0.6)) * mix(28.0, 12.0, Drive)) * pouch * Axes;
        float wg  = exp(-abs(wp.y - 0.03 * cos(wp.x * 5.0 - T * 0.5)) * mix(28.0, 12.0, Drive)) * pouch * Axes;
        float miter = exp(-length(wp) * (9.0 - 3.0 * Drive)) * Axes;
        float mitotic = smoothstep(0.55, 0.92, fbm(wp * 11.0, T * 0.4, 3.0, 0.0)) * pouch * Cells;

        lum += w1 * (folds * 0.55 + pouchRim * 0.95 + (dpp + wg) * 0.85 + mitotic * 0.45);
        hi  += w1 * (miter * (0.75 + 0.5 * Drive) + dpp * wg * 1.6 + pouchRim * 0.35 * Drive);
    }

    // 2: Eye-antennal disc morphogenetic furrow sweeping from posterior to anterior
    if (w2 > 0.005) {
        vec2 ep = sp * vec2(0.95, 1.15);
        float disc = smoothstep(0.55, 0.45, length(ep));
        float rimD = smoothstep(0.018, 0.003, abs(length(ep) - 0.49));
        // Sweeping curved furrow wave
        float fx = mix(-0.46, 0.46, fract(T * 0.14 + 0.35));
        float furrowPos = ep.x - fx - 0.09 * cos(ep.y * 5.0);
        float furrow = exp(-abs(furrowPos) * mix(34.0, 16.0, Drive)) * disc;
        // Behind the furrow: crystalline hexagonal photoreceptor rosettes!
        float behind = smoothstep(0.04, -0.08, furrowPos) * disc;
        vec2 hp = ep * mix(12.0, 22.0, Rings);
        vec2 rHex = vec2(1.0, 1.73205);
        vec2 ha = mod(hp, rHex) - 0.5 * rHex;
        vec2 hb = mod(hp - 0.5 * rHex, rHex) - 0.5 * rHex;
        vec2 gv = dot(ha, ha) < dot(hb, hb) ? ha : hb;
        float omma = smoothstep(0.32, 0.08, length(gv));
        // Ahead of the furrow: undifferentiated mitotic field
        float ahead = smoothstep(-0.02, 0.10, furrowPos) * disc;
        float undiff = (0.35 + 0.35 * flow(ep * 10.0, T * 0.6)) * ahead * Cells;

        lum += w2 * (rimD * 0.85 + omma * behind * 0.78 + undiff * 0.42 + furrow * 0.85);
        hi  += w2 * (furrow * (0.95 + 0.65 * Drive) + omma * exp(-abs(furrowPos + 0.08) * 14.0) * 0.8);
    }

    // 3: Paired bilateral thoracic imaginal primordia unfolding symmetrically
    if (w3 > 0.005) {
        vec2 bp = vec2(abs(sp.x) - (0.28 + 0.05 * Evert), sp.y);
        float r = length(bp * vec2(1.05, 0.88));
        float a = atan(bp.y, bp.x);
        float lobes = 0.04 * sin(a * 4.0 + T * 0.5) * ev;
        float rf = r + lobes;
        float mask = smoothstep(0.38, 0.25, rf);
        float rings = pow(0.5 + 0.5 * cos(rf * nRings * 6.5 - T * 1.5), 2.4) * mask;
        float midline = exp(-abs(sp.x) * 38.0) * smoothstep(0.42, 0.08, abs(sp.y)) * Axes;
        float nucleus = exp(-rf * (12.0 - 4.0 * Drive));

        lum += w3 * (rings * 0.85 + midline * 0.85 + smoothstep(0.018, 0.002, abs(rf - 0.31)) * 0.8);
        hi  += w3 * (nucleus * (0.65 + 0.60 * Drive) + midline * 0.45 * Drive);
    }

    float tVal = clamp(lum, 0.0, 1.0);
    vec3 col = ramp(tVal, c0, c1, c2, c3, c4) * smoothstep(0.015, 0.12, tVal);
    col += mix(c3, c4, 0.7) * clamp(hi, 0.0, 1.0) * 0.82;

    fragColor = opaque(col);
}
