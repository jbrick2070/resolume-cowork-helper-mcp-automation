#version 410 core
// Drawn for this plugin by Codex (GPT-6.3 Astra) after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

const float turn = 6.28318530718;
float px;
float ink(float d){ return 1.-smoothstep(-.8*px,.8*px,d); }
float box(vec2 q,vec2 halfSize,float r){
    vec2 v=abs(q)-halfSize+r;
    return length(max(v,0.))+min(0.,max(v.x,v.y))-r;
}
float stroke(vec2 q,vec2 a,vec2 b){
    vec2 v=b-a;
    return length(q-a-v*clamp(dot(q-a,v)/dot(v,v),0.,1.));
}
float grain(vec2 q){
    uvec2 s=uvec2(ivec2(floor(q)));
    uint k=(s.x*73856093u)^(s.y*19349663u);
    k=(k^(k>>13))*2654435769u;
    return float((k^(k>>17))&1023u)/1023.-.5;
}
// Interpolate in age, including the physical seam of the history texture.
float history(float age,int band){
    float a=clamp(age,0.,63.);
    int x=int(floor(fract(SoundNow)*64.))-int(floor(a));
    float l=texelFetch(Sound,ivec2(x&63,band),0).r;
    float r=texelFetch(Sound,ivec2((x-1)&63,band),0).r;
    return clamp(mix(l,r,fract(a)),0.,1.);
}


// Drafting coordinates are in 1080-line units, origin at the upper left.
vec2 p;
vec3 paper;
const vec3 black=vec3(.012,.017,.039), chalk=vec3(1.,.961,.814);
void lay(vec3 c,float d){ paper=mix(paper,c,ink(d)); }
float rule(float q,float spacing){return abs(q-spacing*round(q/spacing));}
float grid(vec2 q,float spacing){return min(rule(q.x,spacing),rule(q.y,spacing));}
void groundSheet(vec3 base,vec3 tint){
    px=max(1920./Size.x,1080./Size.y);
    p=(uv-0.5)*Size*px*vec2(1,-1)+vec2(960,540);
    vec2 q=p-vec2(960,540);
    float fall=dot(q,q)*.00000068;
    float g=ink(grid(q,30.)-.42)*.033+ink(grid(q,150.)-.72)*.046;
    g+=.16*ink(length(mod(q+75.,150.)-75.)-2.);
    paper=base*(1.24-fall*.68)+tint*g;
}
void finishSheet(){
    float printNoise=grain(gl_FragCoord.xy);
    paper=paper*(.985+.015*cos(p.y*2.09))+.034*printNoise;
    color=vec4(clamp(paper,0.,1.),1.);
}
void glowLine(float d,float width,vec3 c,float amt){
    float g=max(0.,d-width);
    paper+=c*(amt*exp2(-g*.082));
    lay(c,d-width);
}
// Moving light follows cumulative distance s on the net. It never
// jumps when the band levels change. Electrical flow is shown slowed.
float train(float s){
    float wave=fract((s-236.*Time)/493.+.16);
    return exp2(-12.*abs(wave-.65)) * (1.-smoothstep(.65,.708,wave));
}
void live(float d,float s,vec3 tint,float amp){
    float h=train(s);
    float g=exp2(-.074*d);
    paper+=tint*g*(.14+.72*h)*(.85+amp*.55);
    lay(mix(tint*.79,chalk,.92*h),d-(3.5+.85*amp+2.6*h));
    lay(mix(tint,chalk,h),d-1.8);
}
void wire(vec2 a,vec2 b,float s,vec3 tint,float amp){
    vec2 dir=b-a;
    live(stroke(p,a,b),s+clamp(dot(p-a,normalize(dir)),0.,length(dir)),tint,amp);
}
void terminal(vec2 at,vec3 c){
    float r=distance(p,at);
    lay(black,r-17.);
    glowLine(abs(r-12.),4.,c,.26);
    lay(chalk,r-4.);
}
void dotAt(vec2 at,vec3 c){
    float r=distance(p,at);
    lay(c,r-11.5);
    lay(chalk,r-6.);
}
// A resistor spans 144 units, end to end, with six equal diagonals.
void resistor(vec2 at,float dir,float start,vec3 c,float amp){
    vec2 q=p-at;
    q.x*=dir;
    float x=clamp(q.x,-72.,72.);
    float a=abs(mod(x+84.,48.)-24.)-12.;
    float d=length(vec2(q.x-x,(q.y-2.*a)*.4472136));
    // Clamp the tips to their true extent.
    d=max(d,max(abs(q.y)-24.,abs(q.x)-72.));
    live(d,start+x+72.,c,amp);
}
void earth(vec2 at,vec3 c){
    vec2 q=p-at;
    float d=1000.;
    for(int i=0;i<3;i++){
        float f=float(i);
        d=min(d,box(q-vec2(0,15.*f),vec2(36.-11.*f,3.8),2.));
    }
    lay(c,d);
}
void ampBody(vec2 at,vec3 tint){
    vec2 q=p-at;
    float d=max(-q.x,(.60*q.x+abs(q.y)-180.)*.85749);
    vec3 fill=mix(black,tint,.09+.14*smoothstep(0.,310.,q.x));
    fill+=tint*.09*ink(rule(q.x+q.y,11.)-1.);
    lay(fill,d);
    glowLine(abs(d),4.7,tint,.26);
    vec2 s=vec2(q.x-51.,abs(q.y)-69.);
    float mark=box(s,vec2(20,5.5),2.);
    if(q.y>0.) mark=min(mark,box(s,vec2(5.5,20),2.));
    lay(black,mark-5.);
    lay(chalk,mark);
}


// A small alphabet cut from heavy strokes. Each cell is 42 by 56.
void letter(vec2 at,int glyph,vec3 tint){
    vec2 q=p-at;
    if(max(abs(q.x),abs(q.y))>38.) return;
    float d=100.;
    vec2 l=vec2(-14,-21),b=vec2(-14,21);
    if(glyph==0) d=abs(box(q,vec2(14,21),12.));
    if(glyph==1){
        d=stroke(q,vec2(2,-21),vec2(2,21));
        d=min(d,stroke(q,vec2(-10,-14),vec2(2,-21)));
        d=min(d,stroke(q,vec2(-9,21),vec2(13,21)));
    }
    if(glyph==2){ // K
        d=min(stroke(q,l,b),stroke(q,vec2(14,-21),vec2(-13,6)));
        d=min(d,stroke(q,vec2(-2,-4),vec2(15,21)));
    }
    lay(black,d-10.);
    lay(tint,d-5.6);
}
void tenK(vec2 at){
    letter(at-vec2(44,0),1,chalk);
    letter(at,0,chalk);
    letter(at+vec2(46,0),2,chalk);
}

// 07  Reversal  /  #4 Shapes and curves + #2 Read a picture (spectrum history).
// Push-pull comparator, equal divider arms, symmetric supply rails.
// The display runs in slow motion. tau = 10k * 1nF = 10 us.
// At each half-cycle Vc/Vsat follows 1 - (3/2) exp(-t/tau).
const vec3 drive=vec3(1.,.47,.106), charge=vec3(.157,1.,.734), ref=vec3(.86,.54,1.);
float pos;
float stateOf(float t){return fract(t)<.5?1.:-1.;}
float cap(float t){
    return stateOf(t)*(1.-1.5*exp(-1.09861229*fract(2.*t)));
}
void chargeSymbol(vec2 at){
    vec2 q=p-at;
    float v=cap(pos);
    float s=sign(v);
    float level=abs(v)*2.;
    // Displacement current only. The two plates have no wire across them.
    vec2 edge=vec2(q.x,abs(q.y)-24.);
    vec3 side=q.y*s<0.?charge:ref;
    glowLine(abs(edge.y)+max(0.,abs(q.x)-75.),6.5,charge,.20+.63*level);
    vec2 marks=vec2(mod(q.x+12.,24.)-12.,abs(q.y)-57.);
    if(abs(q.x)<83.){
        float d=box(marks,vec2(7,2.6),1.);
        if(q.y*s<0.) d=min(d,box(marks,vec2(2.6,7),1.));
        lay(mix(.08*side,side,level),d);
    }
    letter(at+vec2(124,0),1,chalk);
    // Lowercase n for 1 nF
    vec2 n=q-vec2(165,5);
    float h=min(stroke(n,vec2(-13,16),vec2(-13,-14)),
                stroke(n,vec2(13,16),vec2(13,-3)));
    h=min(h,abs(length(vec2(n.x,min(n.y+3.,0.)))-13.)+max(0.,n.y+3.));
    lay(black,h-10.);lay(chalk,h-5.8);
}
void glass(){
    vec2 q=p-vec2(1472,520);
    float frame=box(q,vec2(366,436),60.);
    lay(black,frame-13.);
    lay(vec3(.40,.354,.48),frame-5.);
    lay(vec3(.103,.086,.157),frame-1.);
    lay(vec3(.233,.205,.321),abs(frame+10.)-1.4);
    float screen=box(q,vec2(337,404),41.);
    lay(black,screen-6.);
    if(screen>0.) return;
    float gain=233.+67.*Bass;
    float pitch=294.+32.*Mids;
    float r=length(q/vec2(360.,427.));
    vec2 g=q*vec2(300./pitch,250./gain);
    paper=vec3(.04,.063,.093)*(1.45-.69*r*r);
    paper+=charge*.06*ink(grid(g,25.)-.55)+ref*.13*ink(grid(g,125.)-.92);
    paper+=ref*.24*ink(min(abs(q.x),abs(q.y))-1.);
    // Time passes towards the right, screen persistence fades towards the left.
    float t=pos+(q.x-262.)/pitch;
    float h=history(clamp((262.-q.x)/9.4,0.,63.),22);
    float bright=.42+.52*smoothstep(-330.,280.,q.x)+.23*h;
    float x=rule(t,.5)*pitch;
    float refY=.5*gain;
    float w=abs(q.y+gain*stateOf(t));
    float corner=max(0.,abs(q.y)-gain);
    float ds=min(w,length(vec2(x,corner)));
    float slope=(1.5*2.*1.09861229*gain/pitch)*exp(-1.09861229*fract(2.*t));
    float dc=abs(q.y+gain*cap(t))*inversesqrt(1.+slope*slope);
    float dr=abs(q.y+refY*stateOf(t));
    if(q.x<262.){
        float dash=max(dr-2.2,rule(q.x,17.)-4.);
        lay(ref*.86,dash);
        glowLine(ds,3.5,drive*bright,.44);
        glowLine(dc,4.2,charge*bright,.48);
        lay(chalk*bright,min(ds,dc)-1.2);
        paper+=(drive*.22+charge*.2)*exp2(-.066*abs(q.x-262.));
    }
    // Storage edge and the two live probe spots.
    for(int j=0;j<2;j++){
        vec3 lamp=j==0?charge:drive;
        float y=j==0?cap(pos):stateOf(pos);
        float d=length(q-vec2(262.,-y*gain));
        glowLine(d,9.5,lamp,.75+.5*Highs);
        lay(chalk,d-5.5);
    }
    for(int i=0;i<2;i++){
        vec2 u=vec2(q.x,abs(q.y)-362.);
        if(i==1)u=vec2(q.y,abs(q.x)-308.);
        if(abs(u.x)<(i==0?286.:343.)) lay(.53*ref,box(vec2(u.x-round(u.x/15.)*15.,u.y),
            vec2(1.4,rule(u.x,75.)<=3.?12.:5.),.7));
    }
    paper+=.026*exp2(-.012*abs(q.x+q.y*.58+198.));
    paper*=1.-.31*exp2(.076*screen);
}
void main(){
    groundSheet(vec3(.074,.042,.123),vec3(.72,.34,.79));
    pos=.216*Time+.13;
    float vol=.3+abs(cap(pos));
    glass();
    // Output and positive-feedback divider.
    wire(vec2(860,520),vec2(1078,520),0.,drive,Highs);
    terminal(vec2(1078,520),drive);
    wire(vec2(980,520),vec2(980,890),120.,ref,Mids);
    wire(vec2(980,890),vec2(760,890),490.,ref,Mids);
    resistor(vec2(688,890),-1.,710.,ref,Mids);
    wire(vec2(616,890),vec2(402,890),854.,ref,Mids);
    wire(vec2(402,890),vec2(402,589),1068.,ref,Mids);
    wire(vec2(402,589),vec2(560,589),1369.,ref,Mids);
    wire(vec2(402,890),vec2(327,890),1068.,ref,Mids);
    resistor(vec2(255,890),-1.,1143.,ref,Mids);
    wire(vec2(183,890),vec2(118,890),1287.,ref,Mids);
    wire(vec2(118,890),vec2(118,960),1352.,ref,Mids);
    earth(vec2(118,960),ref);
    dotAt(vec2(402,890),ref);
    tenK(vec2(255,964));tenK(vec2(688,964));
    // The timing branch returns to the inverting input.
    wire(vec2(980,520),vec2(980,174),120.,drive,Bass);
    wire(vec2(980,174),vec2(648,174),466.,drive,Bass);
    resistor(vec2(576,174),-1.,798.,drive,Bass);
    wire(vec2(504,174),vec2(180,174),942.,charge,vol);
    wire(vec2(180,174),vec2(180,451),1266.,charge,vol);
    wire(vec2(180,451),vec2(560,451),1543.,charge,vol);
    wire(vec2(180,451),vec2(180,576),1543.,charge,vol);
    lay(charge,stroke(p,vec2(180,624),vec2(180,724))-3.6);
    earth(vec2(180,724),charge);
    dotAt(vec2(180,451),charge);dotAt(vec2(980,520),drive);
    tenK(vec2(576,96));
    chargeSymbol(vec2(180,600));
    ampBody(vec2(560,520),drive);
    finishSheet();
}
