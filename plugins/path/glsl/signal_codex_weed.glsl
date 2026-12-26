#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

const float PI=3.141592654, TAU=2.*PI;
float px,low,body,air;
int newest;
float sat(float x){return clamp(x,0.,1.);}
float sq(float x){return x*x;}
float g(float x,float w){return exp2(-sq(x/w));}
float cover(float d){return 1.-smoothstep(-px,px,d);}
float salt(vec2 p){
    vec3 q=fract(p.xyy*vec3(.1857,.1823,.2901));
    q+=dot(q,q.yzx+13.78);
    return fract((q.x+q.z)*q.y);
}
float grain(vec2 p){
    vec2 i=floor(p),a=fract(p);
    a=a*a*(3.-2.*a);
    return mix(mix(salt(i),salt(i+vec2(1,0)),a.x),
               mix(salt(i+vec2(0,1)),salt(i+1.),a.x),a.y);
}
float listen(int pitch,int age){
    int col=newest-age+128;
    float v=0.;
    for(int i=0;i<8;i++) v+=texelFetch(Sound,ivec2((col-i)%64,pitch),0).r;
    return sat(v*.125);
}
void readBands(){
    newest=int(SoundNow<1.?floor(64.*fract(SoundNow)):mod(floor(SoundNow),64.));
    low=.16*Bass+.84*listen(3,3);
    body=.18*Mids+.82*listen(15,0);
    air=.22*Highs+.78*listen(26,5);
}
mat2 rotate(float a){
    float x=cos(a),y=sin(a);
    return mat2(x,-y,y,x);
}

// LOW WATER / two contact exposures on salt-speckled cyanotype paper
// Shapes and curves + Noise. An air bladder and a blade share each node.
float blade(vec2 p,float tag,float rise,float signal,float softness){
    float r=salt(vec2(tag,25.));
    float len=.157+.135*r-.082*rise;
    float t=sat(p.x/len);
    float bend=sin(PI*t)*(.021+.022*r)+.079*t*t;
    bend+=.019*t*sin(Time*.55+7.*t+tag)*(.27+.26*signal);
    float y=p.y-bend;
    float w=(.023+.024*salt(vec2(tag,4.)))*(.95-.41*rise);
    float serr=.5+.5*sin(81.*t+3.*sin(33.*t)+5.*r);
    float mass=pow(max(0.,4.*t*(1.-t)),.82);
    float lobe=w*mass*(.872+.095*serr+.061*sin(t*19.+tag));
    float d=max(abs(y)-lobe,max(-p.x,p.x-len));
    float shape=1.-smoothstep(-softness,softness,d);
    float side=abs(y)/w;
    float thread=g(y,.0025*(1.-.85*t)+.0005);
    float ribs=g(sin(32.*t-2.75*side+.47*sin(8.*t)),.18)*sat(3.*side);
    float cells=grain(vec2(27.*t,100.*y));
    float stain=.41+.19*cells+.20*ribs+.39*thread+.24*g(d,.003);
    float glint=g(y-.005,.0012)*body;
    return shape*(stain+glint*.13);
}
float floatSac(vec2 p,float tag,float signal,float softness){
    float scale=.017+.013*salt(vec2(tag,17.));
    vec2 endpoint=vec2(.074+.008*sin(tag),.096+.007*signal);
    vec2 v=p-endpoint;
    float t=sat(dot(p,endpoint)/dot(endpoint,endpoint));
    float stalk=length(p-endpoint*t-vec2(.005*sin(PI*t),0.));
    float cable=g(stalk,.0024);
    float R=length(v*vec2(1.,.88))/scale;
    float ring=1.-smoothstep(.94-softness/scale,1.+softness/scale,R);
    float core=g(length(v+vec2(-.004,.005)),scale*.46);
    float dotty=grain(v*220.+tag);
    return cable+.97*ring*(.36+.41*g(R-.78,.14)+.12*dotty-.31*core);
}
float frond(vec2 p,vec2 root,float scale,float tilt,float id,float density){
    vec2 q=rotate(tilt)*(p-root)/scale;
    if(abs(q.x)>.58 || q.y<-.06 || q.y>1.16) return 0.;
    float t=sat(q.y);
    float swing=.077*sin(6.8*t+id)+.076*sin(4.6*t-.22*Time+id);
    swing+=t*t*(.06+.009*low)*sin(.49*Time+id);
    float softness=.0009/scale+.0012*(1.-density);
    float x=q.x-swing;
    if(abs(x)>.346) return 0.;
    float rad=.012*(1.-.85*t);
    float d=max(abs(x)-rad,max(-q.y,q.y-1.));
    float sum=(.63+.25*g(x+.002,.002))*(1.-smoothstep(-softness,softness,d));
    // Two recent nodes on the same side can overlap in projection.
    for(int i=0;i<2;i++){
        float side=i==0?1.:-1.;
        if(side*x<-.09) continue;
        float offset=.054*float(i);
        float last=floor((q.y-offset)*8.1);
        for(int k=0;k<2;k++){
            float j=last-float(k);
            if(j<0. || j>7.)continue;
            float pos=j/8.1+offset;
            float tag=j+11.*float(i)+25.*id;
            float sig=listen(3+int(mod(3.*tag+1.,27.)),int(40.*pos));
            float y=q.y-pos;
            vec2 st=vec2(x*side,y);
            float sidePos=.34*(salt(vec2(tag,9.))-.5);
            st.x+=sidePos*y;
            if(st.x<-.012 || st.x>.32) continue;
            float a=blade(st,tag,pos,sig,softness);
            if(salt(vec2(tag,12.))>.27) a+=floatSac(st,tag,sig,softness);
            sum+=a;
        }
    }
    return density*sum;
}
void main(){
    readBands();
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    px=1./Size.y;
    float paper=grain(p*vec2(129.,459.))*.42+grain(p*vec2(486.,173.))*.32;
    float saltDust=salt(floor(uv*Size));
    vec2 wave=vec2(sin(12.*p.x+.33*Time),sin(8.*p.y-.52*Time));
    float ripple=grain(3.*p+.36*wave+vec2(.055*Time,0.));
    float eddy=.5+.5*cos(14.*p.x+2.*sin(7.*p.y+.44*Time)+2.4*ripple-.61*Time);
    // Under the contact glass the second layer shifts in its own current.
    vec2 backing=p+.018*wave+.009*body*vec2(ripple-.5,eddy-.5);
    float back=frond(backing,vec2(-.09,.66),1.06,-2.82,7.,.4)
              +frond(backing,vec2(.92,-.46),.84,.55,4.,.49)
              +frond(backing,vec2(-.97,-.25),.87,-1.03,11.,.36);
    float leaf=frond(p,vec2(-.43,-.66),1.26,-.285,3.,.98)
              +frond(p,vec2(.32,.51),1.11,-2.69,6.,.97)
              +frond(p,vec2(-.98,.49),.92,-2.53,8.,.89)
              +frond(p,vec2(-.24,-.685),1.12,-.83,2.,.77);
    float texturePaper=.62*(paper-.375)+.26*(saltDust-.5);
    float water=g(eddy-.74,.115)*(.38+.59*ripple);
    float contact=back+leaf;
    float light=.91+.27*ripple+.085*water+.059*low*eddy;
    float block=1.-exp2(-max(0.,contact)*2.41);
    float exposure=sat(1.-light*(1.-block)+.144*texturePaper);
    vec3 deep=vec3(.009,.023,.185),cyan=vec3(.032,.432,.702);
    vec3 chalk=vec3(.995,.971,.8), sky=vec3(.51,.899,.924);
    vec3 c=mix(deep,cyan,smoothstep(-.04,.44,exposure));
    c=mix(c,sky,smoothstep(.39,.72,exposure));
    c=mix(c,chalk,smoothstep(.67,.94,exposure));
    c+=cyan*(.17*ripple+.12*water)+vec3(.26,.34,.43)*texturePaper;
    vec2 s=p*61.+.022*wave;
    vec2 dust=fract(s)-.5-.43*(vec2(salt(floor(s)),salt(floor(s)+4.))-.5);
    float fleck=g(length(dust),.096)*smoothstep(.79,.99,salt(floor(s)+74.));
    c+=chalk*(.48+.5*air)*fleck;
    c*=1.-.28*dot(uv-.5,uv-.5);
    color=vec4(clamp(c,0.,1.),1.);
}
