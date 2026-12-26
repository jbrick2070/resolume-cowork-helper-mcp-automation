#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform sampler2D State;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;
// End-on thermal cutaway, unrolling two axial modules beneath each radiator.
// No part of the power source rotates. A moving lamp illuminates the section.
// https://ntrs.nasa.gov/api/citations/20120000731/downloads/20120000731.pdf#page=14

float dust(ivec2 q) {
    uint b = uint(q.x) * 0xb5297a4du ^ uint(q.y) * 0x68e31da5u;
    b = (b ^ (b >> 16)) * 0x7feb352du;
    b = (b ^ (b >> 15)) * 0x846ca68bu;
    return float(b ^ (b >> 16)) * (1.0 / 4294967296.0);
}
float mist(vec2 p) {
    ivec2 c = ivec2(floor(p));
    vec2 f = fract(p);
    f *= f * (3.0 - 2.0*f);
    return mix(mix(dust(c), dust(c+ivec2(1,0)), f.x),
               mix(dust(c+ivec2(0,1)), dust(c+ivec2(1,1)), f.x), f.y);
}

const float eighth=.7853981634;
float stroke(float d,float w){
    return 1.-smoothstep(w-.00094,w+.00094,abs(d));
}
float glare(float d,float width){
    float q=d/width;
    return 1./(1.+q*q);
}
vec3 thermal(float value) {
    vec3 low=vec3(.118,.006,.026), mid=vec3(.966,.065,.024);
    vec3 c=mix(low,mid,smoothstep(.056,.362,value));
    c=mix(c,vec3(1.49,.47,.03),smoothstep(.34,.66,value));
    return mix(c,vec3(1.96,1.31,.49),smoothstep(.62,1.,value));
}
// Interpolate only along a heat path. Never blend phases of different couples.
vec3 readCouple(int column,float node) {
    int n=int(clamp(floor(node),0.,22.));
    vec3 a=texelFetch(State,ivec2(column,n),0).xyz;
    float b=texelFetch(State,ivec2(column,n+1),0).x;
    return vec3(mix(a.x,b,clamp(node-float(n),0.,1.)),a.yz);
}
void main(){
    float t=Time;
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    p.x*=.83;
    p+=vec2(.047*sin(.29*t),.038*sin(.233*t+.57));
    p*=.98+.068*cos(.216*t);
    float view=.27+.238*sin(.143*t)+.084*cos(.353*t);
    p=mat2(cos(view),-sin(view),sin(view),cos(view))*p;
    float polar=atan(p.y,p.x+1.e-7);
    int fin=int(mod(floor(polar/eighth+.5),8.));
    float axis=float(fin)*eighth;
    vec2 q=mat2(cos(axis),-sin(axis),sin(axis),cos(axis))*p;
    float r=length(p), x=q.x, y=q.y;
    float lamp=.53*t+.62*sin(.631*t);
    float gleam=.5+.5*cos(2.*(polar-lamp)+.62*sin(5.*polar));
    float grain=dust(ivec2(floor(p*1320.)));
    float scratch=mist(q*vec2(9.,788.));
    vec3 steel=vec3(.794,.738,.686);
    vec3 copper=vec3(1.,.41,.134);
    vec3 gold=vec3(1.18,.777,.286);
    vec3 graphite=vec3(.055,.027,.043);
    vec3 glow=vec3(1.,.111,.022);
    // The sector narrows through the fin root and opens to a broad radiator.
    float width=.096+.077*smoothstep(.35,.85,x);
    float inset=.70+.30*smoothstep(.16,.264,x);
    float across=clamp(y/(width*inset),-.9999,.9999);
    float u=6.*(1.+across);
    float v=clamp(8.*(x-.174)/.142,0.,7.999);
    int bank=(u>=6.) ? 1 : 0;
    int column=96*fin+48*bank+int(u)%6+6*int(v);
    float node=x<.174 ? 5.*x/.174 : (x<.316 ? 5.+.75*v : 11.+(x-.316)*25.);
    vec3 state=readCouple(column,node);
    float joule=state.x, emf=state.y, phase=state.z;
    float ray=.5+.5*cos(6.283185*(phase-x*3.61));
    vec3 heat=thermal(joule);
    vec3 c=graphite*(.65+.53*gleam);
    // Faint reflected heat between the foreshortened fins.
    c+=glow*.34*exp(-7.*abs(x-.34))*exp(-12.*max(abs(y)-width,0.));
    c+=glow*.03*mist(vec2(polar*14.,r*8.-t*.11));
    if(x>=.308) {
        float core=abs(y)-width;
        float roll=.5+.5*cos(8.*across+1.9*sin(lamp-axis));
        float ribs=abs(fract(u)-.5);
        float edge=glare(core,.003);
        float reflection=.5+.5*cos(polar-lamp);
        vec3 wall=mix(heat,steel,.30*reflection)*(.46+.49*roll+.21*scratch);
        wall+=steel*pow(roll,8.)*(.16+.28*gleam);
        wall*=.75+.25*smoothstep(.0,.18,.5-ribs);
        wall+=copper*(.14+.28*ray)*glare((ribs-.225)*width,.004);
        // Each split leg carries the charge in the opposite direction.
        float thread=abs(fract(u*2.)-.5);
        float flux=pow(.5+.5*cos(6.283185*(phase*2.-(x-.316)*2.4)),7.);
        wall+=gold*(.093+1.57*flux)*glare(thread,.091)*emf;
        wall*=.64+.36*smoothstep(.0,.11,x-.351);
        wall+=steel*.18*glare(abs(core)-.012,.0012);
        wall+=gold*edge*.82;
        wall*=1.-.27*stroke(y,.0016);
        c=mix(c,wall,stroke(y,width));
        c+=copper*glare(core,.006)*.39;
    }
    // Cold-side contact plates, spring seat and outer retaining collar.
    if(x<.364) {
        float band=abs(x-.336);
        float marks=abs(fract(74.*y)-.5);
        float s=.5+.5*cos(200.*x+2.*cos(axis-lamp));
        vec3 bar=steel*(.21+.39*s+.19*scratch)+heat*.27;
        bar+=gold*(.49*stroke(band-.019,.0017)+.23*stroke(band-.012,.0008));
        bar*=1.-.37*stroke(marks,.163)*stroke(x-.336,.008);
        vec2 bolt=vec2(x-.336,abs(y)-.079);
        float rb=length(bolt);
        bar=mix(bar,steel*(.27+.39*s+7.*bolt.y),stroke(rb,.0108));
        bar+=copper*stroke(rb-.011,.0015);
        bar*=1.-.84*stroke(rb,.007)*stroke(dot(bolt,vec2(.72,.694)),.0016);
        c=mix(c,bar,stroke(band,.022)*stroke(y,.112));
    }
    // The two 6 by 8 banks are opened out into an atlas for each fin.
    // Read all 48 circuits per bank, using their own local temperature.
    if(x<.317 && x>.169){
        float cellx=fract(u)-.5;
        float celly=fract(v)-.5;
        float cell=max(abs(cellx),abs(celly));
        float isolator=1.-smoothstep(.365,.477,cell);
        float leg=abs(cellx)-.207;
        float phaseLeg=fract((cellx>0.?celly:-celly)*.053+float(int(v))*.092-phase);
        float packet=pow(.5+.5*cos(6.283185*phaseLeg),3.);
        vec3 tile=heat*(.58+.18*grain+.19*scratch)+steel*.044;
        tile*=.37+.53*isolator;
        float pin=glare(leg,.097)*stroke(celly,.296);
        tile+=gold*pin*(.21+2.34*emf*packet);
        tile+=copper*stroke(celly+.308,.045)*stroke(cellx,.282);
        tile+=steel*stroke(celly-.31,.038)*stroke(cellx,.276)*.41;
        tile*=1.-.63*stroke(y,.0022);
        c=mix(c,tile,stroke(y,width*inset));
        c+=gold*stroke(abs(y)-width*inset,.0016)*.64;
    }
    // Reflective hot collector and a section through one four-pellet block.
    float a=abs(r-.162);
    vec3 rim=steel*(.23+.19*grain+.32*gleam)+heat*.19;
    rim+=gold*(.81*stroke(a-.011,.0014)+.47*stroke(a-.006,.0014));
    rim+=copper*.15*cos(1721.*r);
    c=mix(c,rim,stroke(r,.178));
    float box=max(abs(p.x),abs(p.y));
    vec3 block=graphite*(.9+grain)+thermal(.49)*.36;
    block+=gold*glare(box-.101,.002);
    vec2 pellet=abs(p)-vec2(.05);
    float d=length(pellet);
    float depth=sqrt(max(0.,1.-dot(d/.038,d/.038)));
    float marbling=mist(p*71.+3.7*mist(p*56.));
    vec3 fuel=thermal(.55+.45*depth)*(.69+.15*grain+.17*marbling);
    fuel+=gold*.25*glare(d-.031,.0016);
    block=mix(block,fuel,stroke(d,.038));
    block+=copper*glare(d-.042,.0019)*.98;
    block+=steel*glare(d-.045,.00094)*.65;
    c=mix(c,block,stroke(box,.105));
    c+=glow*(.164*glare(box-.096,.039)+.115*glare(r-.208,.088));
    c+=vec3(.77,.19,.041)*.13*glare(r-.308,.039);
    c+=.024*(grain-.5);
    color=vec4(1.-exp(-1.61*max(c,0.)),1.);
}
