#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

// LONG DISTANCE   /   THREE SCARS   /   Voyager engineering telemetry
// 12 information + 12 check bits. A basis of G24, with bit 0 first.
// Matrix data: IRIG 106-15, Appendix Q, p. Q-1
// https://www.trmc.osd.mil/wiki/download/attachments/113019632/appendixQ.pdf
const int P[12] = int[12](0xc75,0x63b,0xf68,0x7b4,0x3da,0xd99,
                           0x6cd,0x367,0xdc6,0xa97,0x93e,0x8eb);
const int Q[12] = int[12](0xae3,0xf92,0x7c9,0xc76,0x63b,0xc8f,
                           0x9d5,0xb78,0x5bc,0x2de,0x16f,0xf25);
int checks(int v, bool transposeBasis) {
    int r=0;
    for(int i=0;i<12;i++) r ^= -((v>>i)&1) & (transposeBasis?Q[i]:P[i]);
    return r;
}
int ones(int v) {
    v-=(v>>1)&0x555; v=(v&0x333)+((v>>2)&0x333); return ((v+(v>>4))&0xf0f)%255;
}
// For <=3 faults, at least one half contains either zero or one.
// Try that half in each basis. The other faults drop out by XOR.
int locate(int word) {
    int s = checks(word & 4095,false) ^ (word>>12);
    if(ones(s)<=3) return s<<12;
    int t = checks(s,true);
    if(ones(t)<=3) return t;
    for(int j=0;j<12;j++){
        int a=s^P[j], b=t^Q[j];
        if(ones(a)<=2) return (1<<j) | (a<<12);
        if(ones(b)<=2) return (1<<(12+j)) | b;
    }
    return 0;
}

float grain(ivec2 p) {
    uint x = uint(p.x)*0x9e3779b9u ^ uint(p.y)*0x85ebca6bu;
    x ^= x >> 16; x *= 0x7feb352du;
    x ^= x >> 15; x *= 0x846ca68bu;
    return float(x ^ (x >> 16)) * (1.0/4294967296.0);
}
float field(vec2 p) {
    ivec2 k = ivec2(floor(p));
    vec2 f = fract(p);
    f *= f*(3.-2.*f);
    return mix(mix(grain(k),grain(k+ivec2(1,0)),f.x),
               mix(grain(k+ivec2(0,1)),grain(k+1),f.x),f.y);
}

// A moving strip of hinged enamel. Each transverse course carries a word.
void main(){
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    float t=Time;
    float yaw=.33+.17*sin(t*.187);
    vec2 u=mat2(cos(yaw),sin(yaw),-sin(yaw),cos(yaw))*p;
    float bend=3.9*u.x+.41*sin(t*.241)-.31*t;
    float drape=.125*sin(bend)+.052*sin(4.1*u.y+2.1*u.x+t*.39);
    float depth=1.+.41*u.y+.15*cos(bend);
    vec2 f=vec2(12.+u.x*12.3/depth + .63*sin(u.y*6.+t*.27),
                (u.y+drape)*10.4/depth+.82*t);
    ivec2 id=ivec2(floor(f));
    ivec2 packet=ivec2(int(floor(f.x/24.)),id.y);
    int slot=int(mod(float(id.x),24.));
    vec2 q=fract(f)-.5;
    float aa=clamp(max(length(dFdx(f)),length(dFdy(f))),.004,.1);
    // The source data and channel faults are generated independently.
    int raw=int(4095.999*grain(packet+37));
    int tx=raw|(checks(raw,false)<<12);
    int j=int(23.999*grain(packet+81));
    int k=(j+3+int(7.*grain(packet+97)))%24;
    int l=(j+12+int(10.*grain(packet+147)))%24;
    int rx=tx^(1<<j)^(1<<k)^(1<<l);
    int faults=locate(rx);
    int repaired=rx^faults;
    float bad=float((faults>>slot)&1);
    float bin=texture(Sound,vec2(fract(SoundNow-.013*float(slot)),(float(slot)+.5)/24.)).r;
    // Bass extends the damaged reach. High partials alter how fast pieces settle.
    float phase=sin(float(id.y)*.32-t*.78+float(slot)*.135+1.7*grain(packet+55));
    float seam=phase+.77*Bass+.28*bin-.24;
    float waiting=smoothstep(-.34,.38,seam);
    float on=mix(float((repaired>>slot)&1),float((rx>>slot)&1),waiting);
    float lift=bad*sin(waiting*3.14159);
    float tilt=.055*sin(.63*float(id.x)+.39*t)+lift*(.41+.22*Highs);
    q.y-=tilt*q.x;
    q.y/=1.-.53*lift;
    vec2 b=abs(q)-vec2(.41,.386);
    float d=length(max(b,vec2(0)))+min(max(b.x,b.y),0.)-.055;
    float face=1.-smoothstep(-aa*.58,aa*.58,d);
    float edge=smoothstep(-.09,-.012,d);
    vec2 m=abs(q)+.0001;
    vec2 n=normalize((q+vec2(.0001))*pow(m/max(m.x,m.y),vec2(5.))); // without the share, near the middle its length is too small for a float
    float metal=dot(n,vec2(-.42,.8));
    float light=.5+.5*cos(2.5*cos(bend)-u.y*6.+q.y*.84+tilt*4.+.32*sin(t*.9));
    float shine=pow(light,9.)+.25*pow(.5+.5*cos(bend*3.+.9*t),10.);
    float paper=grain(ivec2(gl_FragCoord.xy));
    vec3 lacquer=mix(vec3(.025,.036,.062),vec3(.125,.18,.225),light);
    vec3 brass=mix(vec3(.54,.255,.053),vec3(1.,.803,.38),.12+.83*light);
    vec3 col=mix(lacquer,brass,on);
    col+=shine*mix(vec3(.175,.224,.23),vec3(.46,.47,.51),on);
    col*=.91+.08*q.y+.13*paper;
    col=mix(col,vec3(.97,.088,.027)*(.66+.52*light)+.18*shine,bad*waiting*.96);
    col*=1.-.6*edge;
    col+=vec3(1.,.88,.64)*edge*max(.0,metal+.35);
    float solder=bad*exp(-abs(seam)*4.)*(.82+.42*Mids);
    float slit=abs(q.y-.075*sin(q.x*8.+.4));
    col+=vec3(1.,.89,.55)*solder*(.19+1.47*exp(-slit*18.));
    // Axis bushes, dark seal and narrow reflected lip.
    float stud=length(vec2(abs(q.x)-.384,q.y));
    col=mix(col,vec3(.04,.037,.03)+vec3(.79,.66,.5)*smoothstep(-.027,.028,q.y),
            1.-smoothstep(.029,.029+aa,stud));
    vec3 body=vec3(.009,.015,.024)+vec3(.16,.093,.042)*exp(-abs(d)*23.);
    body+=vec3(.6,.052,.009)*bad*waiting*exp(-abs(d)*6.);
    col=mix(body,col,face);
    col*=.78+.23*smoothstep(.61,1.32,depth);
    col+=.012*(paper-.5);
    color=vec4(clamp(col,0.,1.),1.);
}
