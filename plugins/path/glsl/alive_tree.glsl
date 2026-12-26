// Breathing Tree. Drawn by Neon (Gemini 4) for the composition Ecdysis, whose knobs are fixed here.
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

const float Structure = 0.55;
const float Depth = 0.7;
const float Angle = 0.45;
const float Cuticle = 0.45;
const float Pulse = 0.55;
const float Tone = 0.35;
const float Scale = 0.45;
const float Speed = 0.45;

out vec4 fragColor;

vec3 voronoiCell(vec2 p, float t) {
    vec2 n = floor(p);
    vec2 f = fract(p);
    float d1 = 8.0, d2 = 8.0;
    vec2 id = vec2(0.0);
    for (int j = -1; j <= 1; ++j) {
        for (int i = -1; i <= 1; ++i) {
            vec2 g = vec2(float(i), float(j));
            vec2 h = hash2(n + g);
            vec2 o = 0.5 + 0.36 * sin(t * 0.45 + TAU * h);
            vec2 r = g + o - f;
            float d = dot(r, r);
            if (d < d1) {
                d2 = d1;
                d1 = d;
                id = h;
            } else if (d < d2) {
                d2 = d;
            }
        }
    }
    float edge = sqrt(d2) - sqrt(d1);
    return vec3(sqrt(d1), edge, id.x);
}

// Murray's Law dichotomous tracheal branching: r_{k+1} = 2^(-1/3) * r_k (~0.7937)
vec4 branchTree(vec2 q, float maxGen, float spread, float phase, float baseLen, float baseRad) {
    float minD = 1e5;
    float bestArc = 0.0;
    float bestGen = 0.0;
    float tipGlow = 0.0;
    float arc = 0.0;
    float len = baseLen;
    float rad = baseRad;

    for (int i = 0; i < 6; ++i) {
        float w = clamp(maxGen - float(i), 0.0, 1.0);
        if (w <= 0.0) break;

        float bend = 0.055 * len * sin(q.y * 9.0 / max(len, 0.04) + phase + float(i) * 1.9);
        vec2 bq = vec2(q.x + bend, q.y);
        float h = clamp(bq.y / len, 0.0, 1.0);
        float r = rad * mix(1.0, 0.7937, h) * (0.85 + 0.15 * w);
        float seg = length(bq - vec2(0.0, h * len)) - r;

        if (seg < minD) {
            minD = seg;
            bestArc = arc + h * len;
            bestGen = float(i) / 5.0;
        }

        float tipD = length(bq - vec2(0.0, len));
        tipGlow += w * exp(-tipD * (24.0 + float(i) * 8.0)) * (0.35 + 0.65 * float(i) / 5.0);

        q.y -= len;
        q.x += 0.024 * len * sin(phase * 0.35 + float(i) * 2.7);
        q.x = abs(q.x);
        float a = spread * (0.86 + 0.22 * sin(float(i) * 1.618 + phase * 0.2));
        q = rot(a) * q;

        arc += len;
        len *= 0.70;
        rad *= 0.7937;
    }
    return vec4(minD, bestArc, bestGen, tipGlow);
}

void main() {
    float aspect = Size.x / Size.y;
    vec2 p = (uv - 0.5) * vec2(aspect, 1.0);
    float zoom = mix(1.42, 0.65, Scale);
    vec2 sp = p * zoom;

    vec2 warp = 0.028 * curl(sp * 1.8, T * 0.22);
    vec2 wp = sp + warp;

    float maxGen = mix(2.2, 6.0, Depth);
    float spread = mix(0.32, 0.88, Angle) + 0.06 * sin(T * 0.35) + 0.07 * Drive;
    float baseRad = mix(0.018, 0.027, 0.4 + 0.6 * Drive);

    vec4 tr = vec4(1e5, 0.0, 0.0, 0.0);
    float spiracleField = 0.0;
    float cuticleBoost = 1.0;

    // Four clean, structurally distinct anatomical modes along Structure (0..1):
    if (Structure < 0.24) {
        // Mode 0: Sculpted polygonal larval epidermis + luminous stomatal/cuticular pores & delicate root hairs
        cuticleBoost = 1.55;
        vec2 cp = wp * mix(4.2, 7.2, Scale);
        vec3 vc = voronoiCell(cp, T * 0.5);
        // Bright cellular junction network + pulsing central cell nuclei
        float junc = smoothstep(0.08, 0.008, vc.y);
        float nuc = exp(-vc.x * vc.x * 16.0) * (0.45 + 0.55 * sin(T * 1.2 + vc.z * TAU));
        tr = vec4(mix(0.05, -0.012, junc), vc.z * 2.0, 0.5, nuc * (0.65 + 0.65 * Drive));
        // Paired delicate lateral micro-spiracles
        for (int k = 0; k < 2; ++k) {
            vec2 c = vec2(k == 0 ? -0.38 : 0.38, 0.06 * sin(T * 0.5 + float(k) * 3.0));
            float rd = length(wp - c);
            float pore = abs(rd - (0.055 + 0.016 * Drive)) - 0.010;
            spiracleField += smoothstep(0.016, 0.0, pore) + exp(-rd * 16.0) * 0.55;
        }
    } else if (Structure < 0.48) {
        // Mode 1: Three distinct lateral spiracular hubs radiating crisp short primary tracheole sunbursts
        for (int k = 0; k < 3; ++k) {
            float fk = float(k);
            vec2 center = vec2(mix(-0.56, 0.56, fk / 2.0), 0.14 * sin(fk * 2.4 + T * 0.3));
            vec2 rel = wp - center;
            float ang = atan(rel.y, rel.x);
            float sector = floor((ang + TAU) / (TAU / 6.0));
            vec2 rloc = rot(-(sector + 0.5) * (TAU / 6.0) + 1.5708) * rel;
            vec4 bh = branchTree(rloc, mix(2.0, 3.8, Depth), spread * 0.78, T * 0.55 + fk * 1.7, 0.13, baseRad * 0.70);
            if (bh.x < tr.x) tr = bh;
            tr.w += bh.w * 0.55;
            float rd = length(rel);
            float ringR = 0.050 + 0.018 * Drive + 0.008 * sin(T * 1.8 - fk);
            spiracleField += smoothstep(0.014, 0.0, abs(rd - ringR)) * 1.1 + exp(-rd * 18.0) * 0.45;
        }
    } else if (Structure < 0.74) {
        // Mode 2: Hero sweeping asymmetric Murray's-Law dorsal & lateral tracheal trunks
        vec2 q1 = rot(1.06) * (wp - vec2(-0.82, -0.26));
        vec4 b1 = branchTree(q1, maxGen, spread, T * 0.5, 0.43, baseRad);
        vec2 q2 = rot(-2.08) * (wp - vec2(0.82, 0.26));
        vec4 b2 = branchTree(q2, maxGen, spread, T * 0.5 + 2.1, 0.43, baseRad);
        vec2 q3 = rot(-0.16) * (wp - vec2(0.05, -0.58));
        vec4 b3 = branchTree(q3, maxGen - 0.3, spread * 1.04, T * 0.45 + 4.0, 0.34, baseRad * 0.90);
        tr = b1;
        if (b2.x < tr.x) tr = b2;
        if (b3.x < tr.x) tr = b3;
        tr.w = b1.w + b2.w + b3.w;
        spiracleField += exp(-length(wp - vec2(-0.82, -0.26)) * 6.5)
                       + exp(-length(wp - vec2(0.82, 0.26)) * 6.5)
                       + exp(-length(wp - vec2(0.05, -0.58)) * 7.5);
    } else {
        // Mode 3: Dense hypoxic terminal tracheole capillary web tiling the larval fat body
        vec2 tile = wp * 2.15;
        vec2 cid = floor(tile);
        vec2 cf = fract(tile) - 0.5;
        for (int dy = -1; dy <= 1; ++dy) {
            for (int dx = -1; dx <= 1; ++dx) {
                vec2 nb = vec2(float(dx), float(dy));
                vec2 h = hash2(cid + nb + 19.0);
                vec2 loc = cf - nb - (h - 0.5) * 0.32;
                vec2 rq = rot(h.x * TAU + 0.18 * sin(T * 0.35 + h.y * 6.0)) * (loc + vec2(0.0, 0.22));
                vec4 bc = branchTree(rq, mix(3.2, 5.2, Depth), spread * 0.92, T * 0.6 + h.y * 5.0, 0.20, baseRad * 0.62);
                if (bc.x < tr.x) tr = bc;
                tr.w += bc.w * 0.38;
            }
        }
    }

    float px = 1.5 * zoom / Size.y;
    float tubeMask = smoothstep(px, -px, tr.x);
    float lumenCore = smoothstep(0.0, -0.013, tr.x);
    float taenidia = 0.85 + 0.15 * sin(tr.y * 190.0 - T * 1.2);

    float waveSpeed = 1.4 + 2.6 * Pulse;
    float o2Wave = pow(0.5 + 0.5 * sin(tr.y * 12.0 - T * waveSpeed), 1.8);
    float o2Boost = o2Wave * (0.35 + 0.65 * Pulse) * (0.45 + 0.80 * Drive);

    float halo = exp(-max(tr.x, 0.0) * mix(62.0, 34.0, Drive)) * (0.24 + 0.24 * Drive + 0.18 * o2Wave);
    float tips = clamp(tr.w * (0.24 + 0.42 * Drive), 0.0, 1.0);

    vec3 colBg = vec3(0.0);
    if (Cuticle > 0.005) {
        vec2 cp = wp * mix(5.0, 9.0, Scale);
        vec3 vc = voronoiCell(cp, T * 0.55);
        float cellWall = smoothstep(0.11, 0.015, vc.y);
        float nucleus = exp(-vc.x * vc.x * 14.0) * (0.45 + 0.35 * sin(T * 0.8 + vc.z * TAU));
        float fNoise = fbm(wp * 3.2, T * 0.18, 3.0, 0.35);
        float dome = 1.0 - smoothstep(0.0, 0.65, vc.x);
        vec2 eps = vec2(0.02, 0.0);
        float dx = voronoiCell(cp + eps.xy, T * 0.55).x - vc.x;
        float dy = voronoiCell(cp + eps.yx, T * 0.55).x - vc.x;
        float lit = shade(vec2(dx, dy) * 18.0, 0.38, 0.7 + 0.15 * sin(T * 0.2));

        float subVal = clamp((0.14 + 0.24 * dome * lit + 0.18 * cellWall + 0.14 * nucleus + 0.08 * fNoise) * cuticleBoost, 0.0, 0.85);
        vec3 deepCut = mix(vec3(0.015, 0.065, 0.032), vec3(0.060, 0.050, 0.015), Tone);
        vec3 midCut  = mix(vec3(0.055, 0.24, 0.11),  vec3(0.19, 0.24, 0.05), Tone);
        vec3 wallCut = mix(vec3(0.16, 0.56, 0.24),   vec3(0.56, 0.54, 0.12), Tone);
        colBg = ramp(subVal, deepCut, midCut, wallCut, vec3(0.52, 0.85, 0.30), vec3(0.92, 0.96, 0.58));
        colBg *= Cuticle;
    }

    vec3 c0 = mix(vec3(0.02, 0.10, 0.05), vec3(0.09, 0.08, 0.02), Tone);
    vec3 c1 = mix(vec3(0.07, 0.38, 0.18), vec3(0.28, 0.40, 0.07), Tone);
    vec3 c2 = mix(vec3(0.22, 0.76, 0.30), vec3(0.68, 0.74, 0.14), Tone);
    vec3 c3 = mix(vec3(0.68, 0.94, 0.36), vec3(0.98, 0.82, 0.22), Tone);
    vec3 c4 = vec3(0.95, 1.00, 0.82);

    float branchVal = clamp(0.32 + 0.35 * (1.0 - tr.z) + 0.35 * o2Boost + 0.22 * lumenCore, 0.0, 1.0);
    vec3 tubeCol = ramp(branchVal, c0, c1, c2, c3, c4) * taenidia * (0.85 + 0.45 * lumenCore);
    vec3 haloCol = ramp(0.45 + 0.45 * o2Wave, c0, c1, c2, c3, c4);
    vec3 tipCol  = mix(vec3(0.65, 0.98, 0.42), vec3(1.0, 0.88, 0.32), Tone);

    vec3 col = colBg;
    col += haloCol * halo * 0.70;
    col = mix(col, tubeCol, tubeMask);
    col += tipCol * (tips * 0.60 + spiracleField * (0.45 + 0.55 * Drive));

    fragColor = opaque(col);
}
