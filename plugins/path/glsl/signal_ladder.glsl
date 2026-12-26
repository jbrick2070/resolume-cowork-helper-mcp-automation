#version 410 core
// Drawn for this plugin by Codex (GPT-6.3 Astra) after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

const float turn = 6.28318530718;
float px;
float ink(float d){ return 1.-smoothstep(-.8*px,.8*px,d); }
float box(vec2 q,vec2 halfSize,float r){
    vec2 v=abs(q)-halfSize+r;
    return length(max(v,0.))+min(0.,max(v.x,v.y))-r;
}
float stroke(vec2 q,vec2 a,vec2 b){
    vec2 v=b-a;
    return length(q-a-v*clamp(dot(q-a,v)/dot(v,v),0.,1.));
}
float grain(vec2 q){
    uvec2 s=uvec2(ivec2(floor(q)));
    uint k=(s.x*73856093u)^(s.y*19349663u);
    k=(k^(k>>13))*2654435769u;
    return float((k^(k>>17))&1023u)/1023.-.5;
}
// Interpolate in age, including the physical seam of the history texture.
float history(float age,int band){
    float a=clamp(age,0.,63.);
    int x=int(floor(fract(SoundNow)*64.))-int(floor(a));
    float l=texelFetch(Sound,ivec2(x&63,band),0).r;
    float r=texelFetch(Sound,ivec2((x-1)&63,band),0).r;
    return clamp(mix(l,r,fract(a)),0.,1.);
}

// 08  Rungs  /  #4 Shapes and curves + #5 Bend the space (mirrored pairs).
// Four differential low-pass sections, rotated so current signals read
// from left to right. B1..B4 denote the four external bias taps. The
// upper and lower symbols with the same name are the same electrical net.
const vec3 navy=vec3(.03,.091,.19),cream=vec3(1.,.954,.804);
const vec3 oxide=vec3(.89,.196,.079), blue=vec3(.011,.34,.72);
vec3 paper;
vec2 p;
void lay(vec3 c,float d){paper=mix(paper,c,ink(d));}
float rule(float a,float b){return abs(a-b*round(a/b));}
void net(float d,float span,vec3 c){
    float z=abs(fract((span-262.*Time)/364.+.53)-.5);
    float seed=1.-smoothstep(.025,.24,z);
    lay(navy,d-7.);
    lay(mix(c,cream,seed*seed),d-4.5);
    lay(navy,d-1.8+3.*seed);
    lay(navy,length(vec2(d,z*230.))-10.);
    lay(cream,length(vec2(d,z*230.))-6.);
}
void pin(vec2 q,vec3 c){
    float r=length(q);
    lay(navy,r-19.);lay(c,r-13.);lay(cream,r-8.);
}
// Heavy, individually drawn net labels.
void bias(vec2 pos,int n){
    vec2 q=p-pos;
    if(max(abs(q.x),abs(q.y))>85.)return;
    float tag=box(q,vec2(69,44),10.);
    lay(navy,tag);
    vec2 v=q+vec2(24,0);
    float d=min(stroke(v,vec2(-14,-22),vec2(-14,22)),
                abs(box(vec2(v.x,abs(v.y)-11.),vec2(14,11),9.5)));
    d=min(d,stroke(vec2(v.x,abs(v.y)),vec2(-14,22),vec2(2,22)));
    d=min(d,stroke(v,vec2(-14,0),vec2(0,0)));
    v=q-vec2(24,0);
    if(n==1){
        d=min(d,stroke(v,vec2(1,-22),vec2(1,22)));
        d=min(d,stroke(v,vec2(-9,-15),vec2(1,-22)));
        d=min(d,stroke(v,vec2(-11,22),vec2(13,22)));
    }else if(n==2){
        d=min(d,abs(length(v+vec2(0,9))-13.)+max(0.,v.y+9.));
        d=min(d,stroke(v,vec2(13,-9),vec2(-14,22)));
        d=min(d,stroke(v,vec2(-14,22),vec2(15,22)));
    }else if(n==3){
        d=min(d,abs(length(vec2(max(v.x,0.),abs(v.y)-11.))-11.)+max(0.,-v.x));
        d=min(d,stroke(vec2(v.x,abs(v.y)),vec2(-13,22),vec2(0,22)));
        d=min(d,stroke(v,vec2(-5,0),vec2(0,0)));
    }else{
        d=min(d,stroke(v,vec2(9,-21),vec2(9,22)));
        d=min(d,stroke(v,vec2(-16,5),vec2(15,5)));
        d=min(d,stroke(v,vec2(-16,5),vec2(1,-22)));
    }
    lay(cream,d-5.6);
}
void pairAt(float x,int index){
    vec2 q=vec2(p.x-x,208.-abs(p.y-540.));
    bool upper=p.y<540.;
    vec3 c=upper?oxide:blue;
    float r=length(q+vec2(0,13));
    // Emitter on left, collector on right, base facing the bias tap.
    float base=stroke(q,vec2(-62,-53),vec2(62,-53));
    float stem=stroke(q,vec2(0,-204),vec2(0,-53));
    lay(navy,stem-5.);
    lay(navy,base-9.);
    float branch=stroke(vec2(abs(q.x),q.y),vec2(32,-53),vec2(100,0));
    net(branch,p.x,c);
    // Filled outward arrow on the emitter diagonal.
    vec2 v=q-vec2(-81,-14.81);
    vec2 u=vec2(dot(v,vec2(-.789,.615)),dot(v,vec2(.615,.789)));
    float tip=max(-u.x-19.,abs(u.y)+.49*u.x-11.);
    lay(navy,tip-2.);
    lay(c,tip+3.);
    lay(navy,abs(r-110.)-3.);
    bias(vec2(x,upper?96.:984.),index+1);
    // Current travels from this collector to the next emitter.
    float a=x-190.;
    float first=index==0?81.:a;
    float last=index==3?1839.:a+364.;
    float left=stroke(q,vec2(first-x,0),vec2(-100,0));
    float right=stroke(q,vec2(100,0),vec2(last-x,0));
    net(min(left,right),p.x,c);
    vec2 capPoint=vec2(a,upper?332.:748.);
    float rod=stroke(p,capPoint,vec2(a,upper?519.:561.));
    net(rod,a+abs(q.y),c);
    lay(navy,box(vec2(p.x-a,abs(p.y-540.)-21.),vec2(56,8),3.));
    lay(c,box(vec2(p.x-a,abs(p.y-540.)-21.),vec2(49,3),1.));
    pin(p-capPoint,c);
    lay(navy,distance(p,capPoint)-10.);
}
float trace(float x,float section){
    // Ideal small-signal transfer at three frequencies. For pole ratio r,
    // H = (1+jr)^(-section). This includes the phase of every stage.
    vec3 partial=vec3(1.,3.,8.);
    vec3 ratio=partial/(2.35+2.8*Bass);
    vec3 phi=partial*(x*turn-1.01*Time)-section*atan(ratio);
    vec3 gain=pow(1.+ratio*ratio,vec3(-.5*section));
    return dot(gain*sin(phi),vec3(62.,17.+13.*Mids,8.+13.*Highs));
}
void main(){
    px=max(1920./Size.x,1080./Size.y);
    p=(uv-.5)*Size*px*vec2(1,-1)+vec2(960,540);
    vec2 q=p-vec2(960,540);
    float dots=length(mod(q+4.,8.)-4.);
    paper=vec3(.936,.875,.724)+.04*cos(q.y*.002);
    paper-=.045*ink(dots-.98)+.036*ink(min(rule(q.x,48.),rule(q.y,48.))-.7);
    // The central strip is an oscilloscope annotation, not a wire.
    float j=clamp(floor((p.x-305.)/364.)+1.,0.,4.);
    float center=j==0.?124.:(j==4.?1677.:123.+364.*j);
    float span=j==0.?214.:(j==4.?393.:225.);
    float xx=(p.x-center)/span;
    float k=xx*(j==4.?2.:1.);
    float h=trace(k,j);
    float y=p.y-540.;
    float d=1000.;
    if(abs(xx)<.5 && abs(y)<118.){
        float inkMask=max(min(0.,h)-y,y-max(0.,h));
        vec3 c=h<0.?oxide:blue;
        lay(mix(paper,c,.30),inkMask);
        lay(c,max(inkMask,rule(p.x,7.)-1.6));
        // A steep overtone can cross several scan lines per pixel.
        // Test neighbouring chords so folds keep a round pen tip.
        vec2 prev=vec2(-5.,trace(k-5.*(j==4.?2.:1.)/span,j));
        for(int i=1;i<=8;i++){
            float dx=-5.+1.25*float(i);
            vec2 here=vec2(dx,trace(k+dx*(j==4.?2.:1.)/span,j));
            d=min(d,stroke(vec2(0.,y),prev,here));
            prev=here;
        }
        lay(navy,d-3.6);
    }
    // Sound history is plotted in two opposing bands alongside the ladder.
    float z=clamp((p.x-92.)/1736.,0.,1.);
    float column=min(103.,floor(z*104.));
    float peak=history(63.-column*.60,p.y<540.?6:21);
    float height=10.+29.*peak+7.*sin(column*.37-Time*.7);
    vec2 mark=vec2(p.x-92.-(column+.5)*(1736./104.),abs(q.y)-141.-.5*height);
    float meter=box(mark,vec2(4.2,.5*height),1.);
    lay(p.y<540.?oxide:blue,meter);
    for(int i=0;i<4;i++) pairAt(495.+364.*float(i),i);
    pin(vec2(q.x+879.,abs(q.y)-208.),navy);
    pin(vec2(q.x-879.,abs(q.y)-208.),navy);
    paper+=grain(gl_FragCoord.xy)*.048;
    color=vec4(paper,1.);
}
