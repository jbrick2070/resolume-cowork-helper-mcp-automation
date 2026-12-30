// name: Inside Style
// params: Stage=0.42857 Part=0 Bend=0.61 Speed=0.42
// memory: half
// steps: 1
uniform sampler2D State;
uniform float Stage,Part,Bend,Speed;
out vec4 fragColor;
vec3 pink=vec3(1.,.22,.49), wine=vec3(.63,.067,.35), cream=vec3(1.,.86,.65);
float trace(float d,float w){return exp2(-abs(d)*w);}
float cut(float d){return 1.-smoothstep(-.001,.003,d);}
vec3 nucleus(vec2 p,float r){
    float z=length(p)/r;
    return cream*(cut(z-1.)*(.59+.3*trace(z-.6,5.))+.46*trace(z-1.,9.))+
           pink*(.47*trace(z,1.2)+.46*cut(z-.33));
}
vec3 grain(vec2 p,float r){
    float a=atan(p.y,p.x), z=length(p)/r;
    float h=flow(p*54.,.03*T);
    float d=z-1.-.025*h;
    float fold=pow(.5+.5*cos(a*3.),14.);
    float shell=trace(d,16.)+.61*trace(d+.12,22.);
    float fleck=trace(fract(a*43./TAU+.29)-.5,5.)*trace(d+.04,9.);
    vec3 c=pink*(.21+.22*h+.16*trace(d+.28,4.))*cut(d)+
           mix(cream,pink,fold)*(.70*shell+.68*fleck)+wine*trace(d,4.);
    vec2 j=vec2(.13*sin(T),.11*cos(1.7*T));
    return c+(.50+.22*Drive)*nucleus(p-r*j,r*.27);
}
vec3 papillae(vec2 p,float height){
    float id=floor(p.x*10.+.5);
    vec2 q=vec2(p.x-id/10.,max(0.,p.y-height+.033+.041*hash2(vec2(id,6)).x));
    float d=length(q)-.047;
    float spark=trace(q.x+.018+.008*sin(29.*p.y-T),131.);
    return (pink*((.48+.22*Drive)*trace(d,183.)+.23*cut(d))+cream*(.34+.51*Drive)*spark*cut(d)+
            wine*trace(d,40.))*smoothstep(-.50,-.26,p.y);
}
vec3 ovule(vec2 p,int k){
    vec2 q=p-vec2(k==5?.485:k==6?.25:0.,0.);
    vec2 size=k==5?vec2(.275,.209):k==6?vec2(.41,.33):vec2(.54,.39);
    q/=size;
    float r=length(q), a=atan(q.y,q.x);
    float gap=smoothstep(.052,.127,abs(q.y)+max(0.,q.x));
    float cuticle=trace(r-1.,38.)+.46*trace(r-.87,46.);
    float rows=trace(fract(a*42./TAU+.10*sin(r*4.))-.5,8.);
    float inner=length((q+vec2(.041,0.))*vec2(1.12,1.35));
    vec3 c=gap*(pink*(.78*cuticle+.43*trace(r-.935,12.)*(.48+rows))+
                cream*.28*trace(r-.96,19.));
    c+=wine*.25*cut(r-1.)+cream*.43*trace(inner-.748,38.);
    // Egg apparatus at the micropylar end, large central cell behind it.
    vec2 egg=(q+vec2(.462,0.))*vec2(1.,.82);
    float cell=length((q-vec2(.155,0.))*vec2(.92,1.));
    c+=pink*(.66*trace(length(egg)-.216,46.)+.43*trace(cell-.427,32.));
    float t=.03*sin(1.7*T);
    c+=nucleus(egg-vec2(t,0.),k==7?.107:.074);
    c+=nucleus(q-vec2(.155,t),k==7?.154:.097);
    if(k==7)c+=cream*(.4+.27*Drive)*(trace(length(egg)-.154-t,47.)+trace(cell-.196+t,37.));
    return c;
}
void main(){
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    int k=int(round(Stage*7.));
    vec4 m=texture(State,uv);
    float start=k==2?-.481:k==3?-.60:-.93;
    float stop=k==2?.29:k==5?.208:k==6?-.061:k==7?-.40:.91;
    float tip=mix(start,stop,clamp(m.a-2.*float(k),0.,1.));   // alpha: the tip, and twice the stage it was laid in
    if(p.x>tip)m.rgb=texture(State,vec2((tip-.008)*Size.y/Size.x+.5,uv.y)).rgb; // ahead of the tip: the glow of its round end
    float x=p.x, z=sqrt(m.r*m.r+pow(max(0.,x-tip+m.b),2.))/max(.0001,m.b);
    float activeWall=smoothstep(.002,.01,m.b);
    if(k<2||int(floor(m.a*.5))!=k)activeWall=0.;   // no tube yet, or still the wall of another stage
    // The tube leaves the grain at its wall, not in the middle of its nucleus.
    if(k==2||k==3)activeWall*=smoothstep(-.02,.02,x-start-(k==2?.17:.075));
    vec3 c=vec3(0);
    if(Part<.5){
        if(k<2)c=papillae(p,k==0?-.06:-.13);
        if(k==2)c+=papillae(vec2(p.y,-p.x),.295);
        float pulse=trace(fract((x-.18*T)*4.+.16*z)-.5,6.);
        c+=activeWall*(pink*(trace(z-1.,6.)+.45*cut(z-1.))+
           cream*(.26+.22*Drive)*trace(z-.82,7.)+
           wine*(.56*trace(z-1.,1.3)+.48*pulse*cut(z-1.)));
        c+=activeWall*cream*.44*trace(T-m.g,6.)*cut(z-1.);
        if(k>=5)c+=ovule(p,k)*.54;
    }else{
        if(k==0)c=grain(p-vec2(.0,.104+.012*sin(T)),.161);
        if(k==1){
            for(int i=-1;i<=1;i++){
                float r=.155+.026*Drive+.007*sin(T+float(i));
                c+=grain(p-vec2(.445*float(i),r-.131),r);
            }
        }
        if(k==2)c=grain(p+vec2(.481,0.),.193);
        if(k==3)for(int i=-1;i<=1;i++)c+=grain(p-vec2(-.60,float(i)*.224),.091);
        if(k>=5)c+=ovule(p,k);
        // The light moving through the shank marks cytoplasmic streaming.
        float v=fract((x-.205*T)*7.+.083*sin(33.*m.x));
        float bead=trace(v-.5,13.)*trace(z-.44,7.);
        c+=activeWall*(cream*bead*(.84+.45*Drive)+pink*.64*trace(z-.56,6.))*cut(z-1.);
        if(k==4||k==5||k==6){
            float pairX=tip-(k==4?.41:k==5?.23:.047)+.033*sin(T);
            if(k==6)pairX=.023+.018*sin(T*.62);
            vec2 b=vec2(x-pairX,k==6?p.y:m.x);
            if(k==6)c+=cream*.33*trace(p.y,81.)*trace(x,9.);
            c+=(k==6?1.:activeWall)*(nucleus(b+vec2(k==6?.031:.064,.006),k==4?.032:.018)
                  +nucleus(b-vec2(.037,.004),k==4?.032:.018));
        }
    }
    fragColor=opaque(c);
}