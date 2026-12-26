#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

int head(){return int(SoundNow<1. ? floor(64.*fract(SoundNow)) : mod(floor(SoundNow),64.));}
float tap(int row, int age) {
    return clamp(texelFetch(Sound,ivec2((head()-age+128)%64,row),0).r,0.,1.);
}
float band(int row,int age) {
    float sum=0.;
    for(int i=0;i<8;i++) sum+=tap(row,age+i);
    return sum*.125;
}
const float TAU=6.283185307;
float sat(float x){return clamp(x,0.,1.);}
float sq(float x){return x*x;}
float bell(float x,float w){return exp2(-sq(x/w));}
float hair(float x,float w){return exp2(-abs(x)/w);}
float hash(vec2 a){
    vec3 z=fract(a.xyy*vec3(.11657,.31729,.27571));
    z+=dot(z,z.yzx+21.37);
    return fract((z.y+z.z)*z.x);
}

// HOLD THE ECHO   |   voltage animation   |   4 Shapes and curves + 5 Bend the space
// Every exposure reads an older piece of the sound. The original is cut from
// one set of radii and crossbars. The title's outline survives the colour key.
float box(vec2 p,vec2 b,float r){
    vec2 u=abs(p)-b+r;
    return length(max(u,0.))+min(max(u.x,u.y),0.)-r;
}
float echo(vec2 p){
    int slot=int(clamp(floor((p.x+0.736)/.368),0.,3.));
    p.x-=.368*(float(slot)-1.5);
    if(slot==0){
        float e=box(p,vec2(.160,.196),.052);
        return max(e,-box(vec2(p.x-.068,abs(p.y)-.065),vec2(.128,.0205),.009));
    }
    if(slot==2){
        float h=min(box(vec2(abs(p.x)-.105,p.y),vec2(.055,.196),.013),
                    box(p,vec2(.13,.050),.009));
        return h;
    }
    float ring=abs(box(p,vec2(.111,.144),.080))-.054;
    if(slot==1)ring=max(ring,-box(p-vec2(.117,0.),vec2(.098,.052),.010));
    return ring;
}
// Five gel wheels, hot at their leading edge. A keyed contour travels
// independently of the body of the image.
vec3 gels(float x) {
    vec3 a=mix(vec3(1.,.36,.016),vec3(.83,.023,.16),smoothstep(0.,.27,x));
    vec3 b=mix(vec3(.64,.035,.76),vec3(.08,.28,1.),smoothstep(.43,.73,x));
    return mix(mix(a,b,smoothstep(.27,.43,x)),vec3(.038,1.,.92),smoothstep(.72,.98,x));
}
void main(){
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    float t=Time;
    float px=1./max(1.,Size.y);
    float base=.78*min(1.,Size.x/Size.y/1.44);
    float low=.6*band(2,0)+.4*Bass,mid=.65*band(14,3)+.35*Mids;
    float air=.76*band(26,2)+.24*Highs;
    vec3 col=vec3(.021,.009,.052)+vec3(.054,.022,.052)*bell(p.y,.30);
    
    // Split the trail either side of the original. The leader comes through last.
    for(int i=20;i>=0;--i){
        float side=(i%2==0)?1.:-1.;
        float age=ceil(float(i)*.5)/10.;
        float s=age*side;
        int key=2+int(27.*age), offset=int(55.*age);
        float samplePitch=(tap(key,offset)+tap(key,offset+2)+tap(key,offset+5))/3.;
        float clock=t*.79-age*2.7;
        float fold=sin(.57*clock+1.8*s);
        float x0=.19*sin(t*.49-.7)+s*(.35+.35*sin(clock))+.10*s*samplePitch;
        float y0=.084*sin(t*.82)+s*(.51+.106*cos(clock+.9*s)+.061*low);
        float k=base*(1.+.065*cos(clock)+.047*low-age*(.34+.135*fold));
        vec2 q=(p-vec2(x0,y0))/k;
        float bend=sin(3.7*q.x+clock*1.12+1.4*s);
        q.y-=(.035+.011*mid+age*(.21+.095*samplePitch))*bend;
        q.y+=q.x*(.063*sin(clock)-s*(.37+.32*fold));
        q.x-=q.y*(.20+.47*s+.048*low);
        q.y/=1.-.51*age*sq(sin(q.x*2.+clock+s));
        float d=echo(q)*k;
        float aa=max(px,.00085);
        float solid=1.-smoothstep(-aa,aa,d);
        float r=bell(d,.0038+.008*age);
        float g=hair(d,.017+.006*air);
        if(i>0){
            float dye=clamp(age+.08*sin(t+s*7.)+.046*samplePitch,0.,1.);
            if(side<0.)dye=1.-dye;
            vec3 ink=gels(dye);
            float leader=bell(age-.60-.32*sin(clock*1.4+side),.097);
            col=mix(col,ink*(.20+.23*age+.22*leader),solid*.80);
            col+=ink*(.29*r+.19*g+(.26+.24*air)*r*leader);
        }else{
            // Hard keyline with a second warm inner pass like a silk-screen misregister.
            col+=vec3(1.,.30,.10)*(.54*g+.12*hair(d,.044));
            col=mix(col,vec3(.026,.007,.053),1.-smoothstep(.014,.014+aa*1.6,d));
            vec3 paper=mix(vec3(1.,.54,.126),vec3(1.,.968,.738),
                           smoothstep(-.14,.14,q.y+.048*sin(8.*q.x+clock)));
            paper+=vec3(.0,.14,.28)*bell(d+.008,.003);
            paper+=vec3(.0,.21,.28)*bell(q.x-.62*sin(.71*t)-q.y*.38,.09);
            col=mix(col,paper,solid);
        }
    }
    col*=.972+.028*sin(uv.y*TAU*306.)*sat(Size.y/670.);
    col*=1.-.29*dot(p,p);
    col+=.023*(hash(floor(uv*Size))-.5);
    color=vec4(clamp(col,0.,1.),1.);
}
