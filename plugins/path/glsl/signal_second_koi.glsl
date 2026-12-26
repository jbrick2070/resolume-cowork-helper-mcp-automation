#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

const float TAU = 6.28318531;
float px;
float sat(float x) { return clamp(x, 0., 1.); }
float ink(float d) { return 1.-smoothstep(-px, px, d); }
float hash(vec2 p) {
    vec3 a = fract(vec3(p.xyx) * vec3(.1031,.11369,.13787));
    a += dot(a,a.yzx+19.19);
    return fract((a.x+a.y)*a.z);
}
float grain2(vec2 p) {
    vec2 k=floor(p), u=fract(p);
    u=u*u*(3.-2.*u);
    return mix(mix(hash(k), hash(k+vec2(1,0)), u.x),
               mix(hash(k+vec2(0,1)), hash(k+1.), u.x),u.y);
}
// A finite shutter in column time. The ring can be nearest filtered.
float held(int row,int age) {
    int x=int(floor(fract(SoundNow)*64.))+128-age;
    float v=0.;
    for (int i=0;i<10;i++)
        v+=texelFetch(Sound,ivec2((x-i)%64,row),0).r;
    return sat(v*.1);
}

// GILDED LOSS  /  The missing information gets the gold leaf.
// Inverse mapping into the moving Frenet-like coordinates of two carp.
const vec3 deep=vec3(.016,.061,.116), bone=vec3(1.,.9,.689);
const vec3 gold=vec3(1.,.66,.175), red=vec3(.92,.114,.054);
float tide, spread, gleam;

float bell(float x){return exp(-x*x);}
float rim(float d,float r){return ink(abs(d)-r);}
float angleOf(vec2 p) { return atan(p.y,p.x+1.e-7); }
float fan(float z,float rate){
    return .5+.5*cos(TAU*z*rate);
}

vec3 pool(vec2 p) {
    vec2 w=p+vec2(.021*sin(p.y*11.+.44*Time),.015*cos(p.x*14.-.37*Time));
    float depth=grain2(w*4.+Time*.027)+.31*grain2(w*11.-Time*.069);
    vec3 c=mix(deep,vec3(.008,.316,.36),.84*depth);
    float s=length(w*vec2(1.,1.41));
    float eddy=s+.048*depth+.017*sin(20.*s-Time*.67);
    float rings=abs(fract(eddy*27.-.24*Time)-.5);
    c+=vec3(.06,.145,.138)*smoothstep(.33,.56,depth)*bell(rings*11.);
    vec2 id=floor(p*72.);
    float h=hash(id);
    vec2 local=fract(p*72.)-.16-.68*vec2(hash(id+.2),hash(id+.3));
    c+=vec3(.89,.79,.36)*bell(10.*length(local))*smoothstep(.78,1.,h)
       *(.5+.33*sin(97.*h+Time*.97)+.25*gleam);
    return c;
}

vec3 leaf(vec3 c,vec2 p,vec2 center,float r,float cut) {
    vec2 d=p-center;
    if(dot(d,d)>1.5*r*r) return c;
    float a=angleOf(d)+cut+.07*sin(.7*Time+cut);
    float radius=length(d)/r;
    float edge=r*(radius-.97-.024*sin(a*11.)-.01*sin(a*37.));
    float slit=(.131-abs(mod(a+3.14159,TAU)-3.14159))*r*radius;
    float dist=max(edge,slit);
    vec3 green=mix(vec3(.015,.119,.19),vec3(.05,.414,.355),radius*.83+sin(a*3.)*.09);
    float ribs=pow(fan(a/TAU+.012*sin(3.*radius),17.),21.);
    green+=ribs*vec3(.096,.151,.091)*(1.-smoothstep(.48,1.,radius));
    green+=vec3(.32,.33,.075)*rim(dist,.0012);
    c*=.58+.42*smoothstep(-.012,.032,dist);
    return mix(c,green,ink(dist));
}

vec3 veil(vec3 c, float side, float t, float z, float blade, float rays, vec3 dye){
    // A fin parameterized by ray number and distance from the root.
    float range=min(t,1.-t);
    float f=fan(z+.055*t,rays);
    float g=fan(z+.055*t,2.*rays);
    float d=max(-range,(abs(z)-1.+.05*f+.014*g))*.070;
    float rib=.95*pow(f,7.)+.14*g;
    // Integrate very fine rays at the hinge towards their mean opacity.
    rib=mix(.27,rib,smoothstep(.15,.6,t));
    float membrane=.29+.25*sat(t)+.36*sat(1.-abs(z));
    vec3 film=dye*(.48+.19*side)+vec3(.28,.31,.26)*rib;
    film=mix(film,bone,.68*rim(d,.0019)+.24*sat(t*t*t));
    return mix(c,film,ink(d)*sat(membrane+rib*.47)*blade);
}

vec3 carp(vec3 c,vec2 p,float phase,float who) {
    vec2 radii=vec2(.492,.269);
    vec2 q=p/radii;
    float a=angleOf(q);
    float behind=mod(phase-a+.31,TAU)-.31;
    // The second harmonic approximates arc length on this ellipse.
    float x=.391*behind-.054*(sin(2.*phase)-sin(2.*a));
    if(x<-.076 || x>1.30) return c;
    vec2 n=vec2(cos(a),sin(a))/radii;
    float y=(length(q)-1.)/length(n);
    float swim=3.46*Time-8.5*x+who*1.7;
    float beat=sin(swim)+.3*sin(2.*swim+.7);
    y-=(.008+(.041+.032*tide)*x*x)*beat+.015*sin(Time*.54+who*3.);
    if(abs(y)>.29) return c;
    float flank=abs(y), side=sign(y);
    vec3 fin=mix(bone,vec3(.93,.517,.093),who);
    float radius=.129*sqrt(sat(1.-dot(max(0.,1.-x/.213),max(0.,1.-x/.213))));
    radius*=1.-.84*smoothstep(.20,.81,x);
    float contour=max(max(flank-radius,-x),x-.806+.031*dot(sat(flank/.023),sat(flank/.023)));
    c*=1.-.56*exp(-25.*max(contour,0.));
    // The split caudal fin has a longer outer lobe and a narrow gorge.
    float u=(x-.716)/.46;
    if(u>-.03 && u<1.05){
        float w=.018+.126*smoothstep(.0,1.19,u);
        float z=(y+.019*sin(u*3.4)*beat)/w;
        float tail=u/(.58+.39*smoothstep(.0,.93,abs(z)));
        c=veil(c,side,tail,z,1.,14.,fin);
    }
    for(int j=0;j<2;j++){
        float k=float(j);
        float s=(x-.183-.268*k)/(.25-.081*k);
        if(s<-.03 || s>1.03) continue;
        float stretch=.079+.034*spread+.019*sin(swim*.69+side);
        float axis=(.104-.047*k)+stretch*s;
        float z=(flank-axis)/(.019+.057*sqrt(sat(s))*(1.-.42*k));
        float cut=s/(.78+.2*sat(z)+.072*cos(z*2.7));
        c=veil(c,side,cut,z,1.,8.,fin);
    }
    // Twin whiskers bow forward from the mouth.
    float b=sat((.05-x)*9.);
    float barbel=max(abs(flank-.026-.062*b-.013*sin(4.2*b))-.00145,max(-.049-x,x-.03));
    c=mix(c,bone,ink(barbel)*.8);
    if(contour>px) return c;
    float z=flank/max(radius,.001);
    vec2 skin=vec2(x,y)*vec2(8.,10.)+who*11.;
    float islands=.65*grain2(skin)+.26*grain2(skin*2.7)+.09*grain2(skin*9.3);
    vec3 ground=mix(bone,vec3(.036,.106,.19),who);
    vec3 stain=mix(red,gold,who);
    float patchiness=smoothstep(.464,.51,islands+.24*bell((x-.094)*25.)*bell(y*13.));
    vec3 body=mix(ground,stain,patchiness);
    // Staggered cycloid scales. The arcs wrap over the shoulder.
    vec2 mesh=vec2(x*30.+z*z*1.25,asin(sat(z))*6.6);
    float row=floor(mesh.y);
    float along=fract(mesh.y)-.5;
    float edge=fract(mesh.x-.74*along*along+.5*row);
    float emboss=smoothstep(.147,.244,x)*(1.-smoothstep(.55,.825,x));
    body*=1.-.28*emboss*edge-.15*emboss*step(.86,edge);
    body=mix(body,bone,emboss*(.25+.17*gleam)*(1.-smoothstep(.035,.18,edge)));
    body*=1.038-.5*z*z+.117*side*z;
    body+=vec3(.22,.22,.175)*bell((z-.32)*6.)*emboss*(.5+.45*side);
    float gill=x-.169+.045*z*z;
    body=mix(body,deep,.62*rim(gill,.0021)*smoothstep(.37,.83,z));
    body+=.31*bone*rim(gill+.007,.0018)*smoothstep(.23,.92,z);
    body=mix(body,fin,.63*rim(contour,.0022));
    // Dorsal seam, almond eyes with tiny reflected points, and lip.
    float dorsal=y-.007*sin(x*42.+swim);
    float crest=ink(abs(dorsal)-.012*bell((x-.46)*6.));
    body=mix(body,fin,crest*(.25+.48*fan(x,75.))*smoothstep(.20,.33,x));
    vec2 eye=vec2(x-.079,flank-.084);
    float de=length(eye);
    body=mix(body,deep,ink(de-.018));
    body=mix(body,gold,rim(de-.0114,.003));
    body=mix(body,vec3(1.),ink(length(eye+vec2(.004,.003))-.0037));
    body=mix(body,deep,.56*rim(x-.011-.22*flank,.0016)*ink(flank-.033));
    return mix(c,body,ink(contour));
}

vec3 printPond(vec2 p) {
    float a=.49+.415*Time+.08*sin(.52*Time);
    vec3 c=pool(p);
    c=carp(c,p,a,0.);
    c=carp(c,p,a+3.14159+.12*cos(Time*.64),1.);
    return c;
}

void main(){
    px=.98/Size.y;
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    tide=.91*held(2,1)+.09*Bass;
    spread=.86*held(13,8)+.14*Mids;
    gleam=.74*held(24,9)+.26*Highs;
    vec3 clean=printPond(p);
    // Packet B has independently quantised luminance and chroma.
    // Sample at the centre of a fixed block to avoid a moving pixel grid.
    vec2 cell=floor(p*62.);
    vec2 block=(cell+.5)/62.;
    vec3 raw=printPond(block);
    int pitch=int(hash(cell+5.)*30.);
    float level=held(pitch,int(hash(cell)*49.));
    float luma=dot(raw,vec3(.25,.59,.16));
    float steps=10.-6.*level;
    vec3 coarse=floor(luma*steps+.5)/steps+floor((raw-luma)*4.+.5)*.25;
    float boundary=.51*sin(2.4*block.y+.60*Time)-.13*cos(5.*block.y-Time*.46);
    float zone=abs(block.x-boundary);
    float damaged=1.-smoothstep(.016,.166+.257*level,zone+.05*hash(cell));
    vec3 residual=abs(clean-coarse);
    float leafGold=smoothstep(.069,.38,max(residual.g,residual.r))*(.68+.32*gleam);
    vec3 c=mix(clean,mix(coarse,gold,leafGold),damaged*.89);
    c=leaf(c,p,vec2(-.841,.294),.172,.31);
    c=leaf(c,p,vec2(-.664,.439),.103,1.1);
    c=leaf(c,p,vec2(-.788,.045),.073,1.8);
    c=leaf(c,p,vec2(.783,-.339),.155,-2.49);
    c=leaf(c,p,vec2(.623,-.493),.104,-1.8);
    c=leaf(c,p,vec2(.894,-.115),.077,-3.2);
    c*=1.024-.32*dot(uv-.5,uv-.5);
    c+=.048*(hash(floor(gl_FragCoord.xy))-.5);
    color=vec4(clamp(c,0.,1.),1.);
}
