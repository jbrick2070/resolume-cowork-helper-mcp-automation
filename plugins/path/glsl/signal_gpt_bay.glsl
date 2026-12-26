#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform sampler2D Past;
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
// Title: Low Water, Open Circuit
// Still: 6.8
// Cue: Answer the red disc with low notes. A storm writes in the reflection first. Watch its broken lines return as fog behind the aerial.

float hash2(vec2 p){
    vec3 q=fract(p.xyx*vec3(.14371,.17533,.18771));
    q+=dot(q,q.yzx+23.863);
    return fract(q.x*q.z+q.y*q.z);
}
float n2(vec2 p){
    vec2 i=floor(p),s=fract(p); s=s*s*(3.-2.*s);
    return mix(mix(hash2(i),hash2(i+vec2(1,0)),s.x),
               mix(hash2(i+vec2(0,1)),hash2(i+1.),s.x),s.y);
}
float f4(vec2 q){
    mat2 d=mat2(1.7,1.19,-1.19,1.7);
    return .53*n2(q)+.27*n2(d*q)+.135*n2(d*d*q)+.065*n2(d*d*d*q);
}
float bell(float x){return exp(-x*x);}
float sdLine(vec2 p,vec2 a,vec2 b){
    vec2 v=b-a;
    return length(p-a-v*sat(dot(p-a,v)/max(1e-8,dot(v,v))));
}

float rangeLine(float x,float seed){
    float h=0.,a=.54;
    for(int i=0;i<7;i++){
        h+=a*abs(n2(vec2(x,seed))-.52);
        x=x*2.12+7.61; a*=.55;
    }
    return h;
}
void main(){
    float t=Time;
    vec2 p=(uv-.5)*Size/Size.y;
    float low=.2*Bass+.8*env(3,4.);
    float water=-.103+.023*sin(.17*t)+.026*low;
    float y=p.y-water, z=abs(y);
    float voice=env(13,53.*sat(z*2.4));
    float gust=.4*Mids+.6*voice;
    float crest=.15*Highs+.85*hist(26,10.+34.*sat(.5+p.x*.53));
    vec2 wake=vec2(p.x*13.-.37*t,126.*z+2.3*sin(9.*p.x+t*.24)-t*.71);
    float stroke=n2(wake)+.66*n2(wake*2.5+t*.54)-.83;
    float swell=(.013+.046*gust)*smoothstep(0.,.23,z);
    vec2 q=vec2(p.x,z)+(y<0.?swell:0.)*vec2(.55*stroke,stroke+.6*sin(89.*z-.88*t));
    float sx=.278+.153*sin(.068*t);
    vec2 sun=q-vec2(sx,.304+.056*cos(.175*t));
    float sunD=length(sun)-.136;
    float clouds=f4(q*vec2(3.,13.)-vec2(t*.044,.37));
    float fiber=f4(q*vec2(24,280)+2.);
    vec3 paper=vec3(.98,.866,.676)-vec3(.21,.108,.005)*q.y+.165*(clouds-.5);
    vec3 c=mix(paper,vec3(.91,.157,.077)+.22*(fiber-.42),mask(sunD));
    c+=vec3(.92,.38,.07)*.38*mask(abs(sunD-.009)-.00056);
    float veil=bell((sun.y+.023+.08*(clouds-.45))/.048)*smoothstep(.30,.62,fiber);
    c=mix(c,paper,.51*veil);
    // Headlands slide at different speeds. Shadow exposure comes back from below.
    vec4 back=texture(Past,clamp(vec2(uv.x+.003*sin(.7*t),.5+water-.86*z),.001,.999));
    float echo=back.a*(back.g-.4);
    float mist=f4(q*vec2(3.,17.)+vec2(.071*t,-.025*t));
    for(int i=0;i<5;i++){
        float k=float(i);
        float x=q.x+.092*sin(k*1.61+t*(.044+.031*k));
        float h=rangeLine(x*(2.9+k*.73),9.6+4.57*k);
        float gap=smoothstep(.026,.7,abs(x-.16*cos(1.3*k+t*.063)));
        float coast=.229-.073*k+(.059+gap*.37)*h+.17*(gap-.5);
        float cut=q.y-coast;
        float steam=bell((q.y-.156+.039*k+.107*(mist-.49)+.023*echo)/.071);
        vec3 rock=mix(vec3(.53,.517,.49),vec3(.027,.078,.094),k*.246);
        rock+=.064*(fiber-.5)+.078*smoothstep(.58,.79,n2(vec2(89.*(x-q.y*.3),9.*q.y)));
        rock=mix(rock,paper,steam*(.81-.135*k+.26*echo));
        c=mix(c,rock,mask(cut));
    }
    // A tapering truss and the real cable carried by it.
    vec2 a=q-vec2(-.303,.0);
    float w=.002+.012*sat(1.-a.y/.355);
    float tower=max(min(abs(abs(a.x)-w)-.00155,
                 abs(a.x-w*(4.*abs(fract(a.y*24.)-.5)-1.))-.001),a.y-.355);
    tower=min(tower,sdLine(a,vec2(0,.349),vec2(0,.406))-.0011);
    float X=abs(a.x)/.293;
    tower=min(tower,max(abs(a.y-.302*(1.-X)*(1.-.46*X))-.00054,X-1.));
    tower=min(tower,max(abs(a.x)-.022,abs(a.y-.327)-.003));
    c=mix(c,vec3(.065,.078,.09),mask(tower));
    float light=length(a-vec2(0,.404));
    c+=vec3(.99,.24,.05)*(.36+.45*crest)*(bell(78.*light)+mask(light-.004));
    if(y<0.){
        vec4 reflected=texture(Past,clamp(q*vec2(Size.y/Size.x,1.)+vec2(.5,.5+water),.001,.999));
        c=mix(c,reflected.rgb,reflected.a*.77);
        c=mix(c,vec3(.012,.079,.116),.21+1.12*z);
        float pool=bell((q.x-sx)/(.047+.22*z));
        c+=vec3(1.,.61,.23)*pool*smoothstep(.18,.52,stroke)*(.48+.55*crest);
        c+=stroke*(.065+.10*gust)+.34*vec3(1.,.72,.38)*smoothstep(.59,.76,stroke);
    }else{
        c+=.24*echo*bell((q.y-.12)/.129)*(.35+.65*voice);
    }
    c+=.04*(hash2(floor(gl_FragCoord.xy))-.5);
    color=vec4(clamp(c,0.,1.),1.);
}
