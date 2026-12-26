#version 410 core
// Drawn for this plugin by Codex (GPT-6.3 Astra) after docs/SHADER_RECIPES.md.
// AFTERGLOW  |  Monochrome picture tube, opened along the beam axis.
// Recipe 4: Shapes and curves. Recipe 5: Bend the space.
// The display and the beam use opposite maps of the same convex face.
// Scan time is greatly expanded. Only the live trace is a current beam.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

const vec3 jade = vec3(.046,.83,.66);
const vec3 ice = vec3(.57,1.,.91);
const vec3 fire = vec3(1.,.48,.11);
const vec3 lime = vec3(.86,1.,.41);
const vec3 ink = vec3(.008,.023,.033);
const float tau = 6.2831853;
float aa;
float sq(float x) { return x*x; }
float fill(float d) { return 1.-smoothstep(-aa,aa,d); }
float thin(float d,float width){return fill(abs(d)-width);}
float haze(float d,float w){return exp2(-sq(d/w));}
float arc(float x,float r){return sqrt(max(0.,r*r-x*x));}
float gap(float x,float stepSize){return abs(x-stepSize*round(x/stepSize));}
float plate(vec2 p,vec2 halfSize,float r){
    vec2 corner=abs(p)-halfSize+r;
    return length(max(corner,0.))+min(0.,max(corner.x,corner.y))-r;
}
float field(vec2 p,vec2 dimension) {p/=dimension;return exp2(-dot(p,p));}
float area(float x,float a,float b){return fill(max(a-x,x-b));}
float polish(float y){
    return .13+.27*haze(y+.67,.22)+.42*haze(y-.36,.25)
         +.48*haze(y-.50,.075)+.37*haze(y+.89,.04)+.14*haze(y-.91,.025);
}

// Coordinates on the curved glass in front of the funnel.
const vec2 centre=vec2(1455.,533.);
vec2 raster(vec2 p){
    vec2 r=p-centre;
    float y=r.y+.16*r.x;
    float x=(r.x+.00025*y*y)/(365.*max(.63,1.-.07*sq(y/423.)));
    return vec2(x,y/max(240.,385.-35.*x-20.*x*x));
}
vec2 target(vec2 q){
    float b=q.y*(385.-35.*q.x-20.*q.x*q.x);
    float a=365.*q.x*(1.-.07*sq(b/423.))-.00025*b*b;
    return centre+vec2(a,b-.16*a);
}

// Sample the audio history without assuming a sampler wrap mode.
float memory(float age,float pitch){
    int t=int(floor(SoundNow*64.))-int(age);
    return texelFetch(Sound,ivec2(t & 63,clamp(int(pitch*32.),0,31)),0).r;
}

// In-studio test signal: a synthetic eye inside a circular resolution target.
vec3 broadcast(vec2 p,vec2 scan){
    vec2 q=p*vec2(1.32,1.);
    vec2 r=q-vec2(.091*sin(.57*Time),.055*cos(.74*Time));
    float rad=length(r);
    float th=atan(r.y,r.x+.00001);
    float dist=length(q);
    float fan=atan(q.y,q.x+.00001);
    float iris=.459+.018*sin(.86*Time);
    float lid=abs(q.y-.045*(1.-q.x*q.x))-(.427+.095*Mids)*(1.-.88*sq(q.x));
    float marks=min(gap(q.x,.202),gap(q.y,.202));
    float picture=.05+.046*thin(marks*385.,.6);
    float shutter=area(dist*385.,.774*385.,.878*385.);
    picture+=.17*thin(385.*(dist-.76),1.5)+.38*thin(385.*(dist-.887),2.);
    picture+=shutter*(.09+.32*smoothstep(.1,.4,cos(72.*fan)));
    picture+=.15*thin(385.*(dist-.624),.96);
    picture+=area(abs(q.x)*385.,431.,495.)*(.12+.40*step(0.,cos(q.y*33.)));
    picture+=.66*thin(385.*lid,3.)+.31*haze(lid,.029);
    float sclera=.26+.49*haze(lid,.083)+.19*haze(lid-.1,.08);
    float wave=memory(63.*fract(th/tau),rad*2.);
    float pupil=.19-.087*Bass+.018*sin(.55*Time);
    float hair=th+.018*sin(23.*rad-.95*Time+7.*th);
    float detail=.36+.15*sin(94.*hair)+.12*sin(171.*th-22.*rad)+.19*cos(37.*hair+3.*sin(42.*th));
    float eye=(detail+.59*wave)*(.28+.77*haze(rad-pupil-.084,.092));
    eye+=.62*haze(rad-iris+.041,.016)+.68*haze(rad-pupil-.025,.02);
    eye*=smoothstep(pupil,pupil+.009,rad)*(1.-smoothstep(iris-.025,iris-.017,rad));
    eye+=.98*field(r-vec2(-.114,.156),vec2(.048,.07))+.82*field(r-vec2(-.059,.218),vec2(.021,.032));
    picture=mix(picture,mix(eye,sclera,smoothstep(iris,iris+.01,rad)),fill(385.*lid+6.));
    // The phosphor cools behind the spot. Narrow scan lines disappear at a distance.
    float lines=.87+.13*cos(p.y*83.*tau)*smoothstep(350.,910.,Size.y);
    float age=fract((p.y-scan.y)*.5);
    picture*=lines*(.79+.41*exp2(-age*6.));
    return vec3(.012,.072,.081)+picture*mix(jade,ice,smoothstep(.05,1.,picture))
         +lime*.25*haze(p.y-scan.y,.022)*fill((p.x-scan.x)*365.);
}

// Rear of the tube. Heater, cathode sleeve and perforated electrodes.
vec3 neck(vec2 p,vec3 base){
    float x=p.x, y=p.y, h=abs(y);
    float u=x+.43*arc(y,86.);
    float glass=max(56.-u,h-86.);
    vec3 c=mix(base,ink+.084*jade,fill(glass));
    c+=ice*(.46*thin(glass,1.8)+.16*thin(glass+7.,1.)+.24*haze(glass,7.));
    c+=jade*.18*haze(h,57.)*fill(65.-u);
    float pin=gap(y,21.);
    c=mix(c,vec3(.93,.64,.36)*(.26+.55*haze(pin-2.,1.3)),fill(max(h-68.,pin-4.))*fill(u-67.));
    c=mix(c,vec3(.17,.29,.32)*polish(y/86.)+.11*ice*thin(u-60.,2.),area(u,54.,99.)*fill(h-88.));
    c+=fire*(.52*haze(h-10.,1.6)+.12*haze(h-10.,7.))*area(x,69.,162.);
    float heater=plate(vec2(x-154.,y),vec2(27.,19.),9.);
    c+=fire*(.75*thin(heater,3.5)+.39*haze(heater,11.)+.3*haze(heater,55.));
    float cage=x+.55*arc(y,54.);
    float gaps=min(min(gap(cage-195.,84.)-6.,cage-179.),465.-cage);
    float r=36.+10.*step(268.,cage)+8.*step(350.,cage);
    float metal=max(-gaps,h-r);
    vec3 finish=mix(vec3(.94,.66,.31),vec3(.57,.75,.84),smoothstep(190.,305.,cage));
    c=mix(c,finish*(polish(y/r)+.38*thin(metal+3.,1.2)),fill(metal));
    c+=fire*field(p-vec2(195.,0.),vec2(32.,34.))*.69;
    c+=ice*(.33*haze(h-69.,3.)+.16*thin(h-64.,.85))*area(u,100.,490.);
    c+=jade*.13*haze(h-78.,6.)*fill(56.-u);
    float collar=abs(u-475.)-19.;
    vec3 graphite=vec3(.21,.31,.31)*polish(y/86.)+.17*ice*thin(collar+6.,1.6);
    c=mix(c,graphite,fill(max(collar,h-93.)));
    return c;
}

// An exposed winding over a dark ferrite former. Increasing diameters
// and elliptical edges follow the shoulder of the tube.
vec3 coils(vec2 p,float radius,vec3 bg){
    float x=p.x,y=p.y,h=abs(y);
    float R=min(288.,max(140.,radius+52.));
    float z=x+.38*arc(y,.92*R);
    float ends=max(526.-z,z-797.);
    float edge=plate(vec2(z-661.5,y),vec2(135.5,R),22.);
    vec3 c=mix(bg,ink,fill(edge-16.));
    float t=y/R;
    vec3 flux=vec3(.49,.75,.81)*polish(t);
    c+=flux*(.82*thin(edge-14.,2.3)+.42*thin(edge-7.,2.));
    float shell=max(edge,-edge-21.);
    c=mix(c,flux*(.45+.55*thin(edge+11.,4.2)),fill(shell));
    float wind=gap(z+.018*y,12.);
    float spec=haze(wind-3.,1.2);
    float amp=.55+.38*haze(h/R-.51,.17)+.19*Mids;
    vec3 copper=mix(vec3(.92,.23,.06),vec3(.96,.69,.29),polish(t));
    copper*=amp*(.31+.59*polish(t)+.36*spec-.24*haze(wind-6.,1.35));
    c=mix(c,copper,fill(edge+19.));
    float seat=abs(z-556.)-16.;
    c=mix(c,flux*(.72+.55*thin(seat+4.,1.9)),fill(max(edge,seat)));
    float window=abs(y)-((y>0.?.249:.135)*(z-529.)+34.);
    c=mix(c,bg,fill(window)*fill(edge-18.));
    c+=fire*(.54*thin(window,1.2)+.18*haze(window,8.))*fill(edge-12.);
    c+=fire*(.31+.29*Mids)*haze(h-R+21.,14.)*fill(ends+20.);
    return c;
}


// The anode lead meets the conductive lining through a button in the glass.
// Parabolic cable runs taper near the edges of the cabinet.
vec3 anode(vec2 p,vec3 c){
    float t=(p.x-407.)/372.;
    float bend=947.-126.*t*t;
    float cable=(p.y-bend)/sqrt(1.+sq(.67742*t));
    float d=abs(cable)-16.;
    float trace=fill(p.x-782.);
    c*=1.-.52*haze(cable+17.,27.)*trace;
    vec3 jacket=vec3(.76,.21,.056)*(.54+.28*t+.23*haze(cable-3.,5.)-.37*haze(cable+11.,5.));
    jacket+=vec3(.61,.91,.67)*(.26*haze(cable-12.,1.6)+.15*haze(cable+15.,1.2));
    c=mix(c,jacket,fill(d)*trace);
    vec2 v=p-vec2(837.,775.6);
    v=mat2(.616,-.788,.788,.616)*v;
    vec2 cap=v*vec2(1.,1.43);
    float dome=length(cap)-86.;
    float brim=plate(v-vec2(0.,4.),vec2(99.,9.),7.);
    float stud=plate(v-vec2(0.,63.),vec2(26.,20.),5.);
    float shell=min(min(max(-v.y,dome),brim),stud);
    c*=1.-.42*haze(shell,19.);
    vec3 rubber=ink+vec3(.16,.31,.33)*(.18+.62*haze(dome+9.,10.)+.82*haze(brim+5.,3.));
    rubber+=ice*(.52*field(cap-vec2(52.,46.),vec2(29.,11.))+.17*field(cap-vec2(-52.,54.),vec2(16.,11.)));
    rubber+=.22*jade*thin(shell+1.3,1.);
    rubber+=.35*fire*haze(stud+6.,3.)*fill(43.-v.y);
    rubber+=.50*fire*(thin(stud+1.7,1.)+.42*haze(stud,7.))*fill(43.-v.y);
    return mix(c,rubber,fill(shell));
}

vec3 leads(vec2 p,vec3 c){
    float t=(p.x-146.)/405.;
    float bend=602.-65.*t*t;
    float d=p.y-bend;
    float a=12.*sin(p.x*.041);
    float copper=abs(d+a)-8.;
    float rubber=abs(d-a)-8.;
    float tri=cos(p.x*.041);
    float m=fill(copper), n=fill(rubber);
    float shadow=(.55+.45*smoothstep(110.,495.,p.x));
    vec3 one=vec3(.28,.119,.03)+fire*.41*haze(d+a-3.,2.)+jade*.17*haze(d+a+7.,1.4);
    vec3 two=vec3(.014,.071,.083)+ice*.36*haze(d-a-3.,2.)+jade*.11*haze(d-a+7.,1.4);
    return mix(c,shadow*mix(one,two,tri>0.?n:1.-m),max(m,n)*fill(p.x-659.));
}

void main(){
    aa=max(.73,920./Size.y);
    vec2 p=(uv-.5)*Size*min(1920./Size.x,1080./Size.y)+vec2(960.,540.);
    float x=p.x;
    vec2 neckP=vec2(x,p.y-533.-.229*(x-1455.));
    float y=neckP.y,h=abs(y);
    float flare=max(x-553.,0.);
    float radius=86.+min(flare,y>0.?407.:462.)*(y>0.?1.05:.429)*smoothstep(-94.,160.,flare);
    vec2 q=raster(p);
    float panel=plate(q*365.,vec2(365.),87.);
    float back=plate(365.*raster(p+vec2(134.,31.)),vec2(368.),85.);
    // Low contrast light bounces in the cabinet. Ventilation slots in the rear panel.
    vec3 c=ink*.55+vec3(.008,.067,.080)*field(p-vec2(633.,814.),vec2(570.,427.));
    vec2 vent=vec2(p.x-.37*p.y,p.y+.14*p.x);
    float slots=plate(vec2(gap(vent.x,34.),gap(vent.y,102.)),vec2(8.,42.),8.);
    c+=jade*(.029*thin(slots-1.,1.4)-.015*fill(slots))*field(p-vec2(242.,921.),vec2(535.,470.));
    c+=jade*(.13*haze(panel,184.)+.04*haze(back,75.));
    c+=fire*.082*field(neckP-vec2(544.,0.),vec2(374.,321.));
    if(p.x<665.) c=leads(p,c);
    float cone=max(h-radius,x-1145.);
    float bulb=min(cone,back);
    vec3 housing=c;
    if(x<414.) c=neck(neckP,c);
    else {
        vec3 tint=ink+vec3(.003,.023,.008);
        float k=h/radius;
        tint+=jade*(.15*haze(k-.89,.12)+.28*haze(k-.948,.014)+.06*haze(k-.59,.24));
        tint+=ice*.047*haze(k-.674,.019);
        c=mix(c,tint,fill(bulb));
        c+=jade*(.26*haze(bulb,17.)+.12*haze(bulb+14.,4.));
        c+=ice*(.66*thin(bulb,1.6)+.29*thin(bulb+11.,1.1));
        if(x<541.) c=mix(neck(neckP,housing),c,smoothstep(426.,541.,x));
        if(x<840.) c=coils(neckP,radius,c);
    }

    // Two terminals on the deflection winding.
    if(p.x>550. && p.x<695. && p.y>420. && p.y<590.){
        vec2 v=p-vec2(619.,513.);
        v=mat2(.69,-.724,.724,.69)*v;
        float stud=plate(v,vec2(36.,26.),9.);
        float screw=length(vec2(abs(v.x)-16.,v.y))-10.;
        vec3 finish=vec3(.09,.16,.18)+ice*.23*thin(stud+4.,1.6)+fire*.61*thin(screw,1.8);
        finish+=ice*.47*thin(v.y,1.1)*fill(screw+4.);
        c=mix(c,finish,fill(stud));
    }
    if(p.x<962. && p.y>619.) c=anode(p,c);

    // Rim seal and layered glass, seen through the open side of the funnel.
    if(x>835.){
        c+=ice*(.27*thin(back+16.,1.3)+.33*thin(back+27.,.78));
        c+=jade*.29*haze(back+24.,22.);
        c=mix(c,ink+ice*(.085+.11*haze(panel+13.,11.)),fill(panel-29.));
        c+=ice*(.67*thin(panel-29.,1.4)+.24*thin(panel-18.,1.)+.32*thin(panel-8.,.8));
        c+=jade*(.29*haze(panel-27.,7.)+.12*thin(panel-15.,1.7));
    }
    // Ten illustrative passes share one sweep clock and a common flyback.
    float fly=.86*Time+.16;
    float sweep=fract(fly*.1+.3);
    float line=fract(fly);
    vec2 scan=vec2(1.82*line-.91,.89-1.78*sweep);
    vec2 hit=target(scan);
    float gate=smoothstep(.0,.049,line)*(1.-smoothstep(.982,1.,line));
    if(panel<4.) {
        vec3 image=broadcast(q,scan);
        image*=1.-.38*haze(panel,36.);
        float reflected=1.-smoothstep(-.52,-.48,q.x-.87*q.y+.23*dot(q,q));
        image+=ice*(.03+.078*reflected)*smoothstep(.35,1.24,length(q));
        c=mix(c,image,fill(panel));
        c+=jade*.52*thin(panel+1.,1.4);
    }

    // A slight bend in the yoke followed by straight ballistic flight.
    float t=x-623.;
    float travel=t<46.?sq(max(t+46.,0.))/184.:t;
    float slope=(hit.y-533.-.229*(hit.x-1455.))/(hit.x-623.);
    float d=y-slope*travel;
    float plume=mix(.55,.90,Highs)+.2*cos(.058*x-5.*Time);
    float on=fill(176.-x)*fill(x-hit.x);
    float hot=mix(1.,gate,smoothstep(600.,928.,x));
    float beam=1.18*thin(d,1.89)+.47*haze(d,6.)+.26*haze(d,19.)+.11*haze(d,68.);
    float expose=mix(1.,.28,fill(panel+3.));
    // Fading beam tracks show successive scan elevations in the cutaway.
    if(x>623. && x<1110.){
        vec3 fan=vec3(0.);
        for(int i=1;i<=9;++i){
            float v=fract(sweep-float(i)/10.);
            vec2 before=target(vec2(0.,.89-1.78*v));
            float k=(before.y-533.-.229*(before.x-1455.))/(before.x-623.);
            float err=y-k*travel;
            float strength=memory(clamp((1067.-x)*.144,0.,63.),1.-v);
            fan+=mix(jade,ice,strength)*((.20+.62*strength)*thin(err,1.+strength)
                +(.055+.057*strength)*haze(err,10.))*(1.-.089*float(i));
        }
        c+=fan*smoothstep(629.,771.,x)*smoothstep(4.,46.,panel);
    }
    c+=mix(lime,ice,smoothstep(192.,625.,x))*beam*on*plume*hot*expose;
    vec2 dist=p-hit;
    c+=gate*(.55+.45*Bass)*(lime*(1.18*haze(length(dist),13.)+.41*haze(length(dist),54.))
        +ice*.38*field(vec2(dist.x,dist.y+.16*dist.x),vec2(107.,2.8)));
    c+=fire*.33*field(neckP-vec2(195.,0.),vec2(91.,84.));
    c+=jade*.27*field(neckP-vec2(623.,0.),vec2(97.,59.));
    color=vec4(clamp(c,0.,1.),1.);
}
