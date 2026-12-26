#version 410 core
// Drawn for this plugin by Codex (GPT-6.3 Astra) after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

// AZIMUTH   /   #4 Shapes and curves + #5 Bend the space
// Orthographic cutaway. Units in the drawing are pixels at 1080 lines.
// The tape is viewed through its backing. Orange and blue identify heads,
// not colour channels. Track pitch and tape feed are enlarged together.
const float PI = 3.141592654, TAU = 2.0*PI;
const vec3 ink = vec3(.009,.019,.042), cold = vec3(.13,.29,.46);
const vec3 foil = vec3(.88,.95,.99), white = vec3(1,.985,.9);
const vec3 A = vec3(.055,.61,1.0), B = vec3(1,.55,.105);
const float R = 590., view = .48, lid = 236.;
const float exitAngle = .80, ex = .71735609, ey = .69670671;
const float reach = PI*R, rise = .104*reach;
// Tape advances a fraction feed of the half-circumference per field.
const float pitch = 20., feed = pitch/(pitch+rise);
float px, fields, angle;

float cover(float d) { return 1.-smoothstep(-.72*px,.72*px,d); }
float band(float d,float a) { return cover(abs(d)-a); }
float fall(float d,float a) { return a*a/(a*a+d*d); }
float wave(float a) { return .5+.5*cos(a); }
float cycle(float x,float s) { return mod(x+.5*s,s)-.5*s; }
float lentil(vec2 a,vec2 radii) { return max(abs(a.x)-radii.x,abs(a.y)-radii.y); }
vec2 spin(vec2 p,float a) {
    float c=cos(a),s=sin(a);
    return vec2(c*p.x-s*p.y,s*p.x+c*p.y);
}
vec2 flatten(vec2 p) { return vec2(p.x,p.y/view); }
float bin(float age, float pitchBin) {
    int i = int(floor(SoundNow*64.))-int(clamp(age,0.,63.));
    return texelFetch(Sound,ivec2(i&63,int(clamp(pitchBin,0.,31.))),0).r;
}

// Facing the lathe marks across brushed metal highlights.
vec3 metal(float x) {
    return mix(ink,foil,x)+cold*(x-x*x)*.55;
}
float strip(float x) {
    return .11+.14*wave(x*8.+2.)+.45*fall(x+.53,.12)+.7*fall(x-.72,.068)
            +.31*fall(x+.34,.025)+.20*fall(x+.92,.04)+.43*fall(x-.25,.093);
}
float tooth(float a,float teeth,float duty) {
    return 1.-smoothstep(duty-.025,duty+.025,abs(fract(a*teeth/TAU+.5)-.5));
}
vec3 bolt(vec2 p, float a) {
    vec2 q=spin(p,a);
    float r=length(p);
    float crossSlot=min(lentil(q,vec2(11,2.8)),lentil(q.yx,vec2(11,2.8)));
    float t=.46-.44*p.y/max(1.,r);
    vec3 c=metal(.13+.64*t);
    c=mix(c,ink,cover(r-23.));
    c=mix(c,metal(.81-.47*t),cover(r-18.5));
    c=mix(c,metal(.6+.014*p.y),cover(r-15.));
    c=mix(c,foil,cover(crossSlot-1.4));
    return mix(c,ink,cover(crossSlot));
}

// The dark deck, cropped take-up pack and its six drive lugs.
vec3 deck(vec2 p) {
    vec2 q=flatten(p-vec2(914.,485.));
    float r=length(q), a=atan(q.y,q.x);
    float k=strip(sin(a-.25));
    vec3 c=ink+vec3(.013,.024,.046)+cold*.18*fall(p.y,700.);
    float perforation=length(mod(p+vec2(12),24.)-12.);
    c=mix(c,ink,.67*cover(perforation-4.));
    float rail=abs(p.y+.20*p.x+274.);
    c=mix(c,ink,cover(rail-80.));
    c+=cold*(.26*band(rail-78.,1.)+.18*band(rail-71.,2.));
    c=mix(c,ink,cover(length(flatten(p-vec2(0,-353)))-744.));
    c+=cold*.43*band(length(flatten(p-vec2(0,-353)))-692.,5.);

    float rim=length(vec2(q.x,max(abs(q.y+150.)-150.,0.)));
    c=mix(c,metal(.045+.16*strip(q.x/516.)),cover(rim-515.));
    c=mix(c,metal(.10+.18*k+.045*wave(.9*r)),cover(r-518.));
    c=mix(c,ink,cover(r-479.));
    c+=cold*(.46*band(r-494.,3.)+.27*band(r-468.,2.));
    c=mix(c,metal(.025+.162*k+.029*wave(1.52*r)),cover(r-440.));
    c+=cold*.24*band(r-445.,3.);
    a-=.105*fields;
    float spokes=tooth(a,6.,.13);
    c=mix(c,metal(.08+.24*k),cover(r-285.));
    c=mix(c,ink,cover(r-255.)*(1.-spokes));
    c=mix(c,metal(.16+.35*k),cover(r-153.));
    c=mix(c,ink,cover(r-124.));
    c=mix(c,metal(.12+.4*k),cover(r-100.)*tooth(a,6.,.11));
    c=mix(c,ink,cover(r-71.));
    return c;
}

// A pair of opposed radial mounts seen through the upper drum.
vec3 cap(vec2 p) {
    float r=length(p), a=atan(p.y,p.x);
    float lathe=.04*wave(1.13*r)+.029*wave(.29*r);
    float k=.12+.63*strip(sin(2.*a+.32))+.19*wave(a-.4);
    vec3 c=metal(k+lathe);
    c=mix(c,metal(.16+.64*k),band(r-575.,8.));
    c=mix(c,ink,band(r-562.,4.));
    c=mix(c,metal(.22+.58*k),band(r-552.,4.));
    c+=foil*.47*band(r-585.,2.);
    c*=1.-.46*band(r-486.,2.);
    c=mix(c,metal(.08+.41*k+lathe),cover(r-480.));
    c=mix(c,ink,cover(r-427.));
    c+=cold*.75*band(r-422.,2.);
    vec2 rotor=spin(p,-angle+PI*.5);
    vec3 tint=rotor.x<0.?B:A;
    vec2 arm=vec2(abs(rotor.x),rotor.y);

    // Two concentric rotary transformer channels, gap and winding highlights.
    c+=vec3(.77,.32,.12)*band(r-349.,51.)*(.27+.3*wave(r*.91));
    c+=metal(k)*(.5*band(r-359.,4.)+.8*band(r-408.,4.));
    c=mix(c,ink,band(r-347.,6.));
    // Both channels remain visible, with a travelling crest on each.
    // A circular timeline of bass and mid detail is laid along the windings.
    if(abs(r-350.)<79.) {
        float winding=step(349.,r);
        float t=fract((a-angle+PI*.5)/TAU+.5*winding);
        float j=r-321.-56.*winding;
        float signal=bin(63.*t,12.+j*.17-8.*winding);
        float crest=wave(4.*PI*t+Time*.83);
        float charge=mix(Mids,Bass,winding)*(.35+.65*crest);
        vec3 hue=mix(A,B,winding);
        float coils=wave(.91*r);
        c+=hue*(.12+.75*signal+.48*charge)*(.40+.6*coils)*band(j,20.);
        c+=hue*(.19+.47*charge)*fall(j,25.);
        c+=white*.84*charge*band(j+11.-22.*signal,1.55);
    }
    c=mix(c,metal(.17+.51*k),cover(r-264.));
    c+=foil*.38*band(r-258.,1.8);

    // Radial mounts shown through cutouts in the upper drum.
    float slot=lentil(arm-vec2(444.,0.),vec2(160.,67.));
    c=mix(c,metal(.48+.45*k),cover(slot-7.));
    c=mix(c,ink,cover(slot));
    c=mix(c,metal(.18+.28*k),cover(lentil(arm-vec2(404.,0.),vec2(111.,51.))));
    c=mix(c,metal(.36+.29*k),cover(lentil(arm-vec2(475.,0.),vec2(74.,25.))));
    c=mix(c,tint*(.52+.46*wave(arm.x*.74)),cover(lentil(arm-vec2(453.,0.),vec2(41.,38.))));
    c=mix(c,tint,cover(lentil(arm-vec2(548.,0.),vec2(31.,38.))));
    c=mix(c,ink,cover(lentil(arm-vec2(550.,0.),vec2(15.,25.))));
    c+=white*.7*band(arm.x-579.,2.)*band(arm.y,38.);
    c+=tint*.6*band(abs(arm.y)-50.,2.)*band(arm.x-450.,150.);
    c+=tint*Highs*fall(arm.y,32.)*fall(arm.x-480.,125.)*.6;
    vec2 b=arm-vec2(347.,0.);
    if(length(b)<30.) c=mix(c,bolt(b,angle),cover(length(b)-28.));

    // Counterbores, thrust bearing, retaining nut and spindle.
    vec2 cuts=abs(rotor)-vec2(251.,419.);
    if(length(cuts)<54.) {
        c=mix(c,metal(k),cover(length(cuts)-53.));
        c=mix(c,ink,cover(length(cuts)-44.));
        c=mix(c,bolt(cuts*.77,-angle),cover(length(cuts)-36.));
    }
    c=mix(c,ink,cover(r-220.));
    c+=foil*.45*band(r-224.,2.5);
    c=mix(c,metal(.25+.55*k+lathe),cover(r-202.));
    c=mix(c,metal(.1+.33*strip(cos(a))),cover(r-180.));
    c+=foil*.61*band(r-185.,2.5);
    c=mix(c,ink,cover(r-162.));
    vec2 hub=p-vec2(0,46.);
    float collar=length(vec2(p.x, max(abs(p.y-23.)-23.,0.)));
    float nut=length(hub)*cos(cycle(atan(hub.y,hub.x),PI/3.));
    c=mix(c,metal(.065+.87*strip(p.x/114.)),cover(collar-118.));
    c=mix(c,metal(.23+.63*k),cover(length(hub)-118.));
    c=mix(c,ink,cover(nut-93.));
    c=mix(c,metal(.33+.47*k),cover(nut-85.));
    c=mix(c,ink,cover(length(hub)-54.));
    c=mix(c,metal(.31+.54*k),cover(length(hub)-47.));
    c=mix(c,ink,cover(length(hub)-16.));
    return c;
}

vec3 drum(vec3 c,vec2 p) {
    float x=p.x/R;
    float depth=R*view*sqrt(max(0.,1.-x*x));
    float h=p.y+depth, cut=max(abs(p.x)-R,max(-h-285.,h-lid));
    float angleHere=asin(clamp(x,-1.,1.));
    float gloss=strip(x);
    float striae=.025*wave(1.62*h)+.016*wave(.62*h);
    vec3 barrel=metal(.048+.94*gloss+striae);
    barrel*=.64+.36*smoothstep(0.,42.,h);
    barrel*=1.-.61*band(cycle(h,31.),1.7);
    barrel+=foil*.26*band(cycle(h-3.,31.),.87);
    barrel=mix(barrel,metal(.07+.49*gloss),band(h-218.,12.));
    barrel=mix(barrel,metal(.05+.56*gloss),band(h+258.,15.));
    barrel=mix(barrel,ink,band(h,21.));
    barrel+=foil*.74*band(h-23.,1.)+cold*.86*band(h+23.,1.);
    float d=R*cycle(angleHere-angle,PI);
    barrel=mix(barrel,ink,band(d,65.)*band(h,46.));
    vec3 key=cos(angleHere-angle)>0.?A:B;
    barrel+=key*band(d,52.)*band(h,31.)*.55;
    c=mix(c,barrel,cover(cut));

    vec2 top=flatten(p-vec2(0,lid));
    float r=length(top);
    if(r<R+3.) c=mix(c,cap(top),cover(r-R));
    return c;
}

// Tangency continues across the outgoing tape to the guide.
const float rp=142., gx=1018.;
const float gx0=gx+ex*rp;
const float gy=-ey*view*R+(gx0-ex*R)*view*ex/ey+rp*view*ey;
vec3 guide(vec3 c, vec2 p) {
    vec2 q=p-vec2(gx,gy);
    float x=q.x/rp,d=view*rp*sqrt(max(1.-x*x,0.));
    float h=q.y+d;
    float sh=max(abs(q.x)-rp,max(-h-431.,h+16.));
    vec3 casing=metal(strip(x));
    casing=mix(casing,ink,band(h+403.,17.)+band(h+51.,16.));
    casing+=foil*.48*band(abs(h+227.)-150.,2.);
    casing*=.89+.11*wave(h*1.42);
    c=mix(c,casing,cover(sh));

    vec2 face=flatten(q+vec2(0,16));
    float r=length(face), a=atan(face.y,face.x);
    float k=strip(cos(a*2.+.56));
    c=mix(c,metal(.19+.76*k),cover(r-rp));
    c=mix(c,ink,cover(r-119.));
    c=mix(c,metal(.16+.60*k),cover(r-111.));
    c=mix(c,ink,cover(r-96.));
    c=mix(c,metal(.26+.57*k),cover(r-87.));
    c+=foil*.42*band(r-78.,2.);
    c=mix(c,ink,cover(r-63.)*tooth(a+.36,2.,.065));
    c=mix(c,ink,cover(r-39.));
    return mix(c,bolt(face,.5),cover(r-28.));
}

vec3 tape(vec3 c, vec2 p) {
    if(p.x < -R-2. || p.x > gx+rp+2.) return c;
    float x=clamp(p.x/R,-1.,1.);
    float theta=asin(x);
    float u=(theta-exitAngle+PI)*R;
    float base=-view*R*sqrt(max(0.,1.-x*x));
    if(p.x>R*ex) {
        float run=(p.x-R*ex)/ey;
        u=reach+run;
        base=-view*R*ey+run*view*ex;
        x=ex;
    }
    if(p.x>gx0) {
        x=clamp((p.x-gx)/rp,-1.,1.);
        u=reach+(gx0-R*ex)/ey+rp*(asin(x)-exitAngle);
        base=gy-view*rp*sqrt(max(0.,1.-x*x));
    }

    float progress=u/reach;
    float h=p.y-base;
    float v=h+rise*(progress-.5);
    float edge=max(abs(v)-124.,max(-R-p.x,p.x-gx-rp));
    if(edge>3.) return c;

    // In tape coordinates, q is distance along the moving stock. A point
    // on the n-th recorded centre line satisfies
    // q = (1-feed)*(v/rise + .5) - feed*n.
    float q=u-feed*reach*fields;
    float index=fields-progress+h/pitch;
    float track=floor(index+.5);
    float side=mod(track,2.);
    float lane=(index-track)*pitch;
    vec3 dye=mix(A,B,side);
    float gloss=strip(x);
    float contact=progress<1.?abs(h):190.;
    float age=fields-track-(v/rise+.5);
    float history=bin(max(0.,age*3.7),15.5+15.*v/(.5*rise));

    // The unrecorded half is glossy oxide. The back of the stock turns
    // transparent near the writing gap, revealing the active head.
    vec3 stock=vec3(.034,.022,.042)+vec3(.29,.22,.19)*gloss;
    stock+=vec3(.105,.055,.038)*wave(.016*q+.12*v);
    stock*=.91+.09*wave(1.57*v);
    stock=mix(stock,c,.29*fall(contact,27.));

    // The track normal already leans by about six degrees. Offset the
    // marks another +/- six relative to it, in the plane of the stock.
    float slope=side*.2102;
    float along=q+slope*lane;
    float mark=cycle(along,18.);
    float dash=band(mark,2.1+1.6*history);
    float write=smoothstep(-.13,.35,age);
    float level=.13+.32*wave(.023*q+track*2.1)+.47*history;
    vec3 printInk=ink+dye*(.13+level*.31);
    printInk+=dye*dash*(.30+.47*level)*band(lane,6.8);
    printInk+=dye*.48*band(lane-8.1,.72);
    printInk*=1.-.78*band(lane+9.1,.96);
    printInk+=foil*.17*gloss;
    stock=mix(stock,printInk,write*cover(abs(v)-rise*.5));

    // Longitudinal margins and the sound stripe, beyond the head sweep.
    stock=mix(stock,ink,cover(abs(abs(v)-110.)-11.));
    float sound=bin(mod(-q*.043,64.),4.);
    float wt=1.4+2.25*wave(.06*q)+5.5*sound;
    stock+=foil*(.52*band(abs(v)-122.,1.15)+.35*band(abs(v)-98.,1.));
    stock+=B*.73*band(v-110.,wt)*band(cycle(q,9.),2.6);
    stock+=A*.77*band(v+110.,5.)*band(cycle(q,feed*reach*2.),25.);
    stock+=cold*.4*band(v+110.,.94);

    // The small active area travels with the actual scanning pole.
    float delta=cycle(fields-progress,1.)*reach;
    float go=1.-smoothstep(.996,1.006,progress);
    vec3 key=mod(floor(fields-progress+.5),2.)<.5?A:B;
    float sideGap=key.r>.5?1.:-1.;
    vec2 gap=vec2(delta-.1051*h*sideGap,h);
    stock+=key*go*(.21+.47*Bass)*fall(h,7.+21.*Bass)*fall(delta,205.);
    stock+=key*go*.39*band(h,1.2)*fall(delta,291.);
    stock=mix(stock,ink,go*cover(lentil(gap,vec2(47.,21.))));
    stock+=go*key*band(abs(gap.y)-16.,2.4)*band(gap.x,41.);
    stock+=go*key*band(gap.y,10.)*band(abs(gap.x)-21.,15.);
    stock+=go*white*(.7+.24*Highs)*band(gap.x,2.6)*band(gap.y,18.);
    stock+=go*key*fall(gap.x,4.+Highs*5.)*fall(h,31.)*(.6+.7*Mids);
    return mix(c,stock,cover(edge));
}

void main() {
    px=1080./Size.y;
    // Bounded jog around a continuous slow-motion shaft. Averaging the
    // newest low bins keeps a single attack from throwing the tape.
    float jog=0.;
    for(int i=0;i<24;++i) jog+=bin(float(i),4.);
    fields=Time*.205+.968+(.064/24.)*jog;
    angle=exitAngle-PI+PI*mod(fields,2.);
    vec2 p=(uv-.5)*Size*px+vec2(260.,12.);
    vec3 rgb=deck(p);
    rgb=drum(rgb,p);
    rgb=guide(rgb,p);
    rgb=tape(rgb,p);
    vec2 f=uv-.5;
    rgb*=1.03-.59*dot(f,f);
    color=vec4(clamp(rgb,0.,1.),1.);
}
