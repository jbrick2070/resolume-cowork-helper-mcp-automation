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

// The head may be an integer column or a normalized texel centre.
int head(){
    return int(floor(SoundNow>=1.0 ? SoundNow+0.5 : SoundNow*64.0)) & 63;
}
float tap(int row, int age){
    return clamp(texelFetch(Sound,ivec2((head()-clamp(age,0,63))&63,clamp(row,0,31)),0).r,0.0,1.0);
}
// Four samples with a sliding fractional delay. Age counts backwards.
float hist(int row, float age){
    float a=clamp(age,0.0,59.0);
    int k=int(a);
    float f=fract(a);
    return .25*((1.0-f)*tap(row,k)+tap(row,k+1)+tap(row,k+2)+tap(row,k+3)+f*tap(row,k+4));
}
float env(int row,float age){
    return .5*(hist(row,age)+hist(row,age+4.0));
}
float sat(float x){return clamp(x,0.,1.);}
const float PI=3.14159265, TAU=6.28318531;
// Counter-clockwise, column vectors.
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,s,-s,c);}
float mask(float d){float w=.85/Size.y;return 1.-smoothstep(-w,w,d);}

// Title: An Animal on Side B
// Cue: Hold a low note under a rising mid register. Follow the stylus wake all the way around to see what comes back.
// Still: 5.4
// B3. The plate returns an old disturbance to the pickup. Analytic delay model.
float h(vec2 p){
    vec3 f=fract(p.xyx*vec3(.13253,.18351,.16001));
    f+=dot(f,f.yxz+24.);
    return fract(f.x*(f.y+f.z));
}
float bell(float d,float w){float u=d/w;return exp(-u*u);}
float box(vec2 p,vec2 b){vec2 q=abs(p)-b;return max(q.x,q.y);}
vec3 plate;
void add(float d,vec3 c) { plate=mix(plate,c,mask(d)); }
vec3 metal(float z){
    vec3 a=vec3(.13,.13,.15), b=vec3(.87,.85,.77);
    return mix(a,b,.48+.31*sin(z*7.)+.23*sin(z*12.+.61)+.26*bell(z-.68,.14));
}
void hub(vec2 p,float radius){
    vec2 q=p/radius;
    float r=length(q);
    float angle=atan(q.y,q.x+1e-7);
    vec3 bright=metal(cos(2.*angle-.4))*(.79+.19*sin(48.*r));
    add((r-1.02)*radius,vec3(.016));
    add((r-.95)*radius,bright);
    add((r-.74)*radius,vec3(.111,.096,.084));
    add((r-.67)*radius,metal(q.x));
    add((r-.27)*radius,vec3(.043,.028,.027));
    add((r-.18)*radius,bright);
}
float seek(float t,float push,float give){
    return .783+.18*sin(.5*t+.7*sin(.265*t))-.098*push+.052*give-.025*cos(.92*t);
}
void main(){
    float t=Time;
    vec2 p=rot(-.13)*((uv-.5)*vec2(Size.x/Size.y,1.));
    p.y*=1.156;
    vec2 origin=vec2(-.211,0.);
    vec2 axis=vec2(.535,.246);
    float pressure=.49*env(3,0.)+.495*env(3,8.)+.015*Bass;
    float answer=.49*env(28,46.)+.495*env(28,54.)+.015*Highs;
    float reach=.49*env(11,0.)+.495*env(11,8.)+.015*Mids;
    float arm=seek(t,reach,answer);
    vec2 needle=axis+rot(arm)*vec2(-.557,0.);
    float film=h(floor(uv*Size))-.5;
    float steel=.25*h(floor(p*vec2(170.,1350.)))+.75*h(floor(p*vec2(12.,1000.)));
    plate=mix(vec3(.298,.18,.092),vec3(.491,.31,.16),steel*.49);
    plate*=.88+.068*sin(p.y*159.+.54*sin(p.x*12.));
    add(box(p-vec2(.004,0.),vec2(.838,.631)),vec3(.071,.052,.047));
    add(box(p-vec2(.004,0.),vec2(.829,.622)),vec3(.624,.585,.486)*(.95+.094*steel));
    for(int i=0;i<2;i++)hub(p-vec2(.778,i==0?.54:-.54),.027);
    // The rubber motor housing and knurled rim.
    vec2 q=p-origin;
    float r=length(q);
    float phi=atan(q.y,q.x+1e-8);
    plate*=.59+.41*smoothstep(.591,.636,length(q+vec2(-.014,.031)));
    add(r-.594,vec3(.074,.071,.063));
    add(r-.578,metal(cos(phi-.5))*(.8+.12*sin(phi*218.-1.21*t)));
    add(r-.565,vec3(.114));
    add(r-.555,vec3(.032,.021,.014));
    // The groove advances through the most recent spectrum as it rotates.
    vec2 tip=needle-origin;
    float a=mod(atan(tip.y,tip.x)-phi,TAU);
    float tail=smoothstep(5.31,TAU,a);
    float blend=max(tail,1.-smoothstep(0.,.48,a));
    float k=7.18*a;
    float older=mix(.5*(env(11,k)+env(11,k+8.)),reach,blend);
    float bite=mix(.5*(env(3,k)+env(3,k+8.)),pressure,blend);
    float shimmer=mix(hist(25,k),hist(25,0.),tail);
    float then=seek(t-a*.49,older,answer);
    float ridge=mix(length(axis-origin+rot(then)*vec2(-.557,0.)),length(tip),tail);
    float flare=.29+.71*smoothstep(.01,1.46,a)*(1.-.62*tail);
    float orbit=5.*phi+.69*t+1.23*sin(3.*phi+.15*t);
    float wriggle=sin(orbit+.49*sin(8.*phi+.41*t))+.34*sin(2.*orbit-.62*t);
    ridge+=.058*wriggle*flare*(1.1+.65*bite);
    // A sloping bulge sprouts silver crests only where its read head has travelled.
    float deform=r-ridge;
    float radius=.058+.042*bite+.016*flare;
    float wet=bell(deform,radius);
    float x=deform*91.+3.7*sin(6.*phi+t*.62)+.67*sin(16.*phi-.63*t);
    float swell=(.64+.33*bite)*wet*flare;
    float height=.055*swell+.009*swell*sin(x)+.011*swell*wriggle;
    vec2 gradD=vec2(dFdx(deform),dFdy(deform))*Size.y;
    vec2 gradX=vec2(dFdx(x),dFdy(x))*Size.y;
    vec2 slope=gradD*(-2.*deform/(radius*radius))*height+.009*swell*cos(x)*gradX;
    vec3 n=normalize(vec3(-slope,1.));
    vec3 v=reflect(vec3(.15,-.2,-.968),n);
    float da=cos(2.*phi+.95+.52*n.y);
    float tungsten=pow(sat(da),4.);
    float cold=pow(sat(-da),6.);
    float band=.5+.5*sin(817.*r+11.*height+3.*phi+t*1.32);
    vec3 vinyl=vec3(.035,.032,.055)+vec3(.108,.102,.124)*band;
    vinyl+=(vec3(.33,.23,.15)*tungsten+vec3(.089,.205,.24)*cold)*(.67+.35*band);
    vec3 oil=mix(vec3(.012,.028,.057),vec3(.106,.59,.643),sat(.5+v.y));
    oil*=.46+.52*sat(1.-v.x);
    oil+=vec3(1.,.886,.649)*(.79*bell(v.y+.22,.125)+.63*bell(v.x-.447,.081));
    oil+=vec3(.94,.194,.063)*bell(v.x+.31,.102)*(.66+.55*shimmer);
    float pool=smoothstep(.043,.33,swell);
    vinyl=mix(vinyl,oil,pool);
    vinyl+=.22*smoothstep(.45,.72,swell)*bell(v.y-.5,.09);
    add(r-.539,vinyl);
    add(abs(r-.533)-.0014,metal(da)*.51);
    add(r-.176,vec3(.034,.029,.025));
    add(abs(r-.165)-.002,vec3(.48,.39,.27));
    // The abstract paper seal rotates independently of the pickup.
    vec2 seal=rot(1.36*t)*q;
    float mark=length(seal-vec2(.02,.037));
    vec3 label=mix(vec3(.91,.218,.047),vec3(.95,.70,.35),mask(mark-.090));
    label=mix(label,vec3(.164,.064,.041),mask(abs(mark-.073)-.005));
    label*=.98+.068*sin(r*432.);
    add(r-.151,label);
    hub(q,.033);
    // Pitch lever set in a slotted bakelite page.
    vec2 m=p-vec2(.588,-.22);
    add(box(m,vec2(.074,.189)),vec3(.154,.121,.097));
    add(box(m,vec2(.064,.18)),vec3(.065,.053,.061));
    add(max(max(abs(m.x+.042)-.011,abs(fract(32.*m.y)-.5)*.035-.0012),abs(m.y)-.18),vec3(.838,.737,.537));
    add(box(m,vec2(.011,.164)),vec3(.019));
    vec2 lever=m-vec2(0.,.14-.37*(arm-.47));
    add(box(lever,vec2(.058,.026)),metal(lever.y*31.));
    add(box(lever,vec2(.051,.003)),vec3(.863,.103,.043));
    // Pivot, beam, cartridge and contact tip share one rigid pose.
    vec2 bar=rot(-arm)*(p-axis);
    float armShadow=box(bar-vec2(-.215,-.037),vec2(.365,.028));
    plate*=.56+.44*smoothstep(-.006,.023,armShadow);
    hub(p-axis,.128);
    add(box(bar+vec2(.19,0.),vec2(.362,.019)),metal(bar.y*42.));
    add(box(bar-vec2(.121,0.),vec2(.065,.054)),metal(bar.y*18.)*(.84+.12*cos(bar.x*398.)));
    hub(bar,.06);
    vec2 cart=bar+vec2(.492,.0);
    add(box(cart,vec2(.055,.037)),vec3(.038,.037,.043));
    add(box(cart,vec2(.051,.033)),vec3(.785,.135,.033)*(.95+3.*cart.y));
    add(box(cart+vec2(.02,0.),vec2(.026,.025)),metal(cart.y*33.));
    hub(cart-vec2(.027,0.),.013);
    add(length(p-needle)-.009,vec3(.981,.884,.61));
    color=vec4(clamp(plate*(1.-.38*dot(p,p))+.043*film,0.,1.),1.);
}
