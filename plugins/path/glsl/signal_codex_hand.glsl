#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass;
uniform float Mids;
uniform float Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

const float PI = 3.1415926536;

float readPitch(int head, float age, int pitch)
{
    int a = int(age);
    return mix(texelFetch(Sound, ivec2((head - a) & 63, pitch), 0).r,
               texelFetch(Sound, ivec2((head - a - 1) & 63, pitch), 0).r, fract(age));
}

float coverage(float d, float aa)
{
    return 1.0 - smoothstep(-aa, aa, d);
}

float box(vec2 p, vec2 halfSize, float radius)
{
    vec2 q = abs(p) - halfSize + radius;
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - radius;
}

vec2 project(vec3 p)
{
    return p.xy + vec2(0.16, -0.64) * p.z;
}

float lengthAlong(vec2 p, vec2 a, vec2 b)
{
    vec2 axis = b - a;
    return clamp(dot(p - a, axis) / max(dot(axis, axis), 1e-7), 0.0, 1.0);
}

void cord(inout vec3 rgb, vec2 p, vec2 a, vec2 b, float width, float pulse, float aa)
{
    float h = lengthAlong(p, a, b);
    float d = distance(p, mix(a, b, h)) - width;
    float wire = coverage(d, aa);
    float shine = coverage(d + width * 0.52, aa);
    vec3 copper = mix(vec3(0.20, 0.093, 0.055), vec3(0.75, 0.39, 0.20), shine);
    rgb = mix(rgb, copper * (0.88 + 0.40 * pulse), wire);
}

void link(inout vec3 rgb, vec2 p, vec3 from, vec3 to, float r1, float r2,
          vec3 material, float tension, float aa)
{
    vec2 a = project(from);
    vec2 b = project(to);
    float h = lengthAlong(p, a, b);
    vec2 crossSection = p - mix(a, b, h);
    float r = mix(r1, r2, h);
    float sampleZ = mix(from.z, to.z, h);
    float d = length(crossSection) - r;
    float s = dot(crossSection, vec2(-0.71, 0.71)) / r;
    float pole = pow(smoothstep(-0.53, 0.73, s), 4.0);
    float detail = 0.52 + 0.48 * sin(177.0 * s * r + 18.0 * h + 0.3 * sin(74.0 * h));
    vec3 composite = material * (0.57 + 0.15 * tension + 0.25 * pole + 0.05 * detail);
    composite += vec3(0.19, 0.21, 0.22) * exp(-55.0 * abs(d)) * pole;
    float shadowH = lengthAlong(p, from.xy, to.xy);
    float shadowD = length(p - mix(from.xy, to.xy, shadowH)) - 0.70 * r;
    rgb *= 1.0 - 0.16 * exp(-78.0 * max(shadowD, 0.0) - 4.0 * sampleZ);
    rgb = mix(rgb, composite, coverage(d, aa));
}

void axle(inout vec3 rgb, vec2 p, vec3 at, float radius, float turn, float aa)
{
    vec2 v = p - project(at);
    float d = length(v);
    float seat = coverage(d - radius, aa);
    float rim = coverage(abs(d - 0.84 * radius) - 0.0014, aa);
    float hub = coverage(d - 0.48 * radius, aa);
    float slit = coverage(abs(dot(v, vec2(cos(turn), sin(turn)))) - 0.00125, aa);
    float highlight = dot(v, vec2(-0.47, 0.64)) / radius;
    vec3 bronze = vec3(0.29, 0.151, 0.093) * (1.0 + 0.43 * highlight) +
                  vec3(0.34, 0.25, 0.18) * rim;
    vec3 steel = vec3(0.58, 0.68, 0.67) * (0.72 + 0.34 * highlight);
    rgb = mix(rgb, mix(bronze, steel * (1.0 - 0.71 * slit), hub), seat);
}

float stroke(float t, float finger)
{
    float instruction = 0.51 + 0.49 * sin(0.43 * t - 0.82 * finger +
                                         0.64 * sin(0.205 * t + 0.42 * finger));
    float rehearsal = 0.83 + 0.17 * sin(0.118 * t - 0.48 * finger);
    return clamp(pow(instruction, 3.6) * rehearsal, 0.0, 1.0);
}

void main()
{
    vec2 p = (uv - 0.5) * vec2(Size.x / Size.y, 1.0);
    float aa = 0.9 / Size.y;
    p -= vec2(0.045, -0.013);
    p = 1.091 * mat2(0.903, -0.430, 0.430, 0.903) * p;

    int head = int(floor(clamp(SoundNow, 0.0, 0.9999) * 64.0));
    float wristMemory = 0.5 * (readPitch(head, 5.5, 3) + readPitch(head, 18.5, 6));
    float wrist = 0.020 * sin(0.246 * Time) + 0.020 * (0.7 * wristMemory + 0.3 * Bass);
    float torsion = 0.025 * sin(0.199 * Time + 1.1);
    float station = 0.5 + 0.5 * sin(0.122 * Time + 0.9);

    vec2 rack = p - vec2(0.012, 0.017);
    float caseD = box(rack, vec2(0.365, 0.441), 0.063);
    vec3 rgb = mix(vec3(0.043, 0.055, 0.065), vec3(0.193, 0.219, 0.218),
                   exp(-2.6 * dot(p, p)));
    rgb *= 1.0 - 0.65 * exp(-14.0 * max(box(rack - vec2(0.039, -0.040),
                                                    vec2(0.365, 0.441), 0.063), 0.0));

    float edge = coverage(abs(caseD + 0.004) - 0.0032, aa);
    float insert = box(rack, vec2(0.342, 0.422), 0.044);
    float enamel = 0.66 + 0.34 * sin(2.0 * rack.x + 1.7 * rack.y + 1.3);
    vec3 exterior = mix(vec3(0.145, 0.233, 0.237), vec3(0.241, 0.281, 0.255), enamel);
    exterior += vec3(0.35, 0.38, 0.31) * edge * (0.62 + 0.38 * sin(2.1 * rack.x + 0.90));
    rgb = mix(rgb, exterior, coverage(caseD, aa));
    vec3 panel = vec3(0.066, 0.101, 0.109) + 0.036 * (0.5 + 0.5 * sin(377.0 * rack.y));
    rgb = mix(rgb, panel, coverage(insert, aa));

    // Two wire tabs lie beside the glass; their enclosed ceramic tray catches tip pressure.
    vec2 glass = rack - vec2(-0.003, 0.231);
    float glassD = box(glass, vec2(0.273, 0.139), 0.025);
    float lead = coverage(abs(glassD + 0.002) - 0.0025, aa);
    float gleam = exp(-6.0 * abs(glass.x + 2.0 * glass.y - 0.091));
    vec3 ceramic = mix(vec3(0.31, 0.205, 0.099), vec3(0.61, 0.49, 0.285), gleam);
    ceramic += vec3(0.27, 0.27, 0.21) * lead;
    rgb = mix(rgb, ceramic, coverage(glassD, aa));

    vec3 shaft = vec3(-0.003 + torsion, -0.357 + wrist, 0.067);
    vec3 palm = vec3(0.015 + torsion * 0.41, -0.148 + wrist, 0.082);
    float spool = box(p - project(shaft), vec2(0.105, 0.047), 0.011);
    float fins = 0.56 + 0.44 * sin(290.0 * (p.x - torsion));
    rgb = mix(rgb, vec3(0.40, 0.56, 0.54) * (0.42 + 0.56 * fins), coverage(spool, aa));
    link(rgb, p, shaft, palm, 0.044, 0.064, vec3(0.44, 0.59, 0.57), station, aa);
    axle(rgb, p, palm, 0.054, torsion * 8.0, aa);
    vec3 bone = vec3(0.87, 0.82, 0.66);
    vec3 pad = vec3(0.57, 0.35, 0.24);

    if (abs(p.x) < 0.44 && p.y > -0.25 && p.y < 0.43)
    {
        for (int finger = 0; finger < 5; ++finger)
        {
            float i = float(finger);
            float thumb = 1.0 - step(0.5, i);
            float size = mix(0.81, 1.09, exp(-0.47 * (i - 2.45) * (i - 2.45))) - 0.18 * thumb;
            float delay = 6.0 + 6.5 * i;
            int pitch = 6 + 4 * finger;
            float nerve = 0.62 * readPitch(head, delay, pitch) +
                          0.38 * readPitch(head, delay + 5.5, pitch + 1);
            float remembered = readPitch(head, 29.0 + 5.8 * i, 27 + (finger & 3));
            float demand = stroke(Time, i);
            float pastPress = stroke(Time - 1.45 - 0.22 * i, i);
            float resistance = smoothstep(0.54, 0.85, pastPress + 0.17 * remembered);
            float hesitant = demand * (1.0 - 0.21 * resistance) +
                             0.16 * stroke(Time - 0.85, i) * resistance;
            float squeeze = clamp(hesitant * 0.98 + 0.27 * nerve + 0.054 * Mids, 0.0, 1.0);

            float knuckleX = (i - 2.0) * 0.083 + torsion * 0.42 - 0.015 * thumb;
            float knuckleY = 0.075 - 0.012 * (i - 2.2) * (i - 2.2) - 0.059 * thumb + wrist;
            vec3 root = vec3(knuckleX, knuckleY, 0.080 * size);
            vec2 direction = normalize(vec2(0.13 * (i - 2.2) - 0.50 * thumb, 1.0));
            float bendA = 0.31 - 0.28 * squeeze;
            float bendB = 0.34 - 0.69 * squeeze;
            float bendC = 0.20 - 0.82 * squeeze;
            vec3 a = root + 0.101 * size * vec3(direction * cos(bendA), sin(bendA));
            vec3 b = a + 0.083 * size * vec3(direction * cos(bendB), sin(bendB));
            vec3 tip = b + 0.063 * size * vec3(direction * cos(bendC), sin(bendC));
            float contact = (1.0 - smoothstep(0.024, 0.062, tip.z)) * (1.0 - 0.8 * thumb);
            vec2 contactPoint = root.xy + direction * 0.224 * size + vec2(0.0, -0.008);
            float age = clamp(5.0 + 144.0 * abs(p.y - contactPoint.y), 0.0, 58.0);
            float report = readPitch(head, age, pitch);
            vec2 impression = p - mix(contactPoint, tip.xy, contact);
            float mark = exp(-dot(impression * vec2(43.0, 60.0), impression * vec2(43.0, 60.0)));
            float ringing = length(impression * vec2(1.0, 1.45));
            float ring = smoothstep(0.68, 0.94, 0.5 + 0.5 * cos(249.0 * ringing - 1.2 * Time)) *
                         exp(-44.0 * ringing);
            float ceramicResponse = coverage(glassD, aa) * (0.78 * contact + 0.43 * pastPress + 0.24 * remembered);
            rgb = mix(rgb, vec3(0.75, 0.665, 0.33), ceramicResponse * mark * 0.71);
            rgb += vec3(0.34, 0.25, 0.07) * (ceramicResponse + 0.14 * Highs) *
                   ring * (0.30 + 0.32 * report);

            vec3 rootHalf = mix(palm, root, 0.48);
            rootHalf.z = 0.059 + 0.018 * squeeze;
            link(rgb, p, palm, rootHalf, 0.021, 0.017, bone, 0.5 * squeeze, aa);
            link(rgb, p, rootHalf, root, 0.017, 0.021, bone, squeeze, aa);
            link(rgb, p, root, a, 0.023 * size, 0.019 * size, bone, squeeze, aa);
            link(rgb, p, a, b, 0.019 * size, 0.016 * size, bone * 0.91, squeeze, aa);
            link(rgb, p, b, tip, 0.015 * size, 0.017 * size, pad, squeeze, aa);
            vec2 spring = project(rootHalf) + vec2(0.009, 0.005);
            vec2 tendon = project(root) + vec2(0.011, 0.001);
            cord(rgb, p, project(shaft) + vec2(0.011 * (i - 2.0), 0.0),
                 spring, 0.00145, nerve, aa);
            cord(rgb, p, spring, tendon, 0.00165, nerve, aa);
            cord(rgb, p, tendon, project(a) + vec2(0.006, 0.003), 0.0018, nerve, aa);
            axle(rgb, p, root, 0.022 * size, bendA * 5.6, aa);
            axle(rgb, p, a, 0.013 * size, bendB * 5.6, aa);
            axle(rgb, p, b, 0.010 * size, bendC * 5.6, aa);
        }
    }

    // Rubber case bolts are fixed in the box plane rather than on the moving linkage.
    axle(rgb, p, vec3(-0.301, -0.360, 0.0), 0.009, 1.0, aa);
    axle(rgb, p, vec3( 0.334, -0.360, 0.0), 0.009, 2.2, aa);
    axle(rgb, p, vec3(-0.301,  0.399, 0.0), 0.009, 0.7, aa);
    axle(rgb, p, vec3( 0.334,  0.399, 0.0), 0.009, 1.5, aa);
    color = vec4(clamp(rgb, 0.0, 1.0), 1.0);
}
