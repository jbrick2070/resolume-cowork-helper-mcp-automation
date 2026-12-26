#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

const float TAU = 6.28318531;
float px;
float sat(float x) { return clamp(x, 0., 1.); }
float ink(float d) { return 1.-smoothstep(-px, px, d); }
float hash(vec2 p) {
    vec3 a = fract(vec3(p.xyx) * vec3(.1031,.11369,.13787));
    a += dot(a,a.yzx+19.19);
    return fract((a.x+a.y)*a.z);
}
float noise2(vec2 p) {
    vec2 k=floor(p), u=fract(p);
    u=u*u*(3.-2.*u);
    return mix(mix(hash(k), hash(k+vec2(1,0)), u.x),
               mix(hash(k+vec2(0,1)), hash(k+1.), u.x),u.y);
}
// A finite shutter in column time. The ring can be nearest filtered.
float held(int row,int age) {
    int x=int(floor(fract(SoundNow)*64.))+128-age;
    float v=0.;
    for (int i=0;i<10;i++)
        v+=texelFetch(Sound,ivec2((x-i)%64,row),0).r;
    return sat(v*.1);
}

// BORROWED SKY  /  a city gets the motion vectors of a flock.
// World units are picture heights. The river reflects the damaged print.
const vec3 lamp=vec3(1.,.78,.36), night=vec3(.057,.048,.148);
float line(float d,float w){ return ink(abs(d)-w); }

vec3 towerRow(vec3 paper,vec2 p,float seed,float scale,float height,vec3 dye) {
    float x=p.x/scale+seed;
    float k=floor(x);
    vec2 key=vec2(k,seed);
    float a=hash(key), b=hash(key+43.);
    float u=fract(x)-.5;
    float h=height*(.41+.86*a)*(.92+.32*sin(5.*p.x+seed));
    float roof=p.y-h;
    float halfW=.27+.22*b;
    // A narrow roof cap, aerial, and a sunward facade.
    float d=max(roof,(abs(u)-halfW)*scale);
    d=min(d,max(roof-.008*b,(abs(u+.09)-.16)*scale));
    d=min(d,max(roof-.029*b*b,abs(u+.09)*scale-.0007));
    vec3 brick=dye*(.89+.23*b);
    brick=mix(brick,vec3(.95,.365,.202),.47*step(u,-.52*halfW));
    float ww=3.+floor(4.*a);
    vec2 floorPlan=vec2(u*ww,p.y/scale*5.3+.25);
    vec2 cell=abs(fract(floorPlan)-.5);
    float lights=(1.-smoothstep(.09,.28,cell.x))*(1.-smoothstep(.12,.36,cell.y));
    lights*=smoothstep(.57,.81,hash(floor(floorPlan)+key*13.));
    brick=mix(brick,lamp,lights*.84*step(roof,-.006)*smoothstep(.013,.046,scale));
    return mix(paper,brick,ink(d));
}

vec3 cathedral(vec3 c,vec2 p,float pos,float base,float s) {
    vec2 q=vec2(abs(p.x-pos),p.y-base)/s;
    float dome=length(q*vec2(1.,.76))-.052;
    float d=min(dome,max(q.x-.052,q.y));
    d=min(d,max(q.x-.061,abs(q.y)-.005));
    d=min(d,max(q.x-.009,q.y-.086));
    d=min(d,max(q.x-.0011,q.y-.112));
    float crown=ink((q.y-.003)*-s)*ink(d*s);
    float ribs=abs(fract(atan(q.x,max(.00001,q.y*.76))*5.)-.5);
    vec3 stone=mix(vec3(.175,.096,.22),vec3(.93,.291,.155),.68*crown*sat(.55+.5*sign(pos-p.x)-ribs));
    float slit=abs(mod(q.x+.005,.01)-.005);
    stone=mix(stone,lamp,.77*ink(s*max(slit-.0014,abs(q.y+.028)-.012)));
    return mix(c,stone,ink(d*s));
}

vec3 city(vec2 p){
    float t=Time;
    float grain=noise2(p*vec2(70.,480.));
    vec2 sun=vec2(-.305+.15*sin(.059*t),.37+.051*sin(.137*t));
    float r=distance(p,sun);
    vec3 sky=mix(vec3(1.,.32,.203),vec3(1.,.629,.334),smoothstep(.03,.33,p.y));
    sky=mix(sky,vec3(.197,.17,.408),smoothstep(.27,.785,p.y+.05*p.x));
    sky+=exp(-5.*r)*vec3(.32,.18,.04);
    vec2 w=vec2(p.x*3.-.038*t,p.y*31.);
    float scud=noise2(w)+.42*noise2(w*2.31)+.2*noise2(w*5.7);
    sky=mix(sky,vec3(.99,.365,.178),smoothstep(.88,1.23,scud+.09*grain)*.72);
    sky=mix(sky,vec3(1.,.925,.652),ink(r-.178)*(.98-.13*smoothstep(1.,1.38,scud)));
    float ridge=noise2(vec2(p.x*3.,7.))*.12+noise2(vec2(p.x*16.,9.))*.047
                 +noise2(vec2(p.x*50.,8.))*.012+.145;
    sky=mix(sky,vec3(.773,.302,.292),ink(p.y-ridge)*.7);
    sky=towerRow(sky,p,7.,.024,.155,vec3(.61,.22,.286));
    sky=cathedral(sky,p,.283,.229,1.19);
    sky=cathedral(sky,p,-.626,.162,.79);
    sky=towerRow(sky,p,18.,.049,.132,vec3(.352,.135,.263));
    sky=towerRow(sky,p,42.,.078,.09,vec3(.157,.097,.219));
    // Stone arches and a moving commuter train built into the embankment.
    float archX=mod(p.x+.094,.188)-.094;
    float arch=length(vec2(archX,max(0.,p.y-.004)*1.39));
    float deck=p.y-.078;
    vec3 rock=mix(night,vec3(.48,.16,.212),.44*line(arch-.084,.003));
    rock+=vec3(.38,.104,.048)*line(deck+.003,.0012);
    sky=mix(sky,rock,ink(max(deck,.079-arch)));
    float trainX=mod(p.x-.115*t+1.55,3.1)-1.55;
    float carriage=abs(mod(trainX+.062,.124)-.062);
    float car=max(abs(trainX)-.31,max(carriage-.061,abs(deck-.01)-.009));
    float pane=line(deck-.012,.0025)*line(mod(trainX,.012)-.006,.0038);
    sky=mix(sky,mix(vec3(.68,.125,.091),lamp,pane),ink(car));
    // The sweep and suspenders of a cable bridge run off both edges.
    float bay=mod(p.x+.535,1.07)-.535;
    float pillar=.535-abs(bay);
    float cable=.119+.314*pow(abs(bay)/.535,2.28);
    float bar=abs(mod(bay+.009,.018)-.009);
    float wire=min(abs(p.y-cable)-.00185,max(max(p.y-cable,-deck),bar-.00061));
    float leg=abs(pillar-.012)-.0046;
    float crosspiece=max(pillar-.021,abs(mod(p.y,.056)-.028)-.003);
    float mast=max(min(leg,crosspiece),p.y-.451);
    mast=min(mast,max(pillar-.026,abs(p.y-.448)-.006));
    mast=min(mast,max(pillar-.029,p.y-.041));
    sky=mix(sky,night,ink(min(wire,mast)));
    sky+=lamp*line(p.y-.459,.0017)*line(pillar-.012,.0017);
    return sky;
}

// The same path is sampled at two instants in each motion block.
// Past bass opens the flock, past mids bend its flight at the turn.
float altitude(float x,float t,float energy,float bend) {
    return .272+(.084+.033*energy)*sin(4.2*x-.57*t)
           +.046*cos(7.*x+.16*t+bend)+.036*sin(.39*t);
}
float flight(float x,float t) { return mod(x-.162*t+1.97,1.94)-.97; }

float swift(vec2 q,float id,float treble){
    float phase=Time*(4.2+.98*hash(vec2(id,3.)))+id*3.94;
    float lift=.5+.5*sin(phase);
    float spread=.62+.34*lift+.10*treble;
    float z=abs(q.y)/spread;
    float spine=.11+.22*sin(3.96*z)-.37*z+.11*q.y*cos(phase);
    float wing=max(abs(q.x-spine)-.17*(1.-z*z),z-1.);
    float body=length(vec2(q.x-.092,q.y*3.2))-.371;
    float fork=max(abs(abs(q.y)+.25*q.x)-.053,abs(q.x+.344)-.209);
    return min(wing,min(body,fork));
}

void main(){
    px=1.05/Size.y;
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.)+vec2(0,.193);
    float low=held(3,4), mid=held(12,16), air=held(25,31);
    float bass=.93*low+.07*Bass, bend=.92*mid+.08*Mids;
    float water=1.-smoothstep(-px,px,p.y);
    float ripple=noise2(vec2(p.x*16.,p.y*172.+Time*1.12))-.5;
    float chop=noise2(vec2(p.x*71.+Time,p.y*480.))-.5;
    vec2 sampleAt=vec2(p.x,abs(p.y));
    sampleAt+=water*(.21+abs(p.y)*3.9)*vec2(.082*ripple,.048*chop+.06*ripple);
    vec2 blockSize=vec2(.021,.014);
    vec2 key=floor(sampleAt/blockSize);
    vec2 b=(key+.5)*blockSize;
    float age=hash(key);
    float past=held(4+int(16.*hash(key+1.)),int(43.*age));
    float lag=.21+.58*age+.81*past+.23*bass;
    float y=altitude(b.x,Time,bass,bend);
    float oldY=altitude(b.x-.162*lag,Time-lag,low,mid);
    float dist=flight(b.x,Time);
    float act=(1.-smoothstep(.21,.75,abs(dist+.18)))*
              (1.-smoothstep(.028,.115+.073*bass,abs(b.y-y)));
    vec2 vector=vec2(.162*lag,y-oldY+.041*(age-.5));
    float carry=act*smoothstep(.11,.83,age+.19*bend);
    vec3 c=city(sampleAt-carry*vector);
    c+=carry*vec3(.11,.029,.078)*(.37+.63*past);
    vec3 depth=mix(vec3(.71,.50,.45),vec3(.32,.28,.39),sat(-3.1*p.y));
    c=mix(c,night+vec3(.055,.023,.13)+c*depth+ripple*.09,water);
    c+=lamp*water*smoothstep(.31-.071*air,.5,ripple+.27*chop)*(.32+.31*air+.17*Highs);
    c=mix(c,night,line(p.y,.005));
    // A tightly folded flock with a few outlying, much closer birds.
    float silhouette=0.;
    if(p.y>.002) for(int i=0;i<37;i++){
        float id=float(i);
        vec2 h=vec2(hash(vec2(id,18.)),hash(vec2(id,24.)));
        float local=flight(p.x,Time)+.91*(h.x-.53)+.018*sin(Time+id);
        float size=.008+.019*h.y*h.y+.027*step(34.,id);
        if(abs(local)>size*1.13) continue;
        float dx=p.x-local;
        float top=altitude(dx,Time,bass,bend)+(.12+.074*bass)*(h.y-.5)
                +.023*sin(Time*1.47+id)+.055*step(34.,id);
        float d=swift(vec2(local,p.y-top-.41*local*cos(4.2*dx-.57*Time))/size,id,air+.19*Highs);
        silhouette=max(silhouette,ink(size*d));
    }
    c=mix(c,vec3(.037,.029,.109),silhouette);
    c*=1.03-.19*dot(uv-.5,uv-.5);
    c+=.043*(hash(floor(gl_FragCoord.xy))-.5);
    color=vec4(clamp(c,0.,1.),1.);
}
