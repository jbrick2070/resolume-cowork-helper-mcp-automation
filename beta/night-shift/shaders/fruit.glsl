// name: Thorn Apple
// params: Cut=0.144 Growth=0.66 Dry=0.26 Split=0 Turn=0.5 Speed=0.31
// memory: off
uniform float Cut,Growth,Dry,Split,Turn,Speed;
out vec4 fragColor;

float rim(float d,float k){return exp2(-k*abs(d));}
float edge(float d){return 1.-smoothstep(-.003,.004,d);}
vec3 lime=vec3(.69,.89,.15),straw=vec3(1.,.87,.38),cream=vec3(1.,1.,.78);
// Vertical sections of a stalked capsule and transverse sections from
// the apex. The four sides separate along seams when the wall is dry.
vec3 capsule(vec2 p,bool axial,bool section,float open){
    vec2 size=axial?vec2(.33):vec2(.265,.357);
    float lift=smoothstep(-.36,.38,p.y);
    float sep=open*lift*lift*.42;
    float visible=axial?min(abs(p.x),abs(p.y))-.093*open:abs(p.x)-sep;
    if(open>.01 && visible<0.)return vec3(0);
    if(!axial)p.x-=sign(p.x)*sep;
    else p-=sign(p)*.093*open;
    vec2 q=p/size;
    if(!axial)q.x*=1.+.22*q.y+.15*q.y*q.y;
    float a=atan(q.y,q.x);
    float r=length(q);
    float R=axial?1.-.056*cos(4.*a):1.;
    float d=r-R;
    float keep=axial?smoothstep(.0,.012,min(abs(q.x),abs(q.y))):smoothstep(.0,.014,abs(q.x));
    if(open<.01)keep=1.;
    // Needles taper along the outward radius. Two ranks of different lengths.
    float spikes=0.;
    for(int i=0;i<2;i++){
        float n=i==0?37.:29.;
        float b=a*n/TAU+.25*float(i);
        vec2 h=hash2(vec2(floor(b),i));
        float height=(.064+.27*h.x)*(i==0?1.:.63);
        float w=(.43+.16*h.y)*(1.-max(0.,d)/height);
        float dist=max(abs(fract(b)-.5)-w,max((-.021-d)*9.,(d-height)*11.));
        spikes=max(spikes,edge(dist)*(.63+.34*rim(dist,8.))+.22*rim(dist,11.));
    }
    float seam=axial?min(abs(q.x),abs(q.y)):abs(q.x);
    float stripe=rim(seam,46.);
    float h=flow(16.*q,.01*T);
    float light=.49-.26*q.x+.15*q.y+.15*h+.06*sin(8.*q.x+.31*T);
    vec3 tint=mix(lime,straw,Dry);
    vec3 skin=tint*(light+.2*stripe+.16*rim(d,13.));
    // Foreshortened spine bases on the near face.
    vec2 f=vec2(a*5.4,r*6.);
    f.x+=floor(f.y)*.51;
    vec2 cell=fract(f)-.5;
    float tip=abs(cell.x)*max(.35,r)+.27*cell.y-.079;
    float barb=edge(max(tip,max(-.28-cell.y,cell.y-.37)))*smoothstep(.1,.91,r);
    skin+=cream*(barb*(.19+.22*Drive)+.15*rim(fract(f.y)-.2,12.));
    if(section){
        float wall=rim(d+.13,39.);
        skin=tint*(.108+.13*h+.69*wall+.52*stripe+.41*rim(seam-.067,65.));
        skin+=cream*.38*rim(r-.16,26.);
    }
    return keep*(skin*edge(d)+tint*spikes+cream*.74*rim(d,77.)+.13*lime*rim(d,8.));
}
vec3 stem(vec2 p){
    float y=p.y+.345;
    float x=abs(p.x-.013*sin(17.*y));
    float d=max(y,x-.024+.017*y);
    float lip=abs(y+.014-.022*cos(79.*p.x)-.23*x);
    return lime*(edge(d)*(.52+.21*sin(114.*x))+.47*rim(d,181.))+
            straw*rim(lip,119.)*(1.-smoothstep(.09,.16,x));
}
void main(){
    int k=int(round(Cut*7.));
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    p=rot((Turn-.5)*TAU+.036*sin(T*.77))*p/(.57+.48*Growth+.038*Drive);
    bool axial=k==2||k==5;
    bool section=k==2||k==3||k==5||k==6||k==7;
    vec3 c=vec3(0);
    float s=Split*(.91+.08*sin(.68*T)+.18*Drive);
    if(k==0){
        p.y+=.23;
        vec2 v=vec2(abs(p.x),p.y);
        float w=.047+(v.y-.246)*.25;
        float curl1=v.x-w+.04*sin(26.*v.y+T*.53);
        float pleat=rim(fract(curl1*24.)-.5,13.);
        c+=smoothstep(.27,.38,v.y)*(1.-smoothstep(.66,.87,v.y))*
             (cream*(.34+.46*pleat)*edge(curl1)+straw*rim(curl1,91.));
    }
    if(k==7)p=vec2(p.x,-p.y+.45);
    c+=capsule(p,axial,section,s);
    if(!axial&&k!=7)c+=stem(p);
    if(k==4)c*=.36+.64*smoothstep(.235,.345,length(p));
    fragColor=opaque(c);
}