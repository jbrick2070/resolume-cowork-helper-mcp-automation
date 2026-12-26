#version 410 core
// Drawn for this plugin by Codex (GPT-6.3 Astra) after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

// The head may be a normalized x in [0,1) or a zero-based column index.
int latest(){return int(SoundNow<1.0 ? floor(64.0*fract(SoundNow)) : mod(floor(SoundNow),64.0));}

// COMB LIGHT  /  forward swimming in a Beroe-type ctenophore
// 4 Shapes and curves + 3 Colour. Project eight rails from a clear sac.
// Each paddle borrows its angle from the previous paddle a little later.
const float tau=6.283185307;
const vec3 opal=vec3(.35,.92,1.), iris=vec3(.42,.24,.99);
float lo,md,hi,pixel;
float sq(float a){return a*a;}
float sat(float x){return clamp(x,0.,1.);}
float g(float d,float w){return exp2(-sq(d/w));}
float ink(float d,float w){return 1.-smoothstep(w-pixel,w+pixel,d);}
float salt(vec2 p) {
    vec3 s=fract(p.xyy*vec3(.3686,.7627,.3184));
    s+=dot(s,s.zxy+31.57);
    return fract((s.y+s.x)*s.z);
}
// A short tapered window over the red channel, newest column first.
float ear(int pitch, int age) {
    int x=latest()-age;
    float e=0.;
    for(int i=0;i<8;i++)
        e+=float(8-i)*texelFetch(Sound,ivec2((x-i+128)%64,pitch),0).r;
    return clamp(e/36.,0.,1.);
}

// Three overlapping spectral lobes, mixed as light. These are reflected
// fringes under an external light, not eight rows of light-producing cells.
vec3 prism(float t){
    vec3 d=fract(vec3(t)+vec3(.54,.19,-.106))-.5;
    return exp2(-d*d*24.)*vec3(1.,.9,1.)+vec3(.014,.026,.078);
}
float radius(float u){
    float q=max(0.,1.-u*2.08);
    float r=sqrt(max(0.,1.-q*q));
    return .337*r*(.94+.086*sin(3.68*u)-.145*smoothstep(.52,1.,u));
}
vec3 rail(vec2 p,float n,float roll,float delay){
    float theta=tau*n/8.+roll;
    float z=cos(theta), y=sin(theta);
    float vis=smoothstep(-.22,.37,z);
    float x=p.x+.571;
    float u=clamp(x,0.,1.);
    // Projection of the mouth ellipse. Relax shear towards the aboral organ.
    u=clamp(x+.087*z*smoothstep(.0,1.,u),0.,1.);
    float R=radius(u);
    float away=p.y-y*R;
    if(u<.008 || u>.989 || abs(away)>.142) return vec3(0.);
    float side=away/(.48+.52*abs(z));
    float taper=smoothstep(.029,.16,u)*(1.-smoothstep(.773,.944,u));
    float phase=u*43.;
    float index=floor(phase+.5);
    float beat=Time*4.54-.498*index+delay+.22*sin(theta*2.);
    float tilt=sin(beat)*(.73+.27*lo);
    float w=.012+.024*taper;
    float perp=side/w;
    float dx=(phase-index)/43.-.0057*sq(perp)*tilt;
    float fringe=dot(.5+.5*cos(465.*side+tilt),.5+.5*cos(465.*side+tilt));
    float blade=ink(abs(side),w)*(1.-smoothstep(.0018,.0071,abs(dx)));
    float drive=.5+.5*cos(beat-.68);
    float glint=.5+.5*sin(beat+.32*perp);
    float foil=blade*(.18+.82*drive)*(.57+.43*fringe);
    vec3 fire=prism(.44+.34*tilt+.074*perp+.055*z+.061*md);
    vec3 hue=mix(iris*.61,fire,.84*vis+.12);
    // Meridional canal, then flattened comb plate and free margin.
    vec3 c=(iris*.12+opal*.16)*(g(side,.004)+.54*g(abs(side)-.012,.0018));
    c+=hue*(foil*(1.04+.75*md)+(.24+.26*hi)*g(side,.041)*glint);
    c+=vec3(.64,.85,1.)*blade*g(dx+.002,.0019)*(.14+.82*drive)*(1.+.33*hi);
    c+=hue*(.17+.22*lo)*g(side,.069)*sq(drive);
    c+=opal*(.13+.19*glint)*g(abs(side)-w,.002);
    return c*taper*(.139+.87*vis);
}
vec3 jelly(vec3 sea,vec2 at,float scale,float angle,float offset,float opacity){
    pixel=1./(scale*Size.y);
    vec2 p=mat2(cos(angle),-sin(angle),sin(angle),cos(angle))*at/scale;
    if(abs(p.y)>.55||abs(p.x)>.75) return sea;
    p.y-=.018*sin(4.*p.x+.74*Time+offset);
    float t=clamp(p.x+.571,0.,1.);
    float k=.82*Time+offset;
    float roll=.25+.136*sin(.46*Time+offset)+.068*lo*sin(k);
    // A section through a vaulted aboral cap and slightly pinched lip.
    float y=abs(p.y);
    float w=radius(t);
    float lip=radius(1.);
    float mouth=(length((p-vec2(.429,0.))/vec2(.087,lip))-1.)*.105;
    float right=.429+.087*sqrt(max(0.,1.-sq(y/lip)));
    float dist=max(y-w,p.x-right);
    float cap=length(vec2((p.x+.091)*.673,y))-.323;
    dist=mix(cap,dist,smoothstep(-.492,-.283,p.x));
    dist=mix(dist,mouth*1.53,smoothstep(.401,.466,p.x));
    float hollow=g(dist,.006)+.31*g(dist,.023)+.19*g(dist+.026,.003);
    float body=ink(dist,.0);
    float inner=min(1.,y/max(w,.012));
    float lattice=sin(54.*y+2.*sin(p.x*47.+2.*y+k)+1.21*sin(p.x*16.+9.*y));
    vec3 shell=vec3(.013,.057,.124)+vec3(.03,.087,.19)*sq(inner*.8);
    shell+=iris*.058*sq(lattice)*g(inner-.77,.38);
    // The broad pharynx is visible through both sides of the bell.
    float throat=y-.22*smoothstep(.07,.97,t);
    shell+=vec3(.62,.132,.38)*(.38*g(throat,.006)+.14*g(throat+.014,.003)+.32*g(throat,.037));
    // Fine blind side branches from the meridional canals.
    float f=p.x*17.+.22*sin(34.*y+7.*p.x)+.14*sin(17.*p.x+k)+.04*sin(99.*y);
    float lobes=.5+.5*sin(29.*p.x+.8);
    float stem=abs(fract(f)-.5);
    float twig=abs(stem-.22*smoothstep(.36,.86,inner));
    float hairs=(g(stem,.034)+.71*g(twig,.025))*g(inner-.51,.28+.18*lobes);
    shell+=vec3(.891,.192,.408)*hairs*.24*smoothstep(.06,.24,t);
    float r=length(p-vec2(-.556,0.));
    shell+=opal*(.81*g(r,.017)+.31*g(r-.028,.004));
    vec3 c=mix(sea,sea*.34+shell,body);
    c+=opal*(.53+.28*p.y)*hollow+iris*.29*g(dist,.052);
    c+=vec3(.59,.198,.55)*g(mouth,.018)+opal*.41*g(mouth,.004);
    c=mix(c,vec3(.018,.016,.085)+.072*iris*g(mouth,.056),.84*ink(mouth,-.016));
    // Four paths on the near face, four transmitted through the interior.
    for(int i=0;i<8;i++)
        c+=rail(p,float(i),roll,offset);
    c+=opal*.25*g(r,.039);
    return mix(sea,c,opacity);
}
void main(){
    lo=.14*Bass+.86*ear(2,4);
    md=.23*Mids+.77*ear(16,0);
    hi=.24*Highs+.76*ear(27,2);
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    vec3 sea=vec3(.004,.009,.049)+vec3(.018,.071,.152)*sat(uv.y*(1.24-uv.x));
    for(int i=0;i<3;i++){
        float z=float(i);
        vec2 s=p*(11.+12.*z)+vec2(.31,.22)*Time*(1.+.42*z)+z;
        float r=salt(floor(s)),h=salt(floor(s)+.81);
        float d=length(fract(s)-.24-.52*vec2(r,h));
        sea+=opal*(.16+.24*hi)*sq(r*h)*(g(d,.034+.053*r)+.49*g(d,.114));
    }
    vec2 shift=vec2(.041*cos(.48*Time),.028*sin(.51*Time));
    sea=jelly(sea,p-vec2(-.689,.365)+shift,.49,.59,3.1,.47);
    sea=jelly(sea,p-vec2(.717,-.388)-shift,.62,.33,1.9,.57);
    vec3 c=jelly(sea,p-shift,1.155,.356+.045*sin(.43*Time),0.,1.);
    // Smooth roll-off for the small white glints.
    vec3 e=max(c-.73,vec3(0.));
    c=min(c,vec3(.73))+.27*(1.-exp(-e/.27));
    color=vec4(c,1.);
}
