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

// Silver Bath  /  solarized contact print of a disassembled movement.
// The plate, the moving parts and a second light exposure share one latent image.
float film, scratch;
float strip(float x,float w){return cover(abs(x)-w);}
void expose(float d,float value){film=mix(film,value,cover(d));}
float sector(float a,float count){return (fract(a*count/TAU+.5)-.5)*TAU/count;}
float box(vec2 p,vec2 s){vec2 d=abs(p)-s;return length(max(d,0.))+min(0.,max(d.x,d.y));}

void screw(vec2 p,float scale,float a){
    p=rotate(a)*p;
    float d=length(p),r=d/scale;
    expose(d-1.23*scale,.07);
    expose(d-1.13*scale,.72);
    expose(d-1.04*scale,.13);
    expose(d-.91*scale,.51+.24*(p.y-p.x)/scale+.23*g(r-.79,.05));
    expose(box(p,vec2(.78,.115)*scale),.09);
}
void stone(vec2 p,float r){
    float d=length(p),a=atan(p.y,p.x),h=d/r;
    expose(d-r*1.3,.1);
    expose(d-r*1.15,.48+.38*sin(a-.7));
    expose(d-r,.15+.14*cos(a*9.)+.37*g(h-.74,.12)+.22*g(a-2.3,.3));
    expose(d-r*.46,.08);
    expose(d-r*.27,.8);
}

// A wheel's pitch, rim, bevel and spokes are drawn at the same physical scale.
// Wheels farther from the emulsion leave a faint offset penumbra.
void train(vec2 p,float radius,float freq,float spokes,float turn,float level){
    float r=length(p);
    if(r>radius*1.08)return;
    float a=atan(p.y,p.x),theta=a+turn;
    float pitch=TAU*radius/freq;
    float tooth=clamp((.29-abs(fract(theta*freq/TAU+.5)-.5))*5.,-.5,.5);
    float outer=r-radius-pitch*.52*tooth;
    float u=r/radius, face=sin(a-.8);
    float rib=sector(theta,spokes);
    vec2 local=vec2(cos(rib),sin(rib))*r;
    float inner=.84*radius-r;
    float arms=abs(local.y)-radius*(.032+.12*sq(2.*u-1.));
    float hub=r-.225*radius;
    float d=min(max(outer,inner),min(arms,hub));
    float shadow=.32*g(max(0.,d),.008);
    film*=1.-shadow;
    float light=.47+.09*cos(2.*a+turn)+.055*sin(7.*a+turn);
    light+=.16*face*g(u-.93,.034)+.24*g(u-.895,.009)-.14*g(u-.871,.009);
    light+=.19*face*g(u-.206,.014)+.20*g(local.y,.006)*g(u-.54,.24);
    light+=.22*g(d+.002,.00155)-.31*g(d,.0012);
    expose(d,sat(light*level));
    // Drilled relief holes and their rims
    vec2 hole=local-vec2(.775*radius,0.);
    float slot=length(hole)-radius*.032;
    expose(slot-.002,.91);
    expose(slot,.09);
    stone(p,.135*radius);
}
void dial(vec2 p){
    float r=length(p),a=atan(p.y,p.x);
    float t=r-.735, band=cos(2.*a+.1*Time);
    float outside=.17+.065*cos(11.*r+sin(8.*a)+.2*Time);
    film=mix(.31+.24*band+.08*sin(140.*r),outside,smoothstep(.025,.03,t));
    film+=.2*strip(t,.004)-.15*strip(t+.048,.006);
    float tick=abs(sector(a,120.)*r),bold=abs(sector(a,24.)*r);
    float dash=max(strip(tick,.00165)*strip(t+.078,.012),strip(bold,.004)*strip(t+.074,.024));
    film=mix(film,.93,dash);
    expose(r-.622,.08);
    // Two shallow braided grooves cut into the backing plate
    for(int i=0;i<2;i++){
        float f=float(i)*PI;
        float wave=sin(32.*r+1.2*cos(12.*a+f)+.2*Time);
        film+=.065*strip(wave,.09)*cover(r-.6);
    }
    film+=.1*g(r-.615,.003)+.28*g(r-.593,.0019);
    for(int j=0;j<10;j++){
        vec2 x=rotate(TAU*float(j)/10.)*p-vec2(.709,0.);
        if(abs(x.y)<.025&&x.x>-.024)screw(x,.014,float(j)*42.);
    }
}

void balance(vec2 p,float turn){
    float a=atan(p.y,p.x),r=length(p);
    // The loose end turns farther than the pinion, loading and unloading the spring.
    float winding=a/TAU+turn*.25*sat((.32-r)*4.);
    float coil=abs(fract(13.8*r/.31+winding)-.5);
    float mask=cover(.055-r)*cover(r-.314);
    film=mix(film, .16+.63*(.5+.5*cos(a+5.*r)),mask*strip(coil*.022,.00215));
    // Two polished arms hold a counterweighted split rim.
    vec2 q=rotate(turn)*p;
    float spoke=max(abs(q.y)-.009-.016*sq(3.*r),r-.345);
    float ring=abs(r-.34)-.015;
    float d=min(ring,spoke);
    float silver=.62+.22*sin(a-.75)+.14*cos(5.*a+turn);
    silver-=.26*g(r-.333,.0027);
    expose(d-.0045,.063);
    expose(d,silver-.18*g(d,.002));
    float tick=abs(sector(a+turn,32.))*r;
    expose(max(tick-.004,abs(r-.347)-.005),.14);
    float ba=sector(a+turn,8.);
    vec2 weight=vec2(cos(ba),sin(ba))*r-vec2(.354,0.);
    expose(box(weight,vec2(.020,.032)),.12);
    expose(box(weight,vec2(.017,.030)),.62+.25*cos(a+2.1));
    screw(weight,.012,turn*1.2);
    screw(p,.045,turn);
}

void main(){
    readBands();
    px=1.2/Size.y;
    vec2 page=(uv-.5)*vec2(Size.x/Size.y,1.);
    scratch=salt(floor(page*vec2(1800.,1200.)))-.5;
    vec2 p=rotate(.105*sin(.127*Time))*page+vec2(.045+.115*sin(.184*Time),.056*cos(.217*Time));
    // Three slow currents carry the secondary exposure across the wet paper.
    float flow=grain(3.*page+vec2(-.064,.097)*Time);
    float silver=grain(10.*page+flow+vec2(.111,-.092)*Time);
    float speck=grain(48.*page+vec2(silver,-flow));
    float bath=.50+.33*sin(5.3*page.x-2.4*page.y+.42*Time)
             +.68*(flow-.5)+.27*(silver-.5)+.098*(speck-.5);
    p+=.0018*vec2(flow,silver)+.00051*scratch;
    dial(p);
    float crank=Time*.138+.06*sin(Time*.35)+.002*low;
    train(p-vec2(-.49,.30),.31,72.,8.,crank,.93);
    train(p-vec2(-.562,-.202),.198,46.,5.,-crank*72./46.,.79);
    train(p-vec2(.333,.325),.208,48.,6.,crank*1.25,.94);
    train(p-vec2(.408,-.239),.362,84.,7.,-crank*60./84.,1.03);
    train(p-vec2(-.09,-.47),.18,42.,6.,crank*60./42.,.83);
    train(p-vec2(-.10,.018),.26,60.,5.,-crank*.61,1.);
    balance(p-vec2(-.1,.018),(.48+.034*low)*sin(.98*Time)+.5);
    // A second, controlled exposure folds the highlights through the midtones.
    // Both sides of the fold retain their own edge density.
    float front=bath-.52+.021*(body-.4)+.019*(listen(20,25)-.4)*sin(5.*page.y);
    float wet=smoothstep(-.12,.12,front);
    float latent=sat(film+.028*scratch+.04*(speck-.5));
    float inverse=sat(.99-1.38*latent+.51*sq(latent));
    float density=mix(latent,inverse,wet);
    float edge=min(1.,length(vec2(dFdx(film),dFdy(film)))*1.85);
    density+=.12*edge*(.75+.25*air)+.18*g(front,.018)-.22*g(front+.038,.021);
    density+=scratch*(.059+.032*air)+.05*(silver-.5);
    density=sat(density-.14*dot(page,page));
    vec3 col=mix(vec3(.015,.012,.023),vec3(.228,.168,.255),smoothstep(.024,.42,density));
    col=mix(col,vec3(.79,.65,.47),smoothstep(.30,.72,density));
    col=mix(col,vec3(1.,.991,.918),smoothstep(.63,.98,density));
    col+=vec3(.15,.085,-.012)*edge+vec3(.047,.066,.089)*g(front,.05);
    // Blue toning follows the wet silver. The dry plate retains its warm base.
    vec3 cool=vec3(.82*col.b+.047,.91*col.g+.089,1.03*col.r+.09);
    col=mix(col,cool,wet*sat(1.37*air));
    color=vec4(clamp(col,0.,1.),1.);
}
