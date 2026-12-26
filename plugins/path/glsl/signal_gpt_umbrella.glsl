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

// Title: Forecast for the Front Row
// Cue: Look up. Low sound spreads the canopy and older high notes send a second shower along the ribs.
// Still: 9.4
// B4. A spectator's shelter as an instrument. All rain is drawn here.
float rnd(vec2 c){
    vec3 r=fract(c.xyx*vec3(.11451,.10359,.17369));
    r+=dot(r,r.yxz+22.1);
    return fract((r.y+r.z)*r.x);
}
float soft(vec2 p){
    vec2 u=fract(p),i=floor(p);
    u=u*u*(3.-2.*u);
    return mix(mix(rnd(i),rnd(i+vec2(1.,0.)),u.x),
               mix(rnd(i+vec2(0.,1.)),rnd(i+1.),u.x),u.y);
}
float seg(vec2 p,vec2 a,vec2 b){
    vec2 q=p-a, v=b-a;
    return length(q-v*sat(dot(q,v)/max(dot(v,v),1e-5)));
}
float bell(float d,float w){ d/=w; return exp(-d*d); }
const vec3 bronze=vec3(.214,.082,.094), stem=vec3(.063,.039,.085), drip=vec3(.724,.922,1.);
const int ribs=16;
const float stepA=TAU/float(ribs);
void main(){
    float t=Time;
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    float bass=.994*env(3,2.)+.006*Bass;
    float roll=.994*env(11,11.)+.006*Mids;
    float treble=.94*env(26,4.)+.06*Highs;
    float gust=.5+.35*sin(.48*t+.6*sin(.28*t))+.15*sin(.93*t);
    float open=.5+.39*sin(.52*t)+.11*cos(.23*t);
    float radius=.632+.096*open+.059*bass;
    float slant=.423+.09*open+.082*bass;
    float tilt=-.145+.24*gust;
    vec2 apex=vec2(-.099+.14*gust,.051+.025*sin(.33*t));
    vec2 center=vec2(.42*(gust-.52),.273+.115*open);
    mat2 lens=rot(tilt)*mat2(radius,0.,0.,radius*slant);
    mat2 invLens=mat2(1./radius,0.,0.,1./(radius*slant))*rot(-tilt);
    vec2 z=invLens*(p-apex)+center;
    float spin=.33*sin(.23*t)+.21*roll+.102*cos(.37*t);
    float angle=atan(z.y,z.x+1e-7)-spin;
    float panel=mod(floor(angle/stepA),float(ribs));
    float u=fract(angle/stepA);
    float r=length(z);
    float bellied=4.*u*(1.-u);
    float a=stepA*panel+spin;
    vec2 end0=lens*(vec2(cos(a),sin(a))-center);
    vec2 end1=lens*(vec2(cos(a+stepA),sin(a+stepA))-center);
    // The edge is a shallow catenary. Every gore receives a different delayed note.
    float soaked=env(6+int(panel),2.4*panel);
    float hiss=env(29-int(panel/2.),16.+1.7*panel);
    float hem=1.-bellied*(.069+.022*soaked+.011*sin(t+panel));
    float storm=soft(2.1*p+vec2(-t*.047,0.))+.33*soft(7.*p+vec2(-t*.119,.071*t));
    vec3 c=mix(vec3(.028,.023,.137),vec3(.162,.403,.636),sat(.56+.63*p.y+.48*(storm-.55)));
    c+=vec3(.05,.068,.142)*bell(p.x+.37,.33);
    // Wind laces three depths of the storm. Each shaft fades before wrapping.
    for (int k=0;k<3;k++){
        float i=float(k);
        vec2 cloud=vec2(p.x-p.y*(.16+.18*gust),p.y+(.34+.21*i)*t)*vec2(41.-8.*i,5.-i);
        cloud.y+=rnd(vec2(floor(cloud.x),i));
        vec2 cell=floor(cloud);
        float shift=rnd(cell);
        vec2 drop=fract(cloud)-vec2(.13+.74*shift,.5);
        float trace=bell(drop.x,.027+.006*i)*bell(drop.y,.092+.084*shift);
        c+=drip*(.062+.052*i+.067*treble)*shift*trace;
    }
    float sun=bell(z.x+.36,.88)*bell(z.y-.48,1.);
    vec3 saffron=mix(vec3(.672,.133,.082),vec3(1.,.792,.364),sun*.8+.34);
    vec3 ruby=mix(vec3(.417,.063,.147),vec3(.982,.312,.109),sun*.65+.32);
    vec3 paper=mix(saffron,ruby,.69*mod(panel,2.));
    float fold=.76+.165*bellied+.125*sqrt(r)+.039*sin(TAU*u+.35);
    paper*=fold*(.96+.05*storm);
    float thread=.009*cos(uv.x*1201.)+.007*cos(uv.y*943.);
    paper+=thread;
    // Locally seeded concentric ripples are interrupted by the sewn channels.
    // A second interval uses the high register of the previous shower.
    float wave=0., shadow=0.;
    for(int i=0;i<3;i++){
        float n=float(i);
        vec2 field=z*(3.6+2.8*n)+vec2(n*3.91,n*5.7);
        vec2 id=floor(field);
        float random=rnd(id+n);
        float tick=t*(.33+.45*random)+23.*random;
        float m=fract(tick);
        vec2 origin=.5+.34*(vec2(rnd(id+floor(tick)),rnd(id.yx+floor(tick)+.83))-.5);
        float rho=length(fract(field)-origin);
        float life=sin(PI*m)*smoothstep(.18,.59,random+(i==0?.3:soaked*.16+hiss*.31));
        life*=1.-smoothstep(.255,.325,rho);
        float d=rho-.302*m;
        float impact=bell(d,.016+.011*n)-.61*bell(d+.034,.021+.01*n);
        wave+=life*impact;
        shadow+=life*bell(d,.057);
    }
    paper*=1.-.138*shadow;
    paper+=vec3(.384,.41,.23)*wave*(.36+.6*bellied+.42*hiss);
    // The thread and wet rim receive the last travelling ring.
    float rib=min(seg(p-apex,-lens*center,end0),seg(p-apex,-lens*center,end1));
    float hemline=(r-hem)*radius;
    paper=mix(paper,bronze,mask(hemline+.017)*mask(-hemline-.029));
    paper=mix(paper,vec3(.981,.728,.446),mask(abs(hemline+.023)-.002));
    paper=mix(paper,stem,mask(hemline+.063)*mask(-hemline-.069));
    float stitch=abs(fract(u*15.)-.5);
    paper=mix(paper,stem,mask(abs(hemline+.082)-.0015)*smoothstep(.23,.27,stitch));
    paper*=1.-.38*bell(rib,.012);
    paper=mix(paper,stem,mask(rib-.0041));
    c=mix(c,paper,mask(hemline));
    c=mix(c,drip,.77*mask(abs(hemline)-.0015));
    // The water falls from the physical tips, whose endpoints are shared
    // with the ribs and the compression struts.
    vec2 hub=apex-lens*center;
    vec2 socket=hub+vec2(.087-.18*gust,-.208+.108*open+.048*bass);
    float strut=2., joint=2.;
    for(int k=0;k<ribs;k++){
        float i=float(k);
        float b=spin+stepA*i;
        vec2 ray=lens*vec2(cos(b),sin(b));
        vec2 clip=hub+ray*.534;
        vec2 point=hub+ray;
        strut=min(strut,seg(p,socket,clip));
        joint=min(joint,length(p-clip));
        float phase=fract(t*(.437+.128*cos(i*3.))+i*.686);
        vec2 dd=p-point-vec2(.102*phase*phase*(gust+.2),-.99*phase*phase);
        float collected=hist(6+k,2.4*i+14.5*phase);
        float drop=length(dd*vec2(1.,.58))-.0048-.0022*treble-.0031*collected;
        c=mix(c,drip,(1.-smoothstep(.72,.98,phase))*mask(drop));
        float extra=length((dd+vec2(.002,-.041*phase))*vec2(1.,.71));
        c=mix(c,drip,collected*(1.-smoothstep(.72,.98,phase))*mask(extra-.005));
        c=mix(c,stem,mask(length(p-point)-.009));
        c=mix(c,drip,mask(length(p-point+vec2(0.,.009))-.0044));
    }
    c=mix(c,stem,mask(strut-.003));
    c=mix(c,bronze,mask(joint-.008));
    c=mix(c,vec3(.97,.74,.41),mask(joint-.0033));
    vec2 shaft=normalize(socket-hub);
    float rail=seg(p,hub,hub+shaft*1.14);
    c=mix(c,stem,mask(rail-.014));
    c=mix(c,vec3(.74,.442,.216),mask(seg(p+vec2(.008,0.),hub,hub+shaft*1.14)-.002));
    float knobs=min(length(p-hub),length(p-socket));
    c=mix(c,stem,mask(knobs-.03));
    c=mix(c,bronze,mask(knobs-.022));
    c=mix(c,vec3(.96,.667,.327),mask(abs(knobs-.015)-.0024));
    float grain=rnd(floor(uv*Size))-.5;
    color=vec4(clamp(c*(1.-.339*dot(p,p))+.057*grain,0.,1.),1.);
}
