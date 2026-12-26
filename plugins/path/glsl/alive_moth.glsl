// Hawk Moth. Drawn by Astra (GPT-6.3) for the composition The Night Shift, whose knobs are fixed here.
const float Bank = 0.09;
const float Bearing = 0.5;
const float Reach = 0.2;
const float Dust = 0.24;
const float Zoom = 0.36;
const float Offset = 0.5;
const float Detail = 0.0;
const float Speed = 0.47;
out vec4 fragColor;
vec3 bone=vec3(1.,.91,.65), topaz=vec3(1.,.57,.115), rust=vec3(.67,.22,.08);
float gleam(float x,float k){return exp2(-abs(x)*k);}
float disc(float d,float r){return 1.-smoothstep(r,r+.003,d);}
float vein(float x,float n){return gleam(fract(x+.5)-.5,n);}
float rod(vec2 p,vec2 a,vec2 b){
    vec2 v=b-a;
    return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));
}
// A thin wing rotates about the thorax. Its outline is the leading and
// trailing edge at span r. Bands run across the branching radial veins.
vec3 foil(vec2 p,float beat,bool back){
    float len=back?.31:.48;
    float sweep=(back?.71:.20)+.21*beat+.27*Bank;
    vec2 v=rot(sweep)*(p-vec2(back?-.012:-.093,.0));
    float r=v.y/len;
    float t=clamp(r,.0,1.);
    float end=pow(max(0.,1.-t),back?.42:.72);
    float width=(back?.262:.302)*(.53+.83*sin(2.47*t))*end;
    float x=v.x+.058*sin(2.57*t)+.03*t;
    float u=x/max(.002,width);
    float scallop=(back?.009:.004)*sin(46.*t);
    float d=max(max(-x,x-width-scallop),max(-v.y,v.y-len));
    float edge=disc(d,0.);
    if(d>.04)return vec3(0);
    float f=t+.052*sin(5.5*u+3.*t)+.013*cos(17.*u+7.*t);
    float threads=vein(8.1*u+2.4*t,19.)+.41*vein(u*21.+7.*t,24.);
    float band=back?.44+.38*cos(f*30.):.43+.26*cos(19.*f)+.18*sin(39.*f);
    float mark=gleam(f-.43,104.)+.72*gleam(f-.71,77.);
    float sparkle=vein(64.*t+.53*sin(13.*u),7.);
    vec3 skin=mix(vec3(.16,.032,.048),back?topaz:vec3(.94,.55,.29),band);
    skin+=bone*(.34*mark+.26*threads+.085*sparkle+.35*gleam(u-.14,19.));
    skin+=bone*.65*gleam(length((vec2(x,v.y)-vec2(.023,.232))*vec2(1.,.65))-.011,310.);
    return skin*edge*(.76+.17*beat+.14*Drive)+bone*.57*gleam(d,242.)+
           rust*.17*gleam(d,62.);
}
vec3 body(vec2 p){
    // Tapered segments with paired yellow spots along the abdomen.
    float t=clamp((p.x-.021)/.42,0.,1.);
    float w=.068*sqrt(max(.0,1.-t*t))*(1.-.47*t);
    float y=abs(p.y-.016*sin(T*2.+4.*t)*t);
    float d=max(y-w,max(.02-p.x,p.x-.44));
    float s=t*7.7;
    float spot=length(vec2((fract(s)-.5)*.06,y-w*.68));
    vec3 abdomen=mix(rust*.46,bone*.64,gleam(y,31.))+
        bone*.28*vein(s,8.)+topaz*disc(spot,.012*(1.-.43*t))*step(s,6.);
    vec3 c=abdomen*disc(d,0.)+.54*topaz*gleam(d,219.);
    vec2 v=(p+vec2(.047,0))*vec2(.74,1.);
    float a=atan(v.y,v.x);
    float h=length(v)-.089-.004*sin(53.*a+sin(a*12.));
    c=mix(c,mix(rust*.48,bone*.77,gleam(abs(v.y)-.038+.015*sin(26.*p.x),57.))+
            .08*bone*sin(74.*a+96.*length(v)),disc(h,0.));
    c+=topaz*.60*gleam(h,191.);
    vec2 q=p+vec2(.184,0.);
    float head=length(q)-.066;
    c=mix(c,rust*.48+bone*.31*gleam(head,53.),disc(head,0.));
    vec2 eye=vec2(q.x+.021,(Bank>.62?q.y:abs(q.y))-.041);
    float e=length(eye);
    c=mix(c,vec3(.08,.015,.007)+topaz*.31*gleam(e-.025,147.),disc(e,.033));
    c+=bone*(gleam(e-.033,370.)+disc(length(eye-vec2(-.011,.013)),.008));
    for(int i=0;i<2;i++){
        float side=i==0?1.:-1.;
        float u=clamp((-q.x-.036)/.255,0.,1.);
        float reach=Bank>.62?(i==0?.18:.102):side*.152;
        float antenna=q.y-reach*(.17+.88*sin(1.7*u)+u*.09*sin(4.*T+side));
        float l=max(abs(antenna)-.003-.004*sin(3.*u),max(q.x+.036,-.291-q.x));
        c+=bone*(.68*disc(l,.0)+.26*gleam(l,132.));
    }
    return c;
}
vec3 feed(vec2 p){
    vec2 b=vec2(-.218,-.028), a=b;
    float dist=2.;
    // Constant arc length. Unwinding progressively straightens the proximal end.
    for(int i=1;i<=30;i++){
        float u=float(i)/30.;
        float theta=.129+.058*sin(T*2.7)+.39*(1.-Reach)+mix(14.5,9.4,Bank)*max(.0,u-Reach);
        b=a-.023*vec2(cos(theta),sin(theta));
        // The inserted length follows the tube centre in Vesper.
        float t=clamp(1.18+1.15*b.x,0.,1.);
        float tube=(.069*sin(3.4*t)-.02*sin(6.*t+T)*t*t)/1.15;
        float y=tube-.028-.006*sin(T*2.7);
        b.y=mix(b.y,y,smoothstep(.85,.97,Reach)*smoothstep(0.,.39,u));
        dist=min(dist,rod(p,a,b));
        a=b;
    }
    vec3 c=bone*(disc(dist,.004+.002*Drive)+.25*gleam(dist,108.));
    if(Bank>.62)for(int i=0;i<3;i++){
        float j=float(i);
        vec2 joint=vec2(-.161+.088*j,-.116);
        float l=min(rod(p,vec2(-.079+j*.039,0.),joint),
                    rod(p,joint,vec2(-.253+j*.167,-.189+.032*sin(T*2.+j))));
        c+=topaz*(disc(l,.0036)+.19*gleam(l,178.));
    }
    return c;
}
void main(){
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    float span=.55+.87*Zoom;
    vec2 base=vec2((Offset-.5)*1.44-.64*span/1.15,0.);
    vec2 dock=rot((Bearing-.5)*TAU+.036*sin(.88*T))*(p-base)/span;
    dock-=vec2(.64/1.15,.028+.006*sin(T*2.7));
    p.x-=(Offset-.5)*1.44+.016*cos(T*1.9);
    p.y-=.020*sin(3.3*T)+.021*Bank;
    p=rot((Bearing-.5)*TAU+.049*sin(2.*T))*p/(.55+.87*Zoom);
    p=mix(p,dock,smoothstep(.85,.97,Reach));
    float beat=sin(T*8.6)*(.69+.28*Drive);
    vec2 w=vec2(p.x,abs(p.y)/(.86+.11*beat));
    if(Bank>.62) w=vec2(p.x,p.y/(.91+.22*beat));
    vec3 wings=foil(w,beat,true);
    vec3 front=foil(w,beat,false);
    wings=front+wings*(1.-smoothstep(.06,.23,length(front)));
    vec3 hull=body(p)+feed(p);
    vec2 g=(p+vec2(.2,.047))*85.;
    vec2 h=hash2(floor(g));
    float grain=disc(length(fract(g)-.3-.4*h),.29);
    vec3 dust=vec3(1.,.86,.28)*grain*step(h.x,Dust)*smoothstep(.2,1.,length(hull))*1.3;
    dust*=1.-smoothstep(6.,18.,length(g));
    if(Detail<.34)fragColor=opaque(wings*(1.-smoothstep(.03,.42,length(hull)))+hull+dust);
    else if(Detail<.67)fragColor=opaque(wings);
    else fragColor=opaque(hull+dust);
}