#version 410 core
// Drawn for this plugin by Codex (GPT-6.3 Astra) after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

int head(){return int(SoundNow<1. ? floor(64.*fract(SoundNow)) : mod(floor(SoundNow),64.));}
float tap(int row, int age) {
    return clamp(texelFetch(Sound,ivec2((head()-age+128)%64,row),0).r,0.,1.);
}
float band(int row,int age) {
    float sum=0.;
    for(int i=0;i<8;i++) sum+=tap(row,age+i);
    return sum*.125;
}
const float TAU=6.283185307;
float sat(float x){return clamp(x,0.,1.);}
float sq(float x){return x*x;}
float bell(float x,float w){return exp2(-sq(x/w));}
float hair(float x,float w){return exp2(-abs(x)/w);}
float hash(vec2 a){
    vec3 z=fract(a.xyy*vec3(.11657,.31729,.27571));
    z+=dot(z,z.yzx+21.37);
    return fract((z.y+z.z)*z.x);
}
float value(vec2 p){
    vec2 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
               mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}

// NO COMMON NOON / A satellite transmission in thirteen receivers.
// 4 Shapes and curves + 5 Bend the space. The cuts are in the wiring.
// Each station delays a folded paper bird differently. For a few seconds
// the local clocks yield to a single panorama, then drift apart again.
const vec3 ink=vec3(.018,.016,.072), china=vec3(1.,.934,.702);
const vec3 vermilion=vec3(1.,.056,.036), aqua=vec3(.22,.975,.971);
float pixel,low,mid,high;
float line(float d,float w){return 1.-smoothstep(w-pixel,w+pixel,d);}
float rect(vec2 p,vec2 b,float r){
    vec2 d=abs(p)-b+r;
    return length(max(d,0.))+min(max(d.x,d.y),0.)-r;
}
float wire(vec2 p,vec2 a,vec2 b){
    vec2 u=b-a;
    return length(p-a-u*sat(dot(p-a,u)/max(dot(u,u),1e-6)));
}
float cross2(vec2 a, vec2 b){return a.x*b.y-a.y*b.x;}
float edge(vec2 p,vec2 a,vec2 b){return cross2(b-a,p-a)/max(length(b-a),.0001);}
void paper(inout vec3 c,vec2 p,vec2 a,vec2 b,vec2 d,vec3 pigment,float key){
    float determinant=cross2(b-a,d-a);
    float side=sign(determinant);
    if(abs(determinant)<1.e-6)return;
    vec3 dist=side*vec3(edge(p,a,b),edge(p,b,d),edge(p,d,a));
    float sd=min(dist.x,min(dist.y,dist.z));
    vec3 face=pigment*(1.-.2*sat(.6*dist.x+1.2*dist.z));
    face+=china*(.09+.1*key)*hair(sd,.009);
    // A nearly edge-on fold has no visible extension past its endpoints.
    if(sd<0. && sd>-.025)
        sd=-min(wire(p,a,b),min(wire(p,b,d),wire(p,d,a)));
    float area=smoothstep(.0,.004,abs(determinant));
    c=mix(c,face,line(-sd,.0003)*area);
}
// An articulated sheet: creased bill, doubled neck, keel, tail and two sails.
vec3 bird(vec3 c,vec2 p,float scale,float t,float lift,float accent){
    p/=scale;
    if(abs(p.x)>1.2 || abs(p.y)>1.12) return c;
    float old=pixel;
    pixel/=scale;
    float beat=sin(2.04*t+.53*sin(.86*t));
    float pitch=.078*beat+.035*sin(1.31*t);
    p=mat2(cos(pitch),-sin(pitch),sin(pitch),cos(pitch))*p;
    vec3 hot=mix(vermilion,vec3(1.,.304,.026),.22+accent*.52);
    vec3 cold=vec3(.298,.53,.831),shade=vec3(.63,.796,.91);
    vec2 A=vec2(-.44,-.09),B=vec2(.21,-.192),C=vec2(-.187,.109);
    vec2 D=vec2(.033,-.267),T=vec2(-1.,.193+.048*beat);
    vec2 upper=vec2(-.146+.16*beat,.489+(.273+.167*lift)*beat);
    vec2 F=vec2(-.27,.292+.079*beat);
    vec2 crown=vec2(.174,.205+.068*beat);
    paper(c,p,F,C,B,cold,.2);
    paper(c,p,F,crown,B,cold,.24);
    paper(c,p,upper,F,crown,china,.58);
    paper(c,p,upper,crown,B,shade,.35);
    paper(c,p,T,A,C,china,.0);
    paper(c,p,T,A,vec2(-.343,-.181),hot,.3);
    paper(c,p,A,vec2(-.343,-.181),B,hot,.3);
    paper(c,p,A,C,D,shade,.26);
    paper(c,p,C,B,D,china,.8);
    // Neck and beak tilt slightly into the wind.
    vec2 n=vec2(.588,.334+.036*sin(t*1.62));
    vec2 k=n+vec2(.131,-.023);
    vec2 foot=vec2(.403,-.124);
    paper(c,p,n,k,foot,china,.9);
    paper(c,p,n,B,foot,shade,.55);
    paper(c,p,n,C,B,china,.44);
    paper(c,p,C,D,B,vec3(.954,.819,.651),.34);
    paper(c,p,n,k,n+vec2(.292,-.224),hot,.6);
    paper(c,p,n,n+vec2(.056,-.114),n+vec2(.292,-.224),vec3(.49,.053,.128),.34);
    // The front wing hinges on a real shared edge, passing in front of the body.
    float swing=sin(2.04*t+.53*sin(.86*t)-.365);
    float amp=.54+.207*lift;
    vec2 tip=vec2(-.817+.124*swing,.188+amp*swing);
    vec2 knee=vec2(-.475,.079+.28*swing);
    vec2 hinge=vec2(-.092,-.05);
    paper(c,p,C,knee,B,china,.55);
    paper(c,p,knee,A,B,cold,.0);
    paper(c,p,knee,hinge,tip,hot,.83);
    paper(c,p,tip,A,hinge,mix(vec3(.644,.021,.101),hot,.47+.35*swing),.1);
    paper(c,p,tip,knee,vec2(-.395,.253+.242*swing),china,.8);
    paper(c,p,knee,hinge,B,china,.8);
    paper(c,p,hinge,A,B,shade,.29);
    float red=length(p-n-vec2(.003,-.035));
    c=mix(c,ink,line(red,.015));
    pixel=old;
    return c;
}
vec3 city(vec3 c,vec2 p,float seed,vec3 dark,float t){
    float dx=13.+1.64*seed;
    float j=floor(p.x*dx);
    float h=hash(vec2(j,seed));
    float a=hash(vec2(j+4.,seed+3.));
    float top=.041+.142*h*h+.04*a;
    float x=(fract(p.x*dx)-.5)/dx;
    float wall=max(p.y-top,abs(x)-(.38+.11*a)/dx);
    float spike=max(p.y-top-.066*a,abs(x)-.00145);
    float shape=line(min(wall,spike),0.);
    float grid=step(.46,fract(111.*p.y))*step(.54,fract(114.*x+.08));
    float lit=smoothstep(.46,.9,hash(floor(p*vec2(114.,111.))+14.*seed));
    vec3 facade=dark+vec3(.079,.026,.076)*a+china*grid*lit*(.19+.33*high)*line(wall,0.);
    return mix(c,facade,shape);
}
vec3 suspension(vec3 c,vec2 p,float t){
    // Road deck, cables, two tapered pylons and lights on a moving train.
    float x=abs(p.x)-.31;
    float curve=.096+1.69*sq(.31-abs(x));
    float tower=max(abs(x)-(.013-.021*p.y),p.y-.329);
    float hangers=max(abs(fract(p.x*34.+.5)-.5)*.029-.0012,max(p.y-curve,.051-p.y));
    float d=min(min(abs(p.y-.05)-.009,tower),min(hangers,abs(p.y-curve)-.002));
    c=mix(c,ink,.92*line(d,0.));
    float train=max(abs(p.y-.073)-.008,abs(p.x-.93+mod(.147*t,1.86))-.184);
    c=mix(c,china*(.47+.48*step(.47,fract((p.x+.147*t)*56.))),line(train,.0));
    return c+vermilion*bell(length(vec2(x,p.y-.333)),.008);
}
vec3 dish(vec3 c,vec2 p,float t,float drive){
    float turn=.33+.28*sin(.38*t)+.13*drive;
    float tower=max(abs(p.x)-.044+.11*p.y,p.y-.223);
    float beam=min(abs(p.y-.067),abs(p.y-.175));
    vec2 b=p-vec2(0.,.214);
    b=mat2(cos(turn),-sin(turn),sin(turn),cos(turn))*b;
    float bowl=max(abs(b.x)-.218,abs(b.y-1.43*sq(b.x))-.012);
    float mast=wire(vec2(abs(b.x),b.y),vec2(.213,.067),vec2(0.,.201));
    float craft=min(min(bowl,tower),min(mast-.005,length(b-vec2(0.,.201))-.016));
    c=mix(c,ink,line(craft,.0));
    c+=china*.22*line(beam,.004)*line(tower,.0);
    float d=length(b-vec2(0.,.197));
    float ring=abs(fract(d*10.-t*.56)-.5);
    float envelope=smoothstep(.006,.055,d)*(1.-smoothstep(.18,.36,d));
    c+=china*bell(ring,.061)*envelope*smoothstep(.14,.23,b.y)*(.4+.56*drive);
    return c+china*bell(d,.009);
}
// A feed is a time and a point of view. The same moving horizon returns
// at different exposures. Water reuses the skyline with a broken reflection.
vec3 port(vec2 p,float t,float id,float place,float drive){
    float dawn=mod(id,3.);
    vec3 horizon=dawn<.5?vec3(1.,.288,.078):dawn<1.5?vec3(.943,.149,.493):vec3(.066,.846,.908);
    vec3 top=dawn<.5?vec3(.348,.036,.19):dawn<1.5?vec3(.139,.035,.428):vec3(.023,.061,.309);
    float sea=-.254;
    float y0=p.y-sea;
    float seaW=step(y0,0.);
    p.x+=seaW*.041*sin(267.*y0+t*1.88+sin(y0*76.));
    vec2 B=vec2(p.x,abs(y0));
    float sky=sat(B.y*1.24);
    vec3 c=mix(horizon,top,sky*sky);
    float clouds=value(B*vec2(4.,24.)-vec2(.115*t,0.)+id*.39);
    c=mix(c,china,.32*smoothstep(.54,.77,clouds)*(.34+.66*sky));
    float sx=.229*sin(1.9*id+1.8)+.051*cos(.27*t);
    vec2 m=B-vec2(sx,.484+.083*sin(t*.237+id));
    float big=place==2.?.31:.191;
    float s=length(m);
    float slats=smoothstep(.0,.34,fract(m.y*47.))*(1.-smoothstep(-.088,.068,m.y));
    c+=horizon*.43*hair(s-big,.071);
    vec3 sun=mix(china,vec3(1.,.494,.11),.43*slats);
    if(dawn>1.5) sun=mix(vec3(.642,1.,.99),vec3(.088,.286,.65),.36*slats);
    c=mix(c,sun,line(s,big));
    c+=china*bell(s-big-.021,.002)*.44;
    float arc=pow(.5+.5*cos(8.*atan(m.y,m.x+1.e-7)-t*.63),3.);
    c+=china*bell(s-big-.026-.044*drive,.0024)*(.17+.47*arc);
    c+=horizon*drive*.28*bell(s-big-.03,.045);
    c=mix(c,c.gbr,.30*drive*smoothstep(.23,.59,B.y));
    // Two independent layers of roofs. Windows retain their site values.
    float mts=.174+.088*value(vec2(p.x*4.,id))+.057*value(vec2(12.*p.x,2.+id));
    c=mix(c,top*.77,line(B.y,mts)*.68);
    c=city(c,vec2(B.x+.026*t,B.y-.01),id+1.,top*.57,t);
    if(place==1.) c=dish(c,B-vec2(-.051,0.),t,drive);
    else if(place==0.) c=suspension(c,B,t);
    else c=city(c,vec2(.78*B.x-.053*t, .67*B.y),id+5.,ink,t);
    c*=1.-seaW*(.4+.3*hash(vec2(floor(500.*B.y),5.)));
    c+=sun*bell(B.x-sx,.163)*seaW*pow(.5+.5*sin(178.*B.y-1.69*t+11.*clouds),4.)*.51;
    return c;
}

// Open a shared satellite feed. The birds on local broadcasts become one
// large travelling figure, even while the local colour circuits disagree.
vec3 programming(vec2 v,vec2 world,float id,float seat,float strip,float age){
    float t=Time-.42*id+.17*strip;
    float amp=band(int(mod(5.*id+1.,28.)+2.),int(age));
    // Each receiver hears the same call at a different point on the tape.
    float relay=band(4,int(age));
    t+=.37*relay+.16*amp;
    float heads=mod(Time,18.);
    float join=smoothstep(3.42,5.29,heads)*(1.-smoothstep(10.61,12.78,heads));
    join=sat(join+.41*join*(1.-join)*(relay-.5));
    float place=strip==0.?mod(seat+2.,3.):mod(seat+(strip>0.?2.:0.),3.);
    vec3 c=port(v,t,id,place,amp);
    // Narrow receivers carry magnified facsimiles. In the main row, the
    // three staggered wing beats initially read like a motion study.
    float flyer=strip==0.?1.:step(.5,mod(seat+strip,2.));
    vec2 where=vec2(.098*sin(t*.55)+.053*(amp-.5),.028+.035*cos(2.04*t)+.06*(relay-.5));
    float sz=strip==0.?.52:.489;
    if(flyer>.5) c=bird(c,v-where,sz,t,amp,mid);
    if(join>0.){
        float save=pixel;
        pixel=1.04/Size.y;
        float clock=Time;
        vec2 w=vec2(world.x-.092*(heads-7.4),world.y-.042*sin(.93*clock));
        float pane=mod(seat+1.,3.);
        // A real handoff: the beam, the horizon and the origami fold
        // pass through different raster geometries on adjoining stations.
        vec3 uplink=port(world,clock,2.,0.,low);
        uplink=mix(uplink,vec3(uplink.b,uplink.r,uplink.g),(.163+.29*amp)*pane*.49);
        uplink=bird(uplink,w-vec2(.057,-.027),.567,clock,low,high);
        c=mix(c,uplink,join);
        pixel=save;
    }
    return c;
}
void main(){
    float aspect=Size.x/Size.y;
    vec2 p=(uv-.5)*vec2(aspect,1.);
    low=.18*Bass+.82*band(3,2);
    mid=.22*Mids+.78*band(15,4);
    high=.24*Highs+.76*band(27,1);
    float strip=sign(p.y)*step(.229,abs(p.y));
    float height=strip==0.?.458:.271;
    float count=strip==0.?3.:5.;
    float width=aspect/count;
    float column=floor(uv.x*count);
    float id=(strip+1.)*5.+column;
    float lag=strip==0.?column*17.:mod(id*7.,48.);
    vec2 span=vec2(width,height);
    vec2 loc=p-vec2((column+.5-count*.5)*width,strip*.3645);
    vec2 q=loc/height;
    pixel=1./(Size.y*height);
    vec2 box=span/height*.5;
    vec2 activeBox=box-vec2(.041,.051);
    float outer=rect(q,box-.004,.041);
    float d=rect(q,activeBox,.087);
    float grain=hash(floor(uv*Size));
    float shine=sat(.45+.56*q.y-.39*q.x+.14*grain);
    vec3 caseColor=mix(vec3(.018,.014,.021),vec3(.211,.167,.133),shine);
    vec3 c=mix(ink*.1,caseColor,line(outer,.0));
    c+=china*.29*hair(outer+.009,.0028)*shine;
    c=mix(c,ink*.27,line(d,.029));
    c+=vec3(.443,.385,.319)*hair(d-.019,.0037)*(.29+.86*shine);
    c+=vec3(.167,.213,.269)*hair(d-.011,.0024);
    c+=vec3(.43,.22,.117)*bell(d-.002,.005);
    float lamp=length(q-vec2(box.x-.09,-.476));
    c+=vec3(1.,.11,.024)*(.51+.42*mid)*(line(lamp,.007)+.29*hair(lamp,.012));
    float vent=max(abs(q.y+.475)-.006,abs(q.x+.313)-.185);
    c*=1.-.83*line(vent,.0)*smoothstep(.1,.24,fract(74.*q.x));
    // Curved glass and individual synchronization errors.
    if(d<.014){
        vec2 st=q/activeBox;
        vec2 at=q*(1.+.031*dot(st,st));
        float skew=sin(5.3*Time-.72*id);
        at.x+=.004*skew+.004*mid*sin(q.y*42.+.55*Time+id);
        float sync=hair(fract(q.y*.72+.17*Time+id*.78)-.5,.034);
        at.x+=.023*sync*(.15+.87*mid);
        vec2 w=p+(at-q)*height;
        vec3 feed=programming(at,w,id,column,strip,lag);
        float edgeR=dot(st,st);
        float reflectance=bell(q.y-.361-.084*q.x+.2*q.x*q.x,.075);
        float tube=.946+.05*cos(gl_FragCoord.y*2.234+.45*id+.4*Time);
        feed*=tube*(1.-.138*edgeR);
        feed+=vec3(.16,.198,.265)*reflectance*(.39+.31*shine);
        feed+=vec3(.036,.132,.181)*sync;
        feed+=.054*(grain-.5);
        feed+=china*.34*hair(d+.007,.0023)*shine;
        c=mix(c,feed,line(d,0.));
        c+=feed*.136*hair(d,.022);
    }
    // Take the spatial difference only after all fragment paths rejoin.
    vec3 slope=dFdx(c);
    c+=vec3(slope.r,0.,-slope.b)*(.17+.43*high)*smoothstep(.006,.024,-d);
    color=vec4(clamp(c,0.,1.),1.);
}
