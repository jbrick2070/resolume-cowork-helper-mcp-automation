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
    // Convolve two temporal windows before moving high-contrast boundaries.
    // The 12 and 16 column means overlap in four-column groups.
    float a=clamp(age*.72,0.,39.);
    return (hist(row,a)+2.*hist(row,a+4.)+3.*hist(row,a+8.)
        +3.*hist(row,a+12.)+2.*hist(row,a+16.)+hist(row,a+20.))/12.;
}
float sat(float x){return clamp(x,0.,1.);}
const float PI=3.14159265, TAU=6.28318531;
// Counter-clockwise, column vectors.
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,s,-s,c);}
float mask(float d){float w=.85/Size.y;return 1.-smoothstep(-w,w,d);}

// Title: The Understudy
// Cue: Try a low sustained note and a high answer. The shadow knows how to take a bow on its own.
// Still: 6.8
// B1. A paper theatre. The projection has the same joints and an independent score.
const vec3 ink=vec3(.055,.036,.09), lapis=vec3(.038,.20,.34), bone=vec3(1.,.84,.57);
const vec3 gilt=vec3(.92,.53,.15), red=vec3(.75,.085,.06);
vec3 paint;
float shade;
float seed(vec2 p){
    vec3 a=fract(p.xyx*vec3(.1099,.1033,.0973));
    a+=dot(a,a.zxy+31.7);
    return fract((a.x+a.z)*a.y);
}
float sdf(vec2 p,vec2 a,vec2 b){
    vec2 v=b-a;
    return length(p-a-v*sat(dot(p-a,v)/max(dot(v,v),1e-8)));
}
void cut(float d,vec3 stain){
    paint=mix(paint,stain,mask(d));
}
void pin(vec2 q,float r){
    float z=length(q);
    cut(z-r,ink);
    cut(z-.73*r,mix(gilt,bone,sat(.3+q.y/r)));
    cut(z-.39*r,ink);
    cut(length(q-r*vec2(-.38,.33))-.14*r,bone);
}
// tapered lathed wooden parts and contrasting enamel cuffs
void rod(vec2 p,vec2 a,vec2 b,float width,vec3 dye){
    vec2 dir=b-a;
    float u=dot(p-a,dir)/dot(dir,dir);
    float v=dot(p-a,normalize(vec2(-dir.y,dir.x)))/width;
    vec2 end=p-mix(a,b,sat(u));
    float d=length(end)-width*(1.-.27*sat(u)+.16*cos(6.283*sat(u)));
    cut(d-.003,ink);
    vec3 finish=dye*(.94+.11*v-.39*v*v);
    if (u>.66) finish=mix(gilt,red,smoothstep(.71,.74,u));
    if (abs(u-.24)<.018 || abs(u-.17)<.012 || abs(u-.83)<.013) finish=gilt;
    cut(d,finish);
    cut(max(d, width*(abs(v-.38)-.053)),mix(bone,dye,.51));
}
void cord(vec2 p,vec2 wrist,float slack,float s,float tremor){
    float u=sat((p.y-wrist.y)/(.62-wrist.y));
    float x=mix(wrist.x,.28*s,u)+slack*sin(u*PI)+.0025*tremor*sin(u*28.+Time*4.)*sin(PI*u);
    float d=max(abs(p.x-x)-.00082,wrist.y-p.y);
    cut(d,ink);
    cut(max(d,abs(fract(8.*p.y)-.5)-.16),gilt);
}
void play(vec2 p,float t,float past,float rival,float shadow){
    float bass=env(2,past), treble=.87*env(26,past+8.)+.13*Highs;
    float lift=.5+.5*sin(.84*t+.5*cos(.21*t));
    float phase=sin(t*.51+2.*sin(t*.14));
    vec2 root=vec2(.048*sin(.62*t),-.07+.068*lift+.047*bass+.0012*Bass);
    p-=root;
    float balance=-.29*phase-.1*sin(.17*t)+rival*.34;
    mat2 tilt=rot(balance);
    vec2 nape=tilt*vec2(0.,.172);
    // Each half is driven by its own pitch group. The strings meet off the sheet.
    for (int i=0;i<2;i++){
        float s=i==0?-1.:1.;
        float drive=env(8+9*i,past+float(i)*9.);
        vec2 sh=tilt*vec2(s*.077,.134);
        float stretch=.6*sin(1.22*t+s*1.68)+.19*cos(t*.42)+.64*drive+.012*Mids;
        float elbowAngle=stretch-.37+s*.19+rival*s*.68;
        float wristAngle=stretch+.77+.59*sin(.77*t-s)-rival*s;
        vec2 el=sh+.156*vec2(s*cos(elbowAngle),sin(elbowAngle));
        vec2 wr=el+.136*vec2(s*cos(wristAngle),sin(wristAngle));
        vec2 end=wr+.061*vec2(s*cos(wristAngle-.48),sin(wristAngle-.48));
        if (shadow<.5) {
            cord(p,wr,.036*s*(1.-drive)*cos(t+s),s,treble);
            cord(p,sh,-.017*s*sin(t+s),.41*s,treble);
        }
        vec2 hip=tilt*vec2(.045*s,-.021);
        float kick=.54+.44*sin(.97*t+s*1.62)+rival*.44*s+.24*bass;
        vec2 knee=hip+.155*vec2(s*sin(kick),-cos(kick));
        float curl=.46-.58*cos(1.04*t+1.4*s)-kick*.28;
        vec2 shoe=knee+.158*vec2(-s*sin(curl),-cos(curl));
        vec2 toe=shoe+.071*vec2(s*cos(.34-curl),sin(.34-curl));
        rod(p,hip,knee,.031,lapis);
        rod(p,knee,shoe,.023,bone);
        rod(p,shoe,toe,.022,red);
        pin(p-knee,.025); pin(p-shoe,.014);
        rod(p,sh,el,.026,lapis);
        rod(p,el,wr,.021,bone);
        rod(p,wr,end,.016,red);
        pin(p-el,.021); pin(p-wr,.012);
    }
    vec2 q=transpose(tilt)*p;
    float waist=abs(q.x)-.051-.29*abs(q.y-.038);
    float corset=max(waist,abs(q.y-.059)-.103);
    cut(corset-.005,ink);
    cut(corset,lapis*mix(.5,1.2,sat(.5-6.*q.x)));
    cut(max(corset,abs(q.y-.021)-.018),red);
    cut(max(corset,abs(q.y-.027)-.003),gilt);
    cut(max(corset,abs(q.y-.075-.84*abs(q.x))-.013),gilt);
    cut(max(corset,abs(q.y-.075-.84*abs(q.x))-.007),ink);
    pin(q-vec2(0.,.092),.033);
    for(int i=0;i<2;i++) pin(q-vec2(i==0?-.077:.077,.134),.025);
    // A turned handle planted in the sternum holds the porcelain mask.
    vec2 face=rot(.21-.19*cos(t*.74)+balance*.66)*(p-nape)-vec2(0,.065);
    float d=length(face*vec2(1.+max(0.,-face.y)*4.9,.83))-.067;
    cut(d-.004,ink);
    cut(d,bone*(.94-.92*face.x)+red*(.06+.92*face.x));
    cut(max(d,.034-face.x),ink);
    cut(length(face-vec2(-.008,-.013))-.015,red);
    cut(sdf(face,vec2(-.058,.013),vec2(-.018,.021))-.004,ink);
    cut(sdf(face,vec2(-.048,-.042),vec2(-.025,-.041))-.003,red);
    pin(face-vec2(.048,-.007),.019);
    // Asymmetric carved headdress.
    vec2 hat=rot(-.28)*(face-vec2(.0,.05));
    cut(max(abs(hat.x)-.071+.45*hat.y,abs(hat.y-.046)-.046),ink);
    cut(max(abs(hat.x)-.066+.45*hat.y,abs(hat.y-.05)-.032),lapis);
    cut(sdf(hat,vec2(-.114,0.),vec2(.096,0.))-.012,ink);
    cut(sdf(hat,vec2(-.114,.006),vec2(.096,.006))-.003,gilt);
    pin(hat-vec2(0,.064),.018);
    cut(length(hat-vec2(0,.109))-.022,red);
}
void main(){
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    float grain=seed(floor(uv*Size));
    float lamp=exp(-1.9*dot(p+vec2(.14,.04),p+vec2(.14,.04)));
    float tooth=seed(floor(uv*vec2(220.,460.)));
    vec3 screen=mix(vec3(.56,.037,.035),vec3(1.,.74,.39),lamp);
    screen*=.95+.021*tooth+.02*cos(p.x*27.)+.014*cos(p.y*147.);
    float ring=length((p-vec2(-.15,.057)));
    screen+=vec3(.056,.146,.117)*(1.-smoothstep(.39,.398,ring));
    screen*=.86+.14*smoothstep(.002,.007,abs(ring-.41));
    // A control phase moves the shadow ahead, through unison and then behind.
    float dispute=smoothstep(-.46,.7,sin(.29*Time+.28));
    float delta=dispute*(2.25+.33*sin(.23*Time));
    paint=vec3(1.);
    play((p+vec2(.277+.083*sin(Time*.32),.025))/1.16,Time+delta,31.*dispute,dispute,1.);
    float silhouette=1.-smoothstep(.95,1.,paint.b);
    paint=mix(screen,vec3(.245,.036,.053)+.028*screen,.91*silhouette);
    play(p-vec2(.273+.044*cos(.22*Time),0),Time,0.,0.,0.);
    // Wings of the proscenium.
    float wing=abs(p.x)+.128*p.y+.032*cos(5.*p.y);
    float velvet=sin((wing+sin(wing*79.)*.007)*87.);
    cut(.785-wing,ink+vec3(.203,.007,.0)*(.5+.45*velvet));
    cut(abs(.792-wing)-.003,gilt);
    paint*=.98-.31*dot(p,p);
    color=vec4(clamp(paint+.054*(grain-.5),0.,1.),1.);
}
