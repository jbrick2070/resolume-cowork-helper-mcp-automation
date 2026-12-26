#version 410 core
// CANTILEVER / two transmissions of a turning wave on one shaft.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform sampler2D Image, Last;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

const float pitch=.023;
const float rad=.048;
const float firstBlade=-38.;
const float lastBlade=37.;
float sat(float t){return clamp(t,0.,1.);}
float sq(float x){return x*x;}

// Each hinge has a pitch address. The copper member follows its ivory
// partner's score 24 columns later, even across the end of the ring.
float history(int row,int shift){
    int x=int(floor(fract(SoundNow)*64.))+128-shift;
    float a=0.;
    for(int i=0;i<10;++i)
        a+=texelFetch(Sound,ivec2((x-i)%64,row),0).x;
    return sat(a*.1);
}
struct Arm {
    vec2 axis;
    float lengthY;
    float widthZ;
    float response;
};
Arm blade(float id){
    float b=mod(id,2.);
    float f=(id-b)/38.;
    float station=(id-b-firstBlade)/(lastBlade-firstBlade-1.);
    int lag=int(26.*station+b*24.+.5);
    float memory=history(int(31.*station+.5),lag);
    float t=Time-b*(1.4+.91*sin(Time*.197));
    // A much slower release unwinds the entire instrument. The rear
    // transmission reaches each turning point after the front one.
    float release=smoothstep(.31,.98,sin(.091*t-.95));
    float a=f*(5.13-4.66*release)+.41*t+(.87-.55*release)*sin(f*4.-.42*t)
            +.42*sin(f*6.5+.21*t);
    a+=b*3.14159+(.36+.075*cos(5.*f))*memory+(.017-.029*b)*Bass;
    float len=.337+.038*cos(f*4.+.41*t)+.033*memory;
    return Arm(vec2(cos(a),sin(a)),len,.032+.013*b,memory);
}

// A soft-box, an overhead strip and a dark horizon in the metalwork.
vec3 studio(vec3 r){
    vec3 c=mix(vec3(.54,.41,.34),vec3(.78,.84,.97),smoothstep(-.8,.95,r.y));
    c*=.18+.82*smoothstep(.035,.24,abs(r.y+.05));
    c+=vec3(1.2,1.,.92)*smoothstep(.84,.97,dot(r,vec3(-.62,.57,.536)));
    c+=vec3(.7,.84,1.)*smoothstep(.8,.86,r.x)*(1.-smoothstep(.1,.9,r.y));
    c+=vec3(.86,.72,.60)*exp(-100.*sq(r.y+.45));
    return c;
}
vec2 interval(vec3 o,vec3 d,vec3 h){
    vec3 idir=mix(vec3(-1.),vec3(1.),step(vec3(0.),d))/max(abs(d),vec3(.000001));
    vec3 nearFace=h*abs(idir)-o*idir;
    vec3 farFace=-h*abs(idir)-o*idir;
    return vec2(max(farFace.x,max(farFace.y,farFace.z)),min(nearFace.x,min(nearFace.y,nearFace.z)));
}
// A neighbouring vane eclipses a rectangular area light. Project the
// shadow receiver back to its plane, softening with separation.
float eclipse(float id,vec3 q){
    float shade=0.;
    for(int j=1;j<=3;j++){
        float other=id+float(j);
        if(other>lastBlade)break;
        Arm h=blade(other);
        float dx=float(j)*pitch-q.x;
        vec2 l=q.yz+dx*vec2(1.42,.72);
        vec2 m=vec2(dot(l,h.axis),abs(dot(l,vec2(-h.axis.y,h.axis.x))));
        float rim=max(m.y-h.widthZ,max(-m.x,m.x-h.lengthY));
        float hole=min(.44*h.widthZ-m.y,min(m.x-.10,h.lengthY-.05-m.x));
        float penumbra=dx*.6+.006;
        float mask=1.-smoothstep(-penumbra,penumbra,max(rim,hole));
        shade=max(shade,mask*exp(-5.*dx));
    }
    return shade;
}

vec3 scene(vec2 p,vec2 view){
    float cx=view.x,sx=view.y;
    vec3 eye=vec3(sx,0.,cx);
    vec3 c=mix(vec3(.35,.31,.26),vec3(1.,.97,.89),sat(.68+.65*p.y-.23*p.x));
    c*=1.-.30*exp(-sq((p.y+.17)*4.)-sq((p.x-.15)*1.5));
    // The camera at positive x sees a finite cylinder of possible blade
    // locations. Walk only the slabs in its chord, nearest first.
    float top=sqrt(max(.0,.42*.42-p.y*p.y));
    float hub=sqrt(max(0.,rad*rad-p.y*p.y));
    float first=min(lastBlade,floor((p.x+top*sx)/(cx*pitch)+.5));
    float last=max(firstBlade,ceil((p.x+(abs(p.y)<rad?hub:-top)*sx)/(cx*pitch)-.5));
    if(abs(p.y)<rad){
        float x=(p.x+sx*hub)/cx;
        vec3 n=vec3(0.,p.y,hub)/rad;
        float f=abs(fract(x/pitch+.5)-.5);
        vec3 collar=mix(vec3(.23,.21,.22),vec3(.89,.67,.38),smoothstep(.28,.36,f));
        c=studio(reflect(-eye,n))*collar*(1.-.84*smoothstep(.41,.47,f));
    }
    for(int j=0;j<32;++j){
        float id=first-float(j);
        if(id<last)break;
        float x=id*pitch;
        float z=(x*cx-p.x)/sx;
        float odd=mod(id,2.);
        Arm h=blade(id);
        vec2 arm=h.axis;
        vec2 edge=vec2(-arm.y,arm.x);
        float len=h.lengthY;
        float wide=h.widthZ;
        // Ray parameter is the local x offset from the hinge.
        vec3 halfBox=vec3(pitch*.351,len*.5,wide);
        vec3 o=vec3(0.,dot(vec2(p.y,z),arm)-len*.5,dot(vec2(p.y,z),edge));
        vec3 d=vec3(1.,cx/sx*arm.y,cx/sx*edge.y);
        vec2 cut=interval(o,d,halfBox);
        float front=cut.y,back=cut.x;
        back=max(back,abs(p.y)<rad?(hub-z)*sx/cx:-1.);
        if(front<back)continue;
        // The tuned opening is a second prism subtracted from the first.
        float endStop=.047+.041*h.response+.005*Mids;
        vec3 bore=vec3(.03,.5*(len-.10-endStop),wide*.50);
        vec3 origin=o-vec3(0.,.5*(.10-endStop),0.);
        vec2 slot=interval(origin,d,bore);
        // A brass shuttle measures disagreement. When the two returns
        // coincide, both shuttles come back to the window's midpoint.
        float error=0.;
        vec3 marker=vec3(.005,.009+.002*Mids,bore.z+.001);
        vec3 mo=origin;
        bool inner=slot.x<front && slot.y>front;
        bool shuttle=false;
        if(inner){
            error=h.response-blade(id+1.-2.*odd).response;
            mo.y-=error*bore.y*.76;
            vec2 slider=interval(mo,d,marker);
            front=slot.x;
            shuttle=slider.y>front && slider.y>=max(back,slider.x);
            if(shuttle)front=slider.y;
        }
        if(front<back)continue;
        vec3 q=o+d*front;
        vec3 gap=max(halfBox-abs(q),vec3(0.));
        vec3 innerGap=abs(origin+d*front)-bore;
        vec3 normal=sign(q)*max(1.-gap/.0023,vec3(0.));
        if(max(innerGap.y,innerGap.z)<.0023)
            normal-=sign(origin+d*front)*max(1.-abs(innerGap)/.0023,vec3(0.));
        if(shuttle){
            vec3 u=mo+d*front;
            normal=sign(u)*max(1.-(marker-abs(u))/.0015,vec3(0.));
        }
        vec3 nl=normal*inversesqrt(max(dot(normal,normal),1e-8));
        vec3 n=vec3(nl.x,arm*nl.y+edge*nl.z);
        float reach=q.y+len*.5;
        vec3 local=vec3(front,p.y,z+front*cx/sx);
        float shade=eclipse(id,local);
        float ao=smoothstep(.045,len,reach);
        vec3 reflection=studio(reflect(-eye+.14*local,n));
        float light=.5+.5*dot(n,vec3(.54,.78,.32));
        vec3 ivory=vec3(1.,.976,.91)*(.33+.59*light)+.24*reflection;
        vec3 copper=vec3(1.,.39,.15)*(.12+.30*light+.90*reflection);
        vec3 surface=mix(ivory,copper,odd);
        // Gilt indexing band, dark pins and a small pilot at the moving stop.
        float u=len-reach;
        float brass=1.-smoothstep(.0026,.0033,abs(u-.015));
        brass+=1.-smoothstep(.00065,.00115,abs(u-.021));
        vec2 pin=vec2(u-.031,abs(q.z)-.53*wide);
        float r=length(pin);
        vec3 gold=vec3(.98,.74,.45)*(.25+.87*reflection);
        surface=mix(surface,gold,brass);
        surface=mix(surface,vec3(.08,.06,.035),1.-smoothstep(.0045,.005,r));
        surface=mix(surface,gold*(1.+pin.x*125.),1.-smoothstep(.0025,.0032,r));
        surface*=mix(.45,1.,ao)*(1.-.55*shade);
        if(inner)surface*=.61;
        if(shuttle){
            vec3 v=mo+d*front;
            float pilot=exp(-sq(v.y*280.))*(1.-smoothstep(.30,.45,abs(v.z)/wide));
            surface=gold*.56+mix(vec3(.25,.77,1.),vec3(1.,.54,.12),odd)*pilot*(.54+abs(error)+.55*Highs);
        }
        return surface;
    }
    return c;
}

void main(){
    float roll=.13+.075*sin(Time*.18)-.28*smoothstep(.29,.99,sin(.091*Time-.95));
    mat2 turn=mat2(cos(roll),-sin(roll),sin(roll),cos(roll));
    float yaw=.54+.11*sin(.26*Time);
    vec2 view=vec2(cos(yaw),sin(yaw));
    vec2 p=(uv-.5)*Size;
    vec3 sum=vec3(0.);
    float frameHeight=1.+.21*smoothstep(.05,.25,abs(roll));
    for(int j=0;j<3;j++){
        vec2 tap=vec2(.38,.13);
        if(j==1)tap=vec2(-.30,.27);
        if(j==2)tap=vec2(-.08,-.40);
        sum+=scene(frameHeight*turn*(p+tap)/Size.y,view);
    }
    color=vec4(clamp(sum/3.,0.,1.),1.);
}
