#version 410 core
// Drawn for this plugin by Codex (GPT-6.3 Astra) after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

// The head may be a normalized x in [0,1) or a zero-based column index.
int latest(){return int(SoundNow<1.0 ? floor(64.0*fract(SoundNow)) : mod(floor(SoundNow),64.0));}

// PASSING CLOUD  /  cephalopod skin seen from above
// 7 Cells + 4 Shapes and curves. Each organ has its own motor timing.
// A fixed anchor and a mobile inner insertion close the muscle's span.
const float TAU=6.283185307;
const vec3 milk=vec3(1.,.93,.71), plum=vec3(.136,.024,.111);
float pixel;
float sq(float v){return v*v;}
float brush(float d,float width){return exp2(-sq(d/width));}
float oval(float d,float width){return 1.-smoothstep(width-pixel,width+pixel,d);}
vec2 seed(vec2 a){
    vec3 v=fract(a.xyy*vec3(.6183,.3742,.6913));
    v+=dot(v,v.yzx+42.6);
    return fract((v.xz+v.yy)*v.zx);
}
// A short tapered window over the red channel, newest column first.
float ear(int pitch, int age) {
    int x=latest()-age;
    float e=0.;
    for(int i=0;i<8;i++)
        e+=float(8-i)*texelFetch(Sound,ivec2((x-i+128)%64,pitch),0).r;
    return clamp(e/36.,0.,1.);
}

float bass,body,top;
vec3 skin(vec2 p) {
    float sheen=.5+.5*sin(4.*p.x+3.*p.y+1.5*sin(3.3*p.y)+.31*Time);
    vec3 base=mix(vec3(.105,.397,.46),vec3(.86,.706,.525),sheen);
    vec2 grain=seed(floor(p*104.));
    float ridge=sin(221.*p.x-169.*p.y+6.*sin(16.*p.y));
    base*=.91+.16*grain.x+.04*ridge;
    // Short buried stacks of reflective platelets, only glimpsed between sacs.
    vec2 g=p*7.+.16*sin(p.yx*23.);
    vec2 k=seed(floor(g));
    vec2 w=fract(g)-.5;
    float angle=6.28*k.y;
    vec2 v=mat2(cos(angle),sin(angle),-sin(angle),cos(angle))*w;
    float lam=brush(length(v*vec2(1.,1.9)),.29)*sq(cos(v.y*39.));
    base+=vec3(.5,.83,.86)*(.35+top*.36)*lam*k.x;
    return base;
}
vec3 organ(vec3 below, vec2 p, vec2 id, vec2 key, float r0, float attack){
    float d=length(p);
    float a=atan(p.y,p.x+.0000001);
    float n=19.+floor(8.*key.y);
    float tic=a*n/TAU+key.x+.10*sin(5.*a+id.x)+.081*cos(7.*a);
    float j=floor(tic+.5);
    float v=tic-j;
    float u=TAU*j/n;
    float speck=.5+.5*cos(31.*u+id.x);
    float anchor=r0*(.92+.072*speck);
    float wobble=1.+.061*sin(3.*a+id.y)+.036*sin(7.*a+key.y)+.017*sin(10.*a+id.x);
    float petal=.5+.5*cos(TAU*v);
    float rr=r0*(.162+(.452+.109*bass)*attack)*wobble;
    float rim=rr*(1.+(.16-.091*attack)*(petal-.38));
    float along=clamp((d-rr)/max(.031,anchor-rr),0.,1.);
    float spread=sin(3.14159*along);
    float lateral=v*TAU*d/n;
    // Radial muscles taper to forked attachments at the periphery.
    float nerve=lateral+.004*sin(along*7.+u)*spread;
    float gap=abs(nerve)-.028*smoothstep(.68,1.,along);
    float rMuscle=.004+(.006+.005*attack)*spread;
    float keep=smoothstep(rr-.022,rr+.013,d)*(1.-smoothstep(anchor-.028,anchor+.023,d));
    float sheet=oval(abs(gap),rMuscle)*keep;
    float fiber=brush(gap,rMuscle*.32)*keep;
    vec3 bg=mix(below,plum,.46*brush(d-rim,.033));
    bg=mix(bg,vec3(.42,.18,.16),sheet*.71);
    bg+=milk*(.45+.37*attack+.13*body)*fiber;
    bg+=milk*.47*brush(abs(gap)-.007,.0035)*keep;
    bg+=vec3(.72,.93,.96)*(.28+.54*top)*brush(d-anchor,.016)*brush(gap,.008);
    float border=d-rim;
    float shade=.24+.35*attack+.24*key.x;
    vec3 hue=key.x<.34?vec3(.99,.502,.038):(key.x<.68?vec3(.956,.078,.043):vec3(.33,.064,.126));
    float red=.61+.26*attack+.159*sin(7.*a+.18*sin(3.*a));
    vec2 g=p*104./(.99+.105*attack)+.08*sin(99.*p.yx);
    vec2 k=seed(floor(g));
    float granule=brush(length(fract(g)-.5+.36*(k-.5)),.22);
    float pleat=sin(a*2.*n+4.*sin(5.*a)+44.*border);
    vec3 sac=mix(plum*.44,hue,shade*red+.24*granule+.127*k.y);
    sac*=.88+.19*pleat*smoothstep(-.13,0.,border)+.22*p.y/r0-.14*p.x/r0;
    sac+=hue*.25*brush(border+.014,.015);
    sac+=milk*(.11+.17*top)*granule*k.x;
    sac+=hue*.13*brush(border+.059,.009);
    bg=mix(bg,sac,oval(border,0.));
    bg=mix(bg,plum*.72,.74*oval(abs(border),.005));
    bg+=milk*.48*brush(border-.008,.0035);
    return bg;
}
void main(){
    bass=.12*Bass+.88*ear(4,2);
    body=.19*Mids+.81*ear(16,1);
    top=.25*Highs+.75*ear(27,0);
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    p=mat2(.96,.28,-.28,.96)*p*4.84+.43;
    pixel=4.84/Size.y;
    p+=.05*vec2(sin(.3*Time+.4*p.y),cos(.22*Time+.6*p.x));
    vec3 c=skin(p);
    // One irregular staggered layer. Neighbouring muscles can overlap.
    // Limit the pigmented sacs by the sites' minimum separation.
    for(int j=-1;j<=1;j++){
        float row=floor(p.y)+float(j);
        float dx=mod(row,2.)*.5;
        for(int i=-1;i<=1;i++) {
            vec2 id=vec2(floor(p.x-dx)+float(i),row);
            vec2 key=seed(id+3.22);
            vec2 at=id+.5+vec2(dx,0.)+.228*(key-.5);
            vec2 q=p-at;
            float size=.365+.19*seed(id-3.1).x;
            if(dot(q,q)<sq(size+.031)){
                float phase=1.45*Time-1.28*at.x+.76*sin(at.y*1.58+.39*Time)+.17*key.y;
                float wave=sin(phase)+.19*sin(2.*phase+at.y)+.205*body;
                float s=smoothstep(-.84,.86,wave);
                c=organ(c,q,id,key,size,.042+.938*s);
            }
        }
    }
    c*=1.-.46*dot(uv-.5,uv-.5);
    color=vec4(clamp(c,0.,1.),1.);
}
