#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform sampler2D Past;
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

// Title: The Shoes Applaud
// Cue: Listen from underneath the floor. Bass moves the load towards the toe, then the mid register brings another pair across the print.
// Still: 8.3
// B7. The audience dances above a transparent pressure plate.
// Optional Past carries old scuffs. A black one-pixel texture works without it.
float h(vec2 p){
    vec3 q=fract(p.xyx*vec3(.15871,.16583,.12731));
    q+=dot(q,q.zyx+46.38);
    return fract((q.x+q.y)*q.z);
}
float bell(float d,float w){d/=w;return exp(-d*d);}
float smin(float a,float b,float r){
    float e=max(0.,r-abs(a-b))/r;
    return min(a,b)-.25*r*e*e;
}
float ell(vec2 p,vec2 r){return (length(p/r)-1.)*min(r.x,r.y);}
float wave=0.;
vec3 press=vec3(0.);
void impression(vec2 p,vec2 foot,float tilt,float side,float scale,float roll,float load,float dust,float pair){
    vec2 q=rot(-tilt)*(p-foot)/scale;
    q.x*=side;
    // The forefoot meets the floor after the heel. The instep seldom touches.
    vec2 toe=q-vec2(-.019,.126);
    vec2 waist=q-vec2(.022,-.031);
    vec2 heel=q-vec2(.007,-.193);
    float front=ell(toe,vec2(max(.079,.119-.072*toe.y),.186));
    float arch=ell(waist,vec2(.069,.133));
    float back=ell(heel,vec2(.092,.105));
    float outline=smin(smin(front,arch,.045),back,.052);

    float lift=bell(q.y-roll*.25,.125+.146*load);
    float wt=sat(load*.67+.56*lift-.185);
    float relief=smoothstep(-.071,.16,q.y)+1.-smoothstep(-.169,-.057,q.y);
    wt*=.27+.73*relief;
    float inner=outline+.024;
    float groove=fract(abs(toe.x*1.7)+59.*toe.y*.6);
    float trace=1.-smoothstep(.102,.149,abs(groove-.5));
    float cuts=abs(fract(heel.y*45.+.13)-.5);
    float cutBack=smoothstep(.26,.31,cuts);
    float border=abs(outline+.013)-.002;
    float seam=abs(fract((q.y+1.4*abs(q.x))*56.)-.5);
    float grit=h(floor(q*426.));
    float scuff=bell(sin(51.*q.y+9.*sin(17.*q.x)),.18);
    float sole=mask(inner)*(.87-.12*sat(3.*q.y));
    sole*=mix(1.-.42*cutBack,1.-.62*trace,smoothstep(-.11,-.08,q.y));
    // Only the second pair has the checkerboard insert.
    float lozenge=abs(fract((q.y+q.x)*19.)-.5)+abs(fract((q.y-q.x)*19.)-.5);
    sole*=1.-pair*.59*mask(front+.044)*(1.-smoothstep(.32,.45,lozenge));
    sole*=1.-(.16+.17*dust)*grit-.12*scuff;
    sole+=mask(border)*smoothstep(.064,.135,seam);
    sole+=mask(abs(outline+.004)-.0024)*.79;
    sole+=mask(abs(heel.y-.018)-.004)*mask(back+.015)*.55;
    // Every copper nail is a concentrated load.
    float nail=abs(length(heel*vec2(1.,.87))-.053);
    float arc=cos(12.*atan(heel.y,heel.x+1e-7));
    sole+=bell(nail,.0046)*smoothstep(.51,.69,arc);
    vec3 cold=vec3(.173,.844,.847),hot=vec3(.984,.304,.147);
    vec3 dye=mix(mix(cold,hot,pair),vec3(.981,.914,.633),.83*wt*load);
    float halo=.19*bell(outline,.035)+.047*bell(outline,.091);
    press+=dye*(sole*wt+halo)*(.225+.817*load);
    // Pulses of pressure share the same floor, with an image source in the ribs.
    float r=length(q-vec2(0.,.19*roll));
    float d0=r-.21;
    wave+=load*exp(-3.4*r)*sin(67.*d0-4.28*Time-.91*pair)*(.59+.41*lift);
}
void main(){
    float t=Time;
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    float low=.97*env(2,2.)+.03*Bass;
    float mids=.96*env(12,8.)+.04*Mids;
    float high=.95*env(27,22.)+.05*Highs;
    // Both dancers orbit the same point. A load reaching the second
    // dancer out of phase causes a slight pivot through the arch.
    float floorYaw=.29*sin(.35*t)+.188*cos(.16*t)+.229*mids;
    vec2 path=vec2(.33+.087*cos(.44*t),.061*sin(.77*t));
    for(int i=0;i<2;i++){
        float pair=float(i), side=2.*pair-1.;
        float transfer=env(5,4.+32.*pair);
        float offbeat=env(16+i*5,12.+14.*pair);
        float stride=1.49*t+.47*sin(.243*t)-1.6*pair+offbeat*.58;
        float direction=floorYaw+.24*sin(.45*t+2.*pair)+side*1.12;
        vec2 root=rot(floorYaw)*(path*side+vec2(0.,.039*cos(stride)));
        for(int k=0;k<2;k++){
            float foot=2.*float(k)-1.;
            float sway=sin(stride+float(k)*PI);
            float gait=cos(stride+float(k)*PI);
            float roll=.83*sway+.22*low;
            float load=smoothstep(-.84,.74,gait+.21*transfer);
            vec2 stepOn=vec2(foot*(.152+.048*sway),.153*sway-.055*offbeat);
            vec2 location=root+rot(direction)*stepOn;
            float toe=direction-foot*(.171+.31*sway)+.327*transfer;
            impression(p,location,toe,foot,.986-.116*pair,roll,load,high,pair);
        }
    }
    vec2 q=rot(.317)*p;
    vec2 pane=abs(fract(q*vec2(2.2,2.73)+.5)-.5)-.5;
    float rib=max(pane.x,pane.y);
    float joint=length(pane/vec2(2.2,2.73));
    vec3 base=mix(vec3(.011,.023,.062),vec3(.058,.171,.181),bell(p.x-.2*p.y,.67));
    base+=vec3(.174,.291,.273)*(abs(wave)+.026*sin(46.*p.x-27.*p.y));
    base*=1.-.59*mask(-rib-.019);
    base+=vec3(.089,.186,.173)*mask(abs(rib+.019)-.0017);
    base+=vec3(.178,.221,.191)*mask(abs(joint-.016)-.002);
    // The slowly fading contact layer preserves a dragging shoe.
    vec2 offset=vec2(.00019*sin(q.y*13.+t),.00018*cos(q.x*11.-t));
    vec3 old=texture(Past,clamp(uv+offset,0.,1.)).rgb;
    vec3 c=max(base+press,old*(.963+.016*high)-.003);
    c+=.016*(h(floor(uv*Size))-.5);
    color=vec4(clamp(c,0.,1.),1.);
}
