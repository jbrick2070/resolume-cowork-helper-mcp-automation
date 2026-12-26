#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

// LONG DISTANCE | Keeler Cut. Local shearing sheet, km.
// https://science.nasa.gov/saturn/moons/daphnis/ (mean radius 3.8 km, ~14 hours)
// https://science.nasa.gov/resource/daphnis-up-close/ (42 km wide)
// The camera foreshortens distances along the orbit. Inner = lower edge.

// Integer lattice grain remains stable under subpixel motion.
float grain(ivec2 c) {
    uint k = uint(c.x)*0x9e3779b9u + uint(c.y)*0xb5297a4du;
    k = (k ^ (k>>16)) * 0x7feb352du;
    k = (k ^ (k>>15)) * 0x846ca68bu;
    return float(k ^ (k>>16)) * (1.0/4294967296.0);
}
float cloud(vec2 p) {
    ivec2 b=ivec2(floor(p));
    vec2 f=fract(p);
    f=f*f*(3.-2.*f);
    vec2 h=mix(vec2(grain(b),grain(b+ivec2(0,1))),
               vec2(grain(b+ivec2(1,0)),grain(b+ivec2(1,1))),f.x);
    return mix(h.x,h.y,f.y);
}
float relief(vec2 p) {
    mat2 t=mat2(1.61,1.29,-1.29,1.61);
    float h=cloud(p);
    p=t*p+8.3; h+=.5*cloud(p);
    p=t*p-5.4; h+=.25*cloud(p);
    p=t*p+3.1; h+=.125*cloud(p);
    return h*.53333;
}

const float halfGap=21.;
const float orbit=14.;
const float omega=6.2831853/orbit;
const float moonRadius=3.8;

// Linearized Keplerian shear in the moon's frame. A pull toward the
// gap launches a damped epicycle. Older crests remember a different
// radial offset of the moon at the time those particles passed it.
float pull(float elapsed,float side,float now){
    float phase=omega*elapsed;
    float offset=side*(.31*sin(omega*now-phase)+.15*sin(.63*now-1.4*phase));
    float kick=(7.3+2.2*Bass)*(1.+offset);
    float flex=sin(phase)+.14*sin(2.*phase);
    return kick*flex*exp(-.106*phase);
}

vec3 moon(vec2 p,vec3 under,float px){
    vec2 q=p/moonRadius;
    vec2 h=q*vec2(.94,1.10);
    float lump=relief(h*3.5)-.5;
    float r=length(h)-.122*lump;
    float z=sqrt(max(0.,1.-r*r));
    float accretion=abs(h.y-.14*z+.035*lump);
    float band=exp(-29.*accretion);
    float hgt=.032*relief(h*17.)+.043*band+.07*lump;
    vec2 grad=vec2(dFdx(hgt),dFdy(hgt))*moonRadius/px;
    vec3 n=normalize(vec3(h,z)-vec3(grad*.62,0.));
    float sun=max(0.,dot(n,normalize(vec3(-.83,.68,.37))));
    float rim=pow(1.-z,3.);
    vec3 ice=mix(vec3(.27,.32,.43),vec3(1.,.89,.70),.43+sun*.59);
    vec3 c=ice*(.115+1.03*pow(sun,.74)+.29*rim+.16*band);
    float width=px/moonRadius;
    return mix(under,c,1.-smoothstep(-width,width,r-1.-.053*band));
}

void main(){
    float t=Time;
    float now=.54*t+.14*sin(.18*t); // orbital hours, fixed rate
    float tilt=.298+.061*cos(.092*t);
    vec2 p=mat2(cos(tilt),-sin(tilt),sin(tilt),cos(tilt))*
           ((uv-.5)*Size/Size.y)*126.;
    p.x+=9.*sin(.19*t)+4.*cos(.071*t);
    p.y+=2.6*cos(.135*t);
    float px=126./Size.y;
    float x=p.x*2.56;
    float side=sign(p.y);
    float along=-side*x;
    float radius=abs(p.y);
    float age=max(0.,along)/(1.5*omega*halfGap);
    float strength=smoothstep(0.,26.,along);
    float deform=strength*pull(age,side,now);
    float edge=halfGap-deform;
    float distanceToEdge=radius-edge;
    float delta=max(0.,distanceToEdge);
    float freq=texture(Sound,vec2(fract(SoundNow-.27*strength),.62)).r;
    // Closest lanes are packed into the moving crest. Farther lanes
    // oscillate at the same epicyclic frequency with a shorter age.
    float laneAge=max(0.,along)/(1.5*omega*(halfGap+delta));
    float submerged=pull(laneAge,side,now)*strength;
    float lane=radius+mix(deform,submerged,smoothstep(0.,9.,delta))*
                     exp(-delta/(15.+3.*Mids));
    float squeeze=length(vec2(dFdx(lane),dFdy(lane)))/px;
    float distortion=1./max(.54,squeeze);
    float depth=.5+.5*clamp(1./distortion-.75,-1.,1.);
    float lift=sin(.91*omega*age-.53*now)*strength*exp(-.13*omega*age);
    float rough=cloud(vec2(lane*.62,.025*x+.19*side*t));
    float orbitLane=lane+side*73.;
    float slip=(x+side*1.5*omega*halfGap*now)*.51;
    float warp=.18*cloud(vec2(orbitLane*.54,slip*.28))+.04*rough;
    float bands=relief(vec2((orbitLane+warp)*.35,side*6.));
    float stripe=cloud(vec2((orbitLane+warp)*2.,33.));
    float needles=cloud(vec2((orbitLane+warp*.6)*3.57,.05*slip));
    vec2 da=vec2(slip*.72,orbitLane*3.);
    // Grains stay round where a fold pulls the lanes far apart.
    float flecks=mix(cloud(vec2(da.x,3.*(radius+side*73.))),cloud(da),
                     smoothstep(.35,.95,squeeze));
    float frost=grain(ivec2(gl_FragCoord.xy));
    float darkLanes=smoothstep(.17,.36,stripe);
    float dense=clamp(.18+1.04*bands+.43*(needles-.5)+.38*(rough-.5)
                      +.3*(depth-.5),0.,1.2)*(.55+.45*darkLanes);
    vec3 dust=mix(vec3(.21,.255,.316),vec3(.96,.834,.618),smoothstep(.18,.95,bands));
    dust=mix(dust,vec3(.97,.967,.907),.25+.6*smoothstep(.5,.91,stripe));
    dust*=dense*(.79+.42*flecks+.19*(frost-.5));
    // Low incidence rake light on the crests and their projected shadows.
    float blade=exp(-.52*delta);
    float shadow=exp(-.071*dot(abs(delta-4.-7.*lift),abs(delta-4.-7.*lift)));
    dust*=1.-.62*shadow*strength*(.54+.46*lift);
    dust+=vec3(.98,.88,.72)*(.54+.43*lift)*blade*(.69+.31*flecks);
    dust+=vec3(.82,.90,1.)*smoothstep(.75,.95,flecks)*(.29+.28*Highs);
    vec2 moonAt=p-vec2(0.,3.1*sin(omega*now));
    vec2 inShade=mat2(.77,.638,-.638,.77)*moonAt;
    dust*=1.-.77*(1.-smoothstep(2.4,4.7,abs(inShade.y)))*smoothstep(0.,6.,inShade.x)*
           (1.-smoothstep(31.,55.,inShade.x));
    vec3 voidColor=vec3(.018,.025,.049)+vec3(.09,.085,.075)*exp(-.12*abs(distanceToEdge))*smoothstep(0.,9.,radius);
    // A loose packet of ring grains inside each wake.
    float track=distanceToEdge+2.3+2.*sin(.83*omega*age);
    float grit=pow(flecks,6.)*(.53+.45*frost+.37*freq);
    voidColor+=vec3(.96,.78,.53)*grit*exp(-.22*track*track)*strength*smoothstep(0.,5.,radius);
    float iceMask=smoothstep(-.52,.28,distanceToEdge+.74*(flecks-.5)+.4*(frost-.5));
    vec3 col=mix(voidColor,dust,iceMask);
    col=moon(moonAt,col,px);
    color=vec4(clamp(col,0.,1.),1.);
}
