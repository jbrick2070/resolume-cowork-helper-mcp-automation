#version 410 core
// AFTERCURRENT | Two projectors exchange degraded pictures of their wakes.
// Last is the previous frame at output size, linear sampled and clamped.
// Start at black. Hold at black for just the two filaments without trails.
// SoundNow = (newest column + 0.5) / 64. Row zero is the lowest pitch.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform sampler2D Image;
uniform sampler2D Last;
uniform float Bass;
uniform float Mids;
uniform float Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

// Triangular weights sum to 64. All taps stay within the last 59 columns.
float tape(int pitch, int lag) {
    int head = int(floor(fract(SoundNow)*64.));
    float v=0.;
    for(int i=0;i<16;i++) {
        int col=(head-lag-i+128)%64;
        v+=(8.-abs(float(i)-7.5))*texelFetch(Sound,ivec2(col,pitch),0).r;
    }
    return clamp(v/64.,0.,1.);
}

vec2 rot(vec2 v, float a) {
    return v*cos(a)+vec2(-v.y,v.x)*sin(a);
}
float bell(float v) { return exp2(-v*v); }
float grain(vec2 p) {
    vec3 v=fract(p.xyx*vec3(.1321,.2137,.3717));
    v+=dot(v,v.yzx+33.7);
    return fract((v.x+v.y)*v.z);
}

// Nonlinear advection by a succession of smooth, area-preserving maps.
vec2 curl(vec2 p,vec2 c,float sw,float radius) {
    vec2 u = (p-c)/radius;
    return c+radius*rot(u,sw*exp2(-dot(u,u)));
}
vec2 flutter(vec2 p,float t) {
    vec2 q=p;
    float r=3.2;
    for(int i=0;i<6;i++) {
        q.x+=.30/r*sin(q.y*r+t*.83);
        q.y+=.34/r*sin(q.x*r-t*.64);
        q=mat2(.6,-.8,.8,.6)*q;
        r*=2.1;
    }
    return rot(q,-.719414); // undo the rotation of the six grids
}

// Convolve each fold with an approximate pixel footprint.
// Sum unresolved threads into the body instead of aliasing them.
float pleat(float x,float w) {
    float a=fwidth(x);
    float k=inversesqrt(1.+.1*a*a*w*w);
    return mix(k*bell(sin(x)*w*k),.66/w,smoothstep(.49,1.5,a));
}
float gauze(vec2 p,float t,float lift,float glint) {
    float x=p.x;
    float y=p.y+.15*sin(2.6*x+.81*t)+.06*sin(5.*x-.62*t);
    float k=.34+.12*sin(3.2*x+t*.74)+.15*lift;
    float u=y/k;
    float folds=u+.13*sin(8.*u+2.*x-t*.55)+.08*sin(17.*u-1.8*x+t);
    float stripe=6.*folds+.45*sin(7.*x+t);
    float thick=bell(u*1.12)*bell((x+.42)*.8);
    float light=.065+.22*pleat(stripe,1.9)+.74*pleat(stripe,8.);
    light+=.37*pleat(4.*stripe+.61*x,5.)+.21*pleat(72.*u+.7*x,3.);
    light+=.33*glint*pleat(3.*x+16.*u+t,3.);
    float carrier=.69+.31*cos(3.21*x+1.32*t+sin(2.*u+1.38*t));
    return thick*light*(.68+.58*carrier);
}

// Motes gather light from the moving return. Fade each to zero before
// its cell boundary, even at maximum drift.
float spores(vec2 p, float t, float freq, float radius) {
    p=p*freq+vec2(.38*t,-.51*t);
    vec2 cell=floor(p);
    float energy=grain(cell);
    vec2 shift=vec2(grain(cell+29.),grain(cell-18.))-.5;
    vec2 d=fract(p)-.5-.7*shift-.046*sin(cell.yx+t);
    float z=dot(d,d)/max(radius*radius,.16*freq*freq/(Size.y*Size.y));
    return (1.-smoothstep(.059,.101,length(d)))*pow(energy,6.)*(.64+.36*sin(1.7*t+shift.x*12.))
        *(exp2(-z)+.15*exp2(-.06*z));
}

void main() {
    float t=Time*.77;
    float aspect=Size.x/Size.y;
    vec2 ratio=vec2(aspect,1.);
    vec2 p=(uv-.5)*2.*ratio;
    float blue=tape(3,0),red=tape(13,2),fine=tape(25,0);
    float lateBlue=tape(3,35),lateRed=tape(13,43);

    // A slower tide brings the two sources into the same part of the
    // tank. As they pass, the received currents trade places.
    float tide=sin(.103*t-.5);
    float exchange=1.41*smoothstep(.26,.99,tide);
    vec2 a=vec2(-.63+.19*cos(.43*t),.21+.28*sin(.39*t));
    vec2 b=vec2(.69+.23*sin(.24*t),-.19+.21*cos(.31*t));
    a+=vec2(exchange,.13*sin(.3*t));
    b-=vec2(exchange,.17*sin(.31*t));

    // Fresh energy widens a plume. The same energy later tightens the
    // other plume and turns up the crossfeed.
    vec2 q=flutter(p,.51*t);
    vec2 qa=curl(q,a,3.48+2.45*sin(.46*t)+.56*lateRed,.56+.19*cos(.28*t));
    vec2 qb=curl(q,b,-3.3+2.59*sin(.43*t)-.66*lateBlue,.56+.16*sin(.184*t));
    qa=curl(qa,b,-2.+1.2*sin(.24*t),.74);
    qb=curl(qb,a,2.+1.2*cos(.27*t),.65);
    float A=gauze(qa-vec2(-.27,.21),t,blue,fine+.28*Highs);
    float B=gauze(vec2(.27,-.21)-qb,t+2.1,red,fine+.28*Highs);

    // Each return travels downstream and also crosses over to the other
    // projector through a displaced, inverted and quantised connection.
    vec2 current=(q-p)*.017+vec2(.0035*sin(p.y*5.+t),.0025*cos(5.*p.x+t));
    current+=.004*(.35+Bass)*vec2(p.y-a.y,a.x-p.x)*exp2(-3.*dot(p-a,p-a));
    current+=.004*(.35+Mids)*vec2(b.y-p.y,p.x-b.x)*exp2(-3.*dot(p-b,p-b));
    vec2 at=uv-current/ratio;
    vec3 flow=texture(Last,at).rgb;
    vec2 remote=1.-at*vec2(.99,1.)+current.yx*1.7;
    vec2 tiles=Size/5.;
    vec2 block=(floor(remote*tiles)+.5)/tiles;
    vec3 send=texture(Last,remote).bgr;
    vec3 coarse=texture(Last,block).bgr;
    send=mix(send,coarse,.12+.38*fine);

    // An immediate change in the live bands steers the returns and
    // colours new ink. It never moves either clock.
    vec3 printA=vec3(.008,.36+.27*Bass,1.21)*A+vec3(.39,1.22,.19)*A*A;
    vec3 printB=vec3(1.55,.073,.081+.34*Mids)*B+vec3(.38,.87,.14)*B*B;

    vec2 drift=p+.28*(q-p);
    float motes=spores(drift,t,29.,.037)+spores(drift,t,16.,.033)
        +.33*spores(p+.12*(q-p),t*.7,7.1,.072);
    float under=.33+.46*Highs+.64*fine;
    float spill=flow.r+flow.b;
    vec3 flecks=under*motes*(vec3(.33,.4,.49)+2.*flow*flow+vec3(1.2)*spill);
    vec3 fresh=1.-exp2(-2.2*(printA+printB+flecks));

    // Limit the return to 21 values per channel, lose a little on each
    // pass and bleed off sub-quantum trails even with 8-bit buffers.
    send.g=dot(send,vec3(.18,.12,.39));
    vec3 decoded=floor(20.*send+.5)*.05;
    float crossGain=.014+.043*lateBlue+.037*lateRed;
    vec3 echo=max(vec3(0.),.966*mix(flow,decoded,crossGain)-.004);
    echo.g*=.994;
    vec3 paper=vec3(.004,.006,.025)+.009*grain(gl_FragCoord.xy);
    color=vec4(min(vec3(1.),max(paper+fresh,echo)),1.);
}
