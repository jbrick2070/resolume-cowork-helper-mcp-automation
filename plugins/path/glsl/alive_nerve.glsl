#version 410 core
// Drawn for this plugin by Codex (GPT-6.3 Astra) after docs/SHADER_RECIPES.md.
// Living signals 01  /  Saltatory conduction in a peripheral nerve
// Recipes 4 (shapes and curves) and 5 (bend the space).
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

// The head may be a normalized x in [0,1) or a zero-based column index.
int latest(){return int(SoundNow<1.0 ? floor(64.0*fract(SoundNow)) : mod(floor(SoundNow),64.0));}

const vec3 ice = vec3(.43,.85,1.);
const vec3 amber = vec3(1.,.483,.073);
const vec3 ivory = vec3(1.,.91,.58);

float sq(float x){return x*x;}
float bell(float x){return exp2(-x*x);}
float inside(float d,float w){return 1.-smoothstep(-w,w,d);}
float mark(float x,float r,float w){return inside(abs(x)-r,w);}
float speck(vec2 a){
    vec3 u=fract(a.xyx*vec3(.0739,.119,.0741));
    u+=dot(u,u.zyx+19.84);
    return fract((u.x+u.z)*u.y);
}
// Eight neighbouring columns avoid sudden changes as the write head wraps.
float envelope(int pitch,int ago){
    int column=latest()-ago;
    float e=0.;
    for(int k=0;k<8;++k)
        e+=texelFetch(Sound,ivec2((column-k+128)%64,pitch),0).r;
    return clamp(e*.125,0.,1.);
}

// A lenticular Schwann nucleus in the outer collar of each internode.
vec3 nucleus(vec3 base,vec2 z,float w){
    z.y+=.003*sin(32.*z.x);
    vec2 v=z/vec2(.097,.021);
    float d=(length(v)-1.)*.021;
    if(d>.009) return base;
    float fleck=speck(floor(z*vec2(355.,530.)));
    float inclusions=length((z-vec2(.029,.003))*vec2(.76,1.));
    vec3 stain=vec3(.175,.08,.415)+vec3(.28,.19,.36)*
               (.7*fleck+.35*sin(v.x*10.+2.*v.y)+.42*v.y);
    stain+=vec3(.53,.42,.58)*bell((inclusions-.005)*650.);
    stain+=vec3(.16,.17,.32)*bell((d+.003)*520.);
    return mix(base,stain,inside(d,w))+
           vec3(.54,.64,.96)*mark(d,.0009,w);
}

// The dark bore contains faint longitudinal filaments. Gold denotes voltage
// spread, so the travelling crest need not carry a stream of sodium with it.
vec3 axoplasm(vec2 p,float r,float age,float between,float low,float treble,float w){
    float v=p.y/r;
    float lane=8.*v+.24*sin(16.*p.x+4.*v)+.12*sin(39.*p.x+8.*v);
    float jitter=speck(vec2(floor(lane),27.));
    float filament=bell((fract(lane)-.22-.5*jitter)*5.);
    float thread=filament*(.5+.5*sin(38.*p.x+51.*jitter));
    float fleck=speck(floor(vec2(225.*p.x,lane)));
    float bead=thread*pow(fleck,8.);
    vec3 c=vec3(.028,.044,.14)+vec3(.033,.12,.186)*
           (.42+.5*v*v+.46*thread+.65*bead+.36*jitter);
    c+=vec3(.11,.32,.39)*bell((1.-abs(v))*9.);
    float curve=.072*sq(v)+.009*sin(13.*v+.8);
    float lag=age-curve;
    float peak=bell(lag/(.076+.038*low));
    float tail=bell(max(lag,0.)/(.285+.16*low))*smoothstep(-.09,.09,lag);
    float leading=bell((lag+.056)*46.);
    float fade=1.-.47*between;
    float detail=.40+.44*thread+.37*filament+.52*bead;
    float reach=.12+.32*bell(v*1.9)+.42*abs(v);
    c*=1.-.6*bell((age-.51)*5.);
    c+=fade*amber*(tail*(.37+.44*low)*detail+peak*(reach+detail*.26));
    c+=fade*ivory*(leading*(.56+.33*treble)+peak*(.24+.46*treble)*detail);
    c+=fade*vec3(.42,.115,.038)*tail*bell(v*3.);
    return c;
}

// In a lengthwise cut each compact wrap turns down to contact the axon.
// The circular turn and the straight portion have a common tangent.
vec3 sheath(vec3 base,vec2 p,float x,float h,float mid,float w){
    float lip=.106+.003*sin(14.*p.x);
    vec2 arc=vec2(min(0.,x-lip),h-.007);
    float radius=length(arc);
    float crown=.002*sin(29.*p.x+2.)+.001*sin(53.*p.x+1.8);
    float l=radius/(.0083+crown*.05);
    float edge=radius-(.065+crown);
    float upper=step(0.,p.y);
    float exposure=.43+.26*upper+.17*sin(8.*p.x+43.*p.y)+
                   .19*cos(23.*p.x-32.*p.y);
    float turn=smoothstep(.0,.064,-arc.x);
    float ridge=cos(6.2831853*(l+.13));
    float shine=bell((fract(l+.28)-.52)*6.)/(1.+135.*w);
    float film=bell((radius-.055)*47.);
    vec3 enamel=mix(vec3(.026,.072,.258),vec3(.063,.434,.71),film);
    enamel*=.51+.5*exposure+.23*ridge;
    enamel+=ice*shine*(.19+.68*exposure+.27*turn+.2*mid);
    enamel+=vec3(.34,.46,.57)*bell((radius-.061)*580.)*(.46+.67*exposure);
    enamel+=vec3(.034,.15,.29)*turn;
    // Rounded cytoplasm-filled pockets along the paranode.
    float loops=length(vec2((fract(l+.13)-.5)*.0083,h-.007));
    float low=inside(h-.008,w);
    vec3 pockets=vec3(.058,.17,.34)+ice*(.64*bell((loops-.0031)*900.)+
                  .42*bell(loops*370.));
    enamel=mix(enamel,pockets,low);
    float mask=inside(max(max(edge,.003-h),.004-radius),w);
    vec3 c=mix(base,enamel,mask);
    c+=ice*.49*mark(edge,.00083,w)*smoothstep(.002,.007,h);
    return c;
}

// Three channel pairs per enlarged node. White beads enter the axoplasm
// while the channel is open, then the pore dims through its refractory phase.
vec3 influx(vec3 c,float x,float h,float age,float high,float mid,float w){
    float channel=clamp(floor(x/.024+.5),-1.,1.);
    float dx=x-channel*.024;
    float a=age-.021*channel;
    float openGate=bell(a*7.);
    float reset=bell((a-.32)*5.);
    float slot=abs(dx)-.003-.004*openGate;
    float wall=length(vec2(slot*.9,h*.36));
    float body=inside(wall-.0036,w);
    vec3 gate=mix(vec3(.13,.62,.82),ivory,openGate);
    c*=1.-.84*bell(dx*122.)*mark(h,.011,w);
    c=mix(c,gate*(1.-.71*reset),body);
    c+=gate*.4*bell(wall*180.);
    float y=.046-.35*a;
    float path=h-y;
    float life=bell((a-.1)*4.2);
    // Successive beads in a volley have the same direction of travel.
    float offset=abs(fract(path/.031+.5)-.5)*.031;
    float train=bell((h+.35*a)*16.)*life;
    float d=length(vec2(dx,offset));
    c+=amber*bell(dx*76.)*train*(.42+.48*mid);
    c+=ivory*train*(inside(d-.0042-.0012*high,w)+.97*bell(d*134.));
    return c;
}

vec3 nerve(vec3 base,vec2 p,float pitch,float offset,float depth,float phase,vec3 sound){
    float w=(.82+1.9*(1.-depth))/(Size.y*depth);
    p/=depth;
    if(abs(p.y)>.285) return base;
    float station=p.x/pitch+offset;
    float nearest=floor(station+.5);
    float dx=(station-nearest)*pitch;
    float x=abs(dx);
    float center=(fract(station)-.5)*pitch;
    float r=.051+.021*smoothstep(.027,.185,x)+.0024*sin(20.*p.x+.58);
    float h=abs(p.y)-r;
    float age=mod(phase-station+1.225,2.45)-1.225;
    float nodeAge=mod(phase-nearest+1.225,2.45)-1.225;
    float firing=bell(nodeAge*5.7);
    float between=station-nearest+1.-smoothstep(-.05,.05,dx);
    vec3 c=base;
    if(h<.006){
        vec3 core=axoplasm(p,r,age,between,sound.x,sound.z,w);
        c=mix(base,core,inside(h,w));
    }
    float axolemma=mark(h,.0014,w)+.39*bell(h*235.);
    c+=axolemma*mix(ice*.64,amber*1.36,bell(age*6.));
    if(h>.001 && h<.081) c=sheath(c,p,x,h,sound.y,w);
    float side=mod(floor(station),2.)<.5 ? 1. : -1.;
    float mound=bell(center*10.5)*step(0.,p.y*side);
    float arch=length(vec2(min(x-.105,0.),max(h-.007,0.)))-
               (.070+.002*sin(29.*p.x+2.)+.001*sin(53.*p.x+1.8)+.043*mound);
    c+=ice*(.34*mark(arch,.00074,w)+.14*bell(arch*142.)+.057*bell(arch*32.))*
       smoothstep(-.001,.012,h);
    if(p.y*side>.13 && abs(center)<.118)
        c=nucleus(c,vec2(center,p.y*side-r-.093),w);
    if(x<.052) c=influx(c,dx,h,nodeAge,sound.z,sound.y,w);
    float field=bell(dx*10.)*bell(h*13.);
    float scatter=mix(.25,1.,smoothstep(-.008,.034,h));
    c+=amber*field*firing*(.52+.42*sound.x)*scatter;
    c+=vec3(.37,.087,.014)*bell(dx*6.)*bell(p.y*7.)*firing*scatter;
    float opacity=1.-smoothstep(.206,.283,abs(p.y));
    return mix(base,c*depth,opacity);
}

void main(){
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    vec3 signal=vec3(envelope(3,0),envelope(14,5),envelope(26,10));
    vec3 s=.77*signal+.23*clamp(vec3(Bass,Mids,Highs),0.,1.);
    float t=Time;
    float x=dot(p,vec2(.9359,.3523));
    float y=dot(p,vec2(-.3523,.9359));
    float bow=.089*sin(4.32*x+.20+.27*sin(t*.27))+.025*cos(6.2*x-1.15);
    float z=y-bow;
    // Endoneurial fibres, farther from the focal plane.
    float strand=51.*(y-.61*bow+.018*sin(7.*x-3.*y+.21*t));
    float dye=speck(vec2(floor(strand),13.));
    float light=bell((fract(strand)-.5)*4.)*(.24+.75*dye);
    vec3 c=vec3(.014,.028,.077)+vec3(.029,.09,.136)*
           (.37+.26*sin(4.*x-20.*y)+.45*light);
    float grit=speck(floor(vec2(x,y)*Size.y));
    c+=vec3(.015,.026,.044)*(grit-.5);
    float farSide=z<0. ? -1. : 1.;
    float farY=z-.55*farSide+.037*sin(6.*x+farSide*1.9);
    c=nerve(c,vec2(x,farY),.83,.17,.45,.42*t+farSide*1.2,s);
    float nearY=z-.329*farSide+.041*sin(5.42*x+1.43*farSide);
    c=nerve(c,vec2(x,nearY),.885,.21*farSide,.68,.49*t+.92*farSide+.038*s.y,s);
    c=nerve(c,vec2(x,z),.768,.5,1.,.52*t-1.05+.064*s.x,s);
    c*=1.-.38*dot(uv-.5,uv-.5);
    // Roll off only the strongest light where voltage and ions coincide.
    vec3 hot=max(c-.72,vec3(0.));
    c=min(c,vec3(.72))+.28*(1.-exp2(-4.3*hot));
    color=vec4(clamp(c,0.,1.),1.);
}
