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

// LONG DISTANCE | Tiger Stripes. State = most recent simulated ejecta.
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

float fault(vec2 q) {
    vec2 p=q*vec2(26.,33.);
    float m=relief(p*.68);
    float a=relief(p+2.1*m);
    float crack=abs(2.*a-1.);
    float vein=abs(2.*relief(mat2(.9,.44,-.44,.9)*p*vec2(.9,3.2)+m)-1.);
    return .63*m+.18*sqrt(crack)+.23*vein+.18*cloud(p*6.3);
}

void main(){
    vec2 p=frame();
    float h=sqrt(max(0.,1.-p.x*p.x))-.94923542-p.y;
    float up=p.y+.94923542;
    float along=.31456656*up-.94923542*sqrt(max(0.,1.-up*up-p.x*p.x));
    vec2 rock=vec2(p.x,along);
    // Schematic fracture traces through the four groups of sources.
    float undulate=.025*(relief(74.*rock)-.5)+.007*sin(42.*p.x);
    float f=along+undulate;
    float nearCut=min(min(abs(f-.119+.122*p.x),abs(f+.026+.009*sin(31.*p.x))),
                      min(abs(f+.168+.116*p.x),abs(f-.245+.075*p.x)));
    float crest=exp(-232.*abs(nearCut-.007));
    float trough=exp(-400.*nearCut);
    float terrain=fault(rock)+.22*crest-.48*trough;
    float limb=h+.004*(terrain-.56);
    float film=grain(ivec2(gl_FragCoord.xy));
    vec3 normal=normalize(vec3(-dFdx(terrain)*19.,-dFdy(terrain)*8.,1.));
    float sun=dot(normal,normalize(vec3(-.77,.62,.28)));
    float albedo=clamp(.28+.52*sun+.71*(terrain-.51)+.21*(film-.5),0.,1.);
    vec3 ice=mix(vec3(.015,.049,.135),vec3(.16,.56,.71),albedo);
    ice=mix(ice,vec3(.69,.91,.91),smoothstep(.63,1.,albedo));
    ice*=.71+.37*exp(-9.*max(0.,h));
    ice*=1.-.93*trough;
    ice+=vec3(.22,.27,.28)*crest;
    vec3 sky=vec3(.015,.029,.086)+vec3(.02,.08,.16)*exp(-9.*abs(h));
    vec3 c=mix(sky,ice,smoothstep(-.0007,.0007,limb));
    c+=vec3(.21,.59,.57)*exp(-334.*abs(limb));

    vec4 s=texture(State,uv);
    vec2 d=1./vec2(textureSize(State,0));
    float mist=texture(State,uv+vec2(d.x*3.,0.)).g+
               texture(State,uv-vec2(d.x*3.,0.)).g;
    float dust=relief(57.*p-vec2(.08,3.1)*Time);
    vec3 light=vec3(.20,1.09,1.15)*(.38*mist+1.39*s.g)*(.34+.75*dust);
    light+=vec3(.81,1.,.93)*(1.23*s.r+1.50*s.b);
    light+=vec3(2.74,1.23,.39)*s.a;
    vec2 path=vec2(p.x/(1.+p.y),p.y-.08*Time)*vec2(1100.,490.);
    float crystals=smoothstep(.81,.985,cloud(path));
    light+=vec3(.14,.27,.24)*(film-.5)*min(1.,s.g+s.r);
    light+=vec3(.77,1.,.92)*crystals*min(1.,2.*s.g+2.*s.r);
    c=1.-(1.-c)*exp(-max(light,0.));
    color=vec4(clamp(c,0.,1.),1.);
}
