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

// Title: Right of Refusal
// Cue: The contacts disagree about when to switch. Hold a low sound against the machine, then let the upper register take over.
// Still: 11.13
// Unsigned integer grain, also used as dry fibres in anisotropic coordinates.
float grain(vec2 p){
    uvec2 v=uvec2(ivec2(floor(p)));
    uint n=(v.x*2246822519u)^(v.y*3266489917u);
    n=(n^(n>>16u))*668265263u;
    return float(n^(n>>15u))*2.32830644e-10;
}
float pulp(vec2 p){
    vec2 q=floor(p), f=fract(p);
    f*=f*(3.-2.*f);
    return mix(mix(grain(q),grain(q+vec2(1,0)),f.x),
               mix(grain(q+vec2(0,1)),grain(q+vec2(1)),f.x),f.y);
}
float box(vec2 p, vec2 h,float r){
    vec2 q=abs(p)-h+r;
    return min(max(q.x,q.y),0.)+length(max(q,0.))-r;
}
float span(vec2 p,vec2 a,vec2 b){
    vec2 d=b-a;
    return length(p-a-d*sat(dot(p-a,d)/max(dot(d,d),1.e-8)));
}
void coat(inout vec3 c,float d,vec3 paint){c=mix(c,paint,mask(d));}
vec3 brass(float t){
    float f=.42+.15*sin(t)+.31*sin(t*3.-.81)+.17*cos(t*7.);
    return vec3(.18,.086,.039)+vec3(.84,.64,.31)*f+vec3(.25,.25,.22)*pow(sat(f),7.);
}
void stud(inout vec3 col,vec2 p,float r,float theta){
    float d=length(p);
    coat(col,d-r-.003,vec3(.022,.019,.015));
    coat(col,d-r,brass(atan(p.y,p.x+.000001)+.18));
    coat(col,d-r*.74,brass(p.y/r*.7+1.8));
    vec2 q=rot(theta)*p;
    coat(col,box(q,vec2(.58,.102)*r,.001),vec3(.039,.036,.028));
}

// Two pieces of original heavy type. The outside border stays black even
// on the lightest return side of the moving flap.
float letter(vec2 p,float n){
    float ring=abs(box(p,vec2(.139,.179),.111))-.052;
    float post=box(vec2(abs(p.x)-.137,p.y),vec2(.051,.226),.005);
    float diagonal=span(p,vec2(-.14,.182),vec2(.14,-.182))-.045;
    return mix(ring,min(post,diagonal),n);
}
vec3 enamel(vec2 p,float n,float light,float tooth,float angle){
    vec3 base=mix(vec3(.114,.186,.183),vec3(.524,.192,.077),n);
    float d=letter(p,n);
    float edge=box(p,vec2(.242,.278),.014);
    vec3 ivory=vec3(.978,.883,.67);
    vec3 c=mix(base,vec3(.036,.029,.026),mask(d-.009));
    c=mix(c,ivory,mask(d));
    c+=.016*tooth+.04*p.y-.064*mask(edge+.002)*mask(-edge-.006);
    c+=.12*exp(-abs(36.*(p.y+.138+.33*angle-.3*p.x)));
    c+=vec3(.072,.073,.062)*smoothstep(.7,.96,tooth);
    return c*light;
}
void main(){
    vec2 p=(uv-.5)*Size/Size.y;
    float grit=grain(gl_FragCoord.xy);
    float patina=pulp(p*54.)*.41+pulp(p*116.)*.37+grit*.22;
    float clockwork=.49*Time+.61*sin(.127*Time);
    float side=sign(p.x);
    float right=step(0.,p.x);
    float bass=.14*env(3,0.)+.31*env(3,8.)+.32*env(3,16.)+.23*env(3,24.);
    float mid=.14*env(16,27.)+.31*env(16,35.)+.32*env(16,43.)+.23*env(16,51.);
    float high=env(24+int(5.*right),37.*right);
    float eccentric=clockwork+.14*side+.21*sin(.163*Time+side);
    float drive=sin(eccentric)+.73*bass-.23*mid+side*(.095*mid-.19*bass);
    float release=smoothstep(-.42,.42,drive);
    float angle=release*PI;
    float wobble=.002*side*sin(eccentric*3.);
    vec3 c=vec3(.031,.056,.054)+vec3(.038,.06,.045)*patina;
    vec2 a=abs(p);
    float shell=box(p,vec2(.775,.391),.065);
    float slope=sat(.5+p.y*.86-p.x*.22);
    c*=1.-.78*exp(-16.*abs(shell+.026));
    coat(c,shell,brass(19.*shell+2.*slope));
    coat(c,shell+.008,vec3(.054,.058,.05));
    coat(c,shell+.012,vec3(.06,.145,.132)*(.71+slope)+.088*patina);
    coat(c,shell+.024,vec3(.032,.064,.061));
    coat(c,shell+.027,vec3(.11,.224,.183)*(.62+slope)+.068*patina);
    // Recessed aperture and rubber light seal.
    float aperture=box(p,vec2(.55,.322),.039);
    coat(c,aperture,brass(17.*aperture+1.2-slope));
    coat(c,aperture+.007,vec3(.027,.032,.035));
    coat(c,aperture+.012,vec3(.104,.128,.112)*(.8-p.y));
    coat(c,aperture+.016,vec3(.015,.023,.022));
    vec2 q=p-vec2(.254*side,wobble);
    float under=box(q,vec2(.241,.278),.014);
    float letterID=mix(right,1.-right,step(0.,q.y));
    float h=cos(angle);
    float s=sin(angle);
    float endY=.278*h/(1.-.278*s*.33);
    float shadow=exp(-20.*abs(q.y-endY+.028*s));
    vec3 rear=enamel(q,letterID,.9-.43*s*shadow-.12*abs(q.y),patina,0.);
    coat(c,under,rear);
    // Inverse perspective of a hinge parallel to the screen's x axis.
    // The front carries the outgoing upper half and the reverse carries
    // the incoming lower half. The stationary leaf receives its shadow.
    if(q.y*h>=0. && abs(h)>.00001){
        float t=abs(q.y)/max(abs(h)+.33*abs(q.y)*s,.00001);
        vec2 local=vec2(q.x*(1.-.33*t*s),t*sign(h));
        float card=box(local,vec2(.241,.278),.014);
        float face=mix(right,1.-right,step(h,0.));
        vec3 plate=enamel(local,face,.96-.42*s+.15*h,patina,s);
        float rim=abs(q.y-endY);
        plate+=vec3(.21,.168,.085)*exp(-590.*rim);
        coat(c,max(card,abs(q.y)-abs(endY)),plate);
    }
    coat(c,box(q,vec2(.25,.005),.001),vec3(.015,.02,.018));
    for(int i=-1;i<=1;i+=2){
        vec2 axle=q-vec2(.226*float(i),0.);
        float rib=box(axle,vec2(.021,.014),.004);
        float notch=step(.92,fract(axle.x*143.));
        coat(c,rib-.002,vec3(.024,.02,.016));
        coat(c,rib,brass(axle.y*146.+.04)*(1.-.34*notch));
    }
    stud(c,a-vec2(.692,.317),.015,.77*side+p.y);
    stud(c,a-vec2(.576,.317),.009,-1.);
    // A crank runs throughout the dwell. The spring compresses against
    // the stop until it has enough travel to lift that side's flap.
    vec2 r=vec2(a.x-.647,p.y);
    float bay=box(r,vec2(.068,.253),.049);
    coat(c,bay,vec3(.186,.277,.213));
    coat(c,bay+.004,vec3(.02,.029,.027));
    vec2 hub=vec2(0.,-.165);
    vec2 pin=hub+.038*vec2(cos(eccentric),sin(eccentric));
    vec2 stop=vec2(0.,.049+.061*release);
    vec2 rotor=r-hub;
    float polar=atan(rotor.y,rotor.x+.000001)-eccentric;
    coat(c,length(rotor)-.051-.002*cos(20.*polar),brass(polar+eccentric));
    coat(c,length(rotor)-.042,vec3(.071,.043,.025));
    stud(c,rotor,.014,eccentric);
    coat(c,span(r,pin,stop)-.011,vec3(.198,.205,.158));
    coat(c,span(r,pin,stop)-.006,vec3(.615,.617,.528));
    stud(c,r-pin,.012,eccentric);
    float z=(r.y-stop.y)/(.163-stop.y);
    if(z>0.&&z<1.){
        float helix=fract(z*5.5)*2.-1.;
        float wire=max(abs(helix-r.x/.031)*(.163-stop.y)*.091-.0022,abs(r.x)-.031);
        coat(c,wire,.19+brass(r.x*93.+1.5));
    }
    coat(c,box(r-stop,vec2(.049,.011),.003),brass((r.y-stop.y)*157.));
    float lamp=length(r-vec2(.0,.205));
    coat(c,lamp-.035,brass((r.y-.205)*51.+.24));
    coat(c,lamp-.029,vec3(.04,.026,.012));
    float warmth=sat(.15+release*.6+.23*high+.08*Highs);
    vec3 amber=vec3(1.,.42,.057);
    coat(c,lamp-.024,amber*warmth+vec3(.2,.15,.057)*exp(-lamp*70.));
    c+=.35*warmth*amber*exp(-32.*lamp);
    // A light traverses the protective glass while both cards dwell.
    float glare=p.x-.6*p.y+.92*sin(.234*Time+.4)+.061*high;
    float beam=.068*exp(-16.*abs(glare))+.021*exp(-37.*abs(glare-.1));
    c+=mask(aperture+.016)*beam*vec3(.86,.97,1.);
    float headroom=1.-.19*dot(p,p);
    c*=headroom;
    c+=.023*(grit-.5)+.012*(Mids+high)*s+.014*Bass*exp(-28.*abs(shell));
    color=vec4(clamp(c,0.,1.),1.);
}
