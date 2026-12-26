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
    if(glyph==3){ // A
        d=min(stroke(vec2(abs(q.x),q.y),vec2(1,-21),vec2(15,21)),
              stroke(q,vec2(-9,7),vec2(9,7)));
    }
    if(glyph==4){ // B
        d=min(stroke(q,l,b),abs(box(vec2(q.x,abs(q.y)-10.5),vec2(14,10.5),9.)));
        d=min(d,stroke(vec2(q.x,abs(q.y)),b,vec2(3,21)));
        d=min(d,stroke(q,vec2(-14,0),vec2(0,0)));
    }
    lay(black,d-10.);
    lay(tint,d-5.6);
}
void tenK(vec2 at){
    letter(at-vec2(44,0),1,chalk);
    letter(at,0,chalk);
    letter(at+vec2(46,0),2,chalk);
}

// 06  Sum  /  #4 Shapes and curves + #5 Bend the space (polar scales and history).
const vec3 leftInk=vec3(.07,.88,.92), rightInk=vec3(1.,.245,.34), mixInk=vec3(1.,.715,.144);

// A and B are already buffered and faded before the 10k input arms.
// Plot the same two carriers and their actual inverted sum.
float fade;
float waveform(float x,int channel){
    float a=turn*x-1.6*Time;
    float b=turn*1.54*x-1.08*Time;
    float A=(1.-fade)*(.70+.50*Bass)*(sin(a)+.22*sin(3.*a));
    float B=fade*(.55+.47*Mids)*(cos(b)+(.19+.16*Highs)*sin(4.*b));
    return channel==0 ? A : (channel==1 ? B : -A-B);
}
void scope(vec2 at,float rad,int channel,vec3 tint){
    vec2 q=p-at;
    float r=length(q);
    if(r>rad+36.)return;
    float a=atan(q.y,q.x+.0001);
    float energy=channel==0?Bass:(channel==1?Mids:Highs);
    float halo=exp2(-.09*abs(r-rad));
    paper+=.22*tint*halo;
    lay(black,r-rad-6.);
    lay(.22*tint,r-rad);
    lay(black,r-rad+3.);
    float tick=abs(fract(a*60./turn+.5)-.5);
    float extent=mod(round(a*60./turn),5.)==0.?25.:14.;
    lay(tint*.82,max((tick-.072)*rad*.105,abs(r-rad+21.)-.5*extent));
    // A strip of the scrolling spectrum along the inside of the bezel.
    float u=fract(a/turn+.25);
    int pitch=channel==0?3:(channel==1?13:24);
    float trail=history(63.*u,pitch);
    lay(tint*.78,max(abs(r-rad+45.)-1.7-7.*trail,rule(u*100.,1.)*8.-2.8));
    lay(tint*.4,abs(r-rad+58.)-1.5);
    float s=rad-62.;
    float y=q.y+waveform(q.x/s,channel)*s*(channel==2?.62:.81);
    float slope=(waveform((q.x+.25)/s,channel)-waveform((q.x-.25)/s,channel))*2.*s*(channel==2?.62:.81);
    float d=abs(y)/length(vec2(slope,1.));
    if(r<s){
        paper=mix(black,.19*tint,.36-.13*q.y/s+.27*pow(r/s,5.));
        paper+=tint*(.08*ink(grid(q,28.)-.64)+.18*ink(min(abs(q.x),abs(q.y))-1.));
        paper+=tint*exp2(-d*.19-abs(y)*.018)*(.65+.32*energy);
        lay(tint,d-3.5);
        lay(chalk,d-1.12);
        float mark=abs(q.x-s*(fract(.152*Time)*2.-1.));
        paper+=tint*.26*exp2(-mark*.056);
    }
}


// Machined crossfader, driven by the two channel gains.
void fader(float amount){
    vec2 q=p-vec2(1360,929);
    float caseD=box(q,vec2(443,103),16.);
    lay(black,caseD-7.);
    lay(vec3(.22,.245,.3),caseD-1.5);
    lay(vec3(.078,.086,.118)+.026*cos(q.y*.025),caseD+2.);
    if(caseD>0.)return;
    vec2 s=vec2(abs(q.x)-402.,abs(q.y)-70.);
    float r=length(s);
    lay(black,r-11.); lay(vec3(.39,.41,.45),r-7.);
    lay(black,max(abs(s.x+s.y)-2.,r-6.));
    letter(vec2(992,929),3,leftInk); letter(vec2(1728,929),4,rightInk);
    float x=clamp(round(q.x/31.),-10.,10.);
    lay(chalk,box(vec2(q.x-x*31.,abs(q.y)-47.),vec2(1.8,mod(x,5.)==0.?16.:7.),1.));
    lay(black,box(q,vec2(320,12),9.));
    lay(q.x<620.*(amount-.5)?leftInk:rightInk,box(q,vec2(310,2.2),1.));
    q.x-=620.*(amount-.5);
    lay(black,box(q-vec2(2,6),vec2(40,77),7.));
    lay(vec3(.72,.73,.76)-.22*sin(q.x*.079),box(q,vec2(36,74),6.));
    lay(black,box(q,vec2(26,70),5.));
    lay(chalk,box(q,vec2(4,66),1.));
}

void main(){
    groundSheet(vec3(.045,.055,.098),vec3(.49,.74,.96));
    fade=.5+.14*sin(.49*Time)+.18*(Mids-Bass)-.16*Bass;
    scope(vec2(267,286),225.,0,leftInk);
    scope(vec2(267,794),225.,1,rightInk);
    scope(vec2(1643,520),237.,2,mixInk);
    // Two equal branches meet exactly at the inverting input net.
    for(int i=0;i<2;i++){
        bool top=i==0;
        float y=top?286.:794.,e=top?Bass:Mids;
        vec3 c=top?leftInk:rightInk;
        wire(vec2(492,y),vec2(578,y),0.,c,e);
        resistor(vec2(650,y),1.,86.,c,e);
        wire(vec2(722,y),vec2(785,y),230.,c,e);
        wire(vec2(785,y),vec2(785,451),293.,c,e);
        terminal(vec2(492,y),c);
        tenK(vec2(650,y-80.));
    }
    // Negative feedback. The + terminal has its own ground return.
    wire(vec2(785,451),vec2(946,451),458.,chalk,Mids);
    wire(vec2(1246,520),vec2(1406,520),919.,mixInk,Highs);
    wire(vec2(1320,520),vec2(1320,166),993.,mixInk,Mids);
    wire(vec2(1320,166),vec2(1126,166),1347.,mixInk,Mids);
    resistor(vec2(1054,166),-1.,1541.,mixInk,Mids);
    wire(vec2(982,166),vec2(870,166),1685.,mixInk,Mids);
    wire(vec2(870,166),vec2(870,451),1797.,mixInk,Mids);
    tenK(vec2(1054,88));
    dotAt(vec2(785,451),chalk);
    dotAt(vec2(870,451),mixInk);
    dotAt(vec2(1320,520),mixInk);
    terminal(vec2(1406,520),mixInk);
    lay(chalk,stroke(p,vec2(946,589),vec2(870,589))-3.6);
    lay(chalk,stroke(p,vec2(870,589),vec2(870,677))-3.6);
    earth(vec2(870,677),chalk);
    ampBody(vec2(946,520),mixInk);
    fader(fade);
    finishSheet();
}
