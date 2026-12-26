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
    // Convolve two temporal windows before moving high-contrast boundaries.
    // The 12 and 16 column means overlap in four-column groups.
    float a=clamp(age*.72,0.,39.);
    return (hist(row,a)+2.*hist(row,a+4.)+3.*hist(row,a+8.)
        +3.*hist(row,a+12.)+2.*hist(row,a+16.)+hist(row,a+20.))/12.;
}
float sat(float x){return clamp(x,0.,1.);}
const float PI=3.14159265, TAU=6.28318531;
// Counter-clockwise, column vectors.
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,s,-s,c);}
float mask(float d){float w=.85/Size.y;return 1.-smoothstep(-w,w,d);}

// Title: Intermission in Perpetuity
// Cue: Follow the line of folding seats into the screen and back. Hold a bass note to draw the curtains, then let go while the highest rows are still moving.
// Still: 6.4
float freckle(vec2 p){
    vec3 x=fract(vec3(p.yxy)*vec3(.1031,.11369,.1327));
    x+=dot(x,x.yzx+29.29);
    return fract((x.x+x.y)*x.z);
}
float cover(float d,float a){return 1.-smoothstep(-a,a,d);}
float block(vec2 p,vec2 s,float r){
    vec2 d=abs(p)-s+r;
    return length(max(d,0.))+min(0.,max(d.x,d.y))-r;
}
const vec3 ruby=vec3(.546,.043,.088);
const vec3 ink=vec3(.065,.025,.052);
const vec3 gilt=vec3(1.,.664,.278);
const vec3 hot=vec3(1.,.867,.548);
vec3 timber(vec3 c,vec3 brush,float d,float aa){
    return mix(c,brush,cover(d,aa));
}
float crest(float x){return .382-.087*x*x;}
float port(vec2 p){
    return max(max(abs(p.x)-.53,p.y-crest(p.x)),-.197-p.y);
}
// Chair backs face the camera at one depth. At the next, the padded seats
// and the aisle face the camera. Rows closer to the lens occlude earlier rows.
vec3 rankSeats(vec3 bg,vec2 p,float i,float t,float reverse,float bass,float aa,float depth){
    float z=pow(1.244,i);
    float span=.041*z;
    float line=-.174-.045*(z-1.)-.010*i-.045*p.x*p.x;
    float fall=env(8+int(i)*2,4.+i*4.+depth*3.);
    float sheen=env(24+int(i),24.+3.4*i);
    float aisle=.045+.022*z;
    vec2 v=vec2((abs(p.x)-aisle)/span,(p.y-line)/span);
    float id=floor(v.x);
    float n=freckle(vec2(id,i));
    float clock=.43*t-1.04*i+.387*id+.72*sin(t*.211+depth);
    float occupancy=smoothstep(.03,.99,.46+.4*cos(clock)+.31*fall-.18*bass);
    float pitch=.21*sin(.39*t-1.12*i)+.14*fall;
    v.x=fract(v.x)-.5;
    v.y+=.088*sin(.42*id+depth+pitch);
    float w=aa/span;
    float folded=.35+.64*occupancy;
    vec2 u=v-vec2(.04*pitch,folded*.47-.4);
    vec2 extent=vec2(.453,.57*folded);
    float chair=block(u,extent,min(.157,.47*folded));
    float piping=abs(chair+.049)-.011;
    float nap=clamp(.49+.31*occupancy+.21*v.y+.085*n-.18*abs(v.x),.12,1.);
    vec3 velvet=mix(ruby,vec3(.225,.096,.242),reverse)*nap;
    velvet+=vec3(.039,.006,.021)*cos(28.*u.x)*smoothstep(.28,.32,abs(u.x));
    velvet*=.72+.34*smoothstep(-.16,.27,u.y);

    vec3 c=bg;
    if(id>=0.){
        c=timber(c,ink,chair-.035,w);
        c=timber(c,velvet,chair,w);
        c=timber(c,mix(vec3(.926,.32,.16),gilt,reverse)*(.37+.39*sheen+.23*fall),piping,w);
        float hinge=length(vec2(abs(v.x)-.427,v.y+.17))-.051;
        c=timber(c,gilt*(.24+.65*sheen),hinge,w);
        vec2 d=v-vec2(0.,folded*.92-.58);
        float tag=block(d,vec2(.082,.025),.01);
        c=timber(c,mix(vec3(.35,.113,.066),hot,.34*sheen),tag,w);
        if(reverse>.5){
            float cushion=block(v-vec2(0.,-.25),vec2(.36,.11+.052*occupancy),.064);
            c=timber(c,mix(ruby,ink,.32)*(.68+.42*occupancy),cushion,w);
        }
    }
    float pin=length(vec2((abs(p.x)-aisle)/span+.087,v.y+.22));
    c+=gilt*exp(-14.*pin)*(.86+.93*sheen);
    return c;
}
vec3 auditorium(vec2 p,float t,float back,float aa,float bass,float depth,float portD){
    vec3 c=ink;
    float x=abs(p.x);
    float z=crest(p.x)-p.y;
    // Canted box fronts extend from each side of the proscenium.
    float blockY=(p.y-.218*(x-.59));
    vec2 balcony=vec2(x-.589,fract((blockY+.031)*4.91)-.5);
    float s=(x-.565);
    float chamber=sin(18.*s)+.53*cos(63.*s);
    c+=vec3(.132,.035,.034)*(.71+.23*chamber);
    float grate=sin(92.*s+1.34*balcony.y);
    vec3 wood=mix(vec3(.22,.055,.066),vec3(.794,.305,.113),.46+.33*grate);
    c=timber(c,wood,max((abs(balcony.y+.245)-.201)*.2,-s),aa);
    vec2 petal=vec2(fract(s*13.)-.5,balcony.y+.26);
    float medallion=abs(abs(petal.x)*.022+abs(petal.y)*.081-.0094)-.0014;
    c=timber(c,gilt*.92,max(-s,medallion),aa);
    float rim=abs(abs(balcony.y+.245)-.201)*.2-.003;
    c=timber(c,gilt*.72,max(rim,-s),aa);
    vec2 lamp=vec2((fract(s*13.)-.5)/13.,(balcony.y-.135)*.201);
    float gas=length(lamp);
    c+=gilt*exp(-92.*gas)*(.71+.16*chamber);
    c=timber(c,hot,max(gas-.006,-s),aa);
    // Scalloped canopy and a pair of brass rails.
    float f=fract(3.9*x+.5)-.5;
    float hem=z+.041+.086*f*f;
    float pile=.49+.28*cos(91.*x+12.*z)+.19*cos(38.*x+8.*z);
    c=timber(c,ruby*pile,hem,aa);
    c=timber(c,gilt*.78,abs(hem)-.0035,aa);
    float frame=portD;
    c=timber(c,vec3(.33,.073,.038),frame-.047,aa);
    float rail=min(abs(frame-.043)-.003,abs(frame-.008)-.002);
    c=timber(c,gilt*(.71+.17*cos(74.*frame)),rail,aa);
    float edge=abs(frame-.024);
    float string=fract(((x>.51&&p.y<.366&&p.y>-.2)?p.y:x)*28.+.5)-.5;
    float bulb=length(vec2(string/28.,edge));
    float chase=.32+.47*dot(.5+.5*cos(.86*t+7.*x+3.*p.y),.5+.5*cos(.86*t+7.*x+3.*p.y));
    c+=gilt*exp(-101.*bulb)*chase;
    c=timber(c,hot*min(1.,chase+.41),bulb-.0053,aa);
    // Stage apron catches the house lights.
    c=timber(c,vec3(.142,.043,.039)+.04*cos(p.x*136.),p.y+.197,aa);
    float stair=fract(5.09*log(max(.01,.14-p.y))+.4);
    c+=gilt*.24*cover(max(abs(stair-.49)-.04,p.y+.19),aa);
    return c;
}
void main(){
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    float bass=(env(1,0.)+env(2,9.)+env(3,17.)+env(4,25.))*.25;
    float room=.5+.5*sin(.217*Time);
    p*=1.-.048*room;
    p.x-=.038*sin(.166*Time);
    float w=1./Size.y;
    vec3 outputLight=vec3(0.);
    float left=1.;
    for(int n=0;n<6;n++){
        float j=float(n);
        float reverse=mod(j,2.);
        float t=Time-1.97*j;
        float d=port(p);
        vec3 layer=auditorium(p,t,reverse,w,bass,j,d);
        float x=abs(p.x);
        float mid=env(11+2*n,3.+9.*j);
        float key=env(22+n,17.+6.*j);
        float part=.447-.23*bass-.081*cos(.427*t+j*1.36)-.051*mid;
        part-=.062*dot(abs(3.1*p.y-.096),abs(3.1*p.y-.096));
        part=clamp(part,.08,.507);
        float travel=abs(p.x)-part;
        float hem=.328-.12*dot(sat(x/.55),sat(x/.55))-.035*cos(.37*t);
        float drape=min(-travel,hem-p.y);
        // Folds slide slowly against a moving hem.
        float fold=abs(p.x)-part*.31-.018*sin(.42*t);
        float silk=cos(84.*fold+2.2*p.y+.2*cos(15.*fold));
        vec3 velvet=mix(ruby,vec3(.243,.04,.112),reverse)*(.76+.49*silk+.13*cos(38.*fold));
        velvet+=vec3(.157,.051,.032)*pow(max(.0,silk),7.)*(.87+.21*key);
        velvet*=.64+.33*sat(p.y+.41)+.17*mid;
        velvet=mix(velvet,gilt*.72,cover(abs(drape+.012)-.0027,w));
        float screen=cover(d,w);
        layer=mix(layer,velvet,screen);
        float thru=screen*cover(-drape,w);
        // The moving rank takes away part of the return image before the next projection.
        if(p.y<-.086){
            vec3 seats=vec3(.041,.019,.039);
            float line=1.12*abs(p.x)+.249*p.y-.031;
            seats+=vec3(.056,.009,.035)*cover(line,w);
            seats+=gilt*.28*cover(abs(line)-.0018,w);
            float steps=5.5*log(max(.01,-p.y-.083));
            float stair=cover(abs(fract(steps)-.5)-.033,.046)*cover(line,w);
            seats+=gilt*.07*stair;
            for(int i=0;i<8;i++)seats=rankSeats(seats,p,float(i),t,reverse,bass,w,j);
            float edge=-.147-.033*p.x*p.x+.005*cos(.61*t);
            float show=cover(p.y-edge,w);
            layer=mix(layer,seats,show);
            thru*=1.-show;
        }
        float lobe=exp(-19.*dot(abs(p.x-.43*sin(.482*t)-.4*p.y),abs(p.x-.43*sin(.482*t)-.4*p.y)));
        layer+=vec3(.121,.061,.043)*lobe*(.42+.4*mid+.18*Mids);
        layer+=gilt*.017*Highs+vec3(.008)*Bass;
        layer+=vec3(.28,.14,.064)*.15*j;
        outputLight+=left*(1.-thru)*layer;
        left*=thru*.904;
        if(left<.002)break;
        // Face the opposite bank on each return. Scale changes with camera depth.
        float zoom=.584+.018*cos(.237*t);
        p=(p-vec2(.019*sin(.359*t),.088))/zoom;
        p.x=-p.x;
        w/=zoom;
    }
    outputLight+=left*vec3(1.,.776,.44);
    outputLight+=.032*(freckle(floor(uv*Size))-.5);
    color=vec4(clamp(outputLight,0.,1.),1.);
}
