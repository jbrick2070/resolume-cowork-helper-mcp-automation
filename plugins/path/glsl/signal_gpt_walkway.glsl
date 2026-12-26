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

// Title: Variations for a Customs Belt
// Cue: The dancers borrow arm movements when they pass. Sustain a middle pitch through the meeting, then release it and follow the older gesture.
// Still: 7.46
float paper(vec2 p){
    vec3 q=fract(vec3(p.xyy)*vec3(.11369,.10321,.0978));
    q+=dot(q,q.zxy+33.33);
    return fract((q.x+q.y)*q.z);
}
float stroke(vec2 p,vec2 a,vec2 b,float x,float y){
    vec2 v=b-a;
    float t=sat(dot(p-a,v)/max(dot(v,v),1.e-7));
    return length(p-a-v*t)-mix(x,y,t);
}
float oval(vec2 p,vec2 b){
    return (length(p/b)-1.)*min(b.x,b.y);
}
float edge(vec2 p,vec2 a,vec2 b){
    vec2 d=b-a;
    return dot(p-a,vec2(d.y,-d.x))/max(length(d),1.e-6);
}
float triangle(vec2 p,vec2 a,vec2 b,vec2 c){
    vec3 d=vec3(edge(p,a,b),edge(p,b,c),edge(p,c,a));
    return min(max(d.x,max(d.y,d.z)),max(-d.x,max(-d.y,-d.z)));
}
float cut(float d,float w){return 1.-smoothstep(-w,w,d);}
vec2 down(float a){return vec2(sin(a),-cos(a));}
vec3 ink=vec3(.062,.081,.124);
vec3 paint(vec3 c,vec3 pigment,float d,float w){
    return mix(c,pigment,cut(d,w));
}
vec2 armPhase(float t,float role,float near){
    float call=t*1.77+.38*sin(.77*t);
    if(role<0.) return vec2(-.71+1.16*cos(call+near*2.03),1.61+.69*sin(1.31*t+near));
    return vec2(.04+1.93*sin(.87*t+near*1.73),.78+.72*cos(call+.79*near));
}
float phaseAt(float side){
    float role=.5*(1.-side);
    return 3.07*Time+role*1.6+.34*sin(.456*Time+role);
}
float carriage(){return .52*sin(.333*Time+.32);}
vec3 dancer(vec3 canvas,vec2 p,float direction,float x,float height,float floorY){
    float t=Time;
    float role=(1.-direction)*.5;
    float weight=(env(2,role*17.)+env(5,role*12.+9.))*.5;
    float lend=(env(11+int(role)*4,7.+role*9.)+env(12+int(role)*4,23.+role*8.))*.5;
    float after=env(24+int(role)*4,35.);
    vec2 q=vec2((p.x-x)*direction,p.y-floorY)/height;
    float w=.92/Size.y/height;
    if(abs(q.x)>.69||q.y>1.38||q.y<-.45)return canvas;
    float shadow=1.-smoothstep(.0,.011,q.y);
    vec2 realQ=q;
    q.y=mix(q.y,-q.y*1.65,shadow);
    q.x+=shadow*q.y*.36;
    // Both shoes can engage the belt, but their supporting knees are solved
    // from different footfalls. The loaded pelvis carries shoulders and head.
    float walk=phaseAt(direction);
    float stretch=.5+.5*cos(2.*walk);
    float crossing=1.-smoothstep(.01,.46,abs(x));
    float gather=.88*crossing+.12*sin(.47*t);
    float lean=.14*sin(1.1*t+role)+.09+.11*gather;
    vec2 hip=vec2(.019*sin(walk),.496-.047*stretch-.058*weight*(.55+.45*stretch));
    vec2 shoulder=hip+rot(-lean)*vec2(0.,.272);
    vec2 neck=shoulder+rot(-lean)*vec2(.014,.044);
    vec3 coat=mix(vec3(.833,.104,.07),vec3(.183,.224,.47),role);
    vec3 flash=mix(vec3(1.,.638,.19),vec3(.267,.85,.73),role);
    vec3 c=canvas;
    for(int j=0;j<2;j++){
        float z=float(j);
        float a=walk+z*PI;
        float lift=max(0.,sin(a));
        // Cubic swing meets the straight stance with matching belt speed.
        float u=mod(a,TAU)/PI;
        float shoeX=(u>1.)?2.*u-3.:1.-2.*smoothstep(0.,1.,u)+2.*u*(1.-u)*(1.-2.*u);
        vec2 ankle=vec2(.176*shoeX+.015,.041+.16*lift*lift);
        vec2 axis=ankle-hip;
        vec2 knee=(hip+ankle)*.5+normalize(vec2(-axis.y,axis.x))*
                  sqrt(max(.0001,.259*.259-.25*dot(axis,axis)));
        vec2 toe=ankle+rot(-.41*lift)*vec2(.088,-.021);
        float leg=min(stroke(q,hip,knee,.056,.033),stroke(q,knee,ankle,.036,.019));
        leg=min(leg,triangle(q,hip+vec2(-.071,-.025),knee+vec2(-.033,.099),knee+vec2(.024,.015)));
        c=paint(c,mix(ink,ink*1.65,z),leg,w);
        c=paint(c,flash,stroke(q,mix(knee,ankle,.8),mix(knee,ankle,.93),.026,.023),w);
        float shoe=stroke(q,ankle-vec2(.01,.014),toe,.028,.019);
        c=paint(c,ink*.59,shoe,w);
    }
    for(int j=0;j<2;j++){
        float z=float(j),side=z*2.-1.;
        float gift=clamp((.45+.48*lend)*crossing+.13*lend,0.,1.);
        vec2 joint=armPhase(t,direction,z);
        vec2 borrowed=armPhase(t-1.12,-direction,z);
        joint=mix(joint,borrowed,gift);
        joint.x+=.09*side+lend*.26;
        vec2 pivot=shoulder+vec2(.015*side,.0);
        vec2 elbow=pivot+.176*down(joint.x);
        vec2 wrist=elbow+.159*down(joint.x+joint.y);
        vec2 hand=wrist+.075*down(joint.x+joint.y-.38);
        // A dark wrist slip follows the original vocabulary behind the new gesture.
        vec2 old=armPhase(t-.73,direction,z);
        vec2 elbowOld=pivot+.176*down(old.x);
        vec2 ghost=elbowOld+.159*down(old.x+old.y);
        float trace=stroke(q,elbowOld,ghost,.003,.010);
        trace=max(trace,.103-length(q-neck));
        c=mix(c,flash,(.09+.33*after)*cut(trace,w));
        c=paint(c,ink,stroke(q,wrist,hand,.018,.012),w);
        c=paint(c,ink,stroke(q,wrist,wrist+.046*down(joint.x+joint.y+.5),.012,.006),w);
        float sleeve=min(stroke(q,pivot,elbow,.049,.033),stroke(q,elbow,wrist,.037,.024));
        c=paint(c,coat*(.61+.39*z),sleeve,w);
        c=paint(c,flash,stroke(q,mix(elbow,wrist,.82),mix(elbow,wrist,.93),.028,.027),w);
        if(j==0){
            float torso=stroke(q,hip,shoulder,.073,.069);
            vec2 trail=hip+vec2(-.24-.055*sin(t*2.3),-.059+.066*cos(1.91*t));
            float hem=triangle(q,hip+vec2(.072,-.087),trail,shoulder+vec2(-.037,-.01));
            float sideCut=triangle(q,hip+vec2(.07,-.084),hip+vec2(.082,.16),shoulder+vec2(.047,.006));
            c=paint(c,coat,min(hem,min(torso,sideCut)),w);
            c=paint(c,coat*.63,triangle(q,trail,hip+vec2(-.035,.09),hip-vec2(.038,.066)),w);
            c=paint(c,ink,stroke(q,shoulder,neck,.044,.037),w);
            vec2 crown=neck+vec2(.018,.068);
            vec2 face=rot(lean+.13*sin(t*.89))*(q-crown);
            float head=oval(face,vec2(.061,.073));
            head=min(head,triangle(face,vec2(.046,.039),vec2(.08,-.011),vec2(.036,-.019)));
            c=paint(c,ink,head,w);
            c=paint(c,ink,oval(face-vec2(-.014,.031),vec2(.069,.055)),w);
            if(role>.5)c=paint(c,ink,length(face-vec2(-.071,.048))-.038,w);
            c=paint(c,flash,stroke(q,shoulder-vec2(.052,-.014),shoulder+vec2(.05,.027),.019,.012),w);
            // One continuous strip threaded through the moving collar.
            float u=shoulder.x-q.x;
            float flutter=.17*u*sin(21.*u-t*3.+role)+u*(.21+.16*cos(t+role));
            float scarf=max(abs(q.y-shoulder.y-.019-flutter)-.015-.019*u,
                            max(-u,u-.398-.052*after-.041*cos(.7*t)));
            c=paint(c,flash*(.9+.09*cos(u*21.-t*3.)+.035*Highs),scarf,w);
        }
    }
    float surface=mix(1.,.35*exp(-6.*abs(realQ.y))*(1.-smoothstep(.13,.27,abs(realQ.y))),shadow);
    return mix(canvas,c,surface);
}
vec3 belt(vec3 c,vec2 p,float y,float dir){
    vec2 a=vec2(p.x,p.y-y);
    c=mix(c,vec3(.14,.238,.26),mask(a.y-.02));
    float scale=dir>0.?.496:.663;
    float phase=(a.x+dir*(carriage()+.352*scale*phaseAt(-dir)/PI))*14.-a.y*5.;
    float tread=abs(fract(phase)-.5);
    float track=max(abs(a.y+.028)-.048,.473-tread);
    c=mix(c,vec3(.265,.379,.392),mask(track));
    c=mix(c,vec3(.883,.782,.541),mask(abs(a.y+.08)-.005));
    c=mix(c,ink,mask(a.y+.089));
    vec2 chevron=vec2(fract(p.x*3.46)-.5,a.y+.134);
    float arrow=max(abs(abs(chevron.y)-.108*chevron.x*dir)-.006,abs(chevron.y)-.019);
    c=mix(c,vec3(.744,.667,.475),mask(arrow));
    return c;
}
void main(){
    float t=Time;
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    vec3 sky=mix(vec3(.968,.86,.602),vec3(.294,.646,.738),smoothstep(-.21,.53,p.y));
    float sun=length(p-vec2(.39+.12*sin(.126*t),.19));
    sky=mix(sky,vec3(1.,.944,.65),mask(sun-.154));
    float city=floor(p.x*34.+.53*t);
    float top=-.102+.129*paper(vec2(city,3.));
    sky=mix(sky,vec3(.358,.556,.578),mask(p.y-top));
    float light=paper(vec2(city,12.));
    vec2 window=abs(fract(vec2(p.x*34.+.53*t,p.y*59.))-.5);
    float level=mask(p.y-top+.007)*mask(max(window.x-.23,window.y-.1)*.018);
    sky=mix(sky,vec3(.907,.787,.481),light*.74*level);
    float x=p.x-.012*t;
    float bay=abs(fract(x*3.03)-.5);
    sky=mix(sky,vec3(.26,.376,.426),mask(.481-bay));
    sky+=vec3(.053,.058,.052)*(1.-smoothstep(.04,.12,abs(bay-.301)));
    float beam=abs(bay-.109-1.66*(p.y-.296));
    sky=mix(sky,vec3(.219,.351,.396),mask(max(beam-.017,.305-p.y)));
    sky=mix(sky,vec3(.165,.265,.315),mask(abs(p.y-.306)-.009));
    sky=mix(sky,vec3(.251,.35,.36),mask(abs(p.y+.069)-.006));
    float A=carriage();
    vec3 c=belt(sky,p,-.149,1.);
    c=dancer(c,p,-1.,-A,.496,-.149);
    c=belt(c,p,-.31,-1.);
    c=dancer(c,p,1.,A,.663,-.31);
    c+=.042*(paper(floor(uv*Size))-.5)+.012*Bass+.009*Mids;
    color=vec4(clamp(c,0.,1.),1.);
}
