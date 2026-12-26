#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
// @sim 0x540 linear clamp x1
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform sampler2D Last;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

// LONG DISTANCE   /   FIVE EARS   /   Galileo's low-gain downlink
// https://descanso.jpl.nasa.gov/DPSummary/Descanso5--Galileo_new.pdf#page=54
// Order: Goldstone x2, Canberra x2, Parkes. Diameters in metres.
// Projected baselines and delays are illustrative, NOT geodesy.
const float dish[5]=float[5](70.,34.,70.,34.,64.);
const vec2 station[5]=vec2[5](vec2(-.94,-.24),vec2(-.6,-.68),
                          vec2(.77,.36),vec2(.53,-.46),vec2(.19,.88));

float grain(ivec2 p) {
    uint x = uint(p.x)*0x9e3779b9u ^ uint(p.y)*0x85ebca6bu;
    x ^= x >> 16; x *= 0x7feb352du;
    x ^= x >> 15; x *= 0x846ca68bu;
    return float(x ^ (x >> 16)) * (1.0/4294967296.0);
}
float field(vec2 p) {
    ivec2 k = ivec2(floor(p));
    vec2 f = fract(p);
    f *= f*(3.-2.*f);
    return mix(mix(grain(k),grain(k+ivec2(1,0)),f.x),
               mix(grain(k+ivec2(0,1)),grain(k+1),f.x),f.y);
}

vec2 oscillator(float w){return vec2(cos(w),sin(w));}
vec2 phaseShift(vec2 a,float b){
    vec2 r=oscillator(b);
    return a*r.x+vec2(-a.y,a.x)*r.y;
}
void main(){
    vec2 sky=(uv-.5)*vec2(Size.x/Size.y,1.);
    float t=Time;
    float az=.38*sin(.134*t)+.035*t;
    vec2 aim=.09*vec2(sin(.24*t),cos(.37*t));
    // Flat focal plane to direction cosines.
    vec2 d=sky-aim;
    vec2 q=phaseShift(d,az);
    q.y*=1.26+.15*cos(.103*t);
    vec3 n=normalize(vec3(q,1.05));
    vec2 volts=vec2(0.);
    float total=0.,autoPower=0.;
    for(int i=0;i<5;i++){
        float j=float(i);
        vec2 site=station[i];
        float w=dish[i]/70.;
        float fft=textureLod(Sound,vec2(fract(SoundNow-.118*j),.078+.197*j),0.).r;
        float delay=5.*sin(.29*t+3.*j)+1.3*cos(.17*t-.7*j);
        // Common plane wave arriving with a station-specific phase delay.
        vec2 s=oscillator(.62*t+delay);
        float h=12.8*j;
        vec2 noise=vec2(field(vec2(t*1.8,h)),field(vec2(h+23.,t*2.37)))-.5;
        vec2 observed=w*s+(.24+.49*Highs)*noise;
        // Steer to each trial direction, leaving a small tracking error.
        float off=dot(site,n.xy)+(.77+.36*sin(.37*t+h))*(1.-n.z)*sin(h+1.);
        float error=(.17+1.24*Bass+.79*fft)*sin(.63*t+h);
        float correction=delay+off*(14.+1.65*sin(.17*t))+error;
        vec2 aligned=phaseShift(observed,-correction);
        float weight=w*(1.-.38*Mids*cos(j*1.41+.56*t));
        volts+=weight*aligned;
        total+=w*weight;
        autoPower+=dot(aligned,aligned)*weight*weight;
    }
    volts/=total;
    float power=dot(volts,volts);
    float coherence=power*total*total/max(.001,5.*autoPower);
    // An exponential detector. Short and long exposures separate the moving fringes.
    vec4 prev=texture(Last,uv);
    vec4 now=vec4(power,coherence,volts);
    color=mix(prev,now,vec4(.047,.125,.098,.098));
}
