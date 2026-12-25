// name: Morphogen RD
// params: Regime=0.45 Axis=0.45 Relief=0.60 Contours=0.50 Ground=0.65 Anisotropy=0.25 Scale=0.45 Speed=0.50
// memory: half
// steps: 6

uniform sampler2D State;
uniform float Regime;
uniform float Axis;
uniform float Relief;
uniform float Contours;
uniform float Ground;
uniform float Anisotropy;
uniform float Scale;
uniform float Speed;

out vec4 fragColor;

void main() {
    vec2 px = max(1.0 / Size, vec2(1.0 / 480.0, 1.0 / 270.0));
    vec4 s = texture(State, uv);
    float u = s.r;
    float v = s.g;
    float growth = s.b;

    float vR = texture(State, uv + vec2(px.x, 0.0)).g;
    float vL = texture(State, uv - vec2(px.x, 0.0)).g;
    float vU = texture(State, uv + vec2(0.0, px.y)).g;
    float vD = texture(State, uv - vec2(0.0, px.y)).g;
    vec2 grad = vec2(vR - vL, vU - vD) * 14.0;
    float lit = shade(grad, mix(0.10, 0.85, Relief), 0.85 + 0.25 * sin(T * 0.14));

    // French-flag morphogen threshold iso-contours
    float bands = v * mix(5.0, 10.0, Contours);
    float iso = 1.0 - smoothstep(0.0, 0.14, abs(fract(bands) - 0.5));
    iso *= smoothstep(0.06, 0.22, v) * Contours;

    // Deck 3 Palette: Blastoderm Abyss -> Embryonic Cobalt -> Dpp Teal -> Wingless Cyan -> Mitotic White-Aqua
    vec3 c0 = vec3(0.012, 0.042, 0.095);
    vec3 c1 = vec3(0.035, 0.21,  0.48);
    vec3 c2 = vec3(0.055, 0.62,  0.66);
    vec3 c3 = vec3(0.32,  0.94,  0.96);
    vec3 c4 = vec3(0.90,  1.00,  1.00);

    float morphVal = clamp(v * (2.05 + 0.45 * Drive), 0.0, 1.0);
    vec3 ridgeCol = ramp(clamp(morphVal * (0.58 + 0.46 * lit), 0.0, 1.0), c0, c1, c2, c3, c4);
    float rim = clamp(length(grad) * (0.38 + 0.35 * Drive), 0.0, 1.0);

    // Subtle background positional gradient field (visible only on BED when Ground > 0)
    vec2 p = (uv - 0.5) * vec2(Size.x / Size.y, 1.0);
    float posField = 0.5 + 0.5 * sin(length(p) * 7.0 - T * 0.35 + 2.0 * Axis * p.x);
    vec3 bgCol = mix(c0, c1 * 0.55, 0.35 + 0.35 * posField * (1.0 - morphVal)) * Ground;

    float mask = smoothstep(0.06, 0.26, v);
    vec3 col;
    if (Ground <= 0.05) {
        // Pure-black BODY/FIGURE mode: crisp illuminated morphogen ridges + active mitotic tips
        col = ridgeCol * mask;
        col += c3 * (iso * 0.55 + rim * 0.42 * mask);
        col += c4 * clamp(growth * (0.6 + 0.9 * Drive) + rim * 0.35 * Drive, 0.0, 1.0) * mask;
    } else {
        col = mix(bgCol, ridgeCol, mask);
        col += c3 * (iso * (0.45 + 0.40 * Drive) + rim * 0.32);
        col += c4 * clamp(growth * (0.55 + 0.85 * Drive), 0.0, 1.0);
    }

    fragColor = opaque(col);
}
