#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform sampler2D State;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;
// Focus through a translucent slice. Sample the material fields, never RGB trails.

float dust(ivec2 q) {
    uint b = uint(q.x) * 0xb5297a4du ^ uint(q.y) * 0x68e31da5u;
    b = (b ^ (b >> 16)) * 0x7feb352du;
    b = (b ^ (b >> 15)) * 0x846ca68bu;
    return float(b ^ (b >> 16)) * (1.0 / 4294967296.0);
}
float mist(vec2 p) {
    ivec2 c = ivec2(floor(p));
    vec2 f = fract(p);
    f *= f * (3.0 - 2.0*f);
    return mix(mix(dust(c), dust(c+ivec2(1,0)), f.x),
               mix(dust(c+ivec2(0,1)), dust(c+ivec2(1,1)), f.x), f.y);
}

float flecks(vec2 q) {
    ivec2 t = ivec2(floor(q));
    vec2 c = fract(q)-.2-.6*vec2(dust(t),dust(t+2));
    float a = dust(t+5);
    return (1.-smoothstep(.0,.125*a+.001,length(c)))*smoothstep(.52,1.,a);
}
void main() {
    vec2 aspect = vec2(Size.x/Size.y,1.);
    vec2 p = (uv-.5)*aspect;
    float t=Time;
    vec2 drift = .017*vec2(sin(.201*t)+sin(.321*t),cos(.29*t));
    p = p*(.926+.029*cos(.352*t)) + drift;
    float face = p.x+.68+.165*p.y;
    vec2 e=1./vec2(textureSize(State,0));
    vec2 q=p/aspect+.5;
    vec3 layer = texture(State,q).rgb;
    vec3 haze = vec3(0.);
    for(int i=0;i<6;++i) {
        float a=float(i)*1.04719755;
        haze += texture(State,q+vec2(cos(a),sin(a))*e*4.).rgb/6.;
    }
    float cloud=mist(p*4.1+drift*4.)*.58+mist(p*13.+drift)*.26+mist(p*32.)*.16;
    float grit=dust(ivec2(floor((p+2.)*838.)));
    float ray=smoothstep(.2,.9,mist(vec2(p.x*4.+p.y*9.,p.y*1.4)+drift*4.));
    float sea=.49+.34*p.y-.39*p.x +.46*(cloud-.55) +.084*ray;
    vec3 ink=mix(vec3(.008,.028,.091),vec3(.313,.616,.766),pow(clamp(sea,0.,1.),1.92));
    ink+=vec3(.21,.47,.59)*exp(-abs(face)*7.);
    ink+=vec3(.09,.22,.29)*exp(-abs(face)*31.);
    ink+=vec3(.53,.81,.90)*exp(-abs(face)*476.);
    ink+=vec3(.091,.24,.3)*exp(-abs(face+.028)*131.);
    ink*=.55+.45*smoothstep(-.004,.002,face);
    // Dark cavities inside a bright crushed glass sheath. Raking light reveals striae.
    vec2 d = vec2(dFdx(layer.r),dFdy(layer.r));
    float rib = mist(p*vec2(85.,330.))*.62+mist(p*vec2(31.,138.))*.38;
    float angle=.53+.53*sin(.52*t);
    float rim=clamp(dot(vec2(-sin(angle),cos(angle)),d)*9.,-1.,1.);
    float grain = .34*grit+.66*rib;
    float dark=layer.r*(.84-.27*grain);
    ink *= 1.-dark;
    ink += vec3(.21,.63,.83)*(haze.g*.62+haze.r*.18);
    float inner=mist(p*vec2(14.,42.))*.43+mist(p*vec2(38.,117.))*.57;
    ink += vec3(.26,.54,.76)*layer.r*(1.12*pow(rib,3.)+.67*inner*inner+.23*grain);
    ink += vec3(.79,.941,1.)*layer.g*(.166+.73*grain+.36*rim);
    ink += vec3(.66,.76,.82)*dot(abs(rim),abs(rim))*mix(.1,1.,smoothstep(-.7,.7,rim));
    ink += vec3(.62,.83,.91)*pow(grit,6.)*(layer.g*.52+layer.r*.37);
    ink += vec3(.90,.36,.05)*(haze.b+layer.b*.62);
    ink=mix(ink,vec3(.19,.067,.023),smoothstep(.38,.59,layer.b));
    ink+=vec3(1.,.73,.33)*smoothstep(.53,.72,layer.b)*(.77+.5*grit);
    ink+=vec3(.58,.9,1.)*(.21*flecks(p*22.+drift*2.)+.24*flecks(p*51.-drift)+.35*flecks(p*108.));
    ink+=(grit-.5)*.035;
    color=vec4(clamp(ink,0.,1.),1.);
}
