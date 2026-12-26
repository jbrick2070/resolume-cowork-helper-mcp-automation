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

// Title: The Slow Cylinder
// Cue: Ride a long bass sound and listen for the decay. The moving point excavates a seam of blue, then the rock grows back through it.
// Still: 2.53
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
float box(vec2 p, vec2 h,float r){
    vec2 q=abs(p)-h+r;
    return min(max(q.x,q.y),0.)+length(max(q,0.))-r;
}
float span(vec2 p,vec2 a,vec2 b){
    vec2 d=b-a;
    return length(p-a-d*sat(dot(p-a,d)/max(dot(d,d),1.e-8)));
}
void coat(inout vec3 c,float d,vec3 paint){c=mix(c,paint,mask(d));}
vec3 brass(float t){
    float f=.42+.15*sin(t)+.31*sin(t*3.-.81)+.17*cos(t*7.);
    return vec3(.18,.086,.039)+vec3(.84,.64,.31)*f+vec3(.25,.25,.22)*pow(sat(f),7.);
}
void stud(inout vec3 col,vec2 p,float r,float theta){
    float d=length(p);
    coat(col,d-r-.003,vec3(.022,.019,.015));
    coat(col,d-r,brass(atan(p.y,p.x+.000001)+.18));
    coat(col,d-r*.74,brass(p.y/r*.7+1.8));
    vec2 q=rot(theta)*p;
    coat(col,box(q,vec2(.58,.102)*r,.001),vec3(.039,.036,.028));
}

// Paired nearest inclusions leave hairline cracks as they crystallize.
float fissures(vec2 p){
    vec2 c=floor(p);
    float one=9.,two=9.;
    for(int i=-1;i<=1;i++) for(int j=-1;j<=1;j++){
        vec2 k=c+vec2(i,j);
        vec2 a=k+.19+.62*vec2(grain(k),grain(k+21.));
        float d=dot(p-a,p-a);
        two=min(two,max(one,d));
        one=min(one,d);
    }
    return two-one;
}
float ore(vec2 p){
    return .48*pulp(p)+.27*pulp(rot(.34)*p*2.21)+.16*pulp(p*4.9)+.09*pulp(rot(.18)*p*10.4);
}
float rail(vec2 p, float y,float w){
    return abs(p.y-y)-w;
}
void main(){
    vec2 p=(uv-.5)*Size/Size.y;
    vec2 q=rot(.121+.027*sin(.092*Time))*(p-vec2(.018,-.042));
    float t=Time;
    float b=.233*env(2,0.)+.37*env(2,8.)+.27*env(2,16.)+.127*env(2,24.);
    float sweep=.244*t+.37*sin(.123*t);
    float needle=.42*sin(sweep-.6)+.082*b;
    float omega=t*.39+.18*sin(.48*t);
    float radius=.271;
    float depth=.106;
    float y=clamp(q.y/radius,-1.,1.);
    float z=sqrt(max(0.,1.-y*y));
    float tilt=asin(y);
    float x=q.x+depth*z;
    float angle=tilt-omega;
    float cutterY=.193;
    float cutterX=needle-depth*sqrt(1.-dot(cutterY/radius,cutterY/radius));
    vec2 tip=vec2(cutterX,cutterY);
    float grit=grain(gl_FragCoord.xy);
    float ray=pulp(p*vec2(26.,108.));
    vec3 c=vec3(.037,.025,.029)+vec3(.09,.044,.026)*ray;
    c+=vec3(.102,.078,.041)*exp(-3.*distance(q,vec2(-.33,.3)));
    // Chuck, axle, two ways and a moving leadscrew.
    vec3 metal=brass(3.*y+.13)*(1.-.47*max(0.,-y));
    coat(c,rail(q,-.297,.039),brass((q.y+.297)*107.)*.46);
    coat(c,rail(q,-.298,.008),vec3(.026,.021,.014));
    coat(c,rail(q,.352,.034),brass((q.y-.352)*97.)*.66);
    coat(c,rail(q,.392,.008),vec3(.44,.31,.176));
    vec2 worm=q-vec2(needle,.352);
    coat(c,abs(worm.y)-.015,brass(worm.x*271.+worm.y*173.)*.81);
    coat(c,rail(q,0.,.062),brass(y*16.-1.));
    float bearings=box(vec2(abs(q.x)-.742,q.y+.096),vec2(.072,.241),.029);
    coat(c,bearings,metal*.68);
    coat(c,bearings+.012,vec3(.082,.10,.094)+.04*ray);
    stud(c,vec2(abs(q.x)-.743,q.y-.098),.016,1.34);
    stud(c,vec2(abs(q.x)-.743,q.y+.226),.017,-.5);
    // Invert the elliptical projection. The barrel and its exposed end
    // share exactly the same radial position at their join.
    float shell=max(abs(x)-.571,abs(q.y)-radius);
    float cylinder=mask(shell);
    vec2 cap=vec2((q.x-.571)/depth,q.y/radius);
    c*=1.-.71*exp(-18.*max(0.,max(abs(q.x)-.616,abs(q.y+.051)-radius)));
    // The rotating coordinates are periodic even during multi-hour sets.
    vec2 orePos=vec2(x+.074*sin(angle),.38*cos(angle)+.043*sin(2.*angle));
    float n=ore(orePos*vec2(3.,4.7));
    float f=ore(orePos*37.);
    float age=54.*sat((x-needle+1.)*.5);
    float band=.5*(env(12,age)+env(17,53.-age*.95));
    float diamond=env(26,53.*sat(abs(needle-x)));
    float lock=smoothstep(.0,.15,distance(q,tip));
    float fault=needle+(.148*(n-.51)+.08*sin(angle+.7)+.056*band)*lock;
    float d=x-fault;
    float nature=smoothstep(-.056,.051,d+.069*(f-.46)*lock);
    float crack=fissures((orePos+.034*vec2(n,f))*13.);
    // The position of the stylus determines how much of each groove still
    // has a machine-readable wall. The pressure wave changes that wall.
    float g=x*TAU*107.+angle+.48*sin(6.*angle+32.*x+band);
    float cut=.5+.5*sin(g);
    float reach=exp(-2.6*abs(d));
    float ringing=sin(38.*d+9.*angle-1.26*t);
    float land=max(.05,cos(tilt));
    float glitter=pow(sat(cos(tilt*9.-2.78+.082*ringing)),14.);
    float shine=pow(sat(cos(tilt*3.1-.92)),11.);
    vec3 record=vec3(.058,.092,.105)*(.75+.87*cut);
    record+=vec3(.114,.402,.482)*sat(.14+shine+.21*ringing*band)*(.32+.7*cut);
    record+=vec3(.38,.72,.82)*glitter*(.086+.24*cut);
    record+=vec3(.05,.216,.234)*reach*(.56+.44*ringing)*(.41+band);
    // Agate bands are compressed near the tool. Coarse inclusions remain
    // stable while fine seams of copper conduct the high-pitch history.
    float vein=16.*x+11.*n+1.53*f+.32*sin(3.*angle)+.16*band*reach;
    float banding=.5+.5*sin(vein*TAU);
    float veinAA=1.-smoothstep(.19,.63,fwidth(vein));
    banding=mix(.5,banding,veinAA);
    vec3 stone=mix(vec3(.152,.045,.027),vec3(.86,.401,.139),smoothstep(.14,.92,n+.24*banding));
    stone=mix(stone,vec3(.937,.759,.464),smoothstep(.78,.94,banding)*(.62+.38*f));
    stone*=.84+.26*sat(f+.21*cut);
    stone*=1.-.63*exp(-59.*crack);
    stone+=vec3(.94,.653,.264)*(.08+.85*diamond)*exp(-127.*abs(crack-.041));
    vec3 surface=mix(record,stone,nature);
    surface*=.25+.47*land+.49*max(.0,y);
    surface+=vec3(.171,.103,.063)*shine+.069*grit;
    surface+=vec3(.61,.796,.72)*exp(-87.*abs(d))*(.5+.5*Mids);
    surface*=1.-.56*exp(-21.*length((q-tip-vec2(.018,-.023))*vec2(1.,1.51)));
    // Raised flanges interrupt the recording at both ends.
    float bandEdge=abs(x)-.528;
    surface=mix(surface,metal,mask(-bandEdge));
    surface=mix(surface,.23*metal,mask(abs(bandEdge-.028)-.003));
    c=mix(c,surface,cylinder);
    float r=length(cap);
    float a=atan(cap.y,cap.x+.00001)-omega;
    vec3 endface=brass(2.18*cap.y+.6*cap.x+.2*sin(a))*.84;
    coat(c,(r-1.)*depth,endface);
    coat(c,(r-.939)*depth,vec3(.072,.043,.028));
    coat(c,(r-.899)*depth,endface*.81);
    coat(c,(r-.79)*depth,vec3(.056,.036,.026)+.058*cos(a*4.));
    coat(c,(r-.39)*depth,endface);
    coat(c,(r-.213)*depth,vec3(.095,.069,.041));
    float lug=length(vec2(mod(a+.523599,1.047198)-.523599,r-.595)*vec2(.59,1.));
    coat(c,(lug-.139)*depth,.48*endface);
    coat(c,(lug-.097)*depth,brass(a*3.+omega*3.)*.76);
    // The exposed continuation of the spindle leaves the face and
    // ends at the near bearing. The wheel turns around this fixed pin.
    float spindle=max(abs(q.y)-.037,max(.571-q.x,q.x-.737));
    coat(c,spindle,brass(91.*q.y+.73)*.85);
    coat(c,length(q-vec2(.742,0.))-.054,metal);
    coat(c,length(q-vec2(.742,0.))-.046,vec3(.069,.041,.02));
    stud(c,q-vec2(.742,0.),.028,omega);
    // Tool point, clamp and saddle on the leadscrew.
    vec2 tool=q-tip;
    float point=max(abs(tool.x)-.002-.39*tool.y,max(-tool.y,tool.y-.088));
    coat(c,point,vec3(.664,.748,.692)*(.89+.24*sign(tool.x)));
    float ferrule=box(tool-vec2(0.,.101),vec2(.048,.042),.005);
    coat(c,ferrule,brass(67.*tool.x));
    coat(c,ferrule+.006,vec3(.13,.083,.046));
    coat(c,box(tool-vec2(0.,.166),vec2(.09,.06),.011),brass(27.*tool.x));
    coat(c,box(tool-vec2(0.,.166),vec2(.081,.052),.006),vec3(.09,.144,.131)+.041*ray);
    stud(c,vec2(abs(tool.x)-.047,tool.y-.171),.019,7.*needle);
    float light=exp(-length(tool)*69.)*(.41+.51*diamond+.21*Highs);
    c+=vec3(1.,.771,.347)*light;
    c+=.021*(grit-.5)+.021*Bass*cylinder;
    c*=1.-.24*dot(p,p);
    color=vec4(clamp(c,0.,1.),1.);
}
