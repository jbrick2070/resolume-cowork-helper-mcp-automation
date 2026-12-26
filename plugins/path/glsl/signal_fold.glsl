#version 410 core
// Drawn for this plugin by Codex (GPT-6.3 Astra) after docs/SHADER_RECIPES.md.
// COUNTERFIELD | 5. Bend the space + 2. Read a picture
// A prepared raster. Each pitch addresses a row of phosphor. The sweep
// writes that row into a magnetic fold, then blanks during horizontal return.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

const vec3 blue=vec3(.068,.31,1.);
const vec3 ice=vec3(.23,.975,.886);
const vec3 fire=vec3(1.,.332,.048);
const vec3 ivory=vec3(1.,.919,.703);
float sat(float x){return clamp(x,0.,1.);}
float spot(float x){return exp2(-x*x);}
float halfWave(float x){return .5+.5*sin(x);}
float grain(vec2 v){
    vec3 a=fract(v.xyx*vec3(.3973,.7811,.5387));
    a+=dot(a,a.yzx+18.96);
    return fract((a.x+a.z)*a.y);
}
int latest(){
    return int(SoundNow<1. ? floor(64.*fract(SoundNow)) : mod(floor(SoundNow),64.));
}
// Circular time addressing in both the texture and the drawing. Use an
// actual time window per pitch so each harmonic leaves a separate mark.
float trace(int p,int a){
    int x=latest()-a;
    float e=0.;
    for(int i=0;i<8;++i)
        e+=texelFetch(Sound,ivec2((x-i+128)%64,p),0).r;
    return sat(e*.125);
}
float history(float pitch,float offset){
    float y=clamp(pitch,0.,30.999);
    int k=int(y),a=int(offset);
    vec2 e=vec2(trace(k,a),trace(k+1,a));
    vec2 f=vec2(trace(k,a+1),trace(k+1,a+1));
    vec2 m=mix(e,f,fract(offset));
    return mix(m.x,m.y,smoothstep(0.,1.,fract(y)));
}

vec2 cmul(vec2 a,vec2 b){return vec2(a.x*b.x-a.y*b.y,a.y*b.x+a.x*b.y);}
vec2 inv(vec2 z){return vec2(z.x,-z.y)/max(.0000001,dot(z,z));}
vec2 rot(vec2 p,float a){return cmul(p,vec2(cos(a),sin(a)));}

// z=(row radius, scan angle) in polar coordinates. The forward deflection
// q=z^2-field/z folds the same screen location over itself three times.
// Solve z^3-qz-field=0 at this pixel to find ALL the arriving beams.
// Choosing the square root with positive real part keeps u away from zero.
void arrivals(vec2 q,float field,out vec2 z0,out vec2 z1,out vec2 z2){
    vec2 d=vec2(.25*field*field,0.)-cmul(q,cmul(q,q))/27.;
    vec2 s=sqrt(max(vec2(0.),.5*(length(d)+vec2(d.x,-d.x))));
    if(d.y<0.) s.y=-s.y;
    vec2 a=s+vec2(.5*field,0.);
    float angle=atan(a.y,a.x)/3.;
    vec2 u=pow(dot(a,a),1./6.)*vec2(cos(angle),sin(angle));
    vec2 v=cmul(q,inv(u))/3.;
    vec2 h=.8660254038*(u-v);
    z0=u+v;
    z1=-.5*z0+vec2(-h.y,h.x);
    z2=-.5*z0-vec2(-h.y,h.x);
}
struct Pass {vec3 phosphor; float height; float cover;};
vec3 band;
vec2 qx,qy;
Pass writeBeam(vec2 z,float field,float t){
    float r=length(z);
    if(r<.45||r>1.6) return Pass(vec3(0.),-2.,0.);
    vec2 unit=z/r;
    float a=atan(unit.y,abs(unit.x)<1.e-7?1.e-7:unit.x);
    float height=sin(3.*a+.09*sin(t*.39))+ .18*cos(a-t*.37);
    float face=.5+.5*height;
    // The inverse derivative stays local across cubic-root branch changes.
    vec2 iz=inv(z);
    vec2 w=inv(2.*z+field*cmul(iz,iz));
    float px=length(vec2(dot(unit,cmul(w,qx)),dot(unit,cmul(w,qy))));
    float delay=.5-.5*cos(a-.39*t);
    float breadth=.156+.042*cos(2.*a+.27*t)+.013*band.x;
    float bend=.032*sin(4.*a+.54*t)+.024*cos(a-t*.28);
    float row=(r-1.-bend)/breadth;
    float echo=history(15.5+15.5*row,56.*delay);
    float drum=.18*sin(a*12.+.36*t)+.11*sin(a*5.-.27*t);
    float y=row+drum*.16+(.058*echo+.019*band.y)*sin(a*5.-.78*t);
    float halfpx=min(.25,px/breadth);
    float edge=abs(y);
    float mask=1.-smoothstep(.96-halfpx,1.02+halfpx,edge);

    // The return interval appears in a different place on neighbouring
    // lines. Messages break the interval into fine stitches of voltage.
    float gate=sin(a+.18*t+.17*y+.11*echo);
    float hold=.08+.92*smoothstep(.027,.112,abs(gate));
    float comb=16.*y+.053*sin(19.*a+t*.31);
    float line=fract(comb+.5)-.5;
    float soft=min(.45,16.*halfpx);
    float core=mix(spot(line/(.117+.45*soft)),.235,smoothstep(.27,.46,soft));
    float tail=spot((fract(comb+.15)-.37)*3.);
    float pulse=halfWave(3.*a-.92*t+.51*y);
    float tracer=spot((y-.46*sin(2.*a+.61*t))/.083);
    float drive=.425+.52*pulse+.067*echo;
    float push=.15+.85*smoothstep(-.1,.07,y+.19*cos(3.*a-.2*t)+.29*echo);
    vec3 dye=mix(blue,ice,smoothstep(-.91,-.22,y))*(1.-push);
    dye+=mix(fire,ivory,smoothstep(.0,.87,y))*push;
    float rest=.41+.58*face;
    vec3 light=dye*(.103+.091*tail+(.89+.081*echo)*core)*drive*rest;
    light+=mix(ice,ivory,push)*(.19+core*.86)*tracer*(.38+.54*echo);
    light+=mix(blue,fire,push)*spot(4.*(y+.035))*.22;
    light*=mask*hold;

    // An edge caustic, a displaced colour gun and a faint after-image.
    vec3 rim=mix(ice,ivory,smoothstep(-.3,.3,y));
    float lead=spot((edge-.987)/(.016+.5*halfpx));
    float ghost=spot((edge-1.079)/(.009+halfpx));
    float bleed=spot((edge-1.)*7.8);
    float split=spot((edge-1.19-.12*echo)/(.017+halfpx));
    vec3 edgeHue=mix(blue,fire,smoothstep(-.3,.3,y));
    light+=(rim*lead*1.5+edgeHue*(.65*ghost+.36*bleed+.4*split))*
           (.39+.53*rest+.29*band.z)*(.14+.86*hold);
    light+=edgeHue*spot(edge* .97)*(.07+.074*pulse+.026*echo);
    light+=ivory*spot(abs(gate)*23.)*mask*(.11+.41*core)*(.44+echo);
    float cover=sat((.63*mask+.24*bleed)*(.39+hold*.61));
    float feather=smoothstep(.45,.56,r)*(1.-smoothstep(1.46,1.6,r));
    return Pass(light*feather,height,cover*feather);
}
vec3 expose(Pass p,Pass b,Pass c) {
    float ab=b.cover*smoothstep(-.25,.38,b.height-p.height);
    float ac=c.cover*smoothstep(-.25,.38,c.height-p.height);
    return p.phosphor*(1.-ab)*(1.-ac);
}
void main(){
    float t=Time;
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    // Slightly faster deflection near the corners of the glass.
    vec2 edge=2.*abs(uv-.5);
    edge*=edge; edge*=edge;
    p*=1.+.171*edge*edge;
    band=.17*vec3(Bass,Mids,Highs)+.83*vec3(trace(2,0),trace(13,6),trace(27,2));
    // Opposing poles drag the return sweep as they drift past one another.
    vec2 a=vec2(-.33+.09*sin(t*.37),.12*cos(.29*t));
    vec2 b=vec2(.39+.075*cos(t*.26),-.12*cos(.34*t));
    vec2 l=p-a,m=p-b;
    vec2 shear=l/(1.+19.*dot(l,l))-m/(1.+23.*dot(m,m));
    vec2 q=p+vec2(-shear.y,shear.x)*(.88+.27*cos(.32*t));
    q.x+=.05*sin(4.2*q.y+.17*t);
    q.y-=.024*cos(7.8*q.x+.27*t);
    vec2 plate=q;
    q=q/vec2(.481,.243)+vec2(.24,.0);
    q=rot(q,.21*sin(.23*t)-.05);
    float field=.615+.175*cos(.25*t)+.046*band.x;
    qx=dFdx(q); qy=dFdy(q);
    vec2 z0,z1,z2;
    arrivals(q,field,z0,z1,z2);
    Pass beam0=writeBeam(z0,field,t);
    Pass beam1=writeBeam(z1,field,t);
    Pass beam2=writeBeam(z2,field,t);
    vec3 c=expose(beam0,beam1,beam2)+expose(beam2,beam0,beam1)+expose(beam1,beam2,beam0);
    // A little of the undiverted raster leaks across the glass.
    float pal=plate.y+.034*sin(8.*plate.x-.61*t);
    float sweep=spot((pal-.28*sin(.32*t))*8.);
    float hum=spot((fract(85.*pal+.07*t)-.5)*5.);
    c+=vec3(.006,.014,.043)+blue*(.015+.074*hum)*(.58+.93*sweep);
    c+=ice*.09*spot((pal-.28*sin(.32*t))*168.)*(.24+.4*halfWave(15.*p.x+t));
    c*=1.-.53*dot(uv-.5,uv-.5);
    c*=.932+.068*cos(gl_FragCoord.y*2.46);
    c+=.026*(grain(gl_FragCoord.xy)-.5);
    color=vec4(1.-exp(-max(vec3(0.),c)*1.57),1.);
}
