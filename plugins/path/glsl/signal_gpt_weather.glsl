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

// Title: Unclaimed Weather
// Cue: Let bass build pressure under the paper. Where the forecasts disagree, the map buckles and a high note can frost the disputed ground.
// Still: 6.85
float grain(vec2 p){
    vec3 v=fract(vec3(p.xyx)*vec3(.173,.112,.094));
    v+=dot(v,v.zxy+33.43);
    return fract((v.x+v.y)*v.z);
}
float air(vec2 p){
    vec2 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(grain(i),grain(i+vec2(1,0)),f.x),
               mix(grain(i+vec2(0,1)),grain(i+1.),f.x),f.y);
}
float sheet(vec2 p){
    float e=0.,a=.53;
    for(int i=0;i<5;i++){
        e+=a*air(p);a*=.487;p=mat2(1.54,1.31,-1.31,1.54)*p+7.9;
    }
    return e;
}
float line(float d,float width){
    float z=max(.00065,fwidth(d)*.63);
    return 1.-smoothstep(width-z,width+z,abs(d));
}
float isoline(float h,float w){
    float z=max(1.e-4,fwidth(h));
    float iso=abs(fract(h+.5)-.5);
    return (1.-smoothstep(w-z*.61,w+z*.61,iso))*(1.-smoothstep(.29,.58,z));
}
float frontA(float x,float t){
    return .13+.149*sin(4.76*x+.162*t)+.086*cos(.47*t-6.75*x);
}
float frontB(float x,float t){
    return -.092+.17*cos(5.23*x-.189*t+.68)+.149*sin(2.73*x+.315*t);
}
vec2 cold(vec2 p,vec2 c,float phase){
    vec2 d=p-c;
    return c+rot(phase*exp(-5.*dot(d,d)))*d;
}
void main(){
    float t=Time;
    vec2 q=(uv-.5)*vec2(Size.x/Size.y,1.);
    vec2 p=rot(.041+.059*sin(.09*t))*q;
    float bass=(env(2,0.)+env(4,9.)+env(3,18.))/3.;
    float age=52.*sat(.5+.54*p.x);
    float wet=.5*(env(13,.79*age)+env(13,.79*age+9.));
    float dry=.5*(env(17,52.-.77*age)+env(17,42.-.77*age));
    float snow=.5*(env(26,11.+.6*age)+env(26,21.+.6*age));
    // On the table, compare the two sources BEFORE displacing the paper.
    float A=p.y-frontA(p.x,t)-.078*bass;
    float B=p.y-frontB(p.x,t)+.043*bass;
    float dispute=abs(smoothstep(-.056,.056,A)-smoothstep(-.056,.056,B));
    float crease=exp(-24.*abs(A+B));
    float crumple=.037*sin(10.6*p.x+.37*t)+.055*crease+.027*dispute;
    float lift=crumple*(.48+.72*bass)+.011*abs(sin(12.1*p.x+.056*t));
    p.y-=lift;
    p.x+=.19*lift;
    vec2 eyeA=vec2(-.314+.242*cos(.23*t),.072+.135*sin(.17*t));
    vec2 eyeB=vec2(.382+.165*cos(.139*t),-.038+.121*cos(.24*t));
    vec2 v=cold(p,eyeA,-1.39-.55*sin(.29*t));
    v=cold(v,eyeB,1.03+.4*cos(.19*t));
    // Contours are printed in ground coordinates. Predictions slide across them.
    float fibre=grain(floor(uv*Size))-.5;
    float soot=air(p*vec2(130.,193.))-.5;
    float deck=sheet(p*vec2(3.,4.3)+9.12);
    float h=.67*deck+.33*sheet(p*8.6+3.)+.07*sin(10.*p.x-p.y*3.33);
    float upland=smoothstep(.41,.47,h);
    vec3 ivory=vec3(.934,.886,.706);
    vec3 jade=mix(vec3(.759,.841,.599),vec3(.154,.427,.299),smoothstep(.36,.69,h));
    vec3 c=mix(vec3(.148,.396,.454),vec3(.586,.751,.737),smoothstep(.232,.422,h));
    c=mix(c,jade,upland);
    float summit=smoothstep(.59,.73,h);
    c=mix(c,ivory,summit*.81);
    c*=.94+.14*air(p*vec2(68.,43.));
    float coast=line(h-.43,.0044);
    c=mix(c,vec3(.886,.87,.628),coast*.91);
    c*=1.-.22*isoline(21.*h,.047)-.09*isoline(67.*h,.048);
    float grid=max(isoline(p.x*7.8,.005),isoline(p.y*7.8,.005));
    c*=1.-.24*grid;
    // A second print follows the winds. Isobars form around mobile pressure lows.
    vec2 u=v;
    u.y+=.06*sin(v.x*11.-.13*t);
    float pressure=1.04*exp(-7.*dot(u-eyeA,u-eyeA))-.96*exp(-11.*dot(u-eyeB,u-eyeB));
    pressure+=.72*u.y+.094*sin(6.5*u.x+1.1*u.y)+.085*(wet-dry);
    float bar=pressure*(7.4+1.2*bass);
    float isobar=isoline(bar,.019);
    c=mix(c,ivory,.81*isobar);
    float bandA=(u.y-frontA(u.x,t)-.08*bass-.019*wet);
    float bandB=(u.y-frontB(u.x,t)+.042*bass+.02*dry);
    float d=abs(smoothstep(-.03,.03,bandA)-smoothstep(-.03,.03,bandB));
    float frost=smoothstep(.32,.85,deck*.7+.4*snow+.15*soot)*d;
    c=mix(c,vec3(.906,.934,.858),frost*.87);
    float drops=air(vec2(417.*u.x+91.*u.y,94.*u.y+3.2*t));
    c+=d*smoothstep(.66,.86,drops)*(.052+.108*wet+.027*Highs);
    float j=(fract(11.6*u.x+.146*t)-.5)/11.6;
    float k=(fract(11.6*u.x-.126*t)-.5)/11.6;
    float redmark=min(abs(bandA)-.0036,max(length(vec2(k,bandA))-.0255,-bandA));
    float bluemark=min(abs(bandB)-.0036,max(1.4*abs(j)-bandB-.0327,bandB));
    float w=.78/Size.y;
    float mr=1.-smoothstep(-w,w,redmark);
    float mb=1.-smoothstep(-w,w,bluemark);
    c=mix(c,ivory,(1.-smoothstep(.0003,.0024,min(redmark,bluemark)))*.8);
    c=mix(c,vec3(.778,.165,.079),mr);
    c=mix(c,vec3(.031,.203,.36),mb);
    c=mix(c,vec3(.28,.07,.134),mr*mb);
    // The paper's folds affect every printing, including the registration marks.
    float edge=max(abs(p.x)-.789,abs(p.y)-.446);
    float margin=line(edge+.018,.0013);
    float marks=step(.48,fract(88.*(p.x+p.y)));
    c=mix(c,ivory,smoothstep(-.018,-.017,edge));
    c=mix(c,vec3(.092,.163,.158),max(margin,line(edge+.012,.0021)*marks));
    vec2 slope=vec2(dFdx(lift),dFdy(lift))*Size.y;
    vec3 N=normalize(vec3(-slope,.74));
    float sun=max(0.,dot(N,normalize(vec3(-.62,.78,1.3))));
    c*=.58+.55*sun;
    c+=.057*soot+.057*fibre+.015*Mids-.009*Bass;
    float plank=sheet(q*vec2(1.5,49.)+.6);
    vec3 table=mix(vec3(.134,.077,.046),vec3(.51,.298,.16),plank);
    float shadow=max(abs(q.x-.03)-.816,abs(q.y+.04)-.467);
    table*=.48+.52*smoothstep(-.08,.08,shadow);
    vec3 outCol=mix(table,c,mask(edge+.0015*soot));
    color=vec4(clamp(outCol,0.,1.),1.);
}
