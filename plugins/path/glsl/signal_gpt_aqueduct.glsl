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

// Title: Aqueduct of Daylight
// Cue: Watch the light left in the parapet after a spill. Low notes fill the channel, but a midrange call can steal water from a downstream gate.
// Still: 8.5
float seed(vec2 p){
    vec3 v=fract(vec3(p.xyx)*vec3(.1123,.1031,.0973));
    v+=dot(v,v.yzx+33.33);
    return fract((v.x+v.y)*v.z);
}
float n2(vec2 v){
    vec2 i=floor(v),w=fract(v);
    w=w*w*(3.-2.*w);
    return mix(mix(seed(i),seed(i+vec2(1,0)),w.x),
               mix(seed(i+vec2(0,1)),seed(i+1.),w.x),w.y);
}
float grit(vec2 v){
    return .5*n2(v)+.27*n2(v*2.28)+.16*n2(v*5.7)+.07*n2(v*14.2);
}
float paint(float d,float aa){
    return 1.-smoothstep(-aa,aa,d);
}
float gate(float j,float lag){
    float phase=Time-lag;
    float a=.383*phase-1.84*j+.42*sin(j*2.+.24*phase);
    float b=.153*phase+1.65*j;
    float key=clamp(5.+4.*j+lag*7.,0.,53.);
    float call=env(10+int(mod(j,10.)),key);
    return smoothstep(.11,1.,.39+.37*sin(a)+.23*cos(b)+.35*call);
}
// A leaking gate deducts flow from the next two spans. The visible state of
// a falling sheet samples an earlier release according to its drop distance.
float through(float j,float delay,float load){
    float supplied=.63+.25*load+.086*sin(.54*(Time-delay)-1.17*j);
    return supplied*(1.-.52*gate(j-1.,delay+1.17))*(1.-.26*gate(j-2.,delay+2.34));
}
vec3 span(vec3 sky,vec2 p,float scale,float grade,float hx,float drift,float load,float haze){
    float t=Time;
    float s=scale+grade*p.x;
    vec2 v=(p-vec2(drift,hx))/s;
    float index=floor(v.x+.5);
    float x=v.x-index,y=v.y;
    float aa=1./(Size.y*s);
    float wall=paint(y-.737,aa);
    float radius=.368;
    float spring=.133;
    float r=length(vec2(x,max(0.,y-spring)));
    float inset=length(vec2(x+.083,max(0.,y-spring-.034)));
    float lip=length(vec2(x+.015,max(0.,y-spring-.019)));
    float solid=max(radius-r,y-.724);
    float shade=paint(solid,aa);
    // Each arch has a recessed soffit, radiating blocks and a recessed string course.
    float cut=paint(max(radius-inset,y-.723),aa)*wall;
    float rock=grit(v*vec2(24.,32.));
    float facing=.79+.29*rock+.09*seed(vec2(index,3.));
    float row=floor(y*12.);
    vec2 stone=v*vec2(4.1,12.);
    stone.x+=.5*mod(row,2.);
    vec2 mortar=abs(fract(stone)-.5);
    float line=paint(.475-max(mortar.y,mortar.x),aa*6.);
    float radial=1.-smoothstep(.423,.438,r);
    float wedge=atan(x,max(0.00001,y-spring))*7.003;
    float grout=paint(.45-abs(fract(wedge)-.5),aa*4.1);
    float seam=mix(line,grout,radial*step(spring,y));
    vec3 facingDye=mix(vec3(.69,.223,.147),vec3(.99,.491,.235),smoothstep(-.9,.53,y));
    vec3 facade=facingDye*facing*(.89+.21*seed(floor(stone))-.24*seam);
    float highlight=paint(abs(r-.435)-.004,aa);
    facade=mix(facade,vec3(1.,.706,.406),highlight*.68);
    facade*=1.-.26*exp(-56.*abs(y-.574));
    // Raised flutes and a little evening light along the depth of the opening.
    float column=paint(.447-abs(x),aa)*paint(y-.109,aa);
    facade+=vec3(.105,.064,.045)*column*(.61+.46*cos(x*242.));
    float cornice=min(abs(y-.553)-.009,abs(y-.139)-.014);
    cornice=min(cornice,abs(y-.684)-.017);
    facade=mix(facade,vec3(1.,.62,.348),paint(cornice,aa));
    float sill=paint(abs(y-.635)-.021,aa);
    float flux=y>.36?through(index,0.,load):0.;
    float open=y>.36?gate(index,0.):0.;
    float after=1.-.76*open*smoothstep(-.08,.08,x);
    float residual=flux*after;
    float ripple=.78+.22*cos(v.x*23.-t*3.2+3.*rock);
    facade=mix(facade,vec3(.132,.046,.052)+vec3(1.58,1.18,.63)*residual*ripple,sill);
    facade+=vec3(.325,.157,.074)*exp(-34.*abs(y-.635))*residual;
    // Brass rosette with a rising gate. The centre of each numbered arc casts a shadow.
    vec2 hub=vec2(x,y-.608);
    float hubR=length(hub);
    float ribs=.5+.5*cos(18.*atan(hub.y,hub.x+1e-6));
    float tooth=paint(hubR-.083-.009*ribs,aa);
    vec3 brass=mix(vec3(.435,.148,.084),vec3(.978,.677,.318),ribs);
    float ring=paint(abs(hubR-.065)-.004,aa);
    brass=mix(brass,vec3(.99,.83,.42),ring);
    vec3 valve=vec3(.156,.049,.076)+vec3(.688,.44,.22)*open*flux;
    brass=mix(brass,valve,paint(hubR-.056,aa));
    float shut=paint(hubR-.051,aa)*paint(.108*open-.052-hub.y,aa);
    brass=mix(brass,vec3(.51,.21,.115)*(.61+.38*ribs),shut);
    float stud=paint(hubR-.015,aa);
    brass=mix(brass,vec3(1.,.786,.394),stud);
    facade=mix(facade,brass,tooth);
    float board=paint(abs(y-.713)-.007,aa);
    facade*=1.-.39*board;
    vec3 inner=vec3(.176,.064,.124)*(.83+rock*.34);
    float reveal=paint(radius-lip,aa);
    inner+=reveal*vec3(.23,.098,.056);
    float depth=smoothstep(-1.54,-.02,y);
    facade=mix(facade,vec3(.16,.053,.154),.81-.79*depth);
    inner=mix(inner,vec3(.23,.084,.177),.47-.41*depth);
    vec3 ambient=vec3(.91,.522,.342);
    vec3 col=mix(sky,mix(inner,ambient,haze),cut);
    col=mix(col,mix(facade,ambient,haze),shade);
    // The stream starts in the gate and falls in front of the structure.
    float drop=max(0.,.62-y);
    float lag=1.63*sqrt(drop+.019)-.22;
    float wind=.036*sin(.59*t+2.1*index+lag)+.042;
    float q=x-drop*wind-.008*sin(11.*drop-1.71*t+index);
    if(y>.606||abs(q)>.47)return col;
    float emission=gate(index,lag)*through(index,lag,load);
    float wide=.013+.082*emission+.029*drop;
    float spray=env(23+int(mod(index,6.)),min(51.,9.+lag*16.));
    vec2 curr=vec2(q*96.,5.2*lag-3.15*t);
    float stria=.31*n2(curr)+.69*n2(curr*vec2(3.7,.74));
    float head=paint(y-.589,aa);
    float membrane=1.-smoothstep(.58,1.17,abs(q)/wide+.42*(stria-.5));
    float strength=membrane*head*(.14+.78*smoothstep(.011,.53,emission));
    strength*=.71+.33*stria;
    float glow=head*exp(-11.*abs(q))*sqrt(emission)*(1.-smoothstep(.28,.46,abs(q)));
    vec3 light=vec3(1.,.87,.45)+vec3(.13,.16,.49)*stria;
    float foam=.7*smoothstep(.54,.93,stria)*(.32+.62*spray+.06*Highs);
    col=mix(col,light,strength*(.84-.4*haze));
    col+=vec3(.74,.386,.094)*glow*(.65+.23*spray);
    col+=vec3(1.,.88,.95)*foam*membrane*head*(.09+emission);
    return col;
}
void main(){
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    float t=Time;
    float load=(env(1,0.)+env(3,10.)+env(5,23.)+env(2,32.))*.25;
    vec2 sun=vec2(.49+.085*cos(t*.083),.267+.061*sin(.13*t));
    float a=length(p-sun);
    vec3 col=mix(vec3(1.,.73,.39),vec3(.71,.164,.265),smoothstep(-.13,.58,p.y));
    float dust=grit(vec2(p.x*2.2-t*.044,p.y*21.3));
    col+=vec3(.17,.18,.1)*dust;
    col+=vec3(.38,.29,.11)*exp(-4.*a);
    col=mix(col,vec3(1.,.982,.735),mask(a-.103));
    // Eroded canyon strata. Parallax leaves the abutments stationary on their own planes.
    for(int i=0;i<5;i++){
        float k=float(i);
        float rx=p.x+.005*(1.+k)*sin(.095*t)+47.76*k;
        float mesa=grit(vec2(rx*3.7,.14))+grit(vec2(rx*14.,2.))*.24;
        float top=.062-k*.087+.124*smoothstep(.43,.689,mesa)+mesa*.07;
        float layer=paint(p.y-top,.0017);
        vec3 cliff=mix(vec3(.987,.552,.297),vec3(.26,.115,.24),.224*k);
        cliff*=.84+.19*n2(vec2(rx*61.,p.y*7.));
        col=mix(col,cliff,layer*.91);
    }
    col=span(col,p,.183,.066,-.151,.085*sin(t*.059),load,.44);
    col=span(col,p,.447,-.189,-.147,-.15+.108*sin(t*.084),load,.0);
    float ash=grit(p*vec2(5.,2.)+vec2(t*.09,t*.21));
    col=mix(col,vec3(.958,.481,.197),(.136+.38*load)*smoothstep(.21,.64,-p.y)*ash);
    col+=vec3(.19,.057,.028)*exp(-9.*a);
    col+=.046*(seed(floor(uv*Size))-.5)+.02*(Mids-.5)+.012*Bass;
    color=vec4(clamp(col,0.,1.),1.);
}
