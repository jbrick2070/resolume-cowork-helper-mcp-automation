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

const float TAU = 6.2831853;

float history(float age, float pitch)
{
    float a = clamp(age, 0.0, 62.0);
    int head = clamp(int(SoundNow * 64.0), 0, 63);
    int index = int(a);
    int row = clamp(int(pitch), 0, 31);
    return mix(texelFetch(Sound, ivec2((head - index) & 63, row), 0).r,
               texelFetch(Sound, ivec2((head - index - 1) & 63, row), 0).r, fract(a));
}

float randCell(vec2 v)
{
    uvec2 u = uvec2(ivec2(v)) * uvec2(1783934237u, 2756045419u);
    uint h = (u.x ^ u.y) * 3266489917u;
    return float((h ^ (h >> 16u)) & 0xffffu) / 65535.0;
}

float stroke(vec2 p, vec2 a, vec2 b)
{
    vec2 ab = b - a;
    return length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0));
}

float softness(float d, float aa)
{
    return 1.0 - smoothstep(-aa, aa, d);
}

void main()
{
    float t = Time;
    float aspect = Size.x / Size.y;
    float scale = min(1.0, aspect / 1.65);
    vec2 p = (uv - 0.5) * vec2(aspect, 1.0) / scale;
    float aa = 1.25 / (Size.y * scale);
    float grain = randCell(gl_FragCoord.xy) - 0.5;
    vec3 bg = mix(vec3(0.025, 0.032, 0.042), vec3(0.125, 0.129, 0.142),
                  exp(-1.9 * dot(p - vec2(-0.26, 0.12), p - vec2(-0.26, 0.12))));
    vec3 rgb = bg + grain * 0.014;
    vec2 q = vec2(p.x + 0.31 * p.y, p.y - 0.095 * p.x);
    float shadow = exp(-10.0 * (q.y + 0.10) * (q.y + 0.10) - 2.8 * q.x * q.x);
    rgb *= 1.0 - 0.36 * shadow;
    if (abs(q.x) > 0.81 || abs(q.y) > 0.42) {
        color = vec4(rgb, 1.0);
        return;
    }

    // Relative pitch chooses which vertically loaded yarns retain a vibration.
    float stretched = history(13.0 + 21.0 * (q.y + 0.5), 2.0 + 9.0 * (q.x + 0.8));
    float needleSound = history(4.0, 14.0);
    float warpFold = sin(10.0 * q.x + 3.0 * q.y - 0.28 * t);
    float weftFold = sin(21.0 * q.x - 4.0 * q.y + 0.36 * t);
    q.y += 0.036 * warpFold + 0.013 * weftFold + 0.027 * (Bass + stretched) * warpFold;
    q.x += 0.021 * sin(6.0 * q.y - 0.47 * t) + 0.010 * Bass * weftFold;

    // The tear spreads across crossings. Intact fibres transfer strain toward its ends.
    float slow = 0.5 - 0.5 * cos(0.123 * t);
    vec2 wound = vec2(q.x - 0.16 + 0.30 * q.y, q.y - 0.013);
    vec2 span = vec2(0.21 + 0.039 * slow + 0.015 * stretched, 0.195 + 0.018 * slow);
    float tear = length(wound / span) - 1.0;
    tear += 0.077 * sin(51.0 * wound.x + 8.0 * wound.y) * cos(35.0 * wound.y)
          + 0.040 * sin(91.0 * wound.y - 82.0 * wound.x);
    float nearTear = exp(-8.0 * abs(tear));
    vec2 loom = q;
    loom.x += 0.012 * nearTear * sin(43.0 * q.y + 0.34 * t);
    loom.y += 0.010 * nearTear * sin(32.0 * q.x - 0.25 * t);

    float jacket = max(abs(q.x) - 0.684, abs(q.y) - 0.296);
    vec2 thread = loom * vec2(105.0, 107.0);
    vec2 id = floor(thread);
    vec2 lane = fract(thread) - 0.5;
    float loose = randCell(vec2(id.x, 8.0 * sign(q.y)));
    float warpWidth = 0.325 + 0.035 * (loose - 0.5);
    float weftWidth = 0.325 + 0.025 * sin(id.y * 1.32);
    float wa = 70.0 * aa;
    float warping = softness(abs(lane.x) - warpWidth, wa);
    float wefting = softness(abs(lane.y) - weftWidth, wa);
    float warpArc = sqrt(max(0.0, 1.0 - dot(lane.x / warpWidth,lane.x / warpWidth)));
    float weftArc = sqrt(max(0.0, 1.0 - dot(lane.y / weftWidth,lane.y / weftWidth)));

    // The slot behind the shuttle accumulates stitches, then loses them from the oldest edge.
    // Both envelopes return to zero at the cycle boundary.
    float pass = fract(t / 48.0);
    float advance = smoothstep(0.08, 0.63, pass);
    float retirement = smoothstep(0.68, 1.0, pass);
    float seamAt = -0.22 + 0.76 * advance;
    float rowNoise = randCell(vec2(82.0, id.y));
    float feed = history(8.0 + 37.0 * clamp((seamAt - q.x) / 0.76, 0.0, 1.0),
                         10.0 + 14.0 * fract(0.038 * id.y));
    float stitches = smoothstep(-0.005, 0.066, seamAt - q.x
                                - 0.047 * rowNoise + 0.050 * Mids * feed);
    stitches *= smoothstep(-0.09, 0.09, q.x - mix(-0.27, 0.67, retirement));
    stitches *= smoothstep(0.0, 0.12, pass) * (1.0 - smoothstep(0.91, 1.0, pass));
    float survivingWarp = smoothstep(-0.14 - 0.36 * loose, 0.022, tear);
    float survivingWeft = smoothstep(-0.20, 0.026, tear + 0.11 * rowNoise);
    float repair = stitches * (1.0 - smoothstep(-0.065, 0.055, tear));
    float missing = history(42.0 + 17.0 * loose, 25.0 + 6.0 * rowNoise);
    float border = softness(jacket, aa);
    float fringeLength = 0.008 + 0.043 * loose;
    float fringe = softness(abs(q.y) - 0.296 - fringeLength, aa)
                 * softness(abs(q.x) - 0.686, aa);
    float taper = clamp(1.0 - (abs(q.y) - 0.29) / max(0.005, fringeLength), 0.0, 1.0);

    // Wide dye bands belong to individual threads. Twill wraps from face to back.
    float over = step(2.0, mod(id.y + id.x, 4.0));
    float dyed = smoothstep(0.05, 0.26, 0.5 + 0.5 * cos(16.0 * q.x + 7.9 * q.y));
    vec3 crimson = vec3(0.68, 0.187, 0.126);
    vec3 ochre = vec3(0.86, 0.565, 0.27);
    vec3 flax = vec3(0.94, 0.78, 0.52);
    vec3 blue = vec3(0.125, 0.24, 0.32);
    vec3 warpPigment = mix(crimson, ochre, dyed * 0.78) * (0.84 + 0.18 * loose);
    float indigoLane = smoothstep(0.055, 0.083, abs(loom.y + 0.031 * sin(12.0 * loom.x)));
    vec3 weftPigment = mix(blue, vec3(0.68, 0.40, 0.235), indigoLane * (0.64 + 0.28 * rowNoise));
    float split = smoothstep(0.2, 0.9, rowNoise + 0.17 * Highs * missing);
    vec3 newPigment = mix(flax, vec3(0.47, 0.71, 0.66), split);
    float lighting = 0.73 + 0.25 * warpFold + 0.11 * weftFold;
    vec3 warpColor = mix(warpPigment, newPigment, repair * 0.90)
                   * (0.30 + 0.69 * warpArc) * (lighting + 0.15 * over);
    vec3 weftColor = mix(weftPigment, newPigment, repair)
                   * (0.37 + 0.59 * weftArc) * (lighting + 0.12 * (1.0 - over));
    float warpAlpha = warping * max(survivingWarp, 0.85 * repair)
                    * max(border, fringe * taper * (0.65 + 0.35 * warpArc));
    float weftAlpha = wefting * max(survivingWeft, repair) * border;
    vec3 underneath = rgb * (1.0 - 0.32 * exp(-10.0 * abs(tear)) * border);
    vec3 warpLast = mix(mix(underneath, weftColor, weftAlpha), warpColor, warpAlpha);
    vec3 weftLast = mix(mix(underneath, warpColor, warpAlpha), weftColor, weftAlpha);
    rgb = mix(weftLast, warpLast, over);

    // The hand shuttle moves ahead of the repair front. Yarn leaves its eye at an angle.
    float shuttleVisible = smoothstep(0.06, 0.15, pass) * (1.0 - smoothstep(0.59, 0.68, pass));
    vec2 needle = vec2(seamAt + 0.04, 0.049 * sin(t * 0.76) + 0.025 * needleSound);
    vec2 tip = q - needle;
    float copper = abs(tip.x) * 0.39 + abs(tip.y - 0.37 * tip.x) - 0.017;
    float eye = length((tip - vec2(-0.017, -0.005)) * vec2(0.73, 1.3)) - 0.006;
    copper = max(copper, -eye);
    float filament = stroke(q, needle - vec2(0.019, 0.006),
                           vec2(seamAt - 0.09, -0.19 + 0.018 * sin(t * 0.33)));
    rgb = mix(rgb, flax * 0.90, 0.81 * shuttleVisible * softness(filament - 0.0015, aa));
    rgb = mix(rgb, mix(vec3(0.25, 0.12, 0.068), vec3(0.94, 0.63, 0.31),
                       smoothstep(-0.012, 0.012, tip.y - tip.x * 0.37)),
              shuttleVisible * softness(copper, aa));
    color = vec4(clamp(rgb + grain * 0.012, 0.0, 1.0), 1.0);
}
