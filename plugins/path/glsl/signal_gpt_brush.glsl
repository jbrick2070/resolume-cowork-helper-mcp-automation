#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass;
uniform float Mids;
uniform float Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

// The head may be an integer column or a normalized texel centre.
int head(){
    return int(floor(SoundNow>=1.0 ? SoundNow+0.5 : SoundNow*64.0)) & 63;
}
float tap(int row, int age){
    return clamp(texelFetch(Sound,ivec2((head()-clamp(age,0,63))&63,clamp(row,0,31)),0).r,0.0,1.0);
}
// Four samples with a sliding fractional delay. Age counts backwards.
float hist(int row, float age){
    float a=clamp(age,0.0,59.0);
    int k=int(a);
    float f=fract(a);
    return .25*((1.0-f)*tap(row,k)+tap(row,k+1)+tap(row,k+2)+tap(row,k+3)+f*tap(row,k+4));
}
float env(int row,float age){
    return .5*(hist(row,age)+hist(row,age+4.0));
}
float sat(float x){return clamp(x,0.,1.);}
const float PI=3.14159265, TAU=6.28318531;
// Counter-clockwise, column vectors.
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,s,-s,c);}
float mask(float d){float w=.85/Size.y;return 1.-smoothstep(-w,w,d);}

// Title: A Line Has Two Bodies
// Cue: Let the black stroke open, then interrupt with a high, short sound. The red hand unravels as it crosses the wet ink.
// Still: 2.3
// Unsigned integer grain, also used as dry fibres in anisotropic coordinates.
float grain(vec2 p){
    uvec2 v=uvec2(ivec2(floor(p)));
    uint n=(v.x*2246822519u)^(v.y*3266489917u);
    n=(n^(n>>16u))*668265263u;
    return float(n^(n>>15u))*2.32830644e-10;
}
float pulp(vec2 p){
    vec2 q=floor(p), f=fract(p);
    f*=f*(3.-2.*f);
    return mix(mix(grain(q),grain(q+vec2(1,0)),f.x),
               mix(grain(q+vec2(0,1)),grain(q+vec2(1)),f.x),f.y);
}

// Project onto the long axis. Pressure, nib tilt and left-behind pigment
// live along this coordinate, so the dry rakes follow each gesture.
float sweep(vec2 p,vec2 a,vec2 b,float arc,float width,float lean,
            float end,float bass,float lift,float salt,float id){
    vec2 d=b-a;
    float len=length(d);
    vec2 axis=d/len;
    vec2 q=vec2(dot(p-a,axis),dot(p-a,vec2(-axis.y,axis.x)));
    float t=sat(q.x/len);
    float u=t*(1.-t);
    float bend=u*(arc+lean*(t-.5)+.016*sin(18.*t+id));
    float pressure=.22+.78*sqrt(4.*u)+.24*cos(6.*t+id)+.11*sin(12.*t-id);
    float r=width*(.27+.73*pressure)*(.84+.51*bass);
    float v=(q.y-bend)/max(r,.0001);
    float hair=v+.045*sin(t*13.+v*2.+id)+.02*sin(v*7.-t*5.);
    float bristle=pulp(vec2(t*4.+id,hair*29.+id));
    float strand=pulp(vec2(t*11.-3.*id,hair*91.));
    float ink=pulp(vec2(t*23.,hair*6.+id));
    float feather=abs(v)-(.77+.36*bristle+.19*(ink-.5)+.05*(strand-.5));
    float x=q.x-.12*q.y;
    float extent=min(end,.94)+.06*smoothstep(.94,1.2,end);
    float front=len*extent+.22*q.y-x;
    float tip=front/width+(.69*bristle+.32*strand-.49)*.82;
    float butt=x/width+.19+(.6*ink+.38*bristle-.45)*.54;
    float exposed=max(feather,max(-tip,-butt));
    float load=sat(.7*abs(v)+lift*.48+.27*t+.16*(1.-bass)-.26);
    float depletion=smoothstep(load-.6,load+.09,.55*bristle+.45*strand);
    float fade=1.-smoothstep(-.015,.009+1.5/Size.y/width,exposed);
    return sat(fade*(.3+.7*depletion)*(.93+.14*salt)+.15*exp(-9.*abs(exposed))*(.6+ink));
}
void main(){
    vec2 p=(uv-.5)*Size/Size.y;
    float n=grain(gl_FragCoord.xy), s=pulp(p*1450.);
    float fleck=pulp(p*vec2(52.,590.))+.51*pulp(p*vec2(780.,94.));
    float sizing=pulp(p*4.+1.)*.55+pulp(p*18.)*.31+.14*pulp(p*93.);
    vec3 page=vec3(.955,.898,.765)*(.944+.075*sizing+.048*(n-.5)+.047*(fleck-.76));
    page-=.047*dot(p,p);
    // Low pressure moves through the drawing left to right. The answer
    // reads back against it, picking up older pitches on the left.
    float z=sat(.5+p.x*.57);
    float pressure=.5*(env(3,25.*z)+env(6,25.*z+5.));
    float dry=.6*env(27,49.*z)+.4*env(24,43.*z+7.);
    float answer=.53*env(13,51.*(1.-z))+.47*env(18,43.*(1.-z));
    float phase=.344*Time+.41*sin(.082*Time);
    float turn=.5+.5*sin(phase);
    float breathe=sin(.184*Time);
    float drag=sin(.153*Time+.7);
    float more=.85+.38*sin(phase-.9);
    float salt=.55*s+.38*n+.07*Highs;
    p+=.0018*vec2(fleck-.7,n-.5);
    float a=sweep(p,vec2(-.68,.13+.1*breathe),vec2(.44,.30-.09*drag),
                  .29+.28*drag,.059,-.33,more,pressure,.65*dry,salt,3.1);
    float b=sweep(p,vec2(.41,.31-.09*drag),vec2(-.32,-.316),
                  -.22+.21*breathe,.124,1.01,.63+.56*turn,pressure,.56*dry,salt,5.8);
    float c=sweep(p,vec2(-.36,-.26),vec2(.77,.04+.24*breathe),
                  -.43-.17*drag,.073,-.65,.57+.54*sin(phase-1.26),pressure,dry,salt,2.1);
    float d=sweep(p,vec2(-.24,.36),vec2(.005,-.422),
                  -.12+.2*drag,.037,.17,.76+.36*cos(.238*Time),pressure,dry,salt,4.3);
    float black=1.-(1.-a)*(1.-b)*(1.-c)*(1.-d);
    vec3 sumi=vec3(.044,.046,.054)+vec3(.08,.065,.041)*(.38*sizing+.31*s+.31*n);
    // A softer ink reservoir feeds the widest black stroke. Dark pigment
    // collects at its deckled margin as the fine bristles drain.
    vec2 q=rot(-.68)*(p-vec2(.158,.057));
    float wash=length(q*vec2(.52,1.))+.061*(sizing-.45)+.013*(fleck-.6);
    float edge=wash-.115-.029*pressure-.029*turn;
    float bleed=.21*(1.-smoothstep(-.03,.008,edge))+.09*exp(-137.*abs(edge));
    vec3 col=mix(page,sumi,sat(black+(1.-black)*bleed));
    // Cinnabar wicks across ink. A forceful reply can spread into the
    // original tracks or lift entirely at the places of weakest pressure.
    float back=.65+.38*cos(phase+.7);
    float torque=.75*answer+.08*Mids;
    float red=sweep(p,vec2(.7,-.28),vec2(-.56,.29+.11*drag),
        .39+.36*breathe+.08*torque,.023+.026*answer,-.84,back+.07*torque,
        .34+black*.59*answer,.29+dry*.65,salt,9.);
    float trail=sweep(p,vec2(.64,-.32),vec2(-.7,.11),
        -.19+.29*breathe,.009+.016*pressure,-.86,back-.1,.42,.66+dry*.4,salt,11.);
    float bloom=smoothstep(.1,.85,red+trail*.54)*black;
    vec3 oxide=vec3(.79,.146,.055)+vec3(.132,.106,.026)*salt;
    col=mix(col,oxide*(1.-.38*bloom*(1.-answer)),sat(red+.76*trail));
    // Flecks are stationary in the paper. They darken only within reach
    // of this stroke's sound-dependent throw.
    vec2 cell=p*39.;
    vec2 dotPos=fract(cell)-.5-.32*vec2(grain(cell)-.5,grain(cell+11.)-.5);
    float seed=grain(cell+81.);
    float cloud=sat(.88-1.75*length((p-vec2(.52,-.2))*vec2(.61,1.)));
    float splash=mask((length(dotPos)-(.027+.32*pow(seed,26.)))/39.);
    splash*=smoothstep(.58,.82,cloud+dry*.18+.18*grain(cell+3.));
    col=mix(col,oxide,splash*(.53+.34*Bass));
    float stain=length((p-vec2(-.32,-.24))*vec2(.63,.95));
    stain=min(stain,length((p-vec2(.41,.32))*vec2(.81,1.14)));
    float dust=grain(cell+42.);
    float blot=mask((length(dotPos)-(.038+.39*pow(dust,19.)))/39.);
    col=mix(col,sumi,blot*(1.-smoothstep(.095,.19,stain+.14*seed-.07*pressure)));
    color=vec4(clamp(col,0.,1.),1.);
}
