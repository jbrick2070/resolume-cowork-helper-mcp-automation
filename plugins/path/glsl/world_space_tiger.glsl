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

// LONG DISTANCE | Tiger Stripes. One 60 Hz step, clamp + linear, RGBA16F.
// Porco, DiNino & Nimmo (2014), Table 2, IDs 1..100 in that order.
// https://doi.org/10.1088/0004-6256/148/3/45
// Polar orthographic coordinates in moon radii. For lat L and west lon W,
// xy = cos(L) * (cos(W-38 deg), sin(W-38 deg)). z = normalized sightings.
// -1 marks unavailable sighting weights for 99 and 100. Section 3 leaves
// jet 101 without a reliable position. No invented coordinate is added.
const vec3 vents[100]=vec3[100](
    vec3(0.231927,0.078864,0.57), vec3(0.229262,0.080871,0.64),
    vec3(0.222430,0.083783,0.40), vec3(0.207487,0.094951,0.50),
    vec3(0.191613,0.098433,0.64), vec3(0.169795,0.106430,0.23),
    vec3(0.123170,0.116476,0.31), vec3(0.109046,0.110232,0.15),
    vec3(0.088123,0.108165,0.46), vec3(0.060223,0.104352,0.15),
    vec3(0.047338,0.110983,0.36), vec3(0.024011,0.115944,0.64),
    vec3(-0.000478,0.124466,0.55), vec3(-0.016296,0.128633,0.73),
    vec3(-0.042935,0.129292,0.18), vec3(-0.068773,0.134916,0.18),
    vec3(-0.089028,0.136517,0.45), vec3(-0.135676,0.133188,0.75),
    vec3(-0.162824,0.142341,0.71), vec3(-0.177071,0.146330,0.57),
    vec3(-0.197777,0.134258,1.00), vec3(-0.237027,0.182601,0.33),
    vec3(-0.280949,0.091720,0.38), vec3(-0.303282,0.092723,0.38),
    vec3(0.252908,-0.020748,0.55), vec3(0.241076,-0.022152,0.36),
    vec3(0.219836,-0.030114,0.13), vec3(0.207045,-0.026744,0.35),
    vec3(0.193753,-0.021288,0.26), vec3(0.185633,-0.027942,0.35),
    vec3(0.165341,-0.024268,0.39), vec3(0.150295,-0.032056,0.50),
    vec3(0.120003,-0.034320,0.42), vec3(0.090994,-0.034275,0.50),
    vec3(0.090954,-0.035352,0.21), vec3(0.075906,-0.037235,0.48),
    vec3(0.059467,-0.029649,0.42), vec3(0.045107,-0.027221,0.21),
    vec3(0.023452,-0.019560,0.27), vec3(0.011715,-0.019020,0.41),
    vec3(0.003434,-0.013353,0.15), vec3(-0.012242,-0.016992,0.25),
    vec3(-0.034941,-0.013658,0.11), vec3(-0.065210,-0.016719,0.26),
    vec3(-0.102674,-0.019605,0.31), vec3(-0.120734,-0.018971,0.21),
    vec3(-0.156944,-0.033932,0.15), vec3(-0.187409,-0.033990,0.33),
    vec3(-0.210723,-0.037611,0.60), vec3(-0.242163,-0.049489,0.40),
    vec3(-0.297472,-0.049353,0.50), vec3(-0.316407,-0.037561,0.50),
    vec3(-0.324009,-0.043290,1.00), vec3(0.197643,-0.079492,0.25),
    vec3(0.186702,-0.067954,0.21), vec3(0.165921,-0.074533,0.71),
    vec3(0.151148,-0.067992,0.33), vec3(0.132296,-0.056894,0.48),
    vec3(0.117806,-0.048076,0.44), vec3(0.155363,-0.183004,0.11),
    vec3(0.136584,-0.188061,0.19), vec3(0.113797,-0.184110,0.22),
    vec3(0.098988,-0.183611,0.09), vec3(0.085049,-0.190843,0.26),
    vec3(0.064570,-0.181735,0.09), vec3(0.054071,-0.190829,0.55),
    vec3(0.043649,-0.188915,0.68), vec3(0.021718,-0.177651,0.62),
    vec3(0.008385,-0.175854,0.71), vec3(-0.009542,-0.169080,0.81),
    vec3(-0.015109,-0.167638,0.10), vec3(-0.041296,-0.170435,0.40),
    vec3(-0.047559,-0.161279,0.50), vec3(-0.069328,-0.149971,0.89),
    vec3(-0.089545,-0.149381,0.58), vec3(-0.102307,-0.144120,0.68),
    vec3(-0.145544,-0.149666,0.88), vec3(-0.165658,-0.152437,0.81),
    vec3(-0.186835,-0.143053,0.31), vec3(-0.213287,-0.142406,0.50),
    vec3(-0.248425,-0.149682,0.64), vec3(-0.264607,-0.145289,0.29),
    vec3(0.154055,-0.268452,0.22), vec3(0.143695,-0.257111,0.22),
    vec3(0.135111,-0.247915,0.44), vec3(0.125741,-0.233136,0.36),
    vec3(0.105813,-0.225990,0.50), vec3(0.084605,-0.216664,0.25),
    vec3(0.052862,0.252157,0.43), vec3(-0.113355,0.240891,0.50),
    vec3(-0.139129,0.253914,0.50), vec3(-0.197782,0.267677,0.40),
    vec3(-0.212445,0.276763,0.75), vec3(-0.229265,0.149970,0.17),
    vec3(-0.259835,0.088405,0.14), vec3(0.291483,-0.024835,0.05),
    vec3(0.273826,-0.025016,0.05), vec3(-0.015032,0.242303,0.22),
    vec3(0.319104,-0.040029,-1.), vec3(0.097922,0.258734,-1.)
);

vec2 frame() {
    return (uv-.5)*(Size/Size.y)*.404+vec2(0.,.039);
}
// Integer lattice grain remains stable under subpixel motion.
float grain(ivec2 c) {
    uint k = uint(c.x)*0x9e3779b9u + uint(c.y)*0xb5297a4du;
    k = (k ^ (k>>16)) * 0x7feb352du;
    k = (k ^ (k>>15)) * 0x846ca68bu;
    return float(k ^ (k>>16)) * (1.0/4294967296.0);
}
float cloud(vec2 p) {
    ivec2 b=ivec2(floor(p));
    vec2 f=fract(p);
    f=f*f*(3.-2.*f);
    vec2 h=mix(vec2(grain(b),grain(b+ivec2(0,1))),
               vec2(grain(b+ivec2(1,0)),grain(b+ivec2(1,1))),f.x);
    return mix(h.x,h.y,f.y);
}
float relief(vec2 p) {
    mat2 t=mat2(1.61,1.29,-1.29,1.61);
    float h=cloud(p);
    p=t*p+8.3; h+=.5*cloud(p);
    p=t*p-5.4; h+=.25*cloud(p);
    p=t*p+3.1; h+=.125*cloud(p);
    return h*.53333;
}

void main(){
    vec2 p=frame();
    float t=Time;
    // Fast ray fans feed the slower, spreading veil. Each hot spot has a
    // separate phase and a local spectral control. Slope is interpretive.
    float jets=0.,foot=0.;
    for(int i=0;i<100;++i){
        vec3 c=vents[i];
        float base=.31456656*c.y+.94923542*(sqrt(1.-dot(c.xy,c.xy))-1.);
        float h=p.y-base;
        float j=float(i+1);
        float lean=c.x+.18*sin(5.318*j)+.045*cos(2.27*j);
        float dx=p.x-c.x-h*lean;
        float sigma=.00092+max(h,0.)*(.024+.012*sin(1.93*j));
        if(h<-.003 || abs(dx)>3.5*sigma) continue;
        float w=c.z<0.?.19:c.z;
        float life=t-9.4*h;
        float delay=.28*(.5+.5*sin(3.54*j));
        float band=.04+.92*fract(j*.618034);
        float a=textureLod(Sound,vec2(fract(SoundNow-delay),band),0.).r;
        float pulse=.51+.28*sin(.87*life+4.68*j)+.17*sin(1.29*life+1.02*j);
        float flow=(.3+w)*(.17+pulse*pulse*1.9+.65*a);
        float ray=exp(-.64*(dx*dx)/(sigma*sigma));
        float hot=exp(-148000.*h*h);
        foot+=flow*hot*ray;
        jets+=smoothstep(-.001,.001,h)*flow*ray/(1.+51.*abs(h));
    }

    // Advect past ejecta outwards, retaining a faint, turbulent halo.
    float swirl=cloud(74.*p-vec2(.35,1.23)*t)-.5;
    float v=(.080+.040*Bass+.014*sin(.97*t)+.019*swirl);
    vec2 speed=vec2(v*p.x+.022*swirl+.004*sin(92.*p.x+.87*t),v);
    vec2 from=uv-speed/60.*Size.y/(Size*.404);
    vec2 gap=vec2((.75+.64*Mids)/Size.x,0.);
    vec4 old=texture(Last,from);
    float vapour=.46*old.g+.27*(texture(Last,from-gap).g+texture(Last,from+gap).g);
    float turbulent=cloud(p*409.-vec2(.23,.31)*t);
    float speck=smoothstep(.53,.89,turbulent);
    vapour=vapour*.976+.041*jets;
    float snow=.957*old.b+(.055+.075*Highs)*speck*jets;
    float core=.78*old.r+.22*jets;
    // Kill outside the inlet, including where an edge pixel clamps back to itself.
    color=clamp(vec4(core,vapour,snow,foot),0.,5.)*smoothstep(0.,.02,uv.y);
}
