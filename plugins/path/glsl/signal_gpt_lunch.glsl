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
// Title: The Classifier Orders Lunch
// Still: 5.4
// Cue: Play a low sound and follow it with a narrow high note. Look for the point where fruit skin acquires a metal grille.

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

float dotprint(vec2 p,float amount,float a){
    vec2 q=fract(rot(a)*p*98.)-.5;
    return 1.-smoothstep(amount-.075,amount+.075,length(q));
}
void main(){
    float t=Time;
    float thick=.87*env(3,12.)+.13*Bass;
    float tooth=.20*Highs+.8*env(25,36.);
    float vote=.39*env(10,0.)+.29*env(14,16.)+.32*env(17,47.);
    float scan=.32*sin(t*.31+.93)+.11*sin(t*.74)-.58*vote+.15;
    float verdict=smoothstep(-.26,.24,-scan+.19*Mids);
    vec2 u=(uv-.5)*Size/Size.y;
    vec3 ink=vec3(.037,.052,.13), bone=vec3(.98,.887,.657);
    float a=.27*sin(.68*t)+.12*cos(.23*t)-.09*thick;
    vec2 p=rot(a)*(u-vec2(.015,.59))+vec2(0,.59);
    float r=p.x,y=p.y+.037;
    float edge=y-scan+.16*r+.013*sin(11.*r+t)+.025*(tooth-.4);
    float trans=smoothstep(-.04,.06,edge);
    float shade=u.y-.29*u.x+.18;
    vec3 c=mix(vec3(.78,.098,.057),vec3(1.,.379,.133),sat(.56+shade));
    c=mix(c,vec3(.54,.045,.073),.48*dotprint(u,sat(.18-.29*shade),.28));
    float roundel=length((u-vec2(.09,.05))*vec2(.92,1.))-.41;
    c=mix(c,bone,.97*mask(roundel));
    c=mix(c,ink,.4*mask(abs(roundel-.012)-.001));
    // Tangent and lead are a single flexible stem. A spare leaf turns into a switch.
    float lead=r-.034*sin(13.*(y-.27))-.14*max(0.,y-.48)*sin(13.*(y-.48)+t*.61);
    float wire=max(abs(lead)-.012,.257-y);
    vec2 q=rot(-.39-.13*sin(.71*t))*(vec2(r,y)-vec2(.121,.381));
    float leaf=abs(q.y)-(.057-.034*verdict)*(1.-q.x*q.x/.0104);
    float back=min(leaf,wire);
    c=mix(c,ink,mask(back-.006));
    c=mix(c,mix(vec3(.21,.4,.107),vec3(.49,.64,.7),verdict),mask(back));
    c=mix(c,ink,mask(max(abs(q.y)-.002,leaf)));
    float h=(y-.008)/.318;
    float v=sqrt(sat(1.-h*h));
    // Join two surface profiles. Only the travelling decision plane changes material.
    float pear=v*(.223+.031*thick-.062*h+.027*cos(5.2*h+2.1));
    float mic=.205*pow(sat(1.-h*h*h*h),.25);
    float width=mix(pear,mic,.67*verdict+.25*trans);
    float bound=max(abs(r)-width,abs(h)*.318-.317);
    bound=min(bound,length(vec2(r,(abs(h)-.91)*.318))-.028);
    float shadow=max(abs(r-.069)-width-.009,abs(h)*.318-.317);
    c=mix(c,ink,.92*mask(shadow));
    float x=clamp(r/max(.001,width),-1.,1.);
    float z=sqrt(sat(1.-x*x))*v;
    float diffuse=sat(z*.71-.55*x+.38*h);
    float pores=hash2(floor(vec2(r+.07*y,y)*196.));
    float grain=hash2(gl_FragCoord.xy);
    vec3 fruit=mix(vec3(.08,.225,.075),vec3(.86,.943,.14),diffuse);
    fruit=mix(fruit,ink,.64*dotprint(p,.33-.3*diffuse,-.71));
    fruit+=vec3(.45,.42,.27)*bell((x+.47)*6.)*bell((h-.17)*3.);
    fruit*=1.-.53*smoothstep(.96,.995,pores)*(.36+.47*grain);
    // Convex louvres shorten in projection. Voice crosses them according to pitch age.
    float track=(y+.031*(1.-z))*26.;
    float slot=abs(fract(track)-.5)-.242;
    float cut=max(slot*.038,max(abs(x)-.9,.05-abs(x)));
    float tone=hist(18,54.*sat(.5+.5*h));
    float spec=bell(4.*(x+.36))+.6*bell(11.*(x-.69));
    vec3 chrome=mix(vec3(.19,.29,.37),bone,sat(.14+.34*diffuse+.75*spec));
    chrome=mix(chrome,ink,.8*mask(cut-.003));
    chrome=mix(chrome,ink+vec3(.32,.075,.02)*tone+.152*dotprint(p,.28,.52),mask(cut));
    chrome=mix(chrome,ink,mask(abs(abs(x)-.05)-.012));
    chrome+=vec3(.31,.39,.45)*mask(abs(r+.005)-.002);
    vec3 skin=mix(fruit,chrome,trans);
    skin+=vec3(.82,.49,.2)*bell(edge*140.);
    c=mix(c,ink,mask(bound-.008));
    c=mix(c,skin,mask(bound));
    // Registration corners hug the changing width of the tested object.
    vec2 b=abs(p-vec2(0,-.025))-vec2(.302+.038*thick,.36);
    float L=max(max(b.x,b.y),max(-.055-min(b.x,b.y),-.005-max(b.x,b.y)));
    c=mix(c,ink,mask(L));
    color=vec4(clamp(c+.062*(grain-.5),0.,1.),1.);
}
