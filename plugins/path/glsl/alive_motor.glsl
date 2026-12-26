#version 410 core
// Drawn for this plugin by Codex (GPT-6.3 Astra) after docs/SHADER_RECIPES.md.
// Porter | Kinesin-1, side elevation. Distances are measured in frame heights.
// Booklet 4 + 5. Two alternating heads and a folded, staggered tubulin lattice.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

// The head may be a normalized x in [0,1) or a zero-based column index.
int latest(){return int(SoundNow<1.0 ? floor(64.0*fract(SoundNow)) : mod(floor(SoundNow),64.0));}

const float tau = 6.283185307;
const float step8 = 0.090;  // one alpha/beta dimer
const vec3 ember = vec3(1.0,0.186,0.065);
const vec3 rose = vec3(0.989,0.26,0.46);
const vec3 lilac = vec3(0.625,0.404,1.0);
const vec3 milk = vec3(1.0,0.884,0.663);
float px;
vec3 ear;

float sat(float a){return clamp(a,0.,1.);}
float halo(float x){return exp2(-x*x);}
float inside(float d){return 1.-smoothstep(-px,px,d);}
float hash21(vec2 p){
    vec3 u=fract(vec3(p.xyx)*vec3(.15673,.15913,.22779));
    u+=dot(u,u.zxy+17.614);
    return fract((u.x+u.z)*u.y);
}
float band(int row,int lag){
    int x=latest()-lag;
    float s=0.;
    for(int i=0;i<8;i++) s+=texelFetch(Sound,ivec2((x-i+128)%64,row),0).r;
    return sat(s*.125);
}

// The specks drift behind the specimen, in separate focal planes.
vec3 motes(vec2 p, float radius, float t){
    vec2 tile=floor(p);
    float a=hash21(tile+42.);
    float b=hash21(tile-13.);
    vec2 q=fract(p)-.5-.26*vec2(sin(t*.53+a*63.),cos(t*.67+b*47.));
    float r=length(q)/(.28+.72*b);
    return mix(lilac,ember,a)*(.16+.34*a)*
           (.08*halo(r*3.4)+.33*halo((r-radius)*2.1/radius)+.52*halo(.94*r/radius));
}

// A continuous out-of-focus tube resolved into staggered glints.
vec3 farTube(vec2 q,float diameter,float t){
    q/=diameter;
    float y=abs(q.y);
    float spot=fract(q.x*3.1+.12*floor(q.y*6.)+t)-.5;
    float cell=halo(spot*3.)*halo((fract(q.y*6.)-.5)*3.);
    return mix(.48*lilac,rose,smoothstep(-.5,.6,q.y))*
           (.15*halo(y*2.2)+.17*halo(10.*(y-.40))+.21*cell*halo(y*1.9));
}

// The near side of a 13-protofilament cylinder. The seam is out of sight.
// Adjacent rows shift by 3/13 of a monomer. The top row binds the heads.
void rail(inout vec3 c,vec2 p,float site,float warmth){
    vec2 q=vec2(p.x-site,p.y+.139);
    c+=vec3(.17,.036,.095)*halo((q.y-.125)*18.);
    if(abs(q.y)>.147) return;
    c=mix(c,vec3(.072,.027,.095),inside(abs(q.y)-.119));
    const int zorder[7]=int[7](0,6,1,5,2,4,3);
    for(int j=0;j<7;j++){
        float k=float(zorder[j]);
        float ang=k*tau/13.+.075;
        float depth=sin(ang);
        float y=q.y-.114*cos(ang);
        if(abs(y)>.029) continue;
        float x=q.x/step8-k*(1.5/13.);
        float sub=floor(2.*x+.5);
        float beta=1.-mod(sub,2.);
        float twist=1.-beta*2.;
        vec2 b=vec2((2.*x-sub)*1.87,y/.025);
        b.x+=twist*.115*b.y;
        b.y+=.076*cos(4.8*b.x+twist);
        float r2=dot(b,b);
        float cover=inside((sqrt(r2)-1.)*.024);
        vec3 n=vec3(b,sqrt(max(0.,1.-r2)));
        float key=sat(dot(n,vec3(-.43,.73,.53)));
        float gloss=pow(sat(dot(n,vec3(-.26,.51,.819))),17.);
        float edge=halo((r2-.817)*8.)*(.54+.36*b.y);
        float lit=.55+.21*cos(ang)+.20*depth;
        vec3 base=mix(vec3(.344,.208,.685),vec3(.687,.317,.740),beta);
        base=mix(base,rose,.4*sat(cos(ang)+.1)+.21*ear.y);
        vec3 bead=base*(.13+.84*key+.17*n.z)*lit+vec3(.038,.008,.045);
        bead+=vec3(.68,.53,.88)*(.49*gloss+.31*edge)*lit;
        bead+=vec3(.58,.19,.055)*max(0.,cos(ang))*(key+.2)*(.25+warmth);
        // A small oblong glint on the less exposed face.
        bead+=.18*lilac*halo((length((b-vec2(.53,-.27))*vec2(1.,1.3))-.21)*15.)*lit;
        c=mix(c,bead,cover);
    }
}

void head(inout vec3 c,vec2 p,vec3 dye,float lift){
    // Paired motor lobes and the binding surface, in profile.
    vec2 v=p/vec2(.034,.032);
    v.x+=.19*v.y;
    float d=length(v)-.975+.08*cos(v.y*5.);
    float lip=length((v-vec2(.26,-.68))*vec2(1.27,2.95))-1.;
    d=min(d,lip);
    float fissure=length((v-vec2(-.12,.055))*vec2(.92,1.17));
    float shade=halo(length((v-vec2(-.32,.46))*1.43));
    vec3 body=dye*(.40+.34*shade)+milk*(.73*shade+.37*halo((d+.083)*9.));
    body+=.45*dye*halo((fissure-.545)*9.)-.26*dye*halo((fissure-.39)*9.);
    body+=milk*halo(fissure*4.)*(.58+.35*ear.z);
    c+=dye*.22*halo(d*2.2);
    c=mix(c,body,inside(d*.033));
    c+=milk*(1.-lift)*(.6+.37*ear.z)*halo(length((v-vec2(.16,-.98))*vec2(.94,3.3)));
}

void link(inout vec3 c,vec2 q,vec2 a,vec2 b,vec3 dye){
    vec2 ab=b-a;
    float u=sat(dot(q-a,ab)/max(dot(ab,ab),.000001));
    float r=length(q-a-ab*u);
    c=mix(c,dye*(.84+.20*sin(u*29.))+milk*.52*halo(r*243.),inside(r-.009));
}

void coil(inout vec3 c,vec2 q,vec2 a,vec2 b,float side){
    vec2 ab=b-a;
    float l=length(ab);
    float s=dot(q-a,ab)/l;
    float x=dot(q-a,vec2(ab.y,-ab.x))/l;
    float u=sat(s/l);
    float h=u*tau*2.+.24*sin(Time*.69);
    // Both strands meet at the linker and again at the cargo. Compensate
    // for the projected slope so the braid stays solid as the stalk tilts.
    float turn=side*.011*sin(h)*smoothstep(0.,.10,min(u,1.-u));
    float slope=(.010*3.14159*cos(u*3.14159)+side*.011*tau*2.*cos(h))/l;
    float w=(x-.010*sin(u*3.14159)-turn)/sqrt(1.+slope*slope);
    float z=side*cos(h);
    float d=length(vec2(w,max(max(-s,s-l),0.)));
    vec3 dye=mix(ember,vec3(.92,.45,.95),side*.5+.5);
    vec3 helix=dye*(.72+.24*z)+milk*(.55+.42*z)*halo((w+.003)*194.);
    c=mix(c,helix,inside(d-.007));
}

// The two leaflets of one membrane in section, with paired lipid tails
// toward the bilayer interior. Speckles stand for lumen contents.
void freight(inout vec3 c,vec2 p,float radius,float idx){
    vec2 v=p/radius;
    float r=length(v);
    float corona=halo((r-.87)*1.43)*(1.-smoothstep(1.43,1.85,r));
    c+=ember*(.21+.18*ear.x)*corona;
    if(r>1.28) return;
    float a=atan(v.y,abs(v.x)<1e-7 ? 1e-7 : v.x);
    float z=sqrt(max(0.,1.-r*r));
    float key=sat(dot(vec3(v,z),vec3(-.574,.654,.49)));
    float rim=halo((r-.772)*7.);
    float heat=sat(.42+.42*ear.x+.17*idx);
    vec3 body=mix(vec3(.251,.012,.098),ember,.45*key+.48*rim+.09*heat);
    body+=vec3(.81,.131,.012)*halo(length((v+vec2(.12,.31))*1.52))*(.51+.56*heat);
    body+=.34*rose*halo((r-.953)*14.);
    vec2 sampleAt=v/(.73+.55*z);
    for(int j=0;j<2;j++){
        vec2 g=sampleAt*(j==0?6.4:11.7)+idx*38.;
        vec2 id=floor(g);
        float seed=hash21(id+3.);
        float phase=Time*.91+seed*29.;
        vec2 o=fract(g)-.5-.257*vec2(sin(phase),cos(phase*1.4));
        float f=length(o)/(.09+.17*seed);
        float haze=halo(f*1.25)+.44*halo((f-.86)*4.7);
        body+=mix(rose,milk,seed)*haze*(.14+.32*seed+.24*ear.z)*z;
    }
    float north=halo(length((v-vec2(-.423,.51))*vec2(2.7,3.65)));
    body+=milk*(.39*north+.72*pow(key,44.)+.31*rim*key);
    body+=milk*halo((r-.781)*30.)*halo((a-2.19)*2.7)*.74;
    body+=milk*halo((r-.83)*42.)*halo((a+.84)*2.8)*.61;
    float membrane=smoothstep(.85,.89,r);
    body=mix(body,vec3(.32,.032,.084)+.32*ember*key,membrane);
    float w=fract(a*(idx<.5?104.:81.)/tau+.12*sin(Time*.68))-.5;
    float outer=length(vec2(w,(r-.978)*15.));
    float inner=length(vec2(w,(r-.881)*15.));
    float heads=halo(min(outer,inner)*2.5);
    float tails=halo((abs(w)-.133)*12.)*halo((r-.93)*21.);
    body+=(ember*.72+milk*(.35+.54*key+.24*ear.z))*(heads+.33*tails);
    body+=milk*.33*(halo((r-.983)*74.)+halo((r-.862)*79.));
    c=mix(c,body,inside((r-1.009)*radius));
    c+=ember*.42*halo((r-.995)*16.);
}

void motor(inout vec3 c,vec2 p,float cycle,float idx){
    if(abs(p.x)>.49) return;
    float f=fract(cycle);
    // A full stride of the free head spans two beta sites. The other stays put.
    float u=smoothstep(.14,.89,f);
    float air=4.*u*(1.-u);
    float rise=(.072+.013*ear.y)*air;
    vec2 fixedHead=vec2(0.,.030);
    vec2 looseHead=vec2((2.*u-1.)*step8,.030+rise);
    vec2 junction=vec2((u-.5)*step8+.021*air,.108+.042*air);
    float drift=Time*.93+idx*3.3;
    float size=.156-.033*idx+.005*ear.x;
    vec2 load=vec2((f-.5)*step8-.07+(.024+.045*ear.x)*sin(drift),
                   .398-.048*idx+.012*sin(1.53*drift)+.005*cos(f*tau));
    vec2 tail=load-vec2(0.,size*1.035);
    float swapHead=mod(floor(cycle),2.);
    vec3 coral=vec3(1.,.37,.09);
    vec3 pearl=vec3(.772,.495,1.);
    vec2 a=mix(fixedHead,looseHead,swapHead);
    vec2 b=mix(looseHead,fixedHead,swapHead);
    float shadow=halo(length((p-junction)*vec2(5.,6.)))*
                 (1.-smoothstep(.38,.44,abs(p.x-junction.x)));
    c+=ember*.14*shadow;
    if(p.y<.309 && abs(p.x)<.255){
        link(c,p,b,junction,pearl);
        link(c,p,a,junction,coral);
        coil(c,p,junction,tail,-1.);
        coil(c,p,junction,tail,1.);
        head(c,p-b,pearl,(1.-swapHead)*air);
        head(c,p-a,coral,swapHead*air);
        vec2 cap=(p-tail)*vec2(.76,1.3);
        float d=length(cap)-.021;
        c=mix(c,ember+milk*.64*halo(d*234.),inside(d));
    }
    freight(c,p-load,size,idx);
}

void main(){
    px=1.05/Size.y;
    ear=.14*vec3(Bass,Mids,Highs)+.86*vec3(band(3,0),band(14,3),band(25,6));
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    vec2 q=mat2(.990216,-.139543,.139543,.990216)*p;
    q.y+=.155;
    float t=Time;
    float cycle=.89*t;
    float cam=.302+.118*sin(t*.219);
    float site=cam+step8*(.5-fract(cycle));
    float rear=site+step8*(floor(cycle+.34)-floor(cycle)-9.);

    vec3 c=mix(vec3(.034,.008,.061),vec3(.161,.027,.111),halo(q.y*2.-.62));
    c+=vec3(.072,.028,.129)*halo((q.x+.48)*1.88);
    c+=farTube(vec2(p.x,p.y-.324+.206*p.x),.116,t*.17)*.63;
    c+=farTube(vec2(p.x,p.y+.189-.52*p.x),.092,t*.146)*.6;
    c+=farTube(vec2(p.x,p.y-.06-.094*p.x),.059,t*.14)*.52;
    c+=motes(q*3.3+vec2(.104*t,0.),.145,t)*.64;
    c+=motes(q*8.1+vec2(.35*t,1.2),.063,t)*.87;
    c+=motes(q*18.+vec2(.58*t,4.2),.049,t)*.91;
    float warmth=halo((q.x-cam)*4.3)+.7*halo((q.x-cam+9.*step8)*4.9);
    rail(c,q,site,warmth);
    motor(c,q-vec2(rear,0.),cycle+.34,1.);
    motor(c,q-vec2(site,0.),cycle,0.);
    c*=1.-.32*dot(p,p);
    c+=.015*(hash21(floor(uv*Size))-.5);
    color=vec4(clamp(c,0.,1.),1.);
}
