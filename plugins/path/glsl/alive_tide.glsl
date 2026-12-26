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

// FIRST TIDE  /  sea urchin egg, optical section
// 4 Shapes and curves + 6 Noise. One sperm, one sweep per egg.
const float TAU=6.283185307;
const vec3 mint=vec3(.36,1.,.84), pearl=vec3(1.,.935,.72);
float px;
float bell(float d,float k) {return exp2(-d*d*k*k);}
float ink(float d,float r) {return 1.-smoothstep(r-px,r+px,d);}
vec2 seed(vec2 p) {
    vec3 a=fract(p.xyx*vec3(.27169,.32453,.19412));
    a+=dot(a,a.zxy+23.52);
    return fract((a.xy+a.zz)*a.yx);
}
float dye(vec2 p) {
    vec2 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(seed(i).x,seed(i+vec2(1,0)).x,f.x),
               mix(seed(i+vec2(0,1)).x,seed(i+1.).x,f.x),f.y);
}
// A short tapered window over the red channel, newest column first.
float ear(int pitch, int age) {
    int x=latest()-age;
    float e=0.;
    for(int i=0;i<8;i++)
        e+=float(8-i)*texelFetch(Sound,ivec2((x-i+128)%64,pitch),0).r;
    return clamp(e/36.,0.,1.);
}

// Inward axis points away from the fusion site. The head slows at contact.
vec3 swimmer(vec2 p, float t,float flex) {
    float approach=max(0.,1.-t/3.);
    float x=p.x-1.-.81*approach;
    float a=clamp(x/.52,0.,1.);
    float y=p.y-(.023+flex*.034)*a*sin(39.*x-8.*t+2.*a);
    float cord=abs(y);
    float tail=ink(cord,.004*(1.-a))*smoothstep(.03,.08,x)*(1.-smoothstep(.4,.55,x));
    float h=length(vec2((x-.027)*.56,y));
    float shape=ink(h,.021)+.75*ink(length(vec2((x-.071)*.7,y)),.01);
    return (pearl*(shape+tail)+mint*(.62*bell(h,23.)+.3*bell(cord,120.)*
        smoothstep(.02,.07,x)*(1.-smoothstep(.25,.56,x))))*
        smoothstep(0.,.5,t)*(1.-smoothstep(3.1,3.8,t));
}
vec3 envelope(float r,float shell,float rays,float high) {
    float edge=(.49+.25*high+.12*rays)*ink(abs(r-shell),.0044);
    float gap=(.08+.08*rays)*smoothstep(1.,1.02,r)*(1.-smoothstep(shell-.01,shell,r));
    return mint*(edge+gap+(.15+.1*high)*bell(r-shell,51.))
        +vec3(.52,.9,1.)*.51*bell(r-shell-.013,172.);
}
vec3 egg(vec3 under, vec2 p, float rad, float angle, float t, float id) {
    p/=rad;
    px=1./(Size.y*rad);
    float r=length(p);
    if(r>2.5) return under;
    vec2 pole=vec2(cos(angle),sin(angle));
    vec2 q=vec2(dot(p,pole),dot(p,vec2(-pole.y,pole.x)));
    float a=atan(q.y,q.x+1.e-7);
    float peak=.54*ear(4,2)+.46*Bass;
    float high=.65*ear(26,0)+.35*Highs;
    float mid=.8*ear(14,6)+.2*Mids;
    float reset=1.-smoothstep(13.,15.8,t);
    // Wave starts at fusion. Each point on the cortex has its own delay.
    float age=t-3.-3.62*length(q-vec2(1.,0.));
    vec2 arc=q/max(r,1.e-6)-vec2(1.,0.);
    float cortical=t-3.-3.62*sqrt(dot(arc,arc)+.0036);
    float fuse=smoothstep(.32,1.06,cortical)*reset;
    float lift=smoothstep(.98,2.54,cortical);
    float shell=1.018+(.105+.05*mid)*lift;
    float rays=.5+.5*sin(117.*a+.6*sin(13.*a)+r*22.);
    vec3 base=under+vec3(.005,.092,.103)*bell(r-1.07,4.);
    // Near the end, dissolve to the next unfertilized egg without lowering the envelope.
    if(r<1.03){
        float z=sqrt(max(0.,1.-r*r));
        vec2 s=p+vec2(3.7*id,5.4);
        float jelly=dye(7.*s+.14*vec2(cos(.48*Time),sin(.45*Time)));
        vec2 eddy=vec2(sin(22.*s.y+9.*s.x),cos(17.*s.x-11.*s.y));
        float dust=.57*dye(s*76.+2.25*jelly+1.31*eddy)
                  +.43*dye(mat2(89.,-67.,67.,89.)*s-eddy);
        float f=bell(age,(2.62-1.41*peak));
        float wake=smoothstep(-.23,.32,age)*(1.-smoothstep(.6,4.3,age));
        vec3 yolk=mix(vec3(.135,.023,.094),vec3(.875,.24,.064),(.22+.63*z)*(.44+.73*jelly));
        yolk*=.71+.55*dust-.24*p.x+.16*p.y;
        // Refracting lipid droplets, distributed through the optical section.
        vec2 g=mat2(19.,13.,-13.,19.)*s+jelly*.73+.28*eddy;
        vec2 h=seed(floor(g));
        vec2 v=fract(g)-.5+.47*(h-.5);
        float l=length(v);
        float drop=.067+.147*h.x;
        yolk+=vec3(.40,.16,.053)*(bell(l-drop,22.)*.68+.85*bell(length(v+.56*drop*vec2(1.,-1.)),19.));
        yolk*=1.-.26*bell(l,5.);
        // Calcium indicator. Leading contour, broad transient, gradual decay.
        yolk=mix(yolk,vec3(.019,.245,.23)+mint*(.21*jelly+.24*dust),.84*wake);
        yolk+=mint*f*(.34+.18*peak+.31*dust)+pearl*bell(age+.06,7.)*(.32+.22*high);
        yolk+=vec3(.82,.29,.08)*(.44+.22*rays)*bell(r-.994,32.);
        // The cortical vesicles empty locally before the envelope moves.
        float j=a*82./TAU;
        float k=floor(j+.5);
        float local=j-k;
        vec2 vesc=vec2(local*TAU/82.,r-.944-.009*sin((TAU*31./82.)*k)-.041*min(fuse,1.-smoothstep(1.3,2.7,cortical)));
        float u=length(vesc);
        float glint=bell(length(vesc-vec2(-.006,.009)),135.);
        float remain=1.-fuse;
        yolk+=remain*(vec3(.91,.48,.13)*(.82*bell(u-.021,195.)+.46*bell(u,56.))+pearl*glint);
        yolk+=mint*bell(r-.992,62.)*bell(cortical-.78,2.3);
        base=mix(base,yolk,ink(r,1.));
    }
    base+=vec3(.98,.66,.36)*(.4*ink(abs(r-1.),.0035)+.29*bell(r-1.,78.));
    base+=mix(envelope(r,1.018,rays,high),envelope(r,shell,rays,high),reset);
    return base+swimmer(q,t,high);
}
void main() {
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    float t=Time;
    float veil=dye(3.3*p+vec2(.025*t,.04*t));
    vec3 bg=vec3(.006,.026,.063)+vec3(.008,.145,.174)*veil*veil;
    for(int k=0;k<2;k++){
        vec2 s=p*(21.+16.*k)+vec2(t*.12,t*.26)+3.5*float(k);
        vec2 h=seed(floor(s));
        vec2 d=fract(s)-.5+.62*(h-.5);
        bg+=vec3(.32,.85,.95)*bell(length(d),mix(7.,24.,h.x))*pow(h.y,4.)*.51;
    }
    vec2 drift=.013*vec2(sin(.36*t),cos(.29*t));
    bg=egg(bg,p-vec2(-.86,-.32)+drift,.292,1.62,mod(t+4.6,16.),2.)*.88;
    bg=mix(bg,egg(bg,p-vec2(.86,.43)-drift,.337,-1.67,mod(t+10.4,16.),3.),.53);
    bg=mix(bg,egg(bg,p-vec2(-.81,.61),.283,-1.21,mod(t+1.7,16.),4.),.38);
    bg=mix(bg,egg(bg,p-vec2(.77,-.51),.241,2.48,mod(t+13.,16.),1.),.75);
    vec3 col=egg(bg,p-vec2(.053,.007)-drift,.389,2.81,mod(t,16.),0.);
    vec3 excess=max(col-.75,vec3(0.));
    col=min(col,vec3(.75))+.25*(1.-exp(-4.*excess));
    color=vec4(clamp(col,0.,1.),1.);
}
