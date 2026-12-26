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

// LONG DISTANCE | Nine Eyes, Juno. One 60 Hz tracer step at 960 x 540.
// Juno counts and diameter limits (km). Individual positions and sizes are staged.
// https://www.jpl.nasa.gov/news/nasa-juno-finds-jupiters-jet-streams-are-unearthly/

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

vec2 crossWind(vec2 p) { return vec2(-p.y,p.x); }
float spectrum(float age,float f) {
    return textureLod(Sound,vec2(fract(SoundNow-age),f),0.).r;
}

void main(){
    vec2 aspect=vec2(Size.x/Size.y,1.);
    vec2 p=(uv-.5)*aspect;
    float t=Time;
    vec2 pole=.024*vec2(sin(.112*t),cos(.085*t));
    p-=pole;
    // Nine finite cores. The outer skirts shed vorticity of opposite sign.
    vec2 wind=.042*crossWind(p);
    float eye=10.,sheet=0.,seed=0.;
    for (int i=0;i<9;i++){
        float j=float(i);
        float a=.78539816*j+.158+.046*sin(.094*t+.6*j)+.027*sin(9.81*j);
        float ring=.327+.009*cos(.13*t-3.3*j);
        vec2 center=i==8?vec2(0.):ring*vec2(cos(a),sin(a));
        float radius=i==8?.151:(4300.+300.*sin(2.4*j))*(.5/18000.);
        vec2 q=p-center;
        float r2=dot(q,q)/(radius*radius);
        float r=sqrt(r2);
        float pitch=spectrum(.019*j,.05+j*.104);
        float spin=(1.42+.58*Bass+.64*pitch)*(.92+.16*cos(7.18*j));
        wind+=crossWind(q)*(spin*exp(-.76*r2)/(.56+.75*r2));
        eye=min(eye,r);
        sheet+=exp(-20.*(r-.7)*(r-.7));
        seed+=exp(-68.*(r-.32)*(r-.32))*(.6+.4*cos(52.*q.y+12.*j+.33*t));
    }
    // A much slower, incompressible cross-current keeps the liminal regions alive.
    vec2 w=vec2(sin(18.*p.y+.39*t+sin(.52*t)),cos(15.*p.x-.49*t));
    w+=.53*vec2(cos(43.*p.y-.44*t),sin(39.*p.x+.31*t));
    w+=.25*vec2(sin(81.*p.y+1.08*t),cos(89.*p.x+.73*t));
    wind+=w*(.013+.014*Mids);
    vec2 foot=uv-wind/(60.*aspect);
    vec4 old=texture(Last,foot);
    float cover=relief(8.*p+.64*w+.022*t);
    float grainField=cloud(143.*p+w*.9+vec2(-.32,.37)*t);
    float vapour=relief(38.*p+4.*cover+vec2(.12,.23)*t);
    // Seed several scales in a cold start. Replace a little material every step.
    vec2 pigment=vec2(.67*(vapour-.5)+.53*(grainField-.5),cover-.5);
    vec2 dye=mix(old.rg,pigment,vec2(.024+.018*Highs+.03*seed,.012));
    // Bounded contrast offsets bilinear diffusion, including at 5+ minutes.
    dye+=dye*vec2(.025,.011)*(1.-11.*dye*dye);
    float small=(cloud(p*314.+vec2(.2,-.35)*t)-.5);
    float fine=.91*(old.a-1.)+.09*small;
    if(old.a<.5){dye=pigment; fine=small;}
    float warmth=clamp(.21*sheet-.26*exp(-8.*eye*eye)+.07*seed-.06*length(p),-.3,.3);
    color=vec4(clamp(dye,vec2(-.5),vec2(.5)),warmth,1.+fine);
}
