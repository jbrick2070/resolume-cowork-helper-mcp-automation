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

// THE NIGHT WATCH / Held Time 01
// Booklet 4 Shapes and curves with 8 Layers of noise.
// Watch the windows rather than the sky. A single light climbs the tower,
// crosses the lantern room and finally appears in the mist and in the sea.
const vec3 tar=vec3(.021,.021,.086),azure=vec3(.176,.557,.741);
const vec3 opal=vec3(.736,.964,.921),brass=vec3(1.,.51,.179);
const float waterline=-.124, towerX=.437;
const vec2 moon=vec2(-.406,.225),lantern=vec2(towerX,.240);
float air,shutter,stage,azimuth;
float strata(vec2 p){
    float f=.53*field(p);
    p=mat2(1.81,-1.01,1.01,1.81)*p+27.6;
    f+=.278*field(p);
    p=mat2(1.92,-.916,.916,1.92)*p+19.3;
    f+=.134*field(p)+.058*field(2.27*p);
    return f;
}
vec3 heavens(vec2 p){
    float h=sat((p.y-waterline)*1.51);
    float clouds=strata(p*vec2(3.7,16.)+vec2(.081*Time,.21*sin(3.*p.x)));
    float fog=strata(p*vec2(3.4,10.4)+vec2(.036*Time,1.42*p.x));
    air=.65*clouds+.35*fog;
    vec3 c=mix(vec3(.901,.246,.299),vec3(.309,.176,.416),smoothstep(.01,.28,h));
    c=mix(c,vec3(.026,.043,.208),smoothstep(.14,.89,h));
    c+=azure*sq(fog)*.43;
    float r=length(p-moon);
    float shine=halo(r,.192);
    c+=vec3(.16,.429,.513)*shine;
    // Pinholes in a moving foreground veil.
    vec2 k=p*34.;
    vec2 tile=floor(k);
    float s=hash(tile),f=hash(tile.yx+23.64);
    float star=length(fract(k)-.19-.62*vec2(s,f));
    c+=opal*pow(s,6.)*(bell(star,.062)+.35*bell(star,.142))*
       smoothstep(.24,.71,h)*(.48+.21*sin(Time*1.31+f*41.)+.31*high);
    // The dark limb is shifted against the illuminated disk.
    vec2 q=p-moon;
    float cut=length(q-vec2(.054,.036));
    float rock=strata(53.*q+7.);
    vec3 disk=vec3(.067,.128,.26)+azure*(.133*rock+.11*clouds);
    vec3 light=mix(opal,vec3(.98,.886,.663),.33+.31*rock-.86*q.y);
    disk=mix(disk,light*(.892+.164*rock),smoothstep(.121,.13,cut));
    c=mix(c,disk,ink(r-.135));
    c+=opal*(.24*halo(r-.135,.004)+.31*halo(r-.137,.033))*(.49-.34*q.x/.136);
    c+=azure*.41*bell(r-.163,.0017);
    vec3 veil=mix(vec3(.117,.083,.285),vec3(.74,.299,.379),1.-h);
    float cover=smoothstep(.453,.69,clouds)*(.57+.31*sin(h*8.));
    c=mix(c,veil+azure*.36*shine,cover);
    c+=vec3(.5,.153,.238)*.29*bell(clouds-.627,.028)*cover;
    return c;
}
float promontory(float x){
    // Low, stepped basalt. Irregularities stay fixed when the sea moves.
    float y=.114*smoothstep(.119,.402,x)+.091*smoothstep(.509,.937,x);
    float n=field(vec2(x*27.,8.07))-.5;
    return waterline-.013+y+.035*n+.016*(field(vec2(x*81.,71.04))-.5);
}
vec3 shores(vec3 c,vec2 p){
    float x=p.x;
    float back=waterline+.016+.042*field(vec2(8.2*x,9.818))+
      .047*field(vec2(x*3.7,17.2))+.024*field(vec2(21.*x,13.4))+.004*sin(x*138.);
    float fore=waterline+.107*(1.-smoothstep(-.902,-.364,x))+
        .019*field(vec2(x*21.,47.045))+.008*sin(29.*x);
    c=mix(c,vec3(.215,.161,.321)+azure*.28*bell(x-moon.x,.275),ink(p.y-back));
    c=mix(c,vec3(.058,.063,.177)+azure*.079,ink(p.y-fore));
    float town=hash(vec2(floor(234.*p.x),13.));
    c+=brass*.57*bell(p.y-waterline-.012-.016*town,.0014)*
       smoothstep(.64,.903,town)*bell(fract(p.x*234.)-.5,.165);
    return c;
}
vec3 station(vec3 c,vec2 p){
    vec2 v=p-lantern;
    float x=abs(v.x),y=v.y;
    float wall=.037-.091*y;
    float ed=max(max(y+.045,-.338-y),x-wall);
    vec3 paint=mix(tar,vec3(.825,.577,.514),.71-.44*v.x/wall);
    paint*=.73+.219*field(p*vec2(86.,254.));
    paint=mix(paint,vec3(.567,.052,.107)*(.69-.39*v.x/wall),
        ink(abs(fract((y+.014)*6.37)-.5)*.157-.03));
    paint+=opal*.34*halo(x-wall,.0036)*step(v.x,0.);
    c=mix(c,paint,ink(ed));
    // Five staggered arrow-slit windows lead up to the lantern.
    float pos=(y+.247)/.0375;
    float floorNo=clamp(floor(pos+.5),0.,4.);
    float angle=2.03*floorNo+.71;
    vec2 slot=vec2(v.x-.025*sin(angle),y+.247-.0375*floorNo);
    float window=box(slot,vec2(.005,.0098));
    float turn=bell(stage-1.6-1.64*floorNo,.656);
    c=mix(c,tar,ink(window-.003));
    c+=brass*(.24+turn*1.42)*ink(window)+brass*turn*.61*halo(length(slot),.013);
    // Railing, keeper's platform, lantern cap, weather vane.
    float deck=box(v+vec2(0.,.038),vec2(.066,.006));
    float post=max(abs(fract(86.*v.x+.5)-.5)/86.-.0011,max(x-.061,abs(y+.023)-.014));
    deck=min(deck,min(post,box(v+vec2(0.,.011),vec2(.061,.0019))));
    c=mix(c,tar,ink(deck));
    float roof=max(-y+.026,x*.63+y-.059);
    roof=min(roof,min(box(v-vec2(0.,.027),vec2(.052,.003)),
            box(v-vec2(0.,.068),vec2(.002,.024))));
    c=mix(c,tar*.59,ink(roof));
    c+=brass*.68*bell(length(v-vec2(0.,.091)),.0033);
    float glass=box(v,vec2(.032,.026));
    float sash=abs(fract(v.x*49.+.5)-.5)/49.;
    vec3 housing=vec3(.033,.083,.173)+azure*.17;
    housing+=brass*(.092+.92*shutter)*(.62+.26*cos(v.y*655.));
    c=mix(c,housing,ink(glass));
    c=mix(c,tar,.75*ink(max(glass,sash-.0016)));
    c+=brass*(.25+.79*shutter)*bell(length(v),.018);
    c+=opal*shutter*bell(length(v),.011);
    return c;
}
vec3 cape(vec3 c,vec2 p){
    float ridge=promontory(p.x);
    float rock=strata(p*vec2(24.,13.)+vec2(7.*p.y,0.));
    float d=p.y-ridge;
    vec3 base=mix(vec3(.014,.012,.058),vec3(.082,.058,.142),rock);
    base+=vec3(.246,.135,.203)*halo(d,.017)*smoothstep(.398,.66,rock);
    c=mix(c,base,ink(d));
    c+=brass*.22*halo(d,.002)*rock;
    return c;
}
vec3 ocean(vec2 p){
    float d=waterline-p.y;
    float u=sqrt(max(.0,d+.004));
    float swell=.5+.3*sin(14.*p.x-1.87*Time+21.*u);
    vec2 xz=vec2(p.x/(.13+u),u*5.);
    float n=field(xz*vec2(10.,21.)+vec2(.27*Time,-.68*Time));
    float yr=u*66.+1.034*n+.99*field(xz+vec2(.12*Time,0.))-.47*Time+.18*sin(21.*p.x+1.28*Time+u*14.);
    float k=floor(yr),f=fract(yr);
    float strip=field(vec2(yr,34.));
    float j=field(vec2(xz.x*19.+sin(k*2.4)+Time*.45,k+5.));
    float ripple=smoothstep(.37,.85,j)*bell(f-.5,.115+.069*n);
    float spec=readBand(int(2.+mod(abs(k),27.)),int(49.*u));
    float wave=smoothstep(.22,.83,n)*(.27+.73*bell(f-.486,.263));
    vec3 sea=mix(vec3(.118,.137,.322),vec3(.005,.023,.103),smoothstep(.0,.53,u));
    sea+=azure*(.196*wave+.143*ripple+.072*n)*(.59+.46*swell);
    float dx=p.x-moon.x+.065*(strip-.5);
    float m=bell(dx,.098+.27*u+.037*low);
    sea+=opal*m*(.064+.39*ripple+.18*wave+.41*spec*ripple);
    sea+=vec3(1.,.31,.28)*(.075+.71*ripple+.28*spec*wave)*bell(p.x-.01,.31)*bell(u,.276);
    float lx=towerX-.49*d+.137*(strip-.5);
    float col=bell(p.x-lx,.046+.111*u+.034*low);
    sea+=brass*col*shutter*(.111+.94*ripple+.29*wave)*(.78+.41*low);
    sea+=azure*.41*bell(f-.413,.067)*smoothstep(.55,.866,j);
    float foam=field(vec2(xz.x*33.+.42*Time,yr*3.8+.13*Time));
    sea+=opal*bell(foam-.71,.046)*(.091+.24*m)*wave;
    sea*=.81+.55*foam;
    return sea;
}
void main(){
    aa=.94/Size.y;
    low=.16*Bass+.84*readBand(3,0);
    mid=.18*Mids+.82*readBand(13,4);
    high=.16*Highs+.84*readBand(26,9);
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    stage=mod(Time,20.);
    shutter=smoothstep(8.89,10.22,stage)*(1.-smoothstep(15.27,17.47,stage));
    azimuth=-.036+.103*sin(1.107*Time)+mid*.034;
    vec3 c=shores(heavens(p),p);
    vec2 beam=p-lantern;
    float range=-beam.x;
    float width=.009+(.077+.025*mid)*max(0.,range);
    float lit=beam.y-azimuth*range;
    float plume=bell(lit,width)*(.39+.86*air)+.46*bell(lit,.28*width);
    c+=shutter*vec3(1.,.768,.347)*plume*smoothstep(.006,.092,range)*
       (.87-.39*range)*(.65+high*.154);
    c=station(c,p);
    if(p.x>.063)c=cape(c,p);
    if(p.y<waterline)c=ocean(p);
    c+=vec3(1.,.52,.192)*shutter*halo(length(beam),.038)*1.23;
    c*=1.-.48*dot(uv-.5,uv-.5);
    c+=.047*(hash(floor(uv*Size))-.5);
    color=vec4(clamp(c,0.,1.),1.);
}
