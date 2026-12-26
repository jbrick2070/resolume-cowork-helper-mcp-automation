#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

const float PI=3.14159265, TAU=6.2831853;
float aa,low,mid,high;
float sat(float x){return clamp(x,0.,1.);}
float sq(float x){return x*x;}
float ink(float d){return 1.-smoothstep(-aa,aa,d);}
float hash(vec2 p){
    vec3 k=fract(p.xyx*vec3(.22191,.34972,.65971));
    k+=dot(k,k.yzx+33.917);
    return fract((k.x+k.z)*k.y);
}
float field(vec2 p){
    vec2 a=floor(p),b=fract(p);
    b=b*b*(3.-2.*b);
    return mix(mix(hash(a),hash(a+vec2(1,0)),b.x),
             mix(hash(a+vec2(0,1)),hash(a+1.),b.x),b.y);
}
float readBand(int pitch, int ago) {
    int now=int(SoundNow<1.?floor(fract(SoundNow)*64.):mod(floor(SoundNow),64.));
    float s=0.;
    for(int k=0;k<8;k++)
        s+=texelFetch(Sound,ivec2((now+128-k-ago)%64,pitch),0).r;
    return sat(s*.125);
}
float box(vec2 z,vec2 b){
    vec2 q=abs(z)-b;
    return length(max(q,0.))+min(max(q.x,q.y),0.);
}
float rod(vec2 p,vec2 a,vec2 b){
    vec2 u=b-a;
    return length(p-a-u*sat(dot(p-a,u)/max(.0000001,dot(u,u))));
}

// SPIN. Four proofs on the same press.
// A rising or falling roller exchanges each letter for a motion with its initial.
// Methods 4 Shapes and curves, 7 Cells.
const vec3 coal=vec3(.052,.048,.077), paper=vec3(.994,.917,.732);
const vec3 scarlet=vec3(.925,.229,.123), blue=vec3(.084,.298,.66);
const vec3 yellow=vec3(1.,.662,.071), jade=vec3(.04,.645,.546);
mat2 spin(float a){float c=cos(a),s=sin(a);return mat2(c,-s,s,c);}
float line(float x){return abs(fract(x+.5)-.5);}
float dots(vec2 p, float stepSize,float weight){
    vec2 q=spin(.35)*p;
    return ink((length(fract(q/stepSize)-.5)-weight)*stepSize);
}
float bowl(vec2 p){
    vec2 a=(p-vec2(-.01,.244))*vec2(.93,1.);
    return max(abs(length(a)-.244)-.101,min(a.x-.023,-a.y+.053));
}
float glyph(vec2 p,int n){
    // Cut type. Distances also expose the outline and the heavy offset key plate.
    if(n==0){
        return min(bowl(p),bowl(-p));
    }
    if(n==1){
        vec2 z=p-vec2(.047,.209);
        float roundEnd=max(abs(length(z)-.267)-.104,-z.x);
        float spine=box(p-vec2(-.255,0.),vec2(.11,.58));
        float bar=box(vec2(z.x+.15,abs(z.y)-.267),vec2(.16,.104));
        return min(spine,min(roundEnd,bar));
    }
    if(n==2){
        return min(box(p,vec2(.126,.526)),box(vec2(p.x,abs(p.y)-.476),vec2(.326,.104)));
    }
    vec2 m=vec2(abs(p.x)-.278,p.y);
    float diagonal=abs(dot(p,normalize(vec2(.92,.47))))-.097;
    return min(box(m,vec2(.097,.58)),max(diagonal,abs(p.y)-.58));
}
// Hand-cut disks. One of four constructions is used at any point.
vec3 disk(vec2 p,int n,vec3 inkB,float level){
    float t=Time, r=length(p), a=atan(p.y,p.x+1.e-6);
    vec3 c=coal;
    if(n==0){
        // A spiral unwinds from a metal centre.
        float f=a/TAU+3.24*r+.245*t-.146*level;
        float d=line(f)*.287;
        c=mix(c,paper,ink(d-.064-.009*level));
        c=mix(c,inkB,ink((line(f+.38)-.046)*.287));
        c=mix(c,coal,ink(r-.144));
        c=mix(c,inkB,ink(r-.106));
    }else if(n==1){
        // A paper pinwheel with four creased vanes.
        vec2 q=spin(-.927*t-.165*level)*p;
        float sector=floor(atan(q.y,q.x+1.e-6)*4./TAU);
        vec2 u=spin(sector*TAU/4.)*q;
        float fold=u.y-u.x*.77+.055*r*r;
        c=mix(inkB,paper,ink(fold));
        c=mix(c,coal,ink(u.y-.106*u.x));
        c=mix(c,coal,.38*dots(p,.022,.34)*ink(-fold));
        c=mix(c,coal,ink(u.x+.5*u.y-.02));
        c=mix(c,coal,ink(r-.117));
        c=mix(c,paper,ink(r-.086));
    }else if(n==2){
        // Six sliding blades track the aperture of a camera iris.
        float b=.265+.108*sin(1.93*t)+.078*level;
        float f=(a+.41*t+.111*level)*6./TAU;
        float edge=fract(f)-.5;
        float hole=r*cos(edge*TAU/6.)-b;
        float lobe=fract(f-.65*hole+.016)-.5;
        c=mix(paper,inkB,ink(lobe));
        c=mix(c,coal,ink((abs(lobe)-.048)*r));
        c=mix(c,coal,ink(hole));
        c=mix(c,inkB,ink(r-.080-.018*level));
        c=mix(c,paper,ink(length(p-vec2(.026,.041))-.036));
    }else{
        // A nutating gyroscope, two gimbals on different axes and a striped bob.
        float tilt=.82*sin(.98*t)+.115*level;
        vec2 q=spin(tilt)*p, u=spin(-.4-.36*sin(t*.76))*q;
        float outer=abs(length(u*vec2(1.,1.92+.49*sin(t*1.36)))-.816);
        float inner=abs(length(q*vec2(1.72+.31*cos(t*1.67),1.))-.68);
        float shaft=box(q,vec2(.027,.89));
        c=mix(c,paper,ink(min(outer-.046,shaft)));
        c=mix(c,inkB,ink(inner-.05));
        c=mix(c,coal,ink(r-.41));
        c=mix(c,paper,ink(r-.374));
        c=mix(c,inkB,ink(line(4.8*q.y+sq(q.x)*2.9+.48*sin(t))*.202-.041)*ink(r-.372));
        c=mix(c,paper,ink(outer-.046)*ink(-u.y));
        c=mix(c,inkB,ink(inner-.05)*ink(q.x));
        return c;
    }
    return mix(c,coal,ink(r-.046));
}
vec3 proof(vec2 p,int i,vec3 base,float age,float s){
    float r=length(p),a=atan(p.y,p.x+1.e-6);
    vec3 c=mix(base,paper,.036+.057*p.y+.115*(s-.24));
    // Coarse dots and interrupted, etched circles survive both impressions.
    float dotWeight=clamp(.245-.23*p.x-.20*p.y+.026*high+.03*s,.06,.49);
    c=mix(c,coal,.63*dots(p,.03,dotWeight)*smoothstep(.26,.62,r));
    float groove=ink(line(r*21.)/21.-.0021)*ink(.38-r)*ink(r-.67);
    c=mix(c,paper,groove*.42);
    float needle=a-.24*Time-float(i)*1.52-.32*s-.11*mid;
    c=mix(c,paper,ink(line(needle/TAU)*r*TAU-.006)*ink(r-.659));
    c=mix(c,paper,ink(length(p-.623*vec2(cos(a-needle),sin(a-needle)))-.021));
    // Roller succession. The top of the next impression first appears at the feed edge.
    float y=1.-2.*age;
    float turn=ink(y-p.y);
    if(turn<1.){
        vec2 q=p-vec2(-.014,.022-.004*low-.004*s);
        float d=glyph(q,i);
        c=mix(c,coal,ink(min(glyph(q-vec2(.036+.003*mid+.005*s,-.049),i),d)-.027));
        c=mix(c,paper,ink(d));
    }
    if(turn>0.){
        vec2 q=p*vec2(1.,.87);
        float b=.405+.005*s+.002*low;
        float k=length(q);
        float flutes=ink(abs(k-.467)-.014)*ink(line(a/TAU*54.)-.114);
        vec3 plate=mix(c,paper,flutes);
        plate=mix(plate,coal,ink(k-b-.031));
        plate=mix(plate,paper,ink(abs(k-b-.004)-.009));
        if(k<b){
            // Compensate the print scale of all wheel contours.
            aa/=b;
            vec3 wheel=disk(q/b,i,base,s);
            aa*=b;
            plate=mix(plate,wheel,ink(k-b+.011));
        }
        c=mix(c,plate,turn);
    }
    float dy=p.y-y;
    c=mix(c,coal,.42*ink(-dy)*exp2(-abs(dy)*29.));
    c=mix(c,coal,ink(abs(dy)-.041));
    c=mix(c,paper,ink(abs(dy+.016)-.005));
    c=mix(c,base,ink(abs(dy-.011)-.016));
    return c;
}
void main(){
    float aspect=Size.x/Size.y;
    vec2 p=(uv-.5)*vec2(4.,4./aspect);
    aa=3.38/Size.x;
    low=sat(Bass); mid=sat(Mids); high=sat(Highs);
    int i=clamp(int(floor(p.x+2.)),0,3);
    float id=float(i);
    vec2 z=vec2(p.x+1.5-id,p.y);
    float s=readBand(3+7*i,9*i);
    float age=smoothstep(1.+id*1.87,2.2+id*1.87,mod(Time,18.))
             -smoothstep(10.+id*1.87,11.2+id*1.87,mod(Time,18.));
    vec3 base=i==0?scarlet:(i==1?blue:(i==2?yellow:jade));
    vec3 c=coal;
    float h=abs(p.y);
    // Roll guides and a moving perforated register above and below the plates.
    float offset=sign(p.y)*.24*Time;
    float xx=fract((p.x+offset)*6.)-.5;
    c=mix(c,paper,ink(abs(h-.996)-.149));
    c=mix(c,coal,ink(abs(h-.928)-.059));
    c=mix(c,base,ink(abs(h-.928)-.042));
    float ticks=ink((abs(xx)-.144)/6.)*ink(abs(h-.928)-.042);
    c=mix(c,coal,ticks);
    float prog=ink(box(vec2(z.x,h-.928),vec2(.5,.042)))*ink(z.x+.5-age);
    c=mix(c,paper,prog);
    float teeth=ink(box(vec2(xx/6.,h-1.059),vec2(.043,.03))-.01);
    c=mix(c,coal,teeth);
    float edge=box(z,vec2(.47,.78))-.019;
    if(edge<aa){
        vec3 block=proof(z,i,base,age,s);
        // Paired impression marks and knurled pivots anchored in the stock.
        vec2 q=abs(z)-vec2(.416,.726);
        float hole=length(q);
        block=mix(block,coal,ink(hole-.034));
        block=mix(block,paper,ink(hole-.018));
        block=mix(block,coal,ink(box(q,vec2(.014,.004))));
        block=mix(block,coal,ink(abs(h-.726)-.004)*ink(abs(z.x)-.341));
        c=mix(c,block,ink(edge));
    }
    // Whiskers of unprinted stock and laminated pigment.
    float tooth=hash(floor(uv*Size));
    float chips=field(p*147.3);
    c+=.100*(tooth-.5)+.083*(chips-.5);
    c=mix(c,paper,.57*smoothstep(.88,1.,chips)*smoothstep(.6,.88,tooth));
    color=vec4(clamp(c,0.,1.),1.);
}
