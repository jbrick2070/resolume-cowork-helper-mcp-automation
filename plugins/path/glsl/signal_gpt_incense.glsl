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
// Title: Censer for a Disconnected Room
// Still: 8.6
// Cue: Give one wick a sustained midrange, then stop. The older smoke keeps braiding above its quieter replacement.

float hash2(vec2 p){
    vec3 q=fract(p.xyx*vec3(.14371,.17533,.18771));
    q+=dot(q,q.yzx+23.863);
    return fract(q.x*q.z+q.y*q.z);
}
float n2(vec2 p){
    vec2 i=floor(p),s=fract(p); s=s*s*(3.-2.*s);
    return mix(mix(hash2(i),hash2(i+vec2(1,0)),s.x),
               mix(hash2(i+vec2(0,1)),hash2(i+1.),s.x),s.y);
}
float f4(vec2 q){
    mat2 d=mat2(1.7,1.19,-1.19,1.7);
    return .53*n2(q)+.27*n2(d*q)+.135*n2(d*d*q)+.065*n2(d*d*d*q);
}
float bell(float x){return exp(-x*x);}
float sdLine(vec2 p,vec2 a,vec2 b){
    vec2 v=b-a;
    return length(p-a-v*sat(dot(p-a,v)/max(1e-8,dot(v,v))));
}

vec3 base(vec2 p){
    return vec3(.018,.021,.043)+vec3(.077,.036,.054)*bell((p.x+.17)*2.8)*bell((p.y+.28)*2.3);
}
vec3 fumes(vec2 p){
    vec2 at=p*vec2(Size.y/Size.x,1.)+.5;
    // The RGB output itself stores the previous plume. Suppress transport from the bowl.
    return max(vec3(0),texture(Past,clamp(at,.001,.999)).rgb-base(p))*
           smoothstep(-.235,-.208,p.y)*(1.-smoothstep(.78,.9,abs(p.x)));
}
void main(){
    vec2 p=(uv-.5)*Size/Size.y;
    float t=Time;
    float lo=env(4,4.)+.18*Bass, m=env(15,27.)+.13*Mids;
    float y=max(0.,p.y+.21);
    float h=hist(27,55.*sat(y*1.34))+.11*Highs;
    float s=smoothstep(.005,.3,y);
    float wind=.48*sin(.51*t)+.46*sin(t*.21+1.4)+.33*sin(t*.097);
    // Divergence-free eddies driven by an analytic stream function.
    vec2 flow=vec2(wind*s,1.24+.49*lo);
    for(int i=0;i<4;i++){
        float k=float(i);
        vec2 a=(p+vec2(.074*k-t*.024,-.143*t))*(10.+k*9.3);
        a+=vec2(1.7*sin(k+.55*t),2.2*cos(k*1.75+.27*t));
        flow+=vec2(sin(a.x)*cos(a.y),-cos(a.x)*sin(a.y))*(.92+.87*m)*s/(.88+.57*k);
    }
    vec2 q=p-.0025*flow;
    vec2 dx=vec2(.85/Size.y,0.);
    vec3 smoke=fumes(q)*.76+.12*(fumes(q+dx)+fumes(q-dx));
    smoke=max(vec3(0.),smoke*vec3(.993,.994,.995)-.00145);
    vec3 start=vec3(0),feet=vec3(0);
    for(int i=0;i<3;i++){
        float k=float(i)-1.;
        float fuel=env(7+6*i,4.+17.*float(i));
        float x0=k*(.137+.033*sin(.6*t+k)+.039*lo)-.042;
        float tip=-.206+.022*cos(k*5.+t*.39);
        float u=max(0.,p.y-tip);
        float centre=x0+u*(.32*sin(.81*t+4.*k-12.*u)+wind*.54-.39*k+.31*fuel*sin(k+18.*u));
        float r=p.x-centre;
        float wide=.0042+.004*fuel+u*(.083+.072*h);
        float plume=bell(r/wide)*smoothstep(tip-.008,tip+.012,p.y)*exp(-u*3.);
        vec3 pigment=(i==1?vec3(1.,.51,.24):i==0?vec3(.23,.75,.88):vec3(.67,.51,1.));
        start+=pigment*plume*(.44+.23*fuel);
        float jet=bell(r/(.005+.007*lo+.007*fuel))*bell(u*19.);
        smoke+=pigment*(.051+.028*h+.02*sin(t*2.7+k))*jet*smoothstep(tip-.005,tip+.018,p.y);
        float spark=length(p-vec2(x0,tip));
        feet+=vec3(1.,.54,.19)*(.48*bell(spark*53.)+mask(spark-.0045));
        feet+=vec3(.45,.23,.15)*mask(sdLine(p,vec2(x0-.012*k,-.335),vec2(x0,tip))-.0019);
    }
    vec3 c=base(p);
    vec4 last=texture(Past,uv);
    vec3 live=mix(start,smoke+start*.085,last.a);
    // Crossed threads bleach to a cool ash. Energy only enters near the wicks.
    c+=min(live,vec3(.96))*smoothstep(-.235,-.18,p.y)+feet;
    vec2 b=p-vec2(-.042,-.311);
    float rad=.354;
    float xx=b.x/rad, yy=b.y/.141;
    float ell=length(vec2(xx,yy));
    float rim=length(vec2(xx,b.y/.036));
    if(ell<1.04&&yy<.32){
        float z=sqrt(max(0.,1.-xx*xx-yy*yy));
        float grit=hash2(gl_FragCoord.xy)+n2(b*vec2(172,310));
        vec3 n=normalize(vec3(xx,yy*1.8,z)+.044*(grit-.9));
        float stripes=.5+.5*sin(34.*atan(xx,max(z,.002))+1.7*sin(yy*8.));
        float a=pow(sat(dot(n,normalize(vec3(-.7,.52,.72)))),12.);
        float band=bell((yy+.31-.1*xx*xx)*78.)+bell((yy+.395-.1*xx*xx)*92.);
        vec3 bronze=vec3(.062,.037,.052)+vec3(.43,.21,.066)*(.56+.3*stripes)*(.52*n.z+.32*n.x+.21);
        bronze+=vec3(.91,.49,.18)*(.55*band+.55*a+.12*grit)*(.33+.67*stripes);
        bronze+=vec3(.27,.63,.56)*pow(1.-z,4.)*smoothstep(-.4,.95,xx);
        c=mix(c,bronze,(1.-smoothstep(.991,1.003,ell))*mask(b.y));
        c=mix(c,vec3(.132,.06,.045)+feet*.65+.44*vec3(1.,.46,.09)*bell((rim-.85)*8.)*max(0.,b.y*32.),1.-smoothstep(.96,1.,rim));
        c+=vec3(1.,.63,.24)*bell((rim-.99)*40.)*(.56+.34*sin(12.*xx))*(.64+.35*lo);
    }
    color=vec4(clamp(c,0.,1.),1.);
}
