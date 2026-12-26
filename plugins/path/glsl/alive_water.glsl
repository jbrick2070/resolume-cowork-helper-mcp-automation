#version 410 core
// Drawn for this plugin by Codex (GPT-6.3 Astra) after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

// The head may be a normalized x in [0,1) or a zero-based column index.
int latest(){return int(SoundNow<1.0 ? floor(64.0*fract(SoundNow)) : mod(floor(SoundNow),64.0));}

// CROSSCURRENT  /  zebrafish superficial neuromast, sectional detail
// 4 Shapes and curves + 5 Bend the space
const float TAU=6.283185307;
const vec3 aqua=vec3(.18,.93,1.), pink=vec3(1.,.165,.49);
const vec3 ice=vec3(.96,1.,.96), honey=vec3(1.,.68,.16);
float px;
float fog(float x,float w){return exp2(-abs(x)/w);}
float ink(float x,float w){return 1.-smoothstep(w-px,w+px,x);}
float sq(float x){return x*x;}
float salt(vec2 s) {
    vec3 h=fract(s.xyx*vec3(.1763,.3717,.2861));
    h+=dot(h,h.zyx+33.9);
    return fract((h.x+h.y)*h.z);
}
// A short tapered window over the red channel, newest column first.
float ear(int pitch, int age) {
    int x=latest()-age;
    float e=0.;
    for(int i=0;i<8;i++)
        e+=float(8-i)*texelFetch(Sound,ivec2((x-i+128)%64,pitch),0).r;
    return clamp(e/36.,0.,1.);
}

float bend,clockS,low,mid,hi;
// A few suspended points embedded in the gel and cytoplasm.
float motes(vec2 p,float scale){
    vec2 s=p*scale;
    float r=salt(floor(s)),z=salt(floor(s)+.74);
    vec2 v=fract(s)-.23-.54*vec2(r,z);
    return exp2(-120.*dot(v,v))*z*z;
}
vec3 canal(vec2 p) {
    float height=max(0.,p.y);
    vec2 g=vec2(p.x-bend*height,p.y);
    float dome=(length(g/vec2(.766,.383))-1.)*.383;
    vec3 c=vec3(.022,.028,.118)+vec3(.042,.18,.30)*smoothstep(-.18,.58,p.y);
    float drag=-.72*cos(TAU*clockS/7.6);
    // Streaklines above the shared cupula move with the imposed flow.
    vec2 water=vec2(p.x,p.y-.061*exp2(-2.9*sq(p.x))-.014*sin(5.*p.x+Time*.42));
    for(int j=0;j<2;j++){
        float k=float(j);
        vec2 s=water*vec2(2.35+2.3*k,33.+12.*k);
        s.x-=drag*(1.9+1.1*k);
        s.x+=salt(vec2(floor(s.y),k))*3.7;
        float strength=salt(floor(s));
        vec2 w=fract(s)-.5;
        float trace=fog(w.y,.084)*exp2(-12.*sq(w.x));
        c+=aqua*(.47+.12*hi)*trace*strength*strength*smoothstep(.15,.42,p.y);
    }
    c+=vec3(.29,.81,1.)*(.42+.34*hi)*motes(water-vec2(.18*drag,0.),31.);
    float inside=ink(dome,.0)*smoothstep(-.025,.034,g.y);
    vec3 gel=vec3(.014,.118,.23)+aqua*(.23*fog(dome,.03)+.12*fog(dome+.021,.003));
    gel+=aqua*(.3*motes(g+vec2(0.,.009*Time),53.)+.23*motes(g,26.));
    gel+=aqua*.052*sq(sin(g.x*173.+sin(29.*g.x+g.y*6.)*3.));
    c=mix(c,gel,.87*inside);
    c+=aqua*(.52*ink(abs(dome),.0018)+.5*fog(dome,.005))*smoothstep(.008,.07,g.y);
    // The epithelium and interleaved supporting cells beneath the gel.
    float j=floor(p.x/.339+.5);
    float dx=p.x-j*.339-.02*sin(19.*p.y+j)*smoothstep(.02,.35,-p.y);
    float line=abs(dx)-.02+.045*p.y;
    vec3 bed=vec3(.037,.018,.092)+vec3(.18,.061,.255)*fog(line,.065);
    bed+=vec3(.54,.21,.69)*(.38*fog(line,.004)+.24*motes(p,49.));
    vec2 n=vec2(dx,(p.y+.173+.046*cos(j*7.))*.52);
    bed+=vec3(.26,.163,.48)*(.44*ink(length(n),.023)+.56*fog(length(n)-.024,.003));
    bed+=aqua*.32*fog(p.y-.002,.004);
    return mix(c,bed,1.-smoothstep(.0,.009,p.y));
}
// All four bundles share one deflection. In local coordinates the tall
// kinocilium is always to the right, so only positive local bend excites.
vec3 sensor(vec3 c,vec2 p,float dir,float phase) {
    float t=mod(phase,7.6);
    float drive=max(0.,sin(TAU*t/7.6));
    vec3 tag=dir>0.?honey:vec3(.85,.52,1.);
    float open=smoothstep(.03,.68,drive);
    float firing=sin(3.14159*clamp((t-.28)/3.43,0.,1.));
    float x=p.x,y=p.y;
    // Tapered stereocilia and the eccentric, much longer kinocilium.
    if(y>-.02){
        float u=x-dir*bend*max(y,0.);
        float idx=clamp(floor((u+.091)/.026+.5),0.,7.);
        float h=idx==7.?.262:.056+.016*idx;
        float off=u+.091-.026*idx;
        float w=idx==7.?.0056:.0073-.003*smoothstep(.025,.06,h-y);
        float d=length(vec2(off,max(max(-y,y-h),0.)));
        vec3 rod=mix(vec3(.34,.68,.88),tag,.29+.39*open);
        c+=rod*.37*fog(d,.012);
        c=mix(c,rod*(.74+.4*fog(off+.003,.002)),ink(d,w));
        c+=ice*(.38+.35*open)*fog(d,.0023);
        float slot=(u+.091)/.026;
        float slope=.056+.016*floor(slot)+.010*fract(slot);
        c+=ice*ink(abs(y-slope),.0013)*step(abs(u+.013),.078)*.68;
        float gate=length(vec2(off,y-h));
        c+=tag*(.38+.48*open)*ink(gate,.009)+ice*open*fog(gate,.004);
        float pos=h*(1.-fract((t-.29)*1.08+.093*idx));
        if(idx<6.5) c+=ice*open*(.55+.4*hi)*fog(length(vec2(off,y-pos)),.005);
    }
    // Hair cell outline, cuticular plate and nucleus.
    float v=clamp(-y/.279,0.,1.);
    float rad=.109+.033*sin(3.14159*v)-.006*v;
    float body=(length(vec2(x/rad,max(-y-.143,0.)/.135))-1.)*.127;
    body=max(body,y-.002+.009*sq(x/.12));
    if(body<.032){
        float rim=fog(body,.006);
        vec3 cyt=mix(vec3(.072,.101,.26),vec3(.23,.49,.70),.36-.29*x/.138+.13*sin(17.*v));
        cyt+=tag*(.072+.19*firing+.08*motes(p,40.));
        cyt+=aqua*(.32*motes(p,63.)+.16*fog(body+.013,.0025));
        cyt+=vec3(.81,.59,.99)*.43*rim;
        vec2 n=(p-vec2(-.023,-.118))*vec2(1.,1.18);
        float nr=length(n);
        vec3 nc=vec3(.095,.044,.276)+vec3(.32,.175,.48)*(.65-.53*nr/.073+.84*motes(n,84.));
        nc+=vec3(.62,.42,.86)*(.57*fog(nr-.065,.003)+.84*fog(length(n-vec2(-.024,.015))-.013,.008));
        cyt=mix(cyt,nc,ink(nr,.067));
        // Voltage is encoded as a travelling band, not a stream of ions
        // across the nucleus. Two successive responses within the stimulus.
        float delay=.52+.98*v;
        float ripple=fog(t-delay,.128)+fog(t-delay-1.46,.127);
        cyt+=tag*(.27+.23*mid)*ripple+ice*ripple*rim*.58;
        cyt+=tag*(.44+.41*open)*fog(y+.01,.004);
        c=mix(c,cyt,ink(body,0.))+tag*(.21+.4*firing)*rim;
    }
    // Ribbon and vesicles. Glutamate dots cross the cleft before
    // a matching spike travels down the selected afferent.
    float rel=fog(t-1.57,.23)+fog(t-3.03,.23);
    vec2 z=p-vec2(0.,-.246);
    float r=length(z);
    float ang=atan(z.y,z.x+1.e-7);
    float be=length(vec2(r-.024,.024*sin(5.*ang)));
    c+=pink*(.85*ink(r,.014)+.47*fog(r,.015));
    c+=ice*ink(be,.005)*smoothstep(-.019,-.011,z.y)*(.57+.37*rel);
    for(int k=0;k<2;k++){
        float release=t-1.46*float(k)-1.44;
        float drop=clamp(release/.44,0.,1.);
        vec2 d=vec2(mod(x+.011,.022)-.011,y+.263+.049*drop);
        c+=tag*(.58+.34*hi)*smoothstep(.0,.12,release)*(1.-smoothstep(.33,.56,release))*
            step(abs(x),.049)*(ink(length(d),.005)+fog(length(d),.008));
    }
    float a=-y-.307;
    float curve=x-.071*sin(8.*max(a,0.));
    float thick=.019+.036*exp2(-sq(a/.031));
    float nerve=length(vec2(curve,max(0.,-a*3.4)))-thick;
    float sig=fog(t-1.87-3.55*max(0.,a),.135)+fog(t-3.33-3.55*max(0.,a),.135);
    vec3 axon=tag*(.37+.38*fog(nerve,.004)+.28*fog(curve+.007,.004));
    c=mix(c,axon,ink(nerve,0.))+tag*.28*fog(nerve,.006);
    c+=(ice+tag)*sig*(.48+.29*low)*fog(max(0.,nerve),.016);
    return c;
}
void main(){
    clockS=mod(Time,7.6);
    low=.16*Bass+.84*ear(3,1);
    mid=.26*Mids+.74*ear(13,4);
    hi=.32*Highs+.68*ear(25,0);
    bend=(.192+.272*low)*sin(TAU*clockS/7.6);
    float scale=min(1.,Size.x/Size.y/1.61);
    px=1./(scale*Size.y);
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.)/scale;
    p.y+=.011*sin(p.x*4.3);
    vec3 c=canal(p);
    for(int i=0;i<4;i++) {
        float dir=mod(float(i),2.)<.5?1.:-1.;
        vec2 q=p-vec2((float(i)-1.5)*.339,0.);
        q.x*=dir;
        if(abs(q.x)<.285 && q.y<.34)
            c=sensor(c,q,dir,clockS+(dir<0.?3.8:0.));
    }
    c*=1.-.39*dot(uv-.5,uv-.5);
    color=vec4(clamp(c,0.,1.),1.);
}
