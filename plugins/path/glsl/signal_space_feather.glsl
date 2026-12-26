#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;
// GRAIL  two samples of a gravitational potential along one track.
// Primary survey separation ~82-217 km. https://doi.org/10.1002/jgre.20118
// https://science.nasa.gov/svs/grail-primary-mission-gravity-maps-agu-2012/
// https://www.jpl.nasa.gov/news/press_kits/graiLaunch.pdf#page=6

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

// One map unit represents 350 km. Positive U convention. The bright central
// mass has a broader mass deficit beneath it. The second term yields the moat.
// Differentiate the same potential vertically for the engraved gravity plate.
vec2 field(vec2 p, float altitude) {
    ivec2 home=ivec2(floor(p));
    vec2 pair=vec2(0.);
    for(int i=-1;i<=1;++i) {
        for(int j=-1;j<=1;++j) {
            ivec2 id=home+ivec2(i,j);
            vec2 c=vec2(id)+.19+.62*vec2(dust(id+27),dust(id+134));
            vec2 q=p-c;
            float r2=dot(q,q);
            float a=.082+.112*dust(id+316);
            float strength=(.65+.55*dust(id-7))*a;
            vec2 h=vec2(a,2.23*a);
            vec2 v=inversesqrt(r2+(h+altitude)*(h+altitude));
            vec2 z=inversesqrt(r2+h*h);
            float u=dot(v,vec2(1.,-1.34));
            float g=dot(h*z*z*z,vec2(1.,-1.34));
            pair+=vec2(u,g*a)*strength*(1.-smoothstep(.44,1.,r2));
        }
    }
    return pair;
}
float cut(float x, float r) {return 1.-smoothstep(r-.0008,r+.0008,abs(x));}
float rectFace(vec2 p, vec2 h) {
    vec2 s=abs(p)-h;
    return 1.-smoothstep(-.0007,.0007,max(s.x,s.y));
}
const vec3 black=vec3(.025,.096,.145);
const vec3 red=vec3(.866,.179,.042);
const vec3 cream=vec3(.987,.933,.774);
const vec3 tidal=vec3(.105,.384,.466);
vec3 craft(vec3 sheet, vec2 p, float direction) {
    if(max(abs(p.x),abs(p.y))>.168) return sheet;
    p.x*=direction;
    vec2 q=vec2(p.x,abs(p.y));
    vec2 wing=q-vec2(.0,.083);
    float body=rectFace(p,vec2(.043,.037));
    float panel=rectFace(wing,vec2(.041,.061));
    float shad=rectFace(vec2(p.x-.014*direction,abs(p.y+.018)-.076),vec2(.044,.074));
    sheet*=1.-.27*shad;
    sheet=mix(sheet,cream,max(rectFace(p,vec2(.047,.042)),rectFace(wing,vec2(.045,.064))));
    sheet=mix(sheet,black,max(body,panel));
    vec2 s=vec2(p.x,abs(abs(p.y)-.091)-.028);
    vec2 cells=abs(fract(s*vec2(86.,143.))-.5);
    float cell=smoothstep(.02,.13,min(cells.x,cells.y));
    vec3 paint=mix(vec3(.36,.667,.661),black,cell*.94);
    paint+=.108*(1.+sin(26.*p.x+13.*p.y+Time*.64));
    sheet=mix(sheet,paint,rectFace(s,vec2(.038,.025)));
    sheet=mix(sheet,vec3(.96,.561,.141),rectFace(p,vec2(.039,.033)));
    sheet=mix(sheet,cream,rectFace(p+vec2(.011,.0),vec2(.022,.024)));
    sheet=mix(sheet,black,rectFace(p+vec2(.011,.0),vec2(.017,.019)));
    sheet=mix(sheet,black,rectFace(p-vec2(.029,.0),vec2(.007,.031)));
    sheet=mix(sheet,cream,rectFace(p-vec2(.029,.0),vec2(.003,.021)));
    sheet=mix(sheet,black,rectFace(p-vec2(.048,0.),vec2(.009,.012)));
    sheet=mix(sheet,red,rectFace(p-vec2(.052,0.),vec2(.006,.007)));
    return sheet;
}
void main() {
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    float t=Time;
    float angle=.30+.062*sin(.103*t);
    p=mat2(cos(angle),-sin(angle),sin(angle),cos(angle))*p;
    float track=.045*sin(.419*t);
    p.y-=track;
    // Average the last 24 columns for large-scale maneuvers. Small live
    // corrections act on the ranging geometry without jolting the map.
    vec2 level=vec2(0.);
    for(int k=0;k<12;++k) {
        float at=fract(SoundNow-(.5+2.*float(k))/64.);
        level+=vec2(texture(Sound,vec2(at,.125)).r,texture(Sound,vec2(at,.815)).r)/12.;
    }
    float baseline=(129.+34.*cos(.245*t)+42.*level.x+4.*Bass)/350.;
    float height=(42.+6.*cos(.272*t)-16.*Mids)/350.;
    vec2 flight=vec2(t*.083+.077*sin(.13*t),.47+.51*sin(.113*t)+.092*level.y+.001*Highs);
    // Under the constant-speed, straight-line approximation, integrating
    // dU/dx along the flight gives delta v=U/v0. Subtract the two readings.
    float x=p.x;
    vec2 mid=flight+vec2(x,0.);
    vec2 offset=vec2(baseline*.5,0.);
    float rangeRate=(field(mid+offset,height).x-field(mid-offset,height).x);
    vec2 map=p*vec2(1.,1.17)+flight;
    float paper=dust(ivec2(floor(map*1000.)));
    float fiber=mist(vec2(map.x*86.,map.y*374.));
    float wash=mist(map*7.3)+.448*mist(map*24.)-.724;
    float g=field(map,height).y;
    // Etching texture decorates only the plate. Both receivers use the clean field.
    float gInk=g+.014*wash+.0004*(fiber-.5);
    float v=asinh(gInk*20.);
    float h=length(vec2(dFdx(v),dFdy(v)));
    float smoothV=asinh(g*20.);
    vec2 slope=vec2(dFdx(smoothV),dFdy(smoothV))*Size.y;
    float shade=dot(normalize(vec3(-.062*slope,1.)),normalize(vec3(-.63,.58,.66)));
    vec3 sheet=mix(tidal,cream,smoothstep(-1.34,.34,v));
    sheet=mix(sheet,vec3(.977,.519,.185),smoothstep(.21,1.81,v));
    sheet=mix(sheet,vec3(.729,.134,.049),smoothstep(1.44,3.4,v));
    sheet*=.79+.32*shade;
    float phase=v*6.2;
    float line=abs(fract(phase+.5)-.5)/max(.0001,h*6.2);
    float major=abs(fract(.25*phase+.5)-.5)/max(.0001,h*1.55);
    float edge=(1.-smoothstep(.31,1.27,line))*(1.-smoothstep(.06,.125,h));
    edge=max(edge,1.-smoothstep(.45,1.54,major));
    float hatch=.5+.5*sin(629.*map.y+247.*map.x+5.*v);
    float hatch2=.5+.5*sin(-536.*map.x+201.*map.y-2.8*v);
    sheet=mix(sheet,black,.61*edge+.24*(1.-shade)*hatch);
    sheet=mix(sheet,black,.39*max(0.,-shade)*hatch2);
    // Survey registration crosses and a trace of the measured difference.
    vec2 rule=abs(fract(map*3.5+.5)-.5)/3.5;
    sheet=mix(sheet,black,.258*cut(min(rule.x,rule.y),.00045));
    sheet=mix(sheet,black,.61*cut(max(rule.x,rule.y),.009)*cut(min(rule.x,rule.y),.001));
    float scaled=rangeRate*1.57;
    float dy=p.y-scaled;
    float pen=max(1.,length(vec2(dFdx(dy),dFdy(dy)))*Size.y);
    float band=step(p.y*dy,0.);
    float engrave=.5+.5*cos(x*751.);
    sheet=mix(sheet,black,band*(.27+.48*engrave));
    sheet=mix(sheet,cream,cut(dy/pen,.0052));
    sheet=mix(sheet,red,cut(dy/pen,.0029));
    float between=step(abs(x),.5*baseline);
    float dash=cut(fract(x*45.)-.5,.25);
    sheet=mix(sheet,cream,cut(p.y,.004));
    sheet=mix(sheet,black,cut(p.y,.0014)*max(dash,between));
    sheet=mix(sheet,red,cut(p.y,.0021)*between);
    float signal=cut(fract(x*33.-.71*t)-.5,.19);
    sheet=mix(sheet,cream,between*signal*cut(p.y,.001));
    sheet=craft(sheet,p+offset,1.);
    sheet=craft(sheet,p-offset,-1.);
    sheet+=.077*(paper-.5)+.039*(fiber-.5)+.043*wash;
    color=vec4(clamp(sheet,0.,1.),1.);
}
