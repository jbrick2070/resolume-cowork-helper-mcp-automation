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

// PLASTOCHRON  /  spiral aloe, looking into the shoot apex
// 5 Bend the space + 4 Shapes and curves
// Each birth number fixes a bearing. Age changes the blade, never that number.
const float divergence=2.39996322972865;
const float rise=.076;
const float bud=.039;
float pixel;
float shine(float x,float w){float z=x/w; return exp2(-z*z);}
float ink(float x,float r,float a){return 1.-smoothstep(r-a,r+a,x);}
float sat(float a){return clamp(a,0.,1.);}
float seed(vec2 id){
    vec3 w=fract(id.xxy*vec3(.365,.752,.137));
    w+=dot(w,w.yzx+12.37);
    return fract((w.x+w.z)*w.y);
}
// A short tapered window over the red channel, newest column first.
float ear(int pitch, int age) {
    int x=latest()-age;
    float e=0.;
    for(int i=0;i<8;i++)
        e+=float(8-i)*texelFetch(Sound,ivec2((x-i+128)%64,pitch),0).r;
    return clamp(e/36.,0.,1.);
}

float low,mid,hi;
const vec3 jade=vec3(.168,.738,.529), lime=vec3(.917,1.,.312);
const vec3 sun=vec3(1.,.694,.171), ember=vec3(1.,.227,.186);
vec3 blade(vec3 bg,vec2 p,float serial,float age,float scale){
    float a=serial*divergence;
    vec2 dir=vec2(cos(a),sin(a));
    vec2 v=vec2(dot(p,dir),dot(p,vec2(-dir.y,dir.x)))/scale;
    float t=clamp((v.x-.25)/1.26,0.,1.);
    if(v.x<.1||v.x>1.83||abs(v.y)>1.09) return bg;
    float aa=pixel/scale;
    float key=seed(vec2(mod(serial,997.),.382));
    float spread=smoothstep(0.,3.8,age);
    float cup=(.055+.068*mid)*sin(.94*Time-.39*age+key);
    float axis=(.357+.063*low)*t*t-.038*t+cup*t*(1.-t);
    float y=v.y-axis;
    float width=(.15+.24*sin(3.14159*pow(t,1.06))+.056*t)*
        (1.-smoothstep(.49,1.055,t))+.005;
    width*=(.89+.11*spread)*(.96+.083*key+.059*low);
    float side=y>=0.?1.:-1.;
    float w=width*(1.+.12*side*(t-.5));
    float d=max(abs(y)-w,max(v.x-1.5,.25-v.x));
    if(d>.32) return bg;
    // Soft occlusion from each younger tier onto the previous one.
    float shade=shine(max(d-.015,0.),.116+.035*t)*(1.-smoothstep(.19,.31,d))*smoothstep(.1,.28,v.x);
    bg*=1.-.72*spread*shade;
    if(d>.074) return bg;
    float s=clamp(y/max(.02,w),-1.,1.);
    float turn=dir.y*(2.*smoothstep(-.18,.18,s)-1.)+dir.x*.46;
    float glow=.6+.4*sin(1.42*Time-.56*age);
    // A recurved channel, two planes catching different light, a waxy bloom.
    float rib=shine(s+.09*sin(4.*t),.19);
    float trace=s*3.5+13.*y+1.6*key;
    float line=shine(sin(5.3*trace),.29);
    float silk=sin(93.*s+22.*y+1.72*key);
    float wax=seed(floor(v*vec2(94.,172.)));
    float diffuse=.64+.23*t-.17*abs(s)+.16*s*dir.y+.087*turn;
    diffuse+=.14*rib+.047*line+.025*silk+.06*(wax-.5);
    vec3 back=vec3(.025,.102,.18);
    vec3 green=mix(lime,jade,smoothstep(1.,16.,age));
    green=mix(green,vec3(.033,.452,.51),smoothstep(10.,37.,age));
    vec3 leaf=mix(back*.57,green,diffuse*(.45+.58*t));
    leaf+=vec3(.48,.86,.72)*(.18+.18*key)*shine(s+.48-.19*t,.37)*smoothstep(.19,.83,t);
    leaf+=jade*.18*shine(abs(s)-.79,.19)*t;
    leaf*=.76+.33*shine(t-.79,.19);
    leaf+=lime*(.036+mid*.11)*rib*glow;
    leaf+=vec3(.5,.87,.77)*.13*shine(s-.072,.022)*shine(t-.59,.23);
    // A few droplets on the wax. Highlights stay on the lit side.
    vec2 drop=vec2(t-.58-.16*key,y-.015-.122*key);
    float lens=length(drop);
    float wet=smoothstep(.41,.9,key);
    leaf*=1.-.32*wet*shine(lens-.039,.013);
    leaf+=vec3(.65,1.,.97)*wet*(.46*shine(lens-.036,.004)+.82*shine(length(drop-vec2(-.016,.014)),.01)+.31*shine(lens,.02));
    // The last centimetres of the blade and the minute marginal teeth.
    float tip=smoothstep(.79,.995,t);
    float warm=.52*tip+.36*shine(d,.027);
    leaf=mix(leaf,mix(sun,ember,t),warm);
    float slot=t*18.+.15*side;
    float j=fract(slot)-.5;
    float spurs=.032*max(0.,1.-abs(j+.17-6.*d)*3.1)*smoothstep(.25,.7,t)*(1.-tip);
    float spine=ink(d-spurs,0.,aa);
    float rim=shine(d,.009+aa*.5);
    leaf+=sun*(.38+.35*hi)*rim;
    leaf=mix(leaf,vec3(1.,.852,.517),smoothstep(-.004,.013,d));
    leaf+=ember*(.25+.24*glow+.31*hi)*tip;
    float emerge=smoothstep(.0,1.86,age);
    bg=mix(bg,leaf,spine*emerge);
    bg+=ember*shine(d,.034)*tip*emerge*(.68+.35*hi);
    return bg;
}
void main() {
    pixel=1./Size.y;
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    p-=vec2(-.123+.027*cos(.17*Time),.019*sin(.24*Time));
    float r=length(p);
    low=.11*Bass+.89*ear(3,4);
    float delay=min(36.,r*32.);
    mid=.16*Mids+.84*mix(ear(14,int(delay)),ear(14,int(delay)+1),fract(delay));
    hi=.21*Highs+.79*ear(25,1);
    float date=Time*.59+53.;
    // Invert the radial growth law. Cull leaves whose shadows cannot reach p.
    float minimum=log(max(r/(2.05*bud),1.))/rise;
    float start=floor(date-minimum);
    vec3 col=vec3(.013,.035,.085)+vec3(.44,.66,.14)*shine(r,.033);
    col+=lime*shine(r-.015,.007)*.24;
    for(int i=39;i>=0;--i) {
        float birth=start-float(i);
        float age=date-birth;
        float scale=bud*exp(age*rise);
        col=blade(col,p,birth,age,scale);
    }
    col*=1.-.39*dot(uv-.5,uv-.5);
    color=vec4(clamp(col,0.,1.),1.);
}
