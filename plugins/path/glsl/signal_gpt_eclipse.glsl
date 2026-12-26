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
// Title: An Almanac of Eaten Light
// Still: 9.6
// Cue: Sustain middle notes during the eclipse. Each records a different edge in the gold. High tones find tiny escape routes along the most recent bite.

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

vec2 track(float t){
    return vec2(.368*sin(.183*t+.78),.172*sin(.258*t-.57)+.086*cos(.068*t));
}
void main(){
    float t=Time;
    float low=.1*Bass+.63*env(2,2.)+.27*env(5,35.);
    float air=.18*Highs+.82*env(28,12.);
    float choir=.13*Mids+.87*env(14,0.);
    vec2 p=(uv-.5)*Size/Size.y;
    vec2 s=p-vec2(.057*sin(.176*t),.028*sin(.27*t));
    float R=length(s),a=atan(s.y,s.x+.000001);
    float disc=R-.326;
    vec2 d=track(t)+vec2(.097,-.056)*low;
    float shadow=length(s-d)-.278;
    vec2 g=s*4.1+vec2(t*.056,0.);
    float n=f4(g+2.9*f4(g.yx-.066*t));
    float chip=f4(67.*s+.48*f4(32.*s-.13*t));
    float leaf=n*.56+.44*chip;
    float bright=sin(69.*s.y+39.*s.x+.84*sin(14.*s.x+t*.34))*.5+.5;
    float scratch=smoothstep(.84,.96,n2(p*vec2(51,1014)));
    float etch=sin(410.*R+.75*chip)*.5+.5;
    vec3 gold=mix(vec3(.616,.253,.048),vec3(1.,.877,.537),sat((leaf-.21)*1.96+.097*bright+.07*etch));
    vec3 dark=vec3(.028,.036,.067)+vec3(.086,.113,.175)*n;
    vec3 c=dark*.55;
    // Slow plates in the negative. Tick quality changes with the migration of a secondary body.
    float inner=abs(R-.386);
    float vane=cos(a*156.+t*.08);
    float ruler=mask(inner-.00057)+mask(inner-.009)*smoothstep(.88,1.,vane);
    c+=gold*(ruler*.371+.23*mask(abs(R-.406)-.0006));
    vec2 moon=.386*vec2(cos(.318*t+1.),sin(.318*t+1.));
    float spot=length(s-moon);
    c+=gold*(.59*bell(spot*55.)+.57*mask(spot-.009));
    vec2 axis=rot(.32*sin(t*.07))*s;
    c+=gold*mask(abs(axis.y)-.00048)*.64;
    // Corona: sample a periodic field in Cartesian direction to avoid angular seams.
    vec2 direction=s/max(R,.0001);
    float root=f4(direction*12.+vec2(.17*t,.01*t));
    float fire=f4(direction*(73.+3.*sin(t*.34))+root*5.+R*11.-.32*t);
    float ray=exp(-max(0.,disc)/( .006+.119*root*root+.036*air));
    c+=gold*ray*(.08+.67*fire*fire+.44*air*fire)*smoothstep(-.01,.002,disc);
    // Retain the limbs of older occultations. Incidence increases with the
    // number of former positions that cover this coordinate.
    float total=0.,seam=0.,record=0.;
    for(int j=1;j<=14;j++){
        float k=float(j),age=k*3.81;
        float line=hist(7+(j*7)%15,age);
        vec2 dp=track(t-k*.693)+vec2(.097,-.056)*env(2,age);
        float old=length(s-dp)-.278;
        float cut=mask(old);
        float gain=(.29+.8*line)*(1.-k/17.);
        float wire=bell(old*(678.-178.*line));
        seam+=wire*gain;
        total+=cut*gain;
        record+=cut*gain*(.5+.5*cos(2.*k+.78));
    }
    float bite=mask(shadow);
    vec3 skin=gold*(1.-.047*total)+.11*vec3(1.,.71,.32)*sin(total*2.75);
    vec3 eclipse=dark+vec3(.004,.021,.04)*record+vec3(.01,.013,.041)*etch;
    skin=mix(skin,eclipse,bite);
    skin+=mix(vec3(.32,.17,.047),vec3(.94,.682,.274),bite)*min(1.,seam);
    c=mix(c,skin,mask(disc));
    c=mix(c,dark*.6,mask(shadow)*.86*smoothstep(.002,.011,disc));
    float flare=bell(62.*disc)*bell(49.*shadow);
    c+=vec3(.92,.672,.266)*(bell(531.*shadow)*(.27+choir*.34+.65*mask(disc))
        +bell(639.*disc)*.81+flare*(1.36+1.18*air)+.18*bell(61.*shadow)*bite*mask(disc));
    c+=vec3(1.,.76,.49)*(.14*scratch+.075*(hash2(gl_FragCoord.xy)-.5));
    color=vec4(clamp(c,0.,1.),1.);
}
