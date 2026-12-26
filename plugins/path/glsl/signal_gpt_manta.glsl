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
    // Convolve two temporal windows before moving high-contrast boundaries.
    // The 12 and 16 column means overlap in four-column groups.
    float a=clamp(age*.72,0.,39.);
    return (hist(row,a)+2.*hist(row,a+4.)+3.*hist(row,a+8.)
        +3.*hist(row,a+12.)+2.*hist(row,a+16.)+hist(row,a+20.))/12.;
}
float sat(float x){return clamp(x,0.,1.);}
const float PI=3.14159265, TAU=6.28318531;
// Counter-clockwise, column vectors.
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,s,-s,c);}
float mask(float d){float w=.85/Size.y;return 1.-smoothstep(-w,w,d);}
// Title: Migration Through a Wall
// Still: 8.2
// Cue: Follow a ray into the moving green light. Its ribs turn up ahead of its skin. A high sound moves along the fins in reverse.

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

// Dorsal sections sampled at span u. Two cephalic horns and a long articulating tail.
vec3 swim(vec3 bg,vec2 P,float scale,float i,float phase,float lit,float lam,float high){
    vec2 p=P/scale;
    if(abs(p.x)>1.28||p.y>.66||p.y< -1.95)return bg;
    float w=1.+.23*sin(phase-1.9)+.09*lam;
    float u=abs(p.x)/w;
    float finPhase=phase-3.37*u;
    float flex=sin(finPhase)*(.193+.103*lam)*u;
    float lead=.355-.391*pow(min(1.3,u),1.22)+flex-.036*bell(14.*u);
    float aft=lead-.757*pow(sat(1.-u),1.25)-.086*bell(11.*u);
    float v=(p.y-aft)/max(.003,lead-aft);
    float d=max(max(aft-p.y,p.y-lead),u-1.);
    float a=abs(p.x)-.105-.038*sin((p.y-.35)*13.);
    float tips=sdLine(vec2(a,p.y),vec2(0,.29),vec2(-.036,.49))-.026-.014*bell(21.*(p.y-.31));
    float rear=sat((-p.y-.284)*.66);
    float tail=abs(p.x-.119*rear*sin(phase-7.*rear)-.09*rear*rear)-.014*(1.-rear);
    tail=max(tail,max(p.y+.33,-p.y-1.78));
    d=min(d,min(tips,tail));
    float lip=.002/scale;
    float body=1.-smoothstep(-lip,lip,d);
    float lamella=42.*(u+.25*sat(v)*u+.27*dot(1.-sat(v),1.-sat(v))*(1.-u));
    float bone=exp(-29.*dot(abs(fract(lamella)-.5),abs(fract(lamella)-.5)));
    float drum=.5+.5*cos(18.*v+18.*u-2.*phase);
    float ridge=bell(u*10.);
    float gill=bell((u-.124)*23.)*bell((p.y+.019)*5.)*pow(.5+.5*cos(119.*p.y+21.*u),3.);
    float milk=bell((p.y-.044)*4.)*(1.-smoothstep(.12,.43,u));
    vec3 meat=mix(vec3(.019,.067,.109),vec3(.12,.32,.384),.55+.45*sin(finPhase));
    meat+=vec3(.27,.61,.55)*(.16*drum+.27*ridge+.32*milk+.07*bone);
    float pulse=bell((u-.5-.46*sin(phase*1.41+3.*high))*10.);
    vec3 skeleton=vec3(.69,1.,.79)*(.36*milk+bone*(.32+.48*pulse+.18*high)+.78*gill+ridge*.6);
    vec3 c=mix(meat,skeleton,lit);
    float eye=length(vec2(abs(p.x)-.166,p.y-.242));
    c+=vec3(1.,.7,.32)*bell(61.*eye);
    c+=vec3(.29,.72,.61)*exp(-abs(d)*50.)*(.33+lit*.5);
    float lines=bell((p.y-aft)*30.)+bell((p.y-lead)*60.);
    c+=vec3(.31,.68,.7)*lines*(.61+.29*cos(phase-u*6.));
    c+=vec3(.68,.41,.16)*gill*(1.-lit);
    c+=.18*vec3(.61,.87,.82)*smoothstep(.73,.86,n2(p*25.+i));
    return mix(bg,c,body*min(.99,.38+scale*1.65));
}
void main(){
    vec2 p=(uv-.5)*Size/Size.y;
    float t=Time;
    float lo=env(2,1.)+.025*Bass;
    float hi=env(29,11.)+.068*Highs;
    float k=.38*sin(t*.284)+.28*cos(t*.096)-.04+.18*lo;
    float curtain=p.x-.35*p.y-k+.033*sin(9.*p.y-.47*t);
    float lit=bell(curtain*5.);
    vec2 seafloor=vec2(p.x,p.y-.055*t)*4.;
    float offset=1./max(.35,1.23-p.y);
    float ray=(p.x-.22)*offset*9.+t*.08;
    float scatter=f4(vec2(ray,.041*t));
    vec3 bg=vec3(.008,.048,.109)+vec3(.011,.203,.225)*(uv.y+.67*lit)*(.4+scatter);
    bg+=vec3(.06,.19,.16)*bell((f4(seafloor+1.73*f4(seafloor+.062*t))-.53)*16.)*(.12+.37*lit);
    bg+=vec3(.23,.42,.38)*max(0.,scatter-.42)*uv.y;
    // The two versions only share a pose at the projector boundary.
    for(int j=5;j>=0;j--){
        float i=float(j);
        float age=9.*i;
        float f=env(9+2*j,age)+.018*Mids;
        float beat=t*(1.03-.062*i)+i*.667+f*.97;
        float sc=.434/(1.+.64*i);
        vec2 center=vec2(.153*sin(.36*t+.38*i)+.126*sin(.097*t),.07+.092*cos(t*.234)-.046*lo);
        if(j>0){
            float side=mod(i,2.)*2.-1.;
            center+=vec2(side*(.35+.052*i+.072*sin(.37*t+i)+.047*f),.32*cos(i*1.87+t*.218)+.04);
        }
        float yaw=.48+.23*sin(.29*t+1.7*i);
        vec2 local=rot(yaw)*(p-center);
        local+=sc*lit*vec2(.09*sin(beat+.3),-.13-.05*f);
        bg=swim(bg,local,sc,i,beat+.67*lit,lit,f,hi);
    }
    float motes=n2(p*vec2(330,288)+vec2(sin(t*.28),-5.*t));
    bg+=vec3(.41,.76,.6)*smoothstep(.90,.984,motes)*(.23+.77*lit);
    bg+=vec3(.08,.24,.15)*bell(78.*(abs(curtain)-.18))*(.24+.48*hi);
    color=vec4(clamp(bg+.025*(hash2(gl_FragCoord.xy)-.5),0.,1.),1.);
}
