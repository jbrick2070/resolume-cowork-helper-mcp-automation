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

// Title: The Sixth Inlet
// Cue: Find the gold stream. Hold a broad chord and watch the strongest colours print their negatives while the weak sixth input holds together.
// Still: 7.5
// Nonlinear colour desk imagined as conjoining streams of lacquer.
float seed(vec2 p){
    vec3 s=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
    s+=dot(s,s.yzx+31.43);
    return fract((s.x+s.y)*s.z);
}
float textureField(vec2 p){
    vec2 f=fract(p); f*=f*(3.-2.*f);
    p=floor(p);
    return mix(mix(seed(p),seed(p+vec2(1,0)),f.x),
               mix(seed(p+vec2(0,1)),seed(p+vec2(1,1)),f.x),f.y);
}
vec2 eddy(vec2 p,vec2 c,float reach,float turn){
    vec2 d=(p-c)/reach;
    return c + rot(turn*exp(-dot(d,d)))*(p-c);
}
const vec3 dye[7]=vec3[7](
    vec3(.065,.137,.20),vec3(.08,.465,.48),vec3(.062,.20,.48),
    vec3(.82,.163,.105),vec3(.144,.088,.168),vec3(.985,.65,.14),vec3(.145,.24,.171)
);
void main(){
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    float t=Time;
    float load=(env(3,0.)+env(4,8.)+env(2,16.))/3.;
    float roll=(env(10,7.)+env(12,20.)+env(13,34.))/3.;
    float tooth=env(25,26.);
    // Mason's board with the occasional register-pit. Fibers stay in the paper.
    float pulp=textureField(p*vec2(199.,270.))-.5;
    float fibre=textureField(p*vec2(93.,710.))-.5;
    float grain=seed(floor(uv*Size))-.5;
    vec3 ground=vec3(.925,.867,.763)+.038*grain+.032*fibre+.027*pulp;
    ground-=.04*dot(p,p);
    // Work backwards from the mouth of the river. Bounded curl maps and paired
    // shears preserve orientation. The nozzle breathes against this pressure.
    vec2 q=rot(-.13+.08*sin(.087*t))*p;
    q=eddy(q,vec2(.51+.09*cos(.12*t),.11+.11*sin(.18*t)),.293,
           -3.25-2.56*cos(.207*t)-.47*roll);
    q=eddy(q,vec2(.21+.054*cos(.199*t),-.18+.11*cos(.181*t)),.21,
           2.25+1.58*sin(.28*t)+.42*roll);
    q=eddy(q,vec2(-.47+.075*sin(.13*t),.145+.06*cos(.171*t)),.221,
           1.23+1.43*cos(.235*t));
    q.x+=.041*sin(14.*q.y+3.8*q.x-.37*t);
    q.y+=.055*sin(7.*q.x+.38*t)+.016*sin(21.*q.x-.46*t+q.y*7.);
    float inside=exp(-16.*dot(abs(q.x+.12+.10*sin(t*.165)),abs(q.x+.12+.10*sin(t*.165))));
    float throat=.94-.54*inside+.13*cos(3.4*q.x-.42*t)-.087*load*inside;
    q.y/=max(.14,throat);
    // Successively narrower ripples are advected with the very same parcel.
    float travel=q.x-.081*t;
    vec2 a=vec2(travel,q.y);
    float ribs=textureField(a*vec2(6.,18.));
    q.y+=.036*(ribs-.5)+.017*(textureField(a*vec2(13.,47.))-.5)
       +.004*(textureField(a*vec2(38.,91.))-.5)+.0016*pulp;
    float age=clamp((q.x+.9)*29.4,0.,54.);
    vec3 col=ground;
    float wet=0.,glint=0.;
    float dY=clamp(fwidth(q.y),.0007,.028);
    for(int i=0;i<7;i++){
        float j=float(i);
        float h=env(2+i*4,age);
        float center=(j-3.)*.125+.022*sin(q.x*5.31-.43*t+2.07*j)
                    +.013*cos(q.x*15.7-.29*t+j*4.7)+.013*(h-.5);
        float width=(i==5?.035:.052)+.009*sin(j*6.97+q.x*9.-t*.27)+.015*h;
        float u=(q.y-center)/width;
        float d=abs(u);
        float aa=dY/width;
        float river=1.-smoothstep(.93-aa,1.+aa,d);
        // Asymmetric inverting stage. Input six operates below the knee.
        float density=.5+.28*sin(3.7*u+j*1.9+8.*travel)+.22*sin(11.*travel+2.*u+j*3.14);
        float gain=(.51+.59*h+.37*density)*(i==5?.57:1.);
        float flip=smoothstep(.90,1.205,gain);
        float ridges=sin(41.*u+13.*q.x-.53*t+12.*ribs)*exp(-11.*aa);
        float brush=textureField(vec2(travel*8.+j,q.y*272.+u*4.));
        vec3 pigment=dye[i]*(.85+.245*density+.12*brush+.074*ridges+.033*Mids);
        pigment=mix(pigment,ground*vec3(1.,.97,.90),flip*(.7+.27*brush));
        pigment=mix(pigment,dye[i]*.54,smoothstep(.78,1.,d));
        vec3 fleck=mix(pigment,vec3(1.,.89,.58),.79);
        float mica=smoothstep(.79,.96,brush+.11*tooth)*(.34+.37*Highs);
        pigment=mix(pigment,fleck,mica*(1.-smoothstep(.14,.57,aa)));
        col=mix(col,pigment,river);
        float skin=exp(-abs(d-.80)*24.)*(1.-smoothstep(.04,.52,aa));
        glint=max(glint,skin*(.16+.56*smoothstep(-.2,.84,sin(3.3*travel+j*4.7+u))));
        wet=max(wet,river);
    }
    col+=glint*vec3(1.,.87,.51)*(.71+.26*tooth);
    col+=wet*(grain*.043+pulp*.048+fibre*.031+.012*Bass);
    color=vec4(clamp(col,0.,1.),1.);
}
