#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

const float PI=3.14159265, TAU=6.2831853;
float aa,low,mid,high;
float sat(float x){return clamp(x,0.,1.);}
float sq(float x){return x*x;}
float ink(float d){return 1.-smoothstep(-aa,aa,d);}
float halo(float d,float width){return exp2(-abs(d)/width);}
float bell(float d,float w){return exp2(-sq(d/w));}
float hash(vec2 p){
    vec3 k=fract(p.xyx*vec3(.22191,.34972,.65971));
    k+=dot(k,k.yzx+33.917);
    return fract((k.x+k.z)*k.y);
}
float field(vec2 p){
    vec2 a=floor(p),b=fract(p);
    b=b*b*(3.-2.*b);
    return mix(mix(hash(a),hash(a+vec2(1,0)),b.x),
             mix(hash(a+vec2(0,1)),hash(a+1.),b.x),b.y);
}
float readBand(int pitch, int ago) {
    int now=int(SoundNow<1.?floor(fract(SoundNow)*64.):mod(floor(SoundNow),64.));
    float s=0.;
    for(int k=0;k<8;k++)
        s+=texelFetch(Sound,ivec2((now+128-k-ago)%64,pitch),0).r;
    return sat(s*.125);
}
float box(vec2 z,vec2 b){
    vec2 q=abs(z)-b;
    return length(max(q,0.))+min(max(q.x,q.y),0.);
}
float rod(vec2 p,vec2 a,vec2 b){
    vec2 u=b-a;
    return length(p-a-u*sat(dot(p-a,u)/max(.0000001,dot(u,u))));
}

// THREE DEPARTURES / Held Time 02
// 4 Shapes and curves + 5 Bend the space
// The train runs once. The landscape contains three mutually exclusive
// exposures. A passing foreground pole moves the splice across the glass.
const vec3 dark=vec3(.019,.036,.077), brass=vec3(.976,.582,.208);
const vec3 frost=vec3(.858,.978,.848),rose=vec3(.96,.155,.253);
const vec3 coal=vec3(.022,.072,.118);
float roundBox(vec2 p,vec2 b,float r){return box(p,b-r)-r;}
vec3 palette(float key,vec3 a,vec3 b,vec3 c){
    key=mod(key,3.);
    return key<1.?mix(a,b,key):(key<2.?mix(b,c,key-1.):mix(c,a,key-2.));
}
float relief(vec2 s){
    return .54*field(s)+.293*field(s*2.21+21.)+.167*field(s*5.87+38.);
}
float bolt(vec2 p,float r){
    return ink(length(p)-r)*(.34+.5*sat(p.y/r+.5))*sat(.57+1.9*abs(sin((p.x+.64*p.y)*170.)));
}
vec3 fir(vec3 bg, vec2 p, float seed, vec3 tint){
    // Narrow cypress in uneven profile, a few thin ochre shoots at the top.
    float id=floor(p.x);
    float h=hash(vec2(seed,id+17.));
    float j=hash(vec2(seed+3.,id+17.));
    float stepX=fract(p.x)-.25-.5*h+.022*sin(12.*j+p.y*7.);
    float crown=.254+.41*j;
    float y=p.y/crown;
    float r=sin(PI*sat(y))*(.096+.051*h)*(.79+.21*sin(91.*y+5.*h));
    float d=max(abs(stepX)-r,max(-p.y,p.y-crown));
    d=min(d,max(abs(stepX)-.009,abs(p.y-crown*.52)-crown*.54));
    float cut=1.-smoothstep(-.007,.007,d);
    return mix(bg,tint*(.9+.24*stepX)+brass*.17*bell(d,.008)*step(.0,stepX),cut);
}
vec3 landscape(vec2 p,float bay,float key,float reaction){
    float t=Time;
    float x=p.x+.296*bay;
    vec3 blue=palette(key,vec3(.771,.175,.266),vec3(.057,.562,.751),vec3(.148,.134,.414));
    vec3 light=palette(key,vec3(1.,.756,.292),vec3(.917,.979,.711),vec3(1.,.398,.417));
    vec3 snow=palette(key,vec3(.957,.493,.469),vec3(.517,.829,.801),vec3(.743,.338,.606));
    vec3 pale=palette(key,vec3(1.,.924,.534),vec3(1.,.984,.863),vec3(1.,.631,.386));
    vec3 far=palette(key,vec3(.492,.102,.253),vec3(.033,.396,.489),vec3(.334,.107,.415));
    vec3 fieldA=palette(key,vec3(1.,.501,.111),vec3(.817,.871,.231),vec3(.955,.209,.329));
    vec3 fieldB=palette(key,vec3(.289,.041,.138),vec3(.023,.32,.241),vec3(.124,.089,.338));
    // The furthest layer drifts very little. Outside the train, the fields
    // pass the same three windows at many times the speed of the clouds.
    float z=sat((p.y+.076)*2.);
    vec3 c=mix(light,blue,z);
    vec2 disc=p-vec2(.126*sin(.26*t+1.46*bay+.81),.171+.056*cos(2.*bay+.156*t));
    float d=length(disc);
    float sun=.076+.031*sin(1.15+bay*3.)+.014*reaction;
    c+=light*.23*bell(d,.164);
    c=mix(c,pale,ink(d-sun));
    c+=pale*.42*bell(d-sun,.008);
    float cloud=relief(vec2(4.7*x+.086*t,39.*p.y+bay));
    c=mix(c,mix(snow,pale,.48),smoothstep(.515,.695,cloud)*sat(1.2*z));
    c+=frost*.184*bell(cloud-.7,.029);
    // Independent cuts in geography. The heights of the foothills, rather
    // than a colour tint alone, jump to a different part of the negative.
    float world=x+t*.019+key*2.63;
    float crest= .012+.17*relief(vec2(5.*world,16.4))-.018*cos(23.*world);
    float mountain=.15-.21*abs(sin(3.1*world+1.7))+.033*field(vec2(21.*world,5.2));
    float peak=max(mountain,crest);
    vec3 hillside=mix(far,snow,.17+.47*sat(1.-28.*(peak-p.y)));
    hillside+=light*.15*bell(sin(84.*world+62.*p.y),.43);
    c=mix(c,hillside,ink(p.y-peak));
    float screen=.012+.061*relief(vec2((x+t*.062)*8.+key*3.41,22.1));
    c=mix(c,mix(far,fieldB,.53),ink(p.y-screen));
    // A line of small houses and cypresses on the third plane.
    float roadX=x+.108*t+key*1.12;
    float lot=floor(roadX*8.);
    float home=hash(vec2(lot,6.497));
    float roofHeight=-.018+.037*home;
    vec2 lotP=vec2((fract(roadX*8.)-.5)/8.,p.y-roofHeight);
    float house=box(lotP+vec2(0.,.012),vec2(.033,.03));
    float cap=max(abs(lotP.x)*.56+lotP.y-.039,.017-lotP.y);
    if(home>.397){
        c=mix(c,mix(light,snow,.28),ink(house));
        c=mix(c,dark,ink(cap));
        c=mix(c,fieldB,ink(max(box(lotP,vec2(.029,.009)),abs(fract(lotP.x*73.)-.5)-.17)));
    }
    c=fir(c,vec2(roadX*12.+.247,(p.y+.053)*4.3),6.732,coal*.78);
    // Terraced paddy edges curve past the moving viewpoint. Each terrace
    // reads an older pitch and sends a different sheet of sky light back.
    float hill=x+.137*t+.33*bay;
    float bed=-.016+.033*sin(5.17*hill)+.014*sin(11.81*hill);
    float depth=bed-p.y;
    float hedge=bed+.026+.022*field(vec2(47.*roadX,8.));
    c=mix(c,mix(coal,fieldB,.62),ink(p.y-hedge));
    if(depth>-.004){
        float u=sqrt(max(0.,depth+.015));
        float count=u*18.;
        float bedNo=floor(count);
        float s=fract(count);
        float edge=smoothstep(.62,.83,s)*(1.-smoothstep(.84,.94,s));
        float pitch=readBand(int(2.+mod(3.*bedNo+4.*bay+16.,28.)),int(bedNo*3.));
        float lines=sin((hill+bedNo*.031+.17*t)*91./(.5+u)+3.*sin(PI*s));
        float speck=field(vec2(88.*hill+Time*21.,count*3.));
        vec3 soil=mix(fieldA,fieldB,.18+.78*u+.137*cos(2.5*bedNo));
        soil+=light*(.11+.094*speck)*smoothstep(.4,.92,lines);
        soil=mix(soil,dark,.55*edge);
        soil+=pale*(.22+.46*pitch)*bell(s-.556,.043+.034*mid);
        float reflecting=.73*smoothstep(.2,.65,sin(.83*bedNo+bay));
        soil=mix(soil,mix(snow,blue,.45+.42*speck),reflecting*bell(s-.325,.218));
        c=mix(c,soil,ink(-depth));
    }
    vec2 v=vec2((p.x+.514*t+.561*bay)*3.1,(p.y+.324)*1.68);
    c=fir(c,v,4.127,mix(dark,fieldB,.34));
    c=mix(c,coal,smoothstep(.294,.33,-p.y+.013*sin(14.*v.x)+.01*sin(131.*v.x)));
    // Wires span the physical panes, independent of their exposures.
    float gap=fract(p.x/1.48+t/5.4+.41*bay)-.5;
    float sag=(.113+.089*low)*sq(.5-abs(gap));
    float lines=abs(abs(p.y-.236+sag-.032*bay)-.013);
    c=mix(c,dark,.81*ink(lines-.0013));
    float glow=bell(fract(2.*gap-.307*t)-.5,.083)*(.13+.83*reaction);
    c+=pale*glow*bell(lines,.003);
    float post=abs(gap)*1.48;
    float beam=max(post-.054,abs(p.y-.251-.032*bay)-.0051);
    float cap1=max(abs(post-.039)-.005,abs(p.y-.261-.032*bay)-.009);
    c=mix(c,dark,ink(min(min(beam,cap1),post-.013)));
    c+=pale*(.17+.31*reaction)*bell(post-.013,.003)*1.;
    return c;
}
void main(){
    aa=.95/Size.y;
    low=.15*Bass+.85*readBand(3,1);
    mid=.22*Mids+.78*readBand(15,6);
    high=.15*Highs+.85*readBand(26,4);
    vec2 v=(uv-.5)*vec2(Size.x/Size.y,1.);
    float pitch=.623;
    float bay=floor(v.x/pitch+.5);
    vec2 p=vec2(v.x-pitch*bay,v.y);
    float patina=field(v*vec2(138.,59.));
    float metal=.08*sin(57.*p.y)+.11*patina;
    vec3 c=mix(coal,vec3(.023,.277,.282),.55+metal);
    c+=vec3(.102,.178,.15)*bell(p.y-.412,.08);
    float dist=roundBox(p,vec2(.269,.361),.084);
    // Green enamel, pressed copper window reveals, rubber seal and screws.
    c=mix(c,coal*.47,ink(dist-.034));
    c+=brass*(.36+.24*p.y)*bell(dist-.032,.0024);
    c+=frost*.18*bell(dist-.029,.0019);
    c+=brass*(.26-.16*p.x+.24*p.y)*bell(dist-.017,.007);
    c+=frost*.46*bell(dist-.014,.0027);
    c+=frost*.22*bell(dist-.006,.0011);
    c+=brass*.71*bolt(abs(p)-vec2(.267,.354),.007);
    if(dist<.009){
        float speed=Time/5.4+.41*bay;
        float front=floor(p.x/1.48+speed+.5);
        float key=mod(1.+bay+front,3.);
        float reaction=readBand(int(15.+8.*bay),int(23.+16.*bay));
        float wobble=(.00128+.00136*low)*sin(Time*4.1)+.0006*mid*sin(Time*8.1);
        vec3 scene=landscape(p+vec2(0.,wobble),bay,key,reaction);
        float glass=bell(p.x-p.y*.38-.09,.032)+.44*bell(p.x-p.y*.38-.171,.01);
        scene+=frost*glass*(.053+.062*high);
        scene*=1.-.38*halo(dist,.017);
        c=mix(c,scene,ink(dist));
    }
    float y=abs(p.y);
    c+=frost*.26*bell(y-.429,.0025);
    c+=dark*.71*bell(y-.446,.006);
    c=mix(c,coal,ink(.459-y));
    c+=brass*.24*bell(y-.469,.0017);
    // The worn overhead rail reflects a moving stripe from each pane.
    float u=abs(p.x)-.307;
    float bar=ink(abs(u)-.012)*ink(y-.437);
    c=mix(c,vec3(.132,.094,.08)+brass*(.37*bell(u,.005)+.79*bell(u+.004,.002)),bar);
    c*=1.-.21*dot(uv-.5,uv-.5);
    c+=.068*(hash(floor(gl_FragCoord.xy))-.5);
    color=vec4(clamp(c,0.,1.),1.);
}
