#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
out vec4 color;
uniform float Time, Bass, Mids, Highs;
uniform vec2 Size;
uniform sampler2D Sound;
uniform float SoundNow;

const float tau=6.283185307;
const float pi=3.141592654;
float bass,mid,treble;
int latest;
float sq(float x){return x*x;}
float sat(float x){return clamp(x,0.,1.);}
float g(float x,float w){return exp2(-sq(x/w));}
float hash(vec2 v){
    vec3 n=fract(v.xyx*vec3(.3267,.1269,.1738));
    n+=dot(n,n.yzx+17.32);
    return fract((n.x+n.z)*n.y);
}
float notes(int pitch,int lag){
    int x=latest-lag+128;
    float a=0.;
    for(int i=0;i<7;i++)a+=texelFetch(Sound,ivec2((x-i)%64,pitch),0).r;
    return sat(a/7.);
}
void tune(){
    latest=int(SoundNow<1.?floor(fract(SoundNow)*64.):mod(floor(SoundNow),64.));
    bass=.78*notes(3,0)+.22*Bass;
    mid=.81*notes(14,3)+.19*Mids;
    treble=.77*notes(26,6)+.23*Highs;
}

// ANTIQUITY ON AIR  /  4 Shapes and curves + 5 Bend the space.
// The mixer is a mechanical tri-vision sign. Each face owns a different
// live landscape, and every strip carries its own delayed version of the cut.
const vec3 wine=vec3(.142,.025,.149), black=vec3(.021,.013,.066);
const vec3 lapis=vec3(.011,.095,.312), sea=vec3(.017,.519,.702);
const vec3 ochre=vec3(.99,.472,.102), clay=vec3(.827,.164,.068);
const vec3 ivory=vec3(.987,.935,.702), gold=vec3(1.,.722,.221);
float px;
float cut(float d){return 1.-smoothstep(-px,px,d);}
float band(float d,float w){return cut(abs(d)-w);}
float tline(vec2 p,vec2 a,vec2 b){
    vec2 e=b-a;
    return length(p-a-e*sat(dot(e,p-a)/dot(e,e)));
}
float grain2(vec2 p){
    vec2 i=floor(p),x=fract(p);
    x=x*x*(3.-2.*x);
    return mix(mix(hash(i),hash(i+vec2(1,0)),x.x),
               mix(hash(i+vec2(0,1)),hash(i+1.),x.x),x.y);
}
vec3 pyramid(vec3 c,vec2 p,float size,float key){
    p/=size;
    if(abs(p.x)>1.22||abs(p.y)>.98) return c;
    float x=p.x+.28*(.87-p.y);
    float d=max(max(-p.y,(p.x-.90)+1.04*p.y),-p.x-1.164+.1+1.22*p.y);
    float block=(p.y+max(x,0.)*.05)*34.;
    float v=fract(block);
    float id=floor(block);
    float brick=hash(vec2(floor(17.*x+mod(id,2.)*.46),id));
    float tooth=smoothstep(.04,.14,v)*(1.-smoothstep(.85,.96,v));
    vec3 east=mix(wine,clay,.236+.24*brick+.18*tooth);
    vec3 west=mix(clay,ivory,.30+.23*brick+.14*tooth);
    vec3 face=mix(east,west,smoothstep(.0,.009,x));
    face=mix(face,ivory,.76*smoothstep(.786,.806,p.y));
    face+=gold*.3*g(x,.006);
    return mix(c,face*key,cut((d-.008*tooth)*size));
}
vec3 desert(vec2 p,float time,float h){
    p.x+=.039*sin(.25*time);
    vec3 c=mix(ochre,wine,smoothstep(-.077,.654,p.y));
    float clouds=grain2(p*vec2(1.85,21.)-vec2(.091*time,0.));
    c+=gold*.22*smoothstep(.46,.84,clouds);
    vec2 ray=p-vec2(.334,.215+.061*sin(.35*time));
    float r=length(ray);
    float disk=.183+.021*h;
    float a=atan(ray.y,ray.x+.00001);
    c+=ochre*.28*g(r-disk,.119);
    c+=gold*(.45*band(r-disk-.014,.0018)+.26*band(r-disk-.028,.001));
    c+=gold*.27*pow(.5+.5*cos(68.*a),5.)*g(r-disk-.023,.031);
    c=mix(c,ivory,cut(r-disk));
    float m=-.074+.03*sin(7.*p.x)+.12*grain2(p*vec2(4.,0.));
    c=mix(c,clay,cut(p.y-m));
    c=pyramid(c,p-vec2(.677,-.175),.289,.88);
    c=pyramid(c,p-vec2(.199,-.226),.386,.97);
    c=pyramid(c,p-vec2(-.349,-.261),.591,1.);
    for(int j=0;j<5;j++){
        float k=float(j);
        float dune=-.151-.067*k+.052*sin(4.*p.x+1.65*k-.093*time)+.042*sin(6.*p.x+.065*time);
        float st=p.y-dune;
        vec3 sand=mix(clay,wine,.195*k)+ochre*.26*g(st+.013,.041);
        float ripple=.5+.5*cos(496.*st+6.*p.y);
        sand*=.85+.12*ripple;
        c=mix(c,sand,cut(st));
        c+=gold*.46*band(st,.0012);
    }
    return c;
}
vec3 obelisk(vec3 c,vec2 q,float lift){
    float d=max(abs(q.x)-.028+.017*q.y,max(-q.y,q.y+.97*abs(q.x)-lift));
    vec3 m=mix(black,vec3(.411,.258,.624),smoothstep(-.01,-.007,q.x));
    float stripe=abs(fract(q.y*33.)-.5);
    m+=gold*.45*band(stripe*.028,.001)*band(q.x-.007,.005);
    m=mix(m,gold*.92,smoothstep(lift-.03,lift-.027,q.y));
    c=mix(c,m,cut(min(d,max(abs(q.x)-.044,abs(q.y)-.041))));
    c+=gold*.57*g(d,.0025);
    return c;
}
vec3 nightRiver(vec2 p,float time,float h){
    vec2 z=p;
    float r=p.y+.241;
    float wet=step(r,0.);
    z.y=abs(r);
    z.x+=wet*.023*sin(360.*r-1.45*time+6.*sin(40.*r));
    vec3 c=mix(vec3(.964,.312,.549),lapis,smoothstep(.0,.525,z.y));
    vec2 m=z-vec2(-.13,.41);
    float a=atan(m.y,m.x+.0001);
    float len=length(m);
    c=mix(c,black,smoothstep(.34,.93,len));
    vec2 star=vec2(a/tau*97.+.76*time,len*24.);
    float v=hash(floor(star));
    float dotR=length(fract(star)-.5);
    c+=ivory*(.27+.42*h)*smoothstep(.61,.99,v)*g(dotR,.115);
    float line=abs(fract(star.y*.5)-.5);
    c+=vec3(.115,.511,1.)*.31*g(line,.027)*smoothstep(.2,.34,len);
    c+=gold*.49*g(len-.167,.022);
    c=mix(c,ivory,cut(len-.167));
    c=mix(c,lapis,cut(length(m-vec2(.054,.021))-.151));
    for(int i=0;i<3;i++){
        float k=float(i);
        float st=.113-.035*k+.038*sin(4.*p.x+4.1*k)+.09*grain2(z*vec2(4.+k*3.,0.)+k);
        c=mix(c,mix(lapis,black,.43*k),cut(z.y-st));
    }
    for(int k=0;k<5;k++)
        c=obelisk(c,z-vec2(.434*float(k-2),0.),.41+.086*sin(8.91*float(k)));
    c*=1.-wet*(.46+.31*hash(vec2(floor(p.y*360.),12.)));
    c+=vec3(.253,.815,.984)*wet*g(m.x,.164)*pow(.5+.5*sin(214.*r+1.3*time+12.*grain2(p*12.)),4.)*.56;
    c+=gold*band(r,.0019);
    return c;
}
vec3 marble(vec2 p,float time,float h){
    vec2 z=p;
    z.x+=.13*sin(.223*time);
    float n=grain2(p*vec2(5.,20.)-vec2(.16*time,0.));
    vec3 c=mix(vec3(.921,.675,.541),sea,smoothstep(-.212,.438,z.y));
    c+=ivory*.38*smoothstep(.61,.85,n);
    // Two distant banks and a sunlit sea behind the colonnade.
    float land=-.138+.084*grain2(vec2(4.*z.x,0.))+.034*sin(12.*z.x+.9);
    c=mix(c,lapis*.94,cut(z.y-land));
    c=mix(c,sea*(.52+.4*n)+vec3(.04,.163,.047),cut(z.y+.111));
    c+=ivory*cut(z.y+.128)*g(z.x+.41,.34)*pow(.5+.5*sin(z.y*257.+12.*n+1.42*time),4.)*.79;
    // Opposite faces of a fluted shaft admit two light sources.
    float count=z.x/.295;
    float j=floor(count+.5);
    float x=.295*(count-j);
    float width=.069-.028*(z.y+.27);
    float q=x/width;
    float f=asin(clamp(q,-1.,1.))/pi;
    float vein=grain2(z*vec2(36.,15.));
    float flute=sq(sin(11.*pi*f));
    float light=sat(.74-.25*q-.29*q*q+.138*flute);
    vec3 column=mix(vec3(.144,.174,.335),ivory,(.72+.23*vein)*light);
    column+=ivory*.132*flute;
    float d=max(abs(x)-width,abs(z.y)-.297);
    c=mix(c,column,cut(d));
    float edge=abs(z.y)-.281;
    float pad=max(abs(x)-(.074+.023*smoothstep(.0,.03,edge)),abs(edge-.014)-.036);
    c=mix(c,ivory*(.52+.22*flute+.145*cos(391.*edge)),cut(pad));
    float rise=abs(z.y)-.329;
    vec3 lintel=mix(lapis,ivory,.34+.39*smoothstep(.0,.095,rise));
    lintel+=ochre*(.41*band(rise-.013,.0024)+.42*band(rise-.089,.003));
    lintel+=ivory*.15*cos(235.*rise);
    // Meander frets wrap continuously around the lintel.
    vec2 ornament=vec2((fract(12.*z.x)-.5)*.083,(rise-.052));
    float filigree=tline(ornament,vec2(-.042,-.023),vec2(.012,-.023));
    filigree=min(filigree,tline(ornament,vec2(.012,-.023),vec2(.012,.008)));
    filigree=min(filigree,tline(ornament,vec2(.012,.008),vec2(-.017,.008)));
    filigree=min(filigree,tline(ornament,vec2(-.017,.008),vec2(-.017,-.008)));
    filigree=min(filigree,tline(ornament,vec2(-.032,-.008),vec2(-.017,-.008)));
    filigree=min(filigree,tline(ornament,vec2(-.032,-.008),vec2(-.032,.023)));
    filigree=min(filigree,tline(ornament,vec2(-.032,.023),vec2(.027,.023)));
    filigree=min(filigree,tline(ornament,vec2(.027,.023),vec2(.027,-.023)));
    filigree=min(filigree,tline(ornament,vec2(.027,-.023),vec2(.042,-.023)));
    lintel+=gold*cut(filigree-.0035)*(.61+.14*h);
    c=mix(c,lintel,cut(-rise));
    return c;
}
void main(){
    tune();
    float ar=Size.x/Size.y;
    vec2 p=(uv-.5)*vec2(ar,1.);
    float pitch=ar/10.;
    float row=floor(p.x/pitch+.5);
    float x=p.x-pitch*row;
    vec3 c=black;
    float depth=-1.;
    // Test the visible faces of the adjacent independently turning prisms.
    float U=0., V=0., L=0., key=0., gain=0., seam=0.;
    for(int k=-1;k<=1;k++){
        float i=row+float(k);
        float h=notes(int(clamp(16.+2.*i,1.,30.)),int(clamp(23.+4.*i,0.,50.)));
        float angleTime=(Time-.361*i+.051*h+.022*bass)/5.48;
        float cutover=smoothstep(.099,.521,fract(angleTime));
        float angle=(floor(angleTime)+cutover)*tau/3.;
        for(int j=0;j<3;j++){
            float a=angle-tau*float(j)/3.;
            float n=cos(a),t=sin(a);
            if(n<.001) continue;
            float offset=(x-pitch*float(k))/pitch;
            float loc=(offset-.282*t)/n;
            float z=.282*n-loc*t;
            if(abs(loc)>.488||z<=depth) continue;
            U=(i+loc)*pitch;
            V=p.y*(1.-.114*(z-.282));
            L=n; key=float(j); gain=h;
            depth=z;
            seam=.488-abs(loc);
        }
    }
    if(depth>-.999){
        px=1./Size.y;
        vec2 q=vec2(U,V);
        float shimmer=.00115*mid*sin(q.y*51.+Time*.71+U);
        q.x+=shimmer;
        if(key<.5) c=desert(q,Time,gain);
        else if(key<1.5) c=nightRiver(q,Time,gain);
        else c=marble(q,Time,gain);
        c*=.48+.49*L;
        c+=ivory*.211*g(L-.811,.083);
        c*=smoothstep(.0,.021,seam)*.36+.64;
        c+=gold*(.43+.28*treble)*g(seam-.012,.009);
        c+=gold*.32*band(abs(V)-.477,.0018);
        c*=.961+.039*cos(gl_FragCoord.y*2.7);
    }
    c*=1.-.36*dot(uv-.5,uv-.5);
    c+=.033*(hash(gl_FragCoord.xy)-.5);
    color=vec4(clamp(c,0.,1.),1.);
}
