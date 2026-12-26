#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

// LONG DISTANCE | Switchback. Parker Solar Probe, FIELDS.
// https://science.nasa.gov/blogs/parker-solar-probe/2022/04/29/amazing-achievements-from-parker-solar-probe/
// A traveling, area-preserving deformation of initially radial field lines.
// x points outwards. A coloured trace selects one flux coordinate b.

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

vec3 energy(){
    vec3 sum=vec3(0.);
    for(int i=0;i<16;i++){
        float x=fract(SoundNow-float(i)/64.);
        sum+=vec3(texture(Sound,vec2(x,.13)).r,
                  texture(Sound,vec2(x,.49)).r,
                  texture(Sound,vec2(x,.83)).r);
    }
    return .92*sum/16.+.08*vec3(Bass,Mids,Highs);
}
float tracer(float turns,float radius){
    float edge=abs(fract(turns+.5)-.5);
    float aa=max(.0001,.56*fwidth(turns));
    float narrow=1.-smoothstep(radius-aa,radius+aa,edge);
    return mix(narrow,2.*radius,smoothstep(.33,.61,aa));
}
void main(){
    vec2 p=(uv-.5)*Size/Size.y;
    float t=Time;
    vec3 e=energy();
    float amp=.148+.018*sin(.227*t)+.039*e.x;
    float tilt=.184+.019*cos(.16*t)+.030*e.y;
    float k=.036+.012*e.z;

    // y=b+F(a), x=a+G(y) are two invertible shears. Pull a pixel back
    // through them, then differentiate at fixed b to recover field direction.
    float g1=8.1*p.y+.63*sin(.31*t)+.19;
    float g2=16.2*p.y+1.41*cos(.21*t);
    float g=tilt*sin(g1)+k*sin(g2);
    float dg=8.1*tilt*cos(g1)+16.2*k*cos(g2);
    float a=p.x-g;
    float f1=10.6*a-1.12*t+.56*cos(.28*t);
    float f2=19.1*a-2.31*t+1.25*sin(.37*t);
    float f3=3.8*a-.39*t;
    float f=amp*sin(f1)+.022*sin(f2)+.061*cos(f3);
    float df=10.6*amp*cos(f1)+.4202*cos(f2)-.2318*sin(f3);
    float b=p.y-f;
    vec2 field=vec2(1.+dg*df,df);
    vec2 tangent=normalize(field);
    float compression=length(field);
    float polarity=smoothstep(-.17,.17,tangent.x);
    // Each gliding bead travels toward increasing a. In the reversed
    // parts of one line this makes its radial motion point toward the Sun.
    float thread=5.7*b+.072*sin(37.*b)+.12*sin(16.*b);
    float cell=floor(thread+.5);
    float local=fract(thread+.5)-.5;
    float speed=1.+.106*sin(3.45*cell);
    float along=4.5*a-.66*t*speed+2.15*cell;
    float plume=cloud(vec2(along*1.47,143.*b));
    float strand=cloud(vec2(.5*along,347.*b));
    float silk=.62*plume+.38*strand;
    float body=1.-smoothstep(.328,.434,abs(local));
    float roll=sqrt(max(0.,1.-dot(min(abs(local)/.416,1.),min(abs(local)/.416,1.))));
    float fine=tracer(23.*thread,.108);
    float spine=tracer(thread,.019);
    float weft=tracer(3.*thread,.035);
    float raised=exp(-22.*abs(local-.29));
    float glint=pow(.5+.5*cos(6.2831853*along),9.);
    float pulse=spine*(.32+glint*1.54);
    float folds=clamp((.18+.55*roll+.42*raised)*(.57+1.08*silk),0.,1.2);
    float gleam=clamp(.55*tangent.y+.48+.17*cos(9.6*b),0.,1.);
    float setback=clamp(.19+compression*.20,0.,1.);
    float weight=.42+.58*(.5+.5*cos(2.4*cell));
    float level=weight*(.41+.52*gleam+.24*setback)*(folds*.94+.26*fine+.13*weft);
    vec3 outwards=mix(vec3(.35,.17,.018),vec3(.98,1.,.105),smoothstep(.14,.78,level));
    vec3 inward=mix(vec3(.48,.008,.29),vec3(1.,.053,.56),smoothstep(.03,.51,level));
    vec3 line=mix(inward,outwards,polarity);
    vec3 night=vec3(.085,.025,.177)+vec3(.156,.042,.246)*setback;
    vec3 c=night+line*body*level;
    c+=vec3(.42,.12,.57)*tracer(thread+.4,.012);
    c+=line*.47*weft+.43*vec3(.72,.77,.95)*pulse;
    c+=vec3(.28,.19,.38)*exp(-14.*abs(tangent.x));
    color=vec4(clamp(c,0.,1.),1.);
}
