#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
out vec4 color;
uniform float Time, Bass, Mids, Highs;
uniform vec2 Size;
uniform sampler2D Sound;
uniform float SoundNow;

const float tau=6.283185307;
const float pi=3.141592654;
float bass,mid,treble;
int latest;
float sq(float x){return x*x;}
float sat(float x){return clamp(x,0.,1.);}
float g(float x,float w){return exp2(-sq(x/w));}
float hash(vec2 v){
    vec3 n=fract(v.xyx*vec3(.3267,.1269,.1738));
    n+=dot(n,n.yzx+17.32);
    return fract((n.x+n.z)*n.y);
}
float notes(int pitch,int lag){
    int x=latest-lag+128;
    float a=0.;
    for(int i=0;i<7;i++)a+=texelFetch(Sound,ivec2((x-i)%64,pitch),0).r;
    return sat(a/7.);
}
void tune(){
    latest=int(SoundNow<1.?floor(fract(SoundNow)*64.):mod(floor(SoundNow),64.));
    bass=.78*notes(3,0)+.22*Bass;
    mid=.81*notes(14,3)+.19*Mids;
    treble=.77*notes(26,6)+.23*Highs;
}

// IRON INTERLACE  /  4 Shapes and curves + 5 Bend the space.
// Three offset cranks share a drive and an indexed strip. Each revolution
// advances the strip three steps, with a dwell at the bottom of each stroke.
const vec3 ink=vec3(.026,.022,.068), shadow=vec3(.138,.034,.093);
const vec3 rust=vec3(.688,.172,.081), gold=vec3(1.,.654,.201);
const vec3 cream=vec3(1.,.91,.64), aqua=vec3(.23,1.,.868);
const vec3 lake=vec3(.045,.347,.427);
const float cell=16./27.;
const float stepSize=cell*.25;
float px;
float fill(float d){return 1.-smoothstep(-px,px,d);}
float band(float d,float w){return fill(abs(d)-w);}
float box(vec2 p,vec2 b){vec2 v=abs(p)-b;return max(v.x,v.y);}
float cycle(float a,float d){return d*(fract(a/d+.5)-.5);}
float segment(vec2 p,vec2 a,vec2 b){
    vec2 e=b-a;
    return length(p-a-e*sat(dot(e,p-a)/dot(e,e)));
}
vec3 bronze(float d){
    return mix(mix(shadow,rust,smoothstep(-.93,.45,d)),gold,
        .77*g(d+.39,.23)+.61*g(d-.66,.12))+cream*.49*g(d+.42,.045);
}
vec3 bearing(vec3 c,vec2 p,float r){
    vec2 q=p/r;
    float d=length(q);
    if(d>1.2) return c;
    float proj=dot(q,vec2(-.64,.77));
    float f=atan(q.y,q.x+.00001);
    float edge=d*cos(cycle(f,pi/3.))-.465;
    c=mix(c,ink,fill((d-1.06)*r));
    vec3 ring=mix(rust,gold,.5+.45*proj);
    c=mix(c,ring,fill((d-.95)*r));
    c+=cream*.49*band((d-.863)*r,.001);
    c=mix(c,ink,fill((d-.66)*r));
    c=mix(c,mix(lake,aqua,.63+.44*proj),fill(r*edge));
    c+=cream*.5*band((edge+.085)*r,.0009);
    c=mix(c,ink,fill((d-.213)*r));
    return c;
}
vec3 strip(vec3 c,vec2 p,float t){
    float y=p.y+.373;
    if(abs(y)>.074) return c;
    float f=floor(t)+smoothstep(.169,.831,fract(t));
    float x=p.x/stepSize-f;
    float idx=floor(x+.5);
    vec2 q=vec2((x-idx)*stepSize,y);
    float w=abs(y)-.062;
    c=mix(c,ink,fill(w-.009));
    c=mix(c,vec3(.644,.346,.156)+cream*(.28+.25*p.y),fill(w));
    c+=gold*.29*band(abs(y)-.041,.0016);
    c+=gold*.24*band(abs(y)-.059,.001);
    c*=1.-.74*fill(box(vec2(cycle(p.x-stepSize*f,stepSize/4.),abs(y)-.05),vec2(.01,.005)));
    // An empty cell waits until its particular die has reached bottom dead centre.
    float die=mod(1.-idx,3.)-1.;
    float elapsed=t-(4.*die-idx);
    if(elapsed<0.) return c;
    float theta=atan(q.y,q.x+.00001);
    float r=length(q);
    float sigil;
    if(die<-.5) sigil=r*cos(cycle(theta,pi/3.))-.026;
    else if(die<.5) sigil=r-.023-.006*cos(8.*theta);
    else sigil=box(q,vec2(.024));
    float d=min(r-.009,abs(sigil)-.0032);
    c=mix(c,ink,fill(d));
    c+=cream*.79*band(d-.002,.0011);
    c+=gold*.36*g(r-.029,.013)*g(elapsed,.36);
    return c;
}
vec3 flywheel(vec3 c,vec2 p,float phase,float audio){
    float r=length(p);
    float a=atan(p.y,p.x+.000001);
    float b=a-phase;
    float l=.5+.42*sin(a-.76);
    // The outer dial is fixed. Only the inner escapement turns.
    float marks=cycle(a,tau/90.)*.257;
    float line=.002+.005*pow(.5+.5*cos(a*18.),5.);
    c+=aqua*(.31+.25*audio)*band(marks,.0014)*band(r-.261,line);
    c+=lake*band(r-.252,.0013);
    c+=aqua*.32*band(r-.273,.0008);
    if(r>.257) return c;
    c*=.5+.42*smoothstep(.22,.257,r);
    c+=lake*(.38+.59*audio)*g(r-.133,.061);
    float h=cycle(b,pi/3.);
    vec2 radial=r*vec2(cos(h),sin(h));
    float spoke=abs(radial.y)-.010-.125*(.197-r);
    float web=abs(radial.y)-.005-.052*(.197-r);
    c=mix(c,ink,fill(spoke-.004));
    c=mix(c,mix(rust,gold,l),fill(spoke));
    c=mix(c,mix(shadow,rust,.8*l),fill(web));
    c+=cream*.5*band(spoke+.002,.0012);
    c+=gold*.33*band(r-.168,.002);
    c+=aqua*.45*band(r-.095,.0011);
    // A dark counterweight swings opposite each crank pin.
    float weight=max(abs(r-.155)-.046,abs(cycle(b-.5*pi,tau))*.15-.084);
    c=mix(c,shadow+lake*.39,fill(weight));
    c+=gold*.73*band(weight,.002);
    c+=cream*.28*band(weight+.009,.001);
    float teeth=cycle(b,pi/25.)*.241;
    float outer=.234+.012*band(teeth,.008);
    c=mix(c,ink,fill(max(.187-r,r-outer-.003)));
    c=mix(c,mix(rust,cream,l*.98),fill(max(.192-r,r-outer)));
    c=mix(c,mix(shadow,rust,.35+.5*l),band(r-.213,.014));
    c+=cream*.65*band(r-.219,.0012);
    c+=gold*.48*band(r-.205,.0012);
    float screw=length(vec2(cycle(b,tau/24.)*.213,r-.212));
    c=mix(c,ink,fill(screw-.0063));
    c+=cream*.74*fill(screw-.0035);
    c+=aqua*.64*g(r-.188,.0027);
    return bearing(c,p,.054);
}

vec3 drive(vec3 c,vec2 p,float phase,float audio){
    vec2 center=vec2(0.,.202);
    const float radius=.129;
    const float rod=.313;
    vec2 pin=center+radius*vec2(sin(phase),-cos(phase));
    vec2 slider=vec2(0.,pin.y-sqrt(rod*rod-sq(pin.x)));
    vec2 q=p-slider;
    float piston=box(q-vec2(0.,-.039),vec2(.049,.029));
    float shoe=box(q-vec2(0.,-.062),vec2(.067,.009));
    c=mix(c,ink,fill(min(piston,shoe)-.003));
    c=mix(c,bronze(q.x/.049),fill(piston));
    c+=cream*.67*band(piston+.005,.0014);
    c=mix(c,mix(rust,gold,audio),fill(shoe));
    c+=gold*.69*band(shoe,.0016);
    float link=segment(p,pin,slider);
    float bevel=segment(p+vec2(.006,-.003),pin,slider);
    c=mix(c,ink,fill(link-.023));
    c=mix(c,mix(rust,cream,.54),fill(link-.018));
    c=mix(c,mix(shadow,rust,smoothstep(.0,.012,bevel)),fill(link-.011));
    c+=cream*.82*band(bevel-.011,.0012);
    c=bearing(c,p-pin,.039);
    c=bearing(c,p-slider,.037);
    // Short-lived jets of sparks mark contact and the die's release.
    float age=mod(phase,tau);
    if(age<1.57&&p.y<-.04){
        float side=sign(p.x);
        float pop=0.;
        for(int i=0;i<10;i++){
            float j=float(i);
            float a=hash(vec2(j,side));
            float v=hash(vec2(side,j*1.03));
            vec2 u=vec2(.073+.142*v,.145+.34*a)*(.85+.31*audio);
            vec2 h=vec2(abs(p.x)-.029,p.y+.311)-age*u;
            h.y+=.373*age*age;
            float size=.0014+.0029*v;
            pop+=g(length(h),size)+.22*g(length(h),.012);
        }
        c+=mix(gold,cream,.71)*pop*(1.-smoothstep(.43,1.06,age));
        c+=gold*g(length(vec2(abs(p.x)-.057,p.y+.31)),.04)*g(age,.182);
    }
    return c;
}
vec3 stage(vec2 p,float t){
    float i=floor(p.x/cell+.5);
    vec2 q=p-vec2(cell*i,0.);
    float phase=tau*(t+i)/3.;
    float hit=.5+.5*cos(phase);
    float audio=notes(int(13.+9.*i),int(18.+12.*i));
    vec3 c=ink+lake*(.06+.25*g(q.x,.134));
    float ax=abs(q.x);
    c+=lake*.47*band(cycle(q.y,.041),.00065);
    c+=lake*.41*band(cycle(q.x,.041),.00065);
    // Steam pipes rise through the wall. A bank of glass tubes reads
    // the spectrum at successively older positions in the circular buffer.
    float pipe=ax-.262;
    c=mix(c,bronze(pipe/.013)*.77,band(pipe,.013));
    float trim=box(vec2(pipe,cycle(q.y-.015,.112)),vec2(.021,.009));
    c=mix(c,rust,fill(trim));
    c+=gold*.53*band(trim,.0015);
    float depth=box(vec2(ax-.179,q.y+.182),vec2(.047,.106));
    c=mix(c,ink,fill(depth));
    c+=lake*band(depth,.002);
    if(depth<0.){
        float k=floor((q.y+.285)*64.);
        float h=notes(int(clamp(13.+8.*i+sign(q.x)*3.,0.,30.)),int(clamp(3.*k,0.,50.)));
        float bar=box(vec2(ax-.179,cycle(q.y+.277,1./64.)),vec2(.011+.029*h,.0035));
        c+=mix(aqua,gold,hit)*fill(bar)*(.52+.34*h);
    }
    float rail=box(vec2(ax-.089,q.y+.155),vec2(.012,.15));
    c=mix(c,bronze((ax-.089)/.012),fill(rail));
    c+=gold*.41*band(rail,.0014);
    float slot=box(vec2(q.x,q.y+.17),vec2(.073,.126));
    c=mix(c,ink+lake*.24,fill(slot));
    c+=aqua*.39*band(slot,.0015);
    c+=lake*band(cycle(q.y,.011),.0011)*band(ax-.061,.006)*fill(slot);
    c+=gold*.58*band(abs(q.y)-.466,.002);
    c+=lake*.62*band(abs(q.y)-.474,.0011);
    c=flywheel(c,q-vec2(0.,.202),phase,audio);
    c=strip(c,p,t);
    c=drive(c,q,phase,audio);
    return c;
}
void main(){
    tune();
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    px=.92/Size.y;
    // The field that loses lock travels upward. Within it one comb of
    // lines holds an older picture while the other keeps broadcasting.
    float line=floor(gl_FragCoord.y);
    float comb=mod(line,2.);
    float seam=cycle(p.y-.153*Time,1.18);
    float gate=g(seam,.036+.012*mid);
    float old=comb*gate*(.124+.087*mid);
    float jitter=hash(vec2(line,floor(Time*13.)))-.5;
    float slip=gate*((.021+.048*treble)*sin(71.*seam)+jitter*.031);
    p.x+=slip;
    p.y+=.007*gate*comb;
    float t=.779*Time+.118*sin(.574*Time)+.018*bass;
    vec3 c=stage(p,t-old);
    c=mix(c,vec3(c.r*.29,c.g,c.b+.13)+aqua*.18,gate*.52);
    c+=vec3(.69,.17,.32)*g(seam,.0019)*(.27+.66*treble);
    c*=.959+.041*cos(2.78*gl_FragCoord.y);
    c*=1.-.35*dot(uv-.5,uv-.5);
    c+=.045*(hash(gl_FragCoord.xy)-.5);
    color=vec4(clamp(c,0.,1.),1.);
}
