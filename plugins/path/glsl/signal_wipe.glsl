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

// 05  Take  /  a horizontal-ramp wipe on a two-bus effects switcher.
// #4 Shapes and curves, #5 Bend the space. The two small CRTs are live
// pre-transition taps, in precisely the same coordinates as the programme.
const vec3 black=vec3(.011,.015,.034),chalk=vec3(1.,.958,.815);
const vec3 red=vec3(1.,.209,.20),cyan=vec3(.117,.971,.91);
vec2 p;
vec3 paper;
float bar;
void lay(vec3 c,float d){paper=mix(paper,c,ink(d));}
float repeatD(float x,float period){return abs(x-period*round(x/period));}
float gauss(float a){return exp2(-a*a);}
vec3 lens(vec2 st){
    // A: two sync oscillators, one used to phase-modulate the other.
    vec2 q=(st-.5)*vec2(1.4222,1.)-vec2(.328+.034*sin(.28*Time),.068*cos(.21*Time));
    float r=length(q);
    float a=atan(q.y,q.x+.00001);
    float z=7.3*r-.103*Time+.115*sin(6.*a-.48*Time+7.*r)*smoothstep(.0,.28,r);
    z+=.026*Mids*sin(a*3.+r*19.);
    
    float u=fract(z);
    float stripe=smoothstep(.03,.055,u)-smoothstep(.55,.592,u);
    float needle=gauss((u-.699)*38.);
    float peak=smoothstep(.22,.56,u);
    vec3 c=mix(vec3(.122,.012,.120),vec3(.69,.043,.25),.26+.25*cos(5.*a+z));
    vec3 highlight=mix(vec3(.832,.085,.246),vec3(.999,.694,.542),peak);
    c=mix(c,highlight,stripe);
    c+=needle*vec3(.82,.42,.29)+.17*vec3(1.,.04,.22)*gauss((u-.83)*9.);
    // Dotted cue rings turn independently of the colour oscillator.
    float dotD=length(vec2((u-.867)*1.3,repeatD(a*21./turn+.09*Time,.5)*.71));
    float stamp=(1.-smoothstep(.038,.067,dotD))*smoothstep(.13,.27,r);
    c=mix(c,chalk,stamp);
    c=mix(vec3(.96,.18,.184),c,smoothstep(.046,.052,r));
    c=mix(chalk,c,smoothstep(.013,.018,r));
    return c;
}
vec3 travel(vec2 st){
    // B: an orthogonal test grid wrapped around the inside of a horn.
    vec2 q=(st-.5)*vec2(1.4222,1.)-vec2(-.341+.047*cos(.31*Time),.09*sin(.47*Time));
    float r=length(q);
    float a=atan(q.y,q.x+.00001)/turn;
    float z=log2(max(.016,r))-.145*Time;
    float phase=a*16.+.77*z+.34*sin(1.7*z+.17*Time)+.044*Bass;
    vec2 tile=vec2(phase,z*2.3);
    vec2 d=abs(fract(tile)-.5);
    float mask=1.-smoothstep(.399,.459,max(d.x,d.y));
    float parity=mod(floor(tile.x)+floor(tile.y),2.);
    float fade=smoothstep(.032,.61,r);
    vec3 c=mix(vec3(.045,.073,.206),vec3(.136,.788,.838),parity);
    c=mix(c,vec3(.053,.33,.705),.49*d.x+.3*d.y);
    c*=.64+.36*fade;
    c=mix(black,c,mask);
    float rim=1.-smoothstep(.018,.047,abs(max(d.x,d.y)-.48));
    c+=vec3(.091,.33,.435)*rim;
    c+=vec3(.18,.39,.44)*gauss((fract(tile.y)-.117)*30.)*parity*mask;
    return mix(black,c,smoothstep(.029,.093,r));
}
float polished(float y){
    return .11+.11*cos(9.*y)+.72*gauss((y+.54)*5.1)+.53*gauss((y-.31)*12.)
           +.69*gauss((y-.82)*7.)+.20*gauss((y+.21)*19.);
}
void handle(vec2 q){
    float offset=(bar-.5)*356.;
    vec2 d=q-vec2(0,offset);
    // T-bar, twin calibrated travel scales, milled gate and the moving stem.
    lay(black,box(q,vec2(39,201),16.));
    lay(vec3(.27,.291,.342),abs(box(q,vec2(36,198),14.))-2.);
    lay(vec3(.071,.078,.095),box(q,vec2(26,188),9.));
    lay(black,box(q,vec2(15,181),8.));
    vec2 m=vec2(abs(q.x),q.y);
    float tick=round(q.y/17.8);
    float major=mod(tick,5.)==0.?1.:0.;
    if(abs(tick)<=10.){
        lay(chalk*(.5+.27*major),box(m-vec2(108.-12.*major,17.8*tick),
            vec2(14.+12.*major,1.2+major),1.));
        float e=history((tick+10.)*3.,q.x<0.?4:25);
        float light=smoothstep(-.5,.5,offset-17.8*tick);
        vec3 hue=mix(red,cyan,light);
        lay(black,box(m-vec2(146,17.8*tick),vec2(9,7),3.));
        lay(hue*(.42+.58*e),box(m-vec2(146,17.8*tick),vec2(6,4),2.));
    }
    vec3 metal=mix(black,vec3(.98,.98,1.),polished(q.x/19.));
    lay(metal,box(q-vec2(0,offset*.5),vec2(19.,abs(offset)*.5+9.),4.));
    float h=box(d,vec2(126.,33.),13.);
    paper*=1.-.74*exp2(-.065*max(0.,box(d-vec2(4,13),vec2(129,37),14.)));
    float y=d.y/34.;
    vec3 grip=(.094+.19*polished(y))*vec3(.82,.91,1.);
    grip*=.87+.13*cos(.81*d.x);
    lay(black,h-4.);
    lay(grip,h);
    lay(vec3(.84,.91,.98)*polished(y),max(abs(m.x-101.)-11.,h));
    lay(chalk,max(abs(d.y)-2.4,abs(d.x)-88.));
    lay(vec3(.92,.96,1.)*.37,abs(h+2.)-1.);
}

// A small alphabet cut from heavy strokes. Each cell is 42 by 56.
void letter(vec2 at,int glyph,vec3 tint){
    vec2 q=p-at;
    if(max(abs(q.x),abs(q.y))>38.) return;
    float d=100.;
    vec2 l=vec2(-14,-21),b=vec2(-14,21);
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

void selector(bool upper){
    float signY=upper?-1.:1.;
    vec3 lamp=upper?red:cyan;
    vec2 center=vec2(1728,540.+337.*signY);
    vec2 q=p-center;
    vec2 glass=q-vec2(0,62.*signY);
    float bezel=box(glass,vec2(139.,97.7),13.);
    lay(vec3(.382,.404,.439),bezel-11.);
    lay(black,bezel-8.);
    if(bezel<=2.){
        vec2 st=glass/vec2(278.,195.4)+.5;
        vec3 c=upper?lens(st):travel(st);
        c*=.87+.12*sin(1.52*q.y);
        c+=.084*gauss((glass.y+.21*glass.x+57.)*.032);
        lay(c,bezel);
    }
    float keyY=540.+251.*signY;
    letter(vec2(1597,keyY),upper?3:4,lamp);
    for(int i=0;i<4;i++){
        vec2 s=p-vec2(1667.+61.*float(i),keyY);
        float k=box(s,vec2(23.5,24),5.);
        bool on=upper?i==2:i==0;
        vec3 tint=on?lamp:vec3(.34,.36,.41);
        lay(black,k-4.);
        lay(tint*(.52-.22*s.y/24.),k);
        lay(tint*(.99-.12*s.y/24.),k+4.);
        lay(.37+.58*tint,box(s+vec2(0,15),vec2(15.,1.6),1.));
        if(on) paper+=lamp*.15*exp2(-.068*max(k,0.));
    }
}
void main(){
    p=vec2(uv.x,1.-uv.y)*vec2(1920,1080);
    px=1080./Size.y;
    // One lever position is shared by the ramp comparator and its handle.
    bar=.47+.20*sin(.43*Time+.62)+.107*Bass-.055*Highs+.044*Mids;
    vec2 st=p/vec2(1536,1080);
    if(p.x<1536.){
        float edge=(st.x-bar)*1536.;
        vec3 c=mix(travel(st),lens(st),smoothstep(-px,px,edge));
        c*=1.-.40*exp2(-abs(edge)*.19);
        c=mix(c,chalk,ink(abs(edge)-2.6));
        c*=.958+.042*cos(2.52*gl_FragCoord.y);
        c*=.98-.22*dot(st-.5,st-.5);
        paper=c;
    }else{
        vec2 q=p-vec2(1728,540);
        paper=vec3(.154,.171,.209)*(.88-.13*q.x/192.+.05*sin(q.y*.006));
        lay(black,abs(q.x+189.)-6.);
        lay(vec3(.45,.47,.5),abs(q.x+180.)-1.3);
        selector(q.y<0.);
        handle(q);
    }
    color=vec4(paper+grain(gl_FragCoord.xy)*.038,1.);
}
