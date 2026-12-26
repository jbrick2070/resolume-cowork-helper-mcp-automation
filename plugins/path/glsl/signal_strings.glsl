#version 410 core
// Drawn for this plugin by Codex (GPT-6.3 Astra) after docs/SHADER_RECIPES.md.
// STRING GARDEN
// 4 Shapes and curves + 2 Read a picture. The picture is one short roll
// of sound. Age increases along a path from bow to bridge, leaf and bloom.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

const float pi=3.14159265, tau=6.28318531;
const vec3 dark=vec3(.025,.009,.058), gold=vec3(1.,.611,.109);
const vec3 white=vec3(1.,.937,.658), rose=vec3(1.,.038,.369);
const vec3 lime=vec3(.691,.987,.081), jade=vec3(.033,.889,.453);
const vec3 blue=vec3(.055,.766,.985);
float px, bass, middle, treble, bowY, lean;
int head;

float sat(float x){return clamp(x,0.,1.);}
float sq(float x){return x*x;}
float flare(float x,float w){return exp2(-sq(x/w));}
float cut(float d){return 1.-smoothstep(-px,px,d);}
float mark(float d,float r){return cut(abs(d)-r);}
float seed(vec2 p){
    vec3 u=fract(p.xyy*vec3(.159,.294,.219));
    u+=dot(u,u.zxy+18.65);
    return fract(u.x*(u.y+u.z));
}
float dots(vec2 p,float frequency){
    vec2 z=fract(mat2(.8,.6,-.6,.8)*p*frequency)-.5;
    return flare(length(z),.196);
}
float listen(int row,float age){
    // Six-column box with fractional end samples, wrapping even at column 0.
    float w=fract(age);
    int x=head-int(floor(age))+128;
    float sum=mix(texelFetch(Sound,ivec2(x%64,row),0).r,
                  texelFetch(Sound,ivec2((x-6)%64,row),0).r,w);
    for(int k=1;k<6;k++)
        sum+=texelFetch(Sound,ivec2((x-k)%64,row),0).r;
    return sat(sum/6.);
}
// One slow travelling accent links the three physical distances to
// a single strip of recorded time. The accents continue in quiet rooms.
float accent(int row,float age){
    float u=fract(.387*Time+.3528*float(row));
    float t=age/57.;
    float d=u-t;
    return flare(d,.052)*smoothstep(.0,.039,u)*(1.-smoothstep(.945,1.,u));
}
const float pitch=.068;
int rowOf(float i){return int(2.+(i+8.)*1.75);}
float top(float x){return .309+.098*sin(5.5*x+.2)+.018*cos(10.*x);}
float foot(float x){return -.277-.091*cos(4.4*x+.5)+.024*sin(8.*x);}
float fan(float y){return 1.+.38*y;}
vec2 bridge(float i,float side){
    float x=pitch*i;
    float y=side>0.?top(x):foot(x);
    return vec2(x*fan(y)-.12*y,y);
}
vec3 bed(vec2 p){
    float streak=.5+.5*cos(5.*p.x-7.*p.y+.35*sin(Time*.25));
    vec3 c=mix(vec3(.013,.009,.056),vec3(.176,.014,.162),streak*.68);
    c+=vec3(.003,.103,.164)*flare(length(p-vec2(.41,.15)),.51);
    c+=vec3(.12,.16,.26)*dots(p,77.)*.22;
    // Copper return wires hanging behind the strings.
    for(int k=0;k<3;k++){
        float s=float(k);
        vec2 z=p-vec2((s-1.)*.68,.061*cos(s*2.));
        float d=length(z*vec2(.72,1.))-.319;
        float angle=atan(z.y,z.x+1.e-7);
        float t=d+.014*sin(12.*angle+s);
        c+=mix(rose,blue,.5*s)*(.15*mark(t,.0012)+.095*mark(t-.011,.0008));
        c+=gold*.115*flare(t,.014)*sq(cos(16.*angle-.34*Time));
    }
    vec2 g=p*22.+vec2(.13,-.25)*Time;
    vec2 h=fract(g)-.5;
    c+=gold*.64*flare(length(h),.052)*pow(seed(floor(g)),5.);
    return c;
}

// The gold bridge is a pickup, a conducting rail and a stem all at once.
// No vector font or image map. The annulus is reused as the flower throat.
vec3 socket(vec3 c,vec2 p,float r,float open){
    float d=length(p);
    float relief=.53+.38*clamp((p.y-p.x)/r,-1.,1.);
    c=mix(c,dark,cut(d-r-.003));
    c=mix(c,gold*relief+.16*white,cut(d-r));
    c=mix(c,vec3(.104,.018,.069),cut(d-r*.77));
    c+=white*.51*mark(d-.68*r,.0011);
    c+=rose*(.21+.73*open)*flare(d,.49*r);
    c+=white*mark(d,.22*r)*(.28+.72*open);
    return c;
}
vec3 rail(vec3 c,vec2 p,float qx,float i,float signY,float e){
    float D=signY*(p.y-(signY>0.?top(qx):foot(qx)));
    float tip=abs(qx)-.595;
    float s=max(abs(D)-.026,tip);
    if(s>.043) return c;
    c=mix(c,dark,cut(s-.008));
    float stain=.5+.5*sin(405.*D+2.*sin(17.*qx+171.*D));
    vec3 panel=vec3(.184,.028,.078)+vec3(.316,.129,.025)*stain;
    panel+=gold*(.71*mark(D-.018,.002)+.57*mark(D+.018,.003));
    panel+=white*.23*flare(D+.023,.0025);
    c=mix(c,panel,cut(s));
    c+=gold*(.64+.27*e)*mark(s,.0012);
    c+=gold*.24*flare(s,.006);
    return socket(c,p-bridge(i,signY),.0168,.21+.77*e);
}
vec3 instrument(vec3 c,vec2 p){
    float qx=(p.x+.12*p.y)/fan(p.y);
    if(abs(qx)>.647) return c;
    float i=clamp(floor(qx/pitch+.5),-8.,8.);
    float x=i*pitch;
    float hi=top(x), lo=foot(x);
    if(p.y>hi+.093||p.y<lo-.093) return c;
    float z=sat((p.y-lo)/(hi-lo));
    float pluck=(bowY+lean*x)/(1.-lean*(.38*x-.12));
    float L=p.y>pluck ? hi-pluck : pluck-lo;
    float f=sat(abs(p.y-pluck)/max(.03,L));
    int row=rowOf(i);
    float tone=listen(row,16.*f);
    float pass=.5+.5*sin(.85*Time-1.53*i);
    float strike=flare(sin(.79*Time-.5*i)-.12,.42);
    float phase=9.5*Time+.7*i-4.4*f;
    float vib=(.004+.0068*tone+.0019*middle)*sin(phase)*sin(pi*z);
    vib+=.0027*sin(2.*phase)*sin(3.*pi*z)*(.3+.6*pass);
    float dx=(qx-x)*fan(p.y)-vib;
    float travel=accent(row,16.*f);
    float thick=.0013+.0006*(8.-i)/16.;
    vec3 gilt=mix(vec3(.861,.255,.053),gold,.33+.55*pass);
    float edge=cut(max(lo-p.y,p.y-hi));
    float coat=.34+.19*strike+.33*tone;
    vec3 string=gilt*coat*mark(dx,thick)+white*.32*mark(dx+.0008,.00058);
    string+=gilt*(.12+.17*tone)*flare(dx,.006);
    string+=gilt*.21*mark(dx+.0041,.00044);
    string+=mix(rose,blue,sat(i*.064+.51))*(.3+1.33*tone)*travel*flare(dx,.010);
    string+=white*(.56+.77*tone)*travel*mark(dx,.0033);
    c+=string*edge;
    vec2 q=vec2(dx,p.y-pluck);
    vec3 pulse=mix(rose,gold,pass);
    c+=pulse*(.26+.36*strike+.44*tone)*flare(length(q),.022);
    c+=white*(.68+.27*strike)*cut(length(q)-.005-.0028*tone);
    return rail(c,p,qx,i,p.y>.06 ? 1.:-1.,tone);
}
vec3 bow(vec3 c,vec2 p){
    float y=p.y-bowY-lean*p.x;
    float t=(p.x+.675)/1.345;
    float end=max(-t,t-1.);
    if(end>.015 || abs(y)>.112) return c;
    // Rosewood stick above a thin spread of silver hairs.
    float stick=.032+.031*sin(pi*sat(t));
    float d=y-stick;
    float body=max(abs(d)-.010+ .003*t,end);
    float tension=flare(y,.013)*(.21+.13*middle);
    c+=(rose*tension+white*(.51*mark(y-.003,.00094)+.56*mark(y+.003,.0011)+
        .21*mark(y,.0007)))*cut(end);
    c=mix(c,dark,cut(body-.0035));
    vec3 shaft=vec3(.412,.05,.053)+vec3(.4,.114,.041)*flare(d-.002,.005);
    shaft+=white*.62*mark(d-.004,.0009)+gold*.27*mark(d+.006,.00082);
    shaft+=gold*.48*mark(fract(t*41.)-.5,.12)*step(.73,t);
    c=mix(c,shaft,cut(body));
    float frog=max(abs(abs(t-.5)-.478)-.024,abs(y-.018)-.023);
    c=mix(c,dark,cut(frog));
    c+=gold*.9*mark(frog,.0016);
    c+=white*.68*flare(length(vec2(abs(t-.5)-.478,y-.018)),.007);
    return c;
}

// Each leaf has a folded lamina, slit margins, perforations, a network
// of daughter veins and a halftone on its shadow face. The current follows
// the midrib before spreading along the lateral veins.
vec3 leaf(vec3 c,vec2 p,vec2 origin,vec2 tip,float w,float id,float hue,int row){
    vec2 axis=tip-origin;
    float len=length(axis);
    axis/=len;
    vec2 v=p-origin;
    float x=dot(v,axis);
    float y=dot(v,vec2(-axis.y,axis.x));
    if(x<-.014||x>len+.016||abs(y)>1.71*w) return c;
    float t=sat(x/len);
    float breath=sin(.66*Time+id*4.+t*1.3);
    float arc=(.32*sin(id*6.8)+(.084+.005*bass)*breath)*sin(pi*t);
    y-=w*arc;
    float side=y>0.?1.:-1.;
    float form=pow(max(0.,sin(pi*pow(t,.784))),.723);
    float width=w*form*(.98+.076*side+.045*sin(20.*t+side+id));
    float radius=abs(y)/w;
    float oblique=t-.25*radius+.052*radius*radius;
    float slot=oblique*7.+side*.19;
    float sep=fract(slot)-.5;
    float across=sep*len/7.;
    float key=seed(vec2(floor(slot)+id,side));
    float slits=smoothstep(.111,.27,w/len);
    float cleft=(.22+.35*key)+(1.-slits)*.75;
    float notch=max(abs(across)-(.002+.006*radius),w*(cleft-radius));
    float hole=length(vec2((across+.008)*.86,(radius-.335)*w*.49))-.011*key;
    float opening=min(notch,max(hole,(.53-key)*w));
    float edge=max(max(abs(y)-width,-opening),max(-x,x-len));
    if(edge>.031) return c;
    float a=sat(abs(y)/max(width,.001));
    float age=18.+18.*t+7.*radius;
    float pulse=listen(row,age);
    float current=accent(row,age);
    float turn=.56+.44*sin(4.*t+id*7.);
    float sun=side*axis.y*.17+.5+.2*turn+.13*(1.-a);
    vec3 colour=mix(vec3(.018,.112,.129),vec3(.021,.641,.336),sun);
    vec3 warm=mix(jade,lime,hue*.81+.16);
    colour=mix(colour,warm,.33+.17*turn+.09*breath);
    float rib=sin(pi*sat(abs(sep)*2.));
    colour*=.58+.22*side+.18*rib+.09*turn-.18*a;
    colour+=blue*(1.-hue)*(.16+.19*turn)*(1.-a);
    colour+=warm*(.115+.092*pulse)*current;
    // Fine combing of the waxy face, in register with the print dots.
    float comb=sq(sin(slot*16.+radius*8.));
    colour+=warm*.083*comb;
    colour*=1.-.39*dots(p,114.)*smoothstep(.13,.76,a);
    // Each rib carries a delayed strip image of its parent string.
    // Under a note, the print bends away from the stiff vein beneath it.
    float ghost=across+.010-.005*pulse*sin(23.*radius-2.1*Time+slot);
    colour+=warm*.24*mark(ghost,.0018);
    colour+=mix(blue,white,turn)*pulse*.40*mark(ghost,.0009)*smoothstep(.03,.37,a);
    colour*=1.-.34*mark(across,.0025);
    colour+=mix(jade,white,.59)*(.42+.31*current)*mark(across,.0009);
    colour+=warm*(.32+.36*pulse)*mark(y,.0035*(1.-.69*t));
    colour+=gold*.64*mark(y+.001,.0013);
    colour+=white*.44*mark(edge+.003,.0011);
    colour+=gold*(.21+.67*pulse)*current*(flare(y,.0044)+.57*flare(across,.0034));
    c*=1.-.72*flare(max(0.,edge),.012);
    c=mix(c,colour,cut(edge));
    c+=warm*.41*mark(edge,.0013);
    c+=gold*(.24+.76*treble)*current*flare(y,.012)*cut(edge-.003);
    return c;
}

// The conduit is a quadratic stem joining one pickup to a resonator.
vec3 cable(vec3 c,vec2 p,vec2 start,vec2 end,float bend,int row){
    vec2 q=p-start;
    float L=length(end-start);
    vec2 n=(end-start)/L;
    float t=sat(dot(q,n)/L);
    float y=dot(q,vec2(-n.y,n.x))-bend*4.*t*(1.-t);
    float slope=4.*bend*(1.-2.*t)/L;
    float d=length(vec2(y/sqrt(1.+sq(slope)),dot(q,n)-L*t));
    if(d>.048) return c;
    float e=listen(row,17.+27.*t);
    float wave=accent(row,17.+27.*t);
    c=mix(c,dark,cut(d-.015));
    c=mix(c,vec3(.027,.27,.168)+jade*.24*flare(y-.004,.003),cut(d-.011));
    c+=gold*.73*mark(d-.009,.0013);
    c+=lime*(.38+.21*e)*mark(d-.0036,.0014);
    c+=gold*(.41+.91*e)*wave*flare(d,.013);
    return c;
}

// A flower is a circular input jack wrapped in a corona of filaments.
// The oldest samples are heard here, after the pickup and the leaf.
vec3 blossom(vec3 c,vec2 p,float size,float id,int row){
    float r=length(p)/size;
    if(r>1.53) return c;
    float e=listen(row,47.+3.*id);
    float after=accent(row,47.+3.*id);
    float a=atan(p.y,p.x+1.e-7)+.13*sin(.52*Time+id);
    float wave=.5+.5*sin(.64*Time+2.4*id);
    float open=.78+.11*wave+.079*e;
    r/=open;
    float aa=px/size;
    float h=sin(2.*a+id);
    c+=rose*(.19+.16*e)*flare(r-.49,.51);
    for(int k=0;k<2;k++){
        float layer=float(k);
        float n=7.-layer*2.;
        float clock=a*n/tau+layer*.45+.079*wave;
        float j=floor(clock+.5);
        float u=(clock-j)*tau/n;
        float R=r*(1.+.41*layer);
        vec2 z=vec2(R*cos(u)-.579,R*sin(u));
        z.y+=.057*(z.x+.38)*sin(id+j*tau/n)-.076*z.x;
        z.y*=1.77-.55*layer;
        float d=length(z)-.461-.038*h-.017*sin(24.*u);
        float fold=flare(z.y,.13);
        float filaments=pow(.5+.5*cos(47.*z.y-5.*R),4.);
        vec3 petal=mix(vec3(.331,.009,.226),rose,sat(.24+.49*R+.29*fold));
        petal=mix(petal,vec3(1.,.285,.142),.32*layer+.23*fold);
        petal*=.65+.33*smoothstep(.22,.89,R)+.13*h;
        petal+=vec3(.68,.181,.432)*filaments*.37;
        petal+=vec3(1.,.47,.716)*(.27+.26*treble)*flare(d+.029,.023);
        petal+=gold*.41*flare(z.y,.019)*smoothstep(.096,.646,R);
        c*=1.-.43*flare(max(0.,d),.085);
        c=mix(c,petal,1.-smoothstep(-aa,aa,d));
    }
    float corona=a*21./tau;
    float k=floor(corona+.5);
    float v=(corona-k)*tau/21.;
    float end=.41+.112*sin(7.*k*tau/21.+.54*Time+id)+.087*e+.056*after;
    vec2 fil=vec2(v*r,r-end);
    float R=length(fil);
    c+=gold*(.48+.17*e)*mark(fil.x*size,.00083)*step(r,end);
    c+=white*(.83+.32*e)*cut((R-.022)*size);
    c+=gold*(.31+.47*e+.6*after)*flare(R,.066);
    c=socket(c,p,.252*size*open,.27+.57*e+.38*after);
    c+=gold*(.62+.33*e)*mark((r-.272)*size,.0011);
    // The flowering socket becomes a miniature playback monitor. Each
    // trace is the last eleven positions in the wire's own pitch history.
    float screen=.151*size*open;
    if(r<.176){
        vec2 q=p/screen;
        float trace=listen(row,51.-5.5*clamp(q.x,-1.,1.));
        float sway=.08*sin(8.*q.x-1.7*Time+id);
        float dy=q.y-sway-(trace-.41)*.79;
        vec3 glass=vec3(.117,.014,.138)+rose*(.21+.15*trace)*flare(q.y,.68);
        glass+=rose*(.39+.12*after)*flare(dy,.29);
        glass+=white*(.62+.31*trace)*mark(dy*screen,max(.001,screen*.053));
        glass*=.92+.08*cos(47.*q.y);
        glass+=rose*.44*flare(length(q)-.91,.054);
        c=mix(c,glass,cut(length(p)-screen));
    }
    return c;
}

void main(){
    head=int(SoundNow<1. ? floor(64.*fract(SoundNow)) : mod(floor(SoundNow),64.));
    bass=.135*Bass+.865*listen(3,5.);
    middle=.179*Mids+.821*listen(14,0.);
    treble=.193*Highs+.807*listen(27,8.);
    float zoom=min(1.,Size.x/Size.y/1.51);
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.)/zoom;
    px=.91/(Size.y*zoom);
    bowY=.106*sin(.81*Time)+.029*sin(1.27*Time)-.007;
    lean=.087+.139*sin(.435*Time+.37);
    vec3 c=bed(p);
    // A fan of different specimens rooted on the two bridges. Each
    // curled blade belongs to exactly one sounding pitch of the harp.
    const vec4 stem[14]=vec4[14](
        vec4(-8., 1.,-.962,.287), vec4(-7., 1.,-.694,.606),
        vec4(-6., 1.,-.282,.569), vec4(-4., 1., .109,.535),
        vec4( 3., 1.,-.163,.515), vec4( 6., 1., .655,.613),
        vec4( 8., 1., .965,.414), vec4( 7., 1., .893,.001),
        vec4(-8.,-1.,-.966,-.086),vec4(-7.,-1.,-.732,-.595),
        vec4(-6.,-1.,-.178,-.572),vec4( 4.,-1.,-.044,-.584),
        vec4( 7.,-1., .611,-.673),vec4( 8.,-1., .994,-.337));
    const float widths[14]=float[14](.161,.179,.138,.099,.104,.156,.157,.143,
                                        .169,.153,.113,.105,.136,.181);
    for(int k=0;k<14;k++){
        vec4 spec=stem[k];
        vec2 base=bridge(spec.x,spec.y);
        vec2 tip=spec.zw;
        if(abs(p.x-base.x)>.72||abs(p.y-base.y)>.59) continue;
        float id=float(k)+.23;
        c=leaf(c,p,base,tip,widths[k],id,.5+.49*sin(8.*id),rowOf(spec.x));
    }
    c=instrument(c,p);
    c=bow(c,p);
    // Three asymmetric returns cross back over the machine.
    const vec4 nodes[3]=vec4[3](vec4(-6.,1.,-.618,.039),vec4(7.,-1.,.65,.131),
                               vec4(3.,-1.,.346,-.353));
    for(int k=0;k<3;k++){
        vec4 spec=nodes[k];
        vec2 base=bridge(spec.x,spec.y);
        float id=float(k);
        vec2 centre=spec.zw+.009*vec2(cos(Time*.76+id),sin(Time*.88+id));
        int row=rowOf(spec.x);
        float twist=k==0?.082:k==1?-.123:.052;
        float size=k==0?.166:k==1?.136:.090;
        c=cable(c,p,base,centre,twist,row);
        c=socket(c,p-base,.0168,.64);
        vec2 tip=k==0?vec2(-.57,-.217):k==1?vec2(.929,-.156):vec2(.58,-.469);
        c=leaf(c,p,centre,tip,.337*length(tip-centre),id+7.6,.67,row);
        c=blossom(c,p-centre,size,id,row);
    }
    c*=1.-.46*dot(uv-.5,uv-.5);
    c+=(seed(gl_FragCoord.xy)-.5)*.023;
    vec3 soft=max(vec3(0.),c-.79);
    c=min(c,vec3(.79))+.21*(1.-exp(-soft*4.7619));
    color=vec4(clamp(c,0.,1.),1.);
}
