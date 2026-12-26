#version 410 core
// Drawn for this plugin by Codex (GPT-6.3 Astra) after docs/SHADER_RECIPES.md.
// CONTACT   /   Moving-magnet pickup under glass.
// 4. Shapes and curves    5. Bend the space
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

const float tau = 6.28318530718;
const vec3 ink = vec3(.025,.026,.044);
const vec3 ice = vec3(.64,.89,1.);
const vec3 bone = vec3(1.,.917,.769);
const vec3 red = vec3(1.,.202,.074);
float aa;
float sat(float v){ return clamp(v,0.,1.); }
float sq(float v){ return v*v; }
float spot(float v){ return exp2(-v*v); }
float touch(float d){ return 1.-smoothstep(-aa,aa,d); }
float band(float x,float h){ return touch(abs(x)-h); }
float plate(vec2 p,float w,float h,float bevel){
    vec2 q=abs(p)-vec2(w,h)+bevel;
    return length(max(q,0.))+min(max(q.x,q.y),0.)-bevel;
}
float turn(){ return tau*fract(Time/80.); }

// Angle zero passes directly under the diamond. Each partial advances
// with the disc. The mix can change without altering the angular clock.
float cut(float a){
    a+=turn();
    return (1.65+14.*Bass)*sin(19.*a+.55*sin(7.*a))
         + (.65+6.*Mids)*sin(47.*a+.9)
         + (.2+3.*Highs)*sin(113.*a+.4);
}
// Hold the newest slice at the needle. Older slices trail it clockwise.
float trail(float age,int bin){
    int x=int(floor(SoundNow*64.))-int(floor(age));
    float a=texelFetch(Sound,ivec2(x&63,bin),0).r;
    float b=texelFetch(Sound,ivec2((x-1)&63,bin),0).r;
    return mix(a,b,fract(age));
}
// Chrome tube lit by three long softboxes.
vec3 nickel(float x){
    vec3 m = vec3(.11,.13,.17) + .76*ice*spot((x+.4)*2.1);
    m+=bone*(.52*spot((x+.67)*11.)+.64*spot((x-.72)*7.));
    return m+.13*red*spot((x-.53)*5.)-.25*ice*spot((x+.12)*12.);
}
vec3 bolt(vec3 c,vec2 p,float s){
    float r=length(p), t=(p.x+s*p.y)*.8;
    c=mix(c,ink,touch(r-16.));
    c=mix(c,nickel(t/14.),touch(r-13.));
    c=mix(c,.78*ice+.18*vec3(t/10.),touch(r-10.8));
    c=mix(c,ink,band(t,2.)*touch(r-10.2));
    return c;
}

vec3 pressing(vec2 p,float r,float a){
    // Paper sleeve design in a rotating coordinate frame.
    float phi=turn()+.91;
    vec2 q=mat2(cos(phi),sin(phi),-sin(phi),cos(phi))*p;
    vec3 c=red*(.91+.07*cos(a)+.045*sin(q.y*.022));
    c=mix(c,vec3(.71,.042,.028),touch(q.x+47.));
    c=mix(c,ink,band(q.x+88.,23.));
    float z=.016*q.y+.61*sin(.023*q.y);
    float ribbon=q.x-192.-91.*sin(z);
    float edge=aa*sqrt(1.+sq(91.*cos(z)*(.016+.01403*cos(.023*q.y))));
    c=mix(c,ink,1.-smoothstep(26.-edge,26.+edge,abs(ribbon-55.)));
    c=mix(c,bone,1.-smoothstep(34.-edge,34.+edge,abs(ribbon)));
    c=mix(c,bone,1.-smoothstep(9.-edge,9.+edge,abs(ribbon+62.)));
    c=mix(c,bone,1.-smoothstep(4.-edge,4.+edge,abs(ribbon+82.)));
    c=mix(c,bone,band(mod(q.x,16.)-8.,3.5)*touch(q.x+123.)*touch(abs(q.y)-171.));
    c=mix(c,bone,band(r-398.,2.2)+band(r-406.,1.));
    c*=1.-.28*band(r-278.,5.)-.22*band(r-424.,4.);
    c+=.22*bone*(band(r-281.,1.2)+band(r-421.,1.5));
    // Small central pressing ridge, raised metal spindle and shadow.
    c*=1.-.29*spot((r-110.)/5.);
    c+=bone*.11*spot((r-103.)/3.);
    c*=1.-.64*spot(length(p-vec2(19.,-17.))/44.);
    c=mix(c,ink,touch(r-38.));
    c=mix(c,nickel(.79*cos(a*2.+1.)),touch(r-34.));
    c=mix(c,.63*ice+vec3(.14-.007*p.x+.002*p.y),touch(r-27.));
    return c;
}

vec3 vinyl(vec2 p,float r,float a){
    if(r<428.) return pressing(p,r,a);
    // Microgrooves, wider unmodulated lands and directional reflections.
    float b=a+.478;
    float u=sin(b-.55+.018*sin(r*.063)+.025*sin(2.*turn()));
    float v=sin(b+1.15+.012*cos(r*.051));
    vec3 light=ice*(.20*spot(u*2.8)+.42*spot(u*14.)+.26*spot((u-.17)*32.))
              +vec3(.48,.56,.82)*(.25*spot(v*4.)+.42*spot(v*14.))
              +red*(.12*spot(sin(b+.54)*5.)+.23*spot(sin(b+.54)*19.));
    float radial=r+(a+turn())*5./tau;
    float groove=.60+.23*cos(tau*radial/5.)+.12*sin(tau*r/22.5+.2*sin(a+turn()));
    float land=band(r-718.,6.)+band(r-956.,8.)+band(r-1218.,6.);
    float music=touch(497.-r)*(1.-land)*touch(r-1324.);
    vec3 c=ink+vec3(.021,.024,.045)*groove+light*mix(.19,groove,music);
    c+=.16*ice*(band(r-487.,1.)+band(r-723.,.9)+band(r-949.,.9)+band(r-1329.,1.2));
    c+=.08*ice*band(mod(r,13.)-6.5,.95)*band(r-459.,25.);
    c+=.45*ice*band(r-1364.,2.)+.19*ice*band(r-1358.,.8);

    // Magnified lateral displacement. The specimen groove is isolated
    // between two quiet lands. Adjacent cuts show the spectrum over time.
    float x=r-1120.;
    if(abs(x)<181.){
        float age=min(63.,max(-a*196.,0.));
        float spectrum=trail(age,int(clamp((x+150.)*.105,0.,31.)));
        float d=x-cut(a);
        float spread=spot(x/115.)*(1.-smoothstep(135.,180.,abs(x)));
        vec3 scatter=mix(red,ice,sat(.5+x/120.));
        c+=spread*sq(spectrum)*(.12+.47*groove)*scatter;
        c+=scatter*spread*spectrum*band(mod(x,10.)-5.,1.7)*.25;
        c*=1.-.56*band(x,31.);
        c+=.23*ice*band(abs(x)-33.,1.2);
        c+=red*(.27+.63*Bass)*spot(d/10.);
        c=mix(c,mix(red,bone,.49+.39*spectrum),band(d,2.3));
        c+=bone*spot(d/1.8)*.36;
        c+=red*.35*spot(a*9.)*spot(d/31.);
    }
    return c;
}
vec3 rim(vec2 p,float r,float a){
    vec3 c=vec3(.13,.151,.177)*(.8+.17*cos(p.y*.7));
    c+=ice*.10*spot((p.y-380.)/260.);
    c*=1.-.79*spot((r-1460.)/32.);
    if(r<1468.){
        c=ink+.19*ice*spot((r-1457.)/4.)+.43*red*spot((a+.025)*8.);
        float row=floor((r-1374.)/20.);
        float count=row<1.?169.:row<2.?174.:row<3.?180.:186.;
        vec2 f=vec2((fract(count*((a+turn())/tau))-.5)*49.,mod(r-1374.,20.)-10.);
        float radius=row==2.?9.3:6.6;
        float d=length(f*vec2(.70,1.))-radius;
        vec3 n=nickel(f.y/radius);
        c=mix(c,n+red*spot((a+.025)*9.),touch(d)*band(r-1414.,40.));
        c+=.55*ice*band(r-1372.,2.);
    }
    return c;
}

// x points away from the spindle. y goes from stylus to arm.
vec3 pickup(vec3 c,vec2 p){
    float y=p.y;
    float x=p.x-117.*smoothstep(527.,936.,y);
    float fx=abs(x);
    float width=111.-51.*smoothstep(281.,395.,y);
    float shell=max(plate(vec2(x,y-239.),width,192.,26.),abs(x)+.83*(93.-y)-106.);
    float arm=max(fx-34.,407.-y);
    float ferrule=plate(vec2(x,y-443.),63.,48.,6.);
    float hook=plate(vec2(x-154.,y-78.),70.,17.,12.);
    hook=min(hook,plate(vec2(x-214.,y-52.),17.,41.,14.));
    float body=min(min(shell,hook),min(ferrule,arm));
    c*=1.-.75*smoothstep(-58.,16.,-body);
    // Finger lift, arm tube, connector collar and knurl.
    c=mix(c,nickel((y-78.)/18.),touch(hook));
    c=mix(c,red*(.9+.15*cos((x-208.)*.22)),touch(plate(vec2(x-216.,y-40.),22.,43.,17.)));
    c=mix(c,nickel(x/34.),touch(arm));
    c=mix(c,ink,touch(ferrule+1.));
    vec3 collar=nickel(x/62.)*(.73+.23*cos(x*1.03));
    c=mix(c,collar,touch(ferrule+3.));
    c=mix(c,ink,band(y-420.,8.)*touch(ferrule));
    c=mix(c,red,band(y-420.,3.)*touch(ferrule));
    c=mix(c,nickel(x/43.)*.43,touch(plate(vec2(x,y-502.),43.,14.,3.)));
    // Cast shell, milled edge and transparent window.
    c=mix(c,ink,touch(shell));
    c=mix(c,nickel(x/width),touch(shell+4.));
    c=mix(c,mix(.76*bone,ice,.28)+.16*vec3(-x/width),touch(shell+10.));
    c=mix(c,red,touch(shell+11.)*touch(y-110.));
    float window=plate(vec2(x,y-189.),75.,143.,13.);
    c=mix(c,ink,touch(window));
    c=mix(c,vec3(.108,.122,.135),touch(window+6.));
    vec2 slot=vec2(fx-89.,y-204.);
    c=mix(c,ink,touch(plate(slot,9.,59.,8.)));
    c=bolt(c,vec2(fx-89.,y-177.),sign(x)*.75);
    c=bolt(c,vec2(fx-89.,y-249.),-sign(x)*.43);
    // Fixed pole pieces and two wound copper bobbins.
    vec2 w=vec2(fx-46.,y-169.);
    c=mix(c,nickel(w.y/14.),touch(plate(w,27.,14.,3.)));
    c=mix(c,ink,touch(plate(w,22.,50.,4.)));
    vec3 copper=vec3(.98,.48,.192)*(.66+.27*cos(w.y*.083)+.32*spot(w.y/11.));
    copper*=.77+.30*cos(1.36*w.x+.04*w.y);
    c=mix(c,copper,touch(plate(w,18.,46.,4.)));
    // Pair of leads leaving each coil, down the arm in section.
    float bundle=mix(46.,15.,smoothstep(224.,298.,y));
    float line=abs(fx-bundle)-5.;
    float path=band(line,2.7)*smoothstep(208.,216.,y);
    float flow=fract((y-252.*Time)/297.);
    vec3 stripe=x>0.?red:ice;
    vec3 signal=.49*stripe+stripe*(.45+Mids)*spot((flow-.5)*7.);
    c=mix(c,ink,.82*touch(abs(line)-4.2)*smoothstep(208.,218.,y));
    c=mix(c,signal,path);
    c+=stripe*(.11+Highs*.38)*spot((flow-.5)*7.)*spot((fx-bundle)/12.)*smoothstep(201.,227.,y);
    float jack=plate(vec2(line,y-304.),4.,9.,2.);
    c=mix(c,ink,touch(jack-1.));
    c=mix(c,nickel(line/4.)*vec3(1.42,.93,.45),touch(jack));
    c=mix(c,ink,touch(plate(vec2(x,y-391.),33.,7.,3.)));
    c=mix(c,nickel(x/31.),touch(plate(vec2(x,y-391.),31.,5.,2.)));
    // The diamond and the magnet pivot on opposite sides of the suspension.
    float deflection=cut(0.);
    float lever=x-deflection*(1.-y/112.);
    c=mix(c,ink,touch(plate(vec2(lever,y-87.),8.,84.,4.)));
    c=mix(c,nickel(lever/6.),touch(plate(vec2(lever,y-87.),6.,84.,4.)));
    c=mix(c,ink,touch(plate(vec2(lever,y-169.),12.,24.,4.)));
    c=mix(c,lever<0.?ice:red,touch(plate(vec2(lever,y-169.),10.,22.,3.)));
    c=mix(c,ink,touch(length(vec2(x,y-112.))-18.));
    c=mix(c,nickel(x/13.),touch(length(vec2(x,y-112.))-13.));
    c=mix(c,ink,touch(length(vec2(x,y-112.))-5.));
    vec2 tip=vec2(x-deflection,y);
    float facet=abs(tip.x)+.68*abs(y)-10.;
    c+=red*(.36+.62*Bass)*spot(length(tip)/33.);
    c=mix(c,tip.x<0.?ice:bone,touch(facet));
    c+=vec3(.9)*spot(length(tip)/8.);
    return c;
}
void main(){
    float unit=max(1080./Size.y,1830./Size.x);
    aa=.77*unit;
    vec2 p=(uv-.5)*(unit*Size)+vec2(712.,-186.);
    float r=length(p);
    vec2 n=vec2(cos(.478),-sin(.478));
    vec2 q=vec2(dot(p,n),dot(p,vec2(-n.y,n.x)));
    float a=r>.01?atan(q.y,q.x):0.;
    vec3 c=r<1368.?vinyl(p,r,a):rim(p,r,a);
    if(q.x>880. && q.y>-120.) c=pickup(c,q-vec2(1120.,0.));
    c*=1.-.30*dot(uv-.5,uv-.5);
    color=vec4(clamp(c,0.,1.),1.);
}
