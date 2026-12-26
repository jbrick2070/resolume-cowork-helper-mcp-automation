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

float heard(float age, int pitch)
{
    int head = int(SoundNow * 64.0) & 63;
    float k = clamp(age, 0.0, 62.0);
    int left = (head - int(k)) & 63;
    int right = (left - 1) & 63;
    return mix(texelFetch(Sound, ivec2(left,pitch),0).r,
               texelFetch(Sound, ivec2(right,pitch),0).r, fract(k));
}

float grain(vec2 p)
{
    vec3 q = fract(vec3(p.xyx) * vec3(.1097,.1031,.1181));
    q += dot(q, q.yzx + 19.19);
    return fract((q.x+q.y)*q.z);
}

float paper(vec2 p)
{
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f*f*(3.0-2.0*f);
    return mix(mix(grain(i), grain(i+vec2(1,0)), f.x),
               mix(grain(i+vec2(0,1)), grain(i+vec2(1)), f.x), f.y);
}

float ridge(vec2 p, vec2 center, vec2 scale)
{
    vec2 d = (p - center) * scale;
    return exp(-dot(d,d));
}

float shelf(vec2 p, float variation)
{
    float shore = .16*sin(4.1*p.x+.65) + .092*sin(8.2*p.x-1.9);
    float bank = .36 + .56*(shore-p.y);
    bank += .29*ridge(p, vec2(-.69,.24), vec2(4.1,6.2));
    bank += .52*ridge(p, vec2(.49,.18), vec2(4.4,6.3));
    bank += .26*ridge(p, vec2(.72,.29), vec2(5.9,8.4));
    bank -= .16*ridge(p, vec2(-.17,-.02), vec2(3.8,8.2));
    bank += .062*variation + .015*sin(17.*p.x-12.*p.y);
    return bank;
}

void main()
{
    vec2 p = (uv-.5) * vec2(Size.x/Size.y,1.0);
    p = mat2(.973,.23,-.23,.973)*p;
    float t = Time;
    float wide = paper(4.8*p+vec2(31,14))-.5;
    float fine = paper(37.*p+7.*wide)-.5;
    float ground = shelf(p, wide + .26*fine);
    float tide = .489 + .025*sin(.29*t) + .016*sin(.43*t+1.1);
    tide += .025*(heard(11.,3)-heard(48.,3));
    float depth = tide-ground;

    // The shoals change propagation distance. Crests inside their lee are around
    // the banks, so the two sources disagree about the age of the same place.
    vec2 emitterA = vec2(-.79,.11+.059*sin(.26*t));
    vec2 emitterB = vec2(.91,-.17+.077*sin(.31*t+2.));
    float da = length((p-emitterA)*vec2(.85,1.28));
    float db = length((p-emitterB)*vec2(1.21,.81));
    da += .19*ridge(p, vec2(-.55,.09), vec2(3.2,4.0));
    db += .23*ridge(p, vec2(.46,.07), vec2(3.9,4.1));
    float a = heard(4.+36.*da,3);
    float b = heard(8.+36.*db,14);
    float hiss = heard(10.+31.*min(da,db),27);

    float wa = sin(49.*da - 3.8*t + 1.7*a);
    float wb = sin(37.*db - 2.7*t + 1.4*b + .42*wide);
    float swell = wa*(.27+.15*a+.07*Bass) + wb*(.23+.17*b+.08*Mids);
    float foam = smoothstep(.30,.63,swell) * (.50+.28*hiss+.12*Highs);
    float wet = smoothstep(-.010,.021,depth + .024*swell);
    float shallows = smoothstep(.00,.08,depth) * (1.-smoothstep(.095,.27,depth));
    float edge = 1.-smoothstep(.003,.014,abs(depth+.020*swell));
    float silt = .5+.5*sin(72.*ground + 9.*wide + 1.9*swell + t*.18 + 1.5*b);
    float sheet = .5+.5*sin(152.*ground + 15.*wide + 2.*swell);
    float incision = smoothstep(.60,.96,sheet) * (1.-smoothstep(.02,.21,abs(depth)));
    float aerial = abs(sin(25.*p.x + 19.*p.y + 8.*wide + 2.4*sin(12.*p.y+3.*wide)));
    float runnel = (1.-smoothstep(.018,.13,aerial)) *
                   smoothstep(.19,.47,ground)*(1.-smoothstep(.54,.63,ground));
    float rock = smoothstep(.53,.68,ground+.016*wide);
    float pepper = grain(gl_FragCoord.xy);
    vec3 sand = mix(vec3(.49,.37,.25),vec3(.84,.77,.56),.48+.38*wide+.16*fine);
    sand -= incision*vec3(.12,.13,.093);
    sand = mix(sand, vec3(.314,.34,.253),runnel*.48);
    sand = mix(sand, vec3(.062,.067,.058)+.19*vec3(.91,.79,.55)*silt, rock*.92);
    sand += (.034*pepper+.018*fine);
    vec3 deep = mix(vec3(.023,.088,.099),vec3(.042,.217,.221),
                    .36+.27*wide+.15*silt+.13*swell);
    vec3 water = mix(deep,vec3(.24,.50,.47),shallows*(.51+.27*silt+.19*swell));
    water = mix(water, vec3(.67,.74,.59),foam*(.28+.49*shallows));
    float refraction = 1.-smoothstep(.025,.27,abs(wa+.48*wb-.48+.24*fine));
    water += refraction*(.08+.14*shallows)*vec3(.57,.85,.74) *
             smoothstep(.20,.87,.62*wa+.24*wb+.44);
    water += (.014*pepper + .033*fine) * (0.7+0.3*silt);
    vec3 image = mix(sand,water,wet);
    image += edge*vec3(.22,.22,.15)*(.48+.40*foam);
    image *= .94+.06*cos(2.4*length(p-vec2(-.20,.08)));
    color = vec4(clamp(image,0.,1.),1.);
}
