#version 410 core
// Drawn for this plugin by Codex (GPT-6.3 Astra) after docs/SHADER_RECIPES.md.
// Set to 1 for a foreground object. The eyes flank it and watch one another.
#ifndef PAIRED
#define PAIRED 0
#endif
in vec2 uv;
uniform float Time;
uniform sampler2D Past;   // the picture before this one: the pupil shows it
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

int head(){return int(SoundNow<1. ? floor(64.*fract(SoundNow)) : mod(floor(SoundNow),64.));}
float tap(int row, int age) {
    return clamp(texelFetch(Sound,ivec2((head()-age+128)%64,row),0).r,0.,1.);
}
float band(int row,int age) {
    float sum=0.;
    for(int i=0;i<8;i++) sum+=tap(row,age+i);
    return sum*.125;
}
const float TAU=6.283185307;
float sat(float x){return clamp(x,0.,1.);}
float sq(float x){return x*x;}
float bell(float x,float w){return exp2(-sq(x/w));}
float hair(float x,float w){return exp2(-abs(x)/w);}
float hash(vec2 a){
    vec3 z=fract(a.xyy*vec3(.11657,.31729,.27571));
    z+=dot(z,z.yzx+21.37);
    return fract((z.y+z.z)*z.x);
}
float value(vec2 p){
    vec2 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
               mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}

// WHO BLINKS FIRST  /  the spectator becomes the return monitor.
// 4 Shapes and curves + 12 Feedback. Black 1x1 samplers are a valid first frame.
// With no history, two younger/delayed drawings stand in for the return feed.
const vec3 night=vec3(.013,.018,.062), gold=vec3(1.,.685,.247);
const vec3 milk=vec3(1.,.929,.743), blue=vec3(.167,.58,.735);
const vec3 clay=vec3(.85,.241,.135);
float px,lo,md,hi;
float stroke(float d,float r){return 1.-smoothstep(r-px,r+px,d);}
float closeLid(float t,float delay){
    float u=mod(t+delay,15.);
    return smoothstep(9.12,9.93,u)*(1.-smoothstep(10.04,11.14,u));
}
// The delayed spectator sometimes initiates the blink.
vec2 visitor(){return vec2(0.);}
float gaze(float t){return .089*sin(.631*t)+.043*tanh(4.2*sin(.84*t-.4));}
vec2 limit(vec2 p,float closure){
    float x=p.x/.759;
    float f=pow(max(0.,1.-x*x),.82);
    float bottom=-f*(.263-.047*x)+.034*x+.016*sin(4.*x);
    float top=bottom+f*(.616+.055*sin(x*2.7))*(1.-.992*closure);
    return vec2(top,bottom+.035*f*closure);
}
vec3 face(vec2 p,vec2 lid,float close,float roll) {
    float above=p.y-lid.x, below=lid.y-p.y;
    float d=max(above,below);
    float side=above>below?1.:-1.;
    float x=p.x;
    float skin=value(p*vec2(12.,27.)+.3*roll);
    float engraving=sin(518.*d+1.58*sin(14.*x+30.*p.y)+12.*skin);
    float cheek=.44+.31*skin-.15*x+.17*sin(16.*d+.73*x);
    float hatch=smoothstep(-.65,.56,engraving);
    vec3 tissue=mix(vec3(.019,.026,.085),vec3(.07,.218,.307),cheek);
    tissue+=vec3(.128,.267,.346)*(.16+.84*hatch)*(.26+.39*skin);
    // A second family of burin marks crosses the contours of the lids.
    float stripe=smoothstep(.15,.72,sin(p.x*273.-p.y*391.+4.*skin));
    tissue*=.75+.25*stripe;
    float crease=abs(d-(.078+.043*sin(5.*p.x+side)+.07*close));
    tissue=mix(tissue,night,.86*hair(crease,.011));
    tissue+=blue*.27*hair(crease-.011,.004);
    tissue+=vec3(.86,.43,.23)*(.43*hair(d-.012,.022)+.17*hair(d-.057,.017));
    tissue+=gold*.55*hair(d-.018,.002);
    tissue+=milk*.65*hair(d-.004,.0019);
    // Roots lie on an arc. The engraved upper and lower lashes fan out.
    float R=max(0.,d);
    float u=x/(1.+1.13*R)+side*(R*R*1.46-.034*R);
    float j=u*(side>0.?29.:37.)+.35*sin(9.*u);
    float index=floor(j+.5);
    float k=hash(vec2(index+17.,side));
    float lg=(.068+.138*k)*(.56+.44*side*.71)*(.8+.35*abs(x));
    float s=sat(R/lg);
    float lash=(fract(j+.5)-.5)*.032+.005*sin(s*4.+11.*k);
    float mask=(1.-smoothstep(.7,.97,s))*(1.-smoothstep(.68,.81,abs(u)));
    float enamel=stroke(abs(lash),.0046*(1.-s))*mask;
    tissue=mix(tissue,night*.41,enamel);
    tissue+=gold*.36*hair(lash-.005,.0013)*mask;
    tissue*=1.-.77*smoothstep(.42,.95,abs(x));
    tissue=mix(tissue,night+.04*blue*hatch,smoothstep(.755,.845,abs(x)));
    return tissue;
}
// Fine vessels bifurcate towards the limbus.
float vessel(vec2 p){
    float v=(.764-abs(p.x));
    float arm=p.y*17.+1.12*sin(8.*v+3.*p.y)+.24*sin(33.*v)+.071*sin(119.*v);
    float k=hash(vec2(floor(arm),sign(p.x)));
    float u=fract(arm)-.5;
    float split=abs(u)-.35*smoothstep(.09+k*.12,.365,v);
    return (.7*hair(u,.036)+.53*hair(split,.015))*smoothstep(.2,.68,abs(p.x));
}
vec3 diaphragm(vec2 q,float r,float h,float t,float low,float mid,float high) {
    float a=atan(q.y,q.x+1.e-7);
    float u=a/TAU+.5;
    float f=(r-h)/max(.01,.302-h);
    // Eight enamel diaphragm blades inside a copper retaining ring.
    float b=u*8.+.54*f+.14*sin(.39*t)+low*.096;
    float lock=fract(b);
    float groove=hair(lock,.024)+hair(1.-lock,.033);
    vec3 shutter=mix(vec3(.031,.058,.11),vec3(.14,.26,.31),lock);
    shutter*=1.-.88*groove;
    shutter+=milk*.48*hair(lock-.048,.014);
    shutter+=gold*.42*hair(r-h-.009,.003);
    // Fibres stream radially but kink around a broken collarette.
    vec2 radial=q/max(r,.0005);
    float tissue=value(radial*20.+.3*f);
    float curl=a+.021*sin(22.*a+7.*f)+.013*sin(36.*a-2.*f)+.064*f*f;
    float z=.47+.32*sin(93.*curl+1.4*cos(18.*a-7.*f))+.21*sin(162.*curl+f*6.);
    float vein=.5+.5*cos(231.*curl+.5*sin(73.*a));
    float fold=.45+.093*sin(12.*a+f)+.104*sin(7.*a-.3)+.054*sin(34.*a);
    float rr=bell(f-fold,.113);
    int row=clamp(int(2.+27.*(.5+.5*radial.y)),1,29);
    float e=band(row,int(21.+19.*radial.x));
    float well=.39*tissue+.34*z+.16*vein+.44*rr;
    vec3 shade=mix(vec3(.176,.039,.034),vec3(.89,.301,.076),well);
    shade+=gold*(.62*z+.39*vein)*(.44+.68*e)*(.31+.85*rr);
    shade+=milk*sq(sq(vein))*rr*(.28+.41*high);
    shade=mix(shade,blue*(.32+.51*well)+gold*.13*z,smoothstep(.61,.98,f)*.92);
    shade*=.68+.32*bell(f-.52,.22);
    shade+=gold*.54*hair(f-fold,.015);
    shade=mix(shutter,shade,smoothstep(.12,.217+.078*tissue,f));
    // Split rings, index notches and a travelling phosphor witness.
    float tick=fract(u*132.+.5)-.5;
    float stepMark=stroke(abs(tick),.129)*bell(r-.282,.006+.008*step(.76,fract(u*11.+.25)));
    shade+=milk*(.49+.14*mid)*stepMark;
    shade+=blue*.63*hair(r-.294,.0021)+gold*.64*hair(r-.274,.0013);
    shade+=clay*.29*hair(r-h,.003);
    float marker=pow(max(0.,cos(a-.86*t)),29.);
    shade+=gold*(.65+.31*mid)*marker*bell(r-.282,.012);
    return shade;
}
// Return the location of the monitor within this eye. Its glass carries
// both a procedural delayed gaze and the optional camera/feedback ports.
vec3 portrait(vec2 p,float t,int depth,out vec2 screen,out float visible){
    float D=float(depth);
    float low=depth==0?lo:band(4,20*depth);
    float mid=depth==0?md:band(15,20*depth);
    float high=depth==0?hi:band(26,20*depth);
    float close=closeLid(t,2.16*D);
    vec2 lid=limit(p,close);
    float border=max(max(p.y-lid.x,lid.y-p.y),abs(p.x)-.758);
    vec2 pivot=vec2(gaze(t)+.052*mid*sin(.76*t),.027+.037*sin(.95*t+1.7));
    if(depth==0) pivot+=visitor();
    vec2 q=p-pivot;
    float r=length(q);
    float h=.133+.014*sin(.84*t)+.041*low;
    screen=q/(h*1.075);
    float glass=length(pow(abs(screen)*vec2(1.,1.6),vec2(5.)));
    float frame=pow(max(.00001,glass),.2);
    visible=stroke(border,-.004)*stroke(r,h)*stroke(frame,1.-px/h);
    vec3 c=face(p,lid,close,t);
    if(border<.022){
        float shade=sat(.58+.42*bell(p.y+.086,.244)-.54*abs(p.x));
        vec3 sclera=mix(vec3(.21,.072,.095),milk,shade);
        sclera-=vec3(.12,.31,.21)*vessel(p);
        sclera*=.47+.49*smoothstep(.0,.14,-border);
        sclera+=vec3(.15,.045,.017)*value(p*vec2(19.,39.));
        sclera*=1.-.57*bell(r-.291,.047);
        float contour=.5+.5*sin(442.*(p.y+.06*sin(6.*p.x))+sin(p.x*26.));
        sclera*=.84+.16*contour;
        vec3 lens=night;
        if(r<.312 && r>h-.006)
            lens=diaphragm(q,r,h,t,low,mid,high);
        lens=mix(night,lens,stroke(r,.297)*smoothstep(h-px,h+px,r));
        lens+=gold*.9*hair(r-h,.0014);
        lens+=blue*.73*hair(r-.303,.0025);
        lens+=milk*.64*hair(frame-1.,.027)*stroke(r,h+.002);
        vec3 eye=mix(sclera,lens,stroke(r,.31));
        eye*=.51+.49*smoothstep(.0,.124,lid.x-p.y);
        eye+=gold*.61*hair(border+.006,.003);
        c=mix(c,eye,stroke(border,0.));
        c+=milk*.76*hair(p.y-lid.y-.011,.0025)*stroke(border,-.005);
        // The reflection stays on the cornea as the iris turns under it.
        vec2 g=(p-.49*pivot-vec2(-.133,.159))*vec2(1.,1.4);
        g.y+=.27*g.x;
        float win=stroke(abs(g.x),.05)*stroke(abs(g.y),.021)*step(.004,abs(g.x));
        c+=vec3(.9,.967,1.)*(win*.55+.41*bell(length(g),.074)+
               .83*bell(length(g-vec2(.079,.016)),.013))*stroke(border,-.024);
    }
    return c;
}
void main(){
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    float time=Time;
    float side=sign(p.x);
    px=.82/Size.y;
#if PAIRED
    time-=.71*step(0.,p.x);
    p.x=abs(p.x)-.483;
    p/=.555;
    px/=.555;
#endif
    p=mat2(.997,-.077,.077,.997)*p;
    lo=.13*Bass+.87*band(3,0);
    md=.19*Mids+.81*band(14,2);
    hi=.21*Highs+.79*band(27,1);
    vec2 q;
    float inside;
    vec3 c=portrait(p,time,0,q,inside);
    if(inside>0.){
        vec2 q1;
        float pass;
        px*=5.6;
        vec3 delayed=portrait(q,time-.62,1,q1,pass);
        if(pass>0.){
            px*=4.;
            vec2 q2;
            float child;
            delayed=mix(delayed,portrait(q1,time-1.35,2,q2,child),pass);
        }
        vec2 uv1=clamp(.5+q*vec2(.5,.8),0.,1.);
        vec3 feed=delayed;
        if(textureSize(Past,0).x>1){
            vec2 returnUV=uv1;
#if PAIRED
            returnUV=vec2(.5-.2717*side,.5)+(uv1-.5)*vec2(-side*.555,.555);
#endif
            vec3 history=textureLod(Past,returnUV,0.).rgb;
            feed=mix(delayed,history,.48);
        }
        vec3 tint=vec3(.24,.87,1.)*(.12+dot(feed,vec3(.34,.57,.09)));
        feed=mix(feed,tint,.56)*(.84+.16*cos(204.*q.y));
        c=mix(c,feed,inside);
    }
#if PAIRED
    c=mix(night,c,smoothstep(.0,.051,abs(uv.x-.5)));
#endif
    c+=vec3(.07,.098,.114)*(hash(floor(uv*Size))-.5);
    c*=1.-.66*dot(uv-.5,uv-.5);
    color=vec4(clamp(c,0.,1.),1.);
}
