// Wing Scales. Drawn by Neon (Gemini 4) for the composition Ecdysis, whose knobs are fixed here.
// Five sRGB colours, dark to light, blended without going muddy.
vec3 srgb_to_oklab( vec3 c )
{
	c = mix( c / 12.92, pow( ( c + 0.055 ) / 1.055, vec3( 2.4 ) ), step( 0.04045, c ) );
	vec3 k = pow( vec3( 0.4122214708 * c.r + 0.5363325363 * c.g + 0.0514459929 * c.b,
						0.2119034982 * c.r + 0.6806995451 * c.g + 0.1073969566 * c.b,
						0.0883024619 * c.r + 0.2817188376 * c.g + 0.6299787005 * c.b ), vec3( 1.0 / 3.0 ) );
	return vec3( 0.2104542553 * k.x + 0.7936177850 * k.y - 0.0040720468 * k.z,
				 1.9779984951 * k.x - 2.4285922050 * k.y + 0.4505937099 * k.z,
				 0.0259040371 * k.x + 0.7827717662 * k.y - 0.8086757660 * k.z );
}
vec3 ramp( float x, vec3 a, vec3 b, vec3 c, vec3 d, vec3 e )
{
	vec3 k[ 5 ] = vec3[ 5 ]( a, b, c, d, e );
	x = clamp( x, 0.0, 1.0 ) * 4.0;
	int i = min( int( x ), 3 );
	return oklab_to_srgb( mix( srgb_to_oklab( k[ i ] ), srgb_to_oklab( k[ i + 1 ] ), smoothstep( 0.0, 1.0, x - float( i ) ) ) );
}

const float Pattern = 0.35;
const float ScaleSize = 0.45;
const float Ridges = 0.65;
const float Teeth = 0.55;
const float Film = 0.5;
const float Ground = 0.55;
const float Flutter = 0.4;
const float Speed = 0.45;

out vec4 fragColor;

// Macro biological wing fate evaluated at a scale cell's socket position:
// returns vec3(colorIndex 0..1, structuralLuminance 0..1, figureMask 0..1)
vec3 wingGeneFate(vec2 wp, float pattern, float film, float t, float drive) {
    float w0 = 1.0 - smoothstep(0.16, 0.28, pattern);
    float w1 = smoothstep(0.16, 0.28, pattern) * (1.0 - smoothstep(0.45, 0.56, pattern));
    float w2 = smoothstep(0.45, 0.56, pattern) * (1.0 - smoothstep(0.72, 0.84, pattern));
    float w3 = smoothstep(0.72, 0.84, pattern);

    vec3 outF = vec3(0.0);

    // 0: Pure iridescent structural chitin carpet (thin-film wave across wing membrane)
    if (w0 > 0.005) {
        float wave = 0.5 + 0.5 * sin(wp.x * 3.8 + wp.y * 2.2 - t * 0.9 + 1.2 * flow(wp * 1.8, t * 0.2));
        float cIdx = clamp(mix(0.32, 0.92, wave) + (film - 0.5) * 0.30 + 0.16 * drive, 0.0, 1.0);
        float lum  = 0.68 + 0.45 * wave + 0.38 * drive;
        float mask = smoothstep(0.28, 0.68, wave + 0.28 * drive);
        outF += w0 * vec3(cIdx, lum, mask);
    }

    // 1: Distal-less concentric eyespot ocellus (single hero ocellus when Film<0.62, 3-ocelli hindwing arc when Film>=0.62!)
    if (w1 > 0.005) {
        float r, a;
        if (film < 0.62) {
            vec2 ep = wp * vec2(0.92, 1.05);
            r = length(ep);
            a = atan(ep.y, ep.x);
        } else {
            // Authentic Vanessa cardui curved submarginal row of 3 hindwing ocelli
            vec2 cA = wp - vec2(-0.46,  0.10);
            vec2 cB = wp - vec2( 0.00, -0.06);
            vec2 cC = wp - vec2( 0.46,  0.10);
            vec2 best = length(cA) < length(cB) ? cA : cB;
            if (length(cC) < length(best)) best = cC;
            r = length(best) * 1.78;
            a = atan(best.y, best.x);
        }
        float rMod = r + 0.015 * sin(a * 5.0 + t * 0.35);
        float pupil = smoothstep(0.14 + 0.04 * drive, 0.04, rMod);
        float iris  = smoothstep(0.30 + 0.05 * drive, 0.19, rMod) * smoothstep(0.08, 0.14, rMod);
        float ring  = smoothstep(0.43 + 0.03 * drive, 0.34, rMod) * smoothstep(0.26, 0.32, rMod);
        float darkB = smoothstep(0.50, 0.43, rMod) * smoothstep(0.38, 0.42, rMod);
        float rim   = smoothstep(0.62, 0.51, rMod) * smoothstep(0.45, 0.50, rMod);
        float outerWing = smoothstep(0.52, 0.72, rMod) * (0.5 + 0.5 * sin(wp.x * 4.0 - t * 0.7));

        float cIdx = 0.34 + 0.18 * outerWing;
        cIdx = mix(cIdx, 0.62 + 0.16 * sin(a * 2.0 - t * 0.6), rim);
        cIdx = mix(cIdx, 0.10, darkB);
        cIdx = mix(cIdx, 0.80 + 0.10 * film, ring);
        cIdx = mix(cIdx, 0.56 + 0.20 * sin(rMod * 18.0 - t * 1.4), iris);
        cIdx = mix(cIdx, 0.99, pupil);

        float lum = 0.42 + 0.25 * outerWing + 0.65 * rim + 0.88 * ring + 0.95 * iris + 1.18 * pupil - 0.34 * darkB;
        lum *= (0.88 + 0.22 * drive * (pupil + iris + ring));
        float mask = clamp(pupil + iris * 0.95 + ring * 0.92 + rim * 0.78, 0.0, 1.0);
        outF += w1 * vec3(clamp(cIdx, 0.0, 1.0), clamp(lum, 0.0, 1.55), mask);
    }

    // 2: WntA symmetry-system bands & dark melanin wing vein corridors + marginal pearl beads
    if (w2 > 0.005) {
        vec2 vp = wp - vec2(-0.78, -0.05);
        float ang = atan(vp.y, vp.x);
        float dist = length(vp);
        float veinPhase = abs(fract((ang + 0.28 * dist * dist) * 3.2) - 0.5);
        float veinDark = smoothstep(0.085, 0.025, veinPhase);
        float bandR = dist - 0.045 * cos(ang * 20.0);
        float mainBand = smoothstep(0.22, 0.05, abs(bandR - (0.82 + 0.06 * sin(t * 0.4))));
        float subBand  = smoothstep(0.14, 0.03, abs(bandR - 1.18));
        float beadA = abs(fract((ang + 0.28 * dist * dist) * 3.2 + 0.5) - 0.5);
        float beads = smoothstep(0.18, 0.04, beadA) * smoothstep(0.09, 0.02, abs(bandR - 1.24));

        float cIdx = clamp(0.38 + 0.44 * mainBand + 0.26 * subBand + 0.55 * beads - 0.30 * veinDark + (film - 0.5) * 0.25, 0.0, 1.0);
        float lum  = clamp((0.46 + 0.72 * mainBand + 0.58 * subBand + 0.98 * beads) * (1.0 - 0.75 * veinDark) * (0.85 + 0.48 * drive), 0.0, 1.5);
        float mask = clamp((mainBand * 0.95 + subBand * 0.80 + beads * 1.1) * (1.0 - 0.72 * veinDark), 0.0, 1.0);
        outF += w2 * vec3(cIdx, lum, mask);
    }

    // 3: Notch-Delta lateral inhibition spacing wave (sparse nascent scale sockets spacing out)
    if (w3 > 0.005) {
        float inhibWave = 0.5 + 0.5 * sin(wp.x * 5.0 - t * 1.1 + 1.5 * flow(wp * 2.5, t * 0.25));
        float cIdx = clamp(0.48 + 0.48 * inhibWave + 0.16 * drive, 0.0, 1.0);
        float lum  = clamp(0.55 + 0.75 * inhibWave + 0.48 * drive, 0.0, 1.5);
        float mask = smoothstep(0.22, 0.62, inhibWave + 0.28 * drive);
        outF += w3 * vec3(cIdx, lum, mask);
    }

    return outF;
}

// Signed distance of one scalloped lepidopteran wing scale in local tile coordinates
// Tile x in [-0.5, 0.5], y in [-0.45, 0.85] (socket at y=-0.35, serrated distal tip near y=+0.65)
float scaleSDF(vec2 q, float teethCount, float notchMode) {
    // Taper gently toward basal socket, widen toward serrated distal apex
    float taper = mix(0.28, 0.47, smoothstep(-0.35, 0.45, q.y));
    float tipY = 0.62;
    // Distal apical teeth serrations (1..5 pointed lobes)
    float serration = 0.075 * cos(q.x * teethCount * TAU / 0.92) * smoothstep(0.18, 0.55, q.y);
    float topEdge = tipY + serration;

    // When in Notch-Delta budding mode (high Pattern), scales shrink into hexagonal spaced mother buds
    float wScale = mix(taper, 0.24, notchMode);
    float yTop   = mix(topEdge, 0.26, notchMode);
    float yBot   = mix(-0.34, -0.22, notchMode);

    vec2 box = vec2(abs(q.x) - wScale, max(q.y - yTop, yBot - q.y));
    float dBox = length(max(box, 0.0)) + min(max(box.x, box.y), 0.0);
    // Round basal corners smoothly
    return dBox - 0.04;
}

void main() {
    float aspect = Size.x / Size.y;
    vec2 p = (uv - 0.5) * vec2(aspect, 1.0);

    // Subtle organic wing camber & flutter wave
    float flut = mix(0.0, 0.045, Flutter) * (0.7 + 0.6 * Drive);
    vec2 wp = p + vec2(0.0, flut * sin(p.x * 4.5 - T * 1.4));

    // Scale grid resolution: from microscope macro (7 rows) to fine shimmering mosaic (36 rows)
    float rows = mix(7.0, 32.0, 1.0 - ScaleSize);
    vec2 grid = vec2(rows * 1.05, rows * 0.88);
    vec2 gPos = wp * grid;
    float teethCount = floor(mix(1.0, 5.0, Teeth) + 0.5);
    float notchMode = smoothstep(0.74, 0.95, Pattern);

    // Deck 4 Palette: Melanin Dark -> Luminous Indigo -> Royal Violet -> Orchid Magenta -> Specular Lilac
    vec3 c0 = vec3(0.045, 0.018, 0.11);
    vec3 c1 = vec3(0.26,  0.14,  0.72);
    vec3 c2 = vec3(0.60,  0.26,  0.98);
    vec3 c3 = vec3(0.95,  0.34,  0.76);
    vec3 c4 = vec3(0.99,  0.90,  1.00);

    // Evaluate imbricated overlapping scale shingles (front-to-back over 2 rows x 3 cols)
    vec3 col = vec3(0.0);
    float hitAlpha = 0.0;
    float shadowAcc = 1.0;

    float baseRow = floor(gPos.y);
    // Iterate from upper overlapping row down so upper shingles overlap lower shingles cleanly
    for (int dy = 1; dy >= -1; --dy) {
        float rowIdx = baseRow + float(dy);
        float stagger = mod(rowIdx, 2.0) * 0.5;
        float baseCol = floor(gPos.x - stagger);
        for (int dx = -1; dx <= 1; ++dx) {
            float colIdx = baseCol + float(dx);
            vec2 cellId = vec2(colIdx, rowIdx);
            vec2 h = hash2(cellId + 31.0);

            vec2 cellCenter = vec2(colIdx + stagger + 0.5, rowIdx + 0.5);
            // Tiny organic socket jitter (real biological packing noise)
            vec2 jitter = (h - 0.5) * 0.08;
            vec2 local = gPos - (cellCenter + jitter);
            // Slight individual scale tilt
            local = rot((h.x - 0.5) * 0.14) * local;

            float d = scaleSDF(local, teethCount, notchMode);
            if (d < 0.12) {
                // Soft contact shadow cast onto underlying scales
                float castShad = smoothstep(-0.02, 0.11, d);
                if (hitAlpha < 0.5) {
                    shadowAcc = min(shadowAcc, mix(0.55, 1.0, castShad));
                }
            }
            if (d < 0.025 && hitAlpha < 0.99) {
                float edgeAA = smoothstep(0.025, -0.025, d);
                // Socket world position determines this single scale cell's gene fate!
                vec2 socketWorld = cellCenter / grid;
                vec3 fate = wingGeneFate(socketWorld, Pattern, Film, T, Drive);

                // Longitudinal chitin nanograting ridges (10-20 ridges across each scale)
                float ridgeFreq = mix(9.0, 18.0, Ridges);
                float ridge = 0.5 + 0.5 * cos(local.x * ridgeFreq * TAU);
                float crossRib = 0.88 + 0.12 * sin(local.y * ridgeFreq * 3.5);
                float ridgeContrast = mix(1.0, 0.78 + 0.42 * ridge * crossRib, Ridges);

                // Bragg / thin-film interference shift across angle, cell hash, flutter & Drive
                float anglePhase = dot(socketWorld, vec2(2.6, 1.9)) + 0.55 * sin(T * 0.7 + h.y * TAU)
                                 + 0.45 * Flutter * sin(socketWorld.x * 5.0 - T * 1.6)
                                 + 0.75 * Drive;
                float iridescence = 0.5 + 0.5 * cos(anglePhase * 3.0 + Film * 4.2 + local.x * 2.2);
                float specGlint = pow(max(0.0, ridge * (0.5 + 0.5 * sin(anglePhase * 2.4))), 3.5)
                                * Ridges * (0.30 + 0.65 * Drive);

                // Scale bevel shading from basal socket to scalloped apical edge
                float bevel = smoothstep(0.0, -0.14, d);
                float rimSpec = smoothstep(0.055, 0.0, abs(d + 0.015)) * (0.35 + 0.55 * Drive);
                float basalGrad = mix(0.76, 1.24, smoothstep(-0.32, 0.55, local.y));

                float colorPos = clamp(fate.x * 0.72 + iridescence * 0.28 + 0.08 * Drive + (h.x - 0.5) * 0.08, 0.0, 1.0);
                vec3 scCol = ramp(colorPos, c0, c1, c2, c3, c4);
                scCol *= fate.y * ridgeContrast * basalGrad * mix(0.84, 1.12, bevel) * shadowAcc;
                scCol += mix(c3, c4, 0.72) * (specGlint * 0.52 + rimSpec * (0.25 + 0.35 * fate.z));

                // In Ground==0 mode (Layers 2/3), mask away dark background scales so Add/Screen stays crisp
                float visMask = Ground <= 0.05 ? fate.z : mix(fate.z, 1.0, smoothstep(0.05, 0.35, Ground));
                col = mix(col, scCol * visMask, edgeAA * (1.0 - hitAlpha));
                hitAlpha = clamp(hitAlpha + edgeAA * visMask, 0.0, 1.0);
            }
        }
    }

    // Subtle deep melanin wing membrane visible between scales (only when Ground > 0)
    if (Ground > 0.05) {
        vec3 memBg = c0 * mix(0.45, 1.2, Ground) * (0.75 + 0.25 * flow(wp * 4.0, T * 0.2));
        col = mix(memBg, col, hitAlpha);
    }

    fragColor = opaque(col);
}
