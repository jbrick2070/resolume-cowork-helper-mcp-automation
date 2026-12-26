#version 410 core
// Drawn for this plugin by Codex (GPT-6.3 Astra) after docs/SHADER_RECIPES.md.
// GUARD | Blue-light stomatal opening, surface view
// 4. Shapes and curves   +   7. Cells
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

// The head may be a normalized x in [0,1) or a zero-based column index.
int latest(){return int(SoundNow<1.0 ? floor(64.0*fract(SoundNow)) : mod(floor(SoundNow),64.0));}

const vec3 pea = vec3(.66, 1., .19);
const vec3 jade = vec3(.13, .98, .55);
const vec3 ice = vec3(.18, .80, 1.);
const vec3 black = vec3(.012, .009, .038);
float px;
vec3 level;

float sat(float a){ return clamp(a,0.,1.); }
float sq(float a){ return a*a; }
float bloom(float d,float w) { return exp2(-abs(d)/w); }
float ink(float d,float w) { return 1.-smoothstep(w-px,w+px,d); }
float on(float t,float a,float b,float fade) {
    return smoothstep(a,a+fade,t)*(1.-smoothstep(b-fade,b,t));
}
mat2 turn(float a) {
    float c=cos(a),s=sin(a);
    return mat2(c,-s,s,c);
}
vec2 marks(vec2 p) {
    // A fixed, frame-independent offset for each organelle or pavement cell.
    vec3 a=fract(p.xyx*vec3(.227,.313,.851));
    a+=dot(a,a.zxy+17.13);
    return fract((a.xy+a.yz)*a.zx);
}
vec3 bands() {
    int now=latest();
    vec3 led=vec3(0.);
    for(int i=0;i<8;++i) {
        int x=(now-i+64)%64;
        led+=vec3(texelFetch(Sound,ivec2(x,3),0).r,
                  texelFetch(Sound,ivec2(x,14),0).r,
                  texelFetch(Sound,ivec2(x,26),0).r);
    }
    return clamp(.18*vec3(Bass,Mids,Highs)+(.82/8.)*led,0.,1.);
}

// The jigsaw edge belongs to both neighbouring epidermal cells. Deform the
// sampling lattice with alternating shears so its boundaries stay connected.
vec3 epidermis(vec2 p) {
    vec2 m=p*vec2(3.35,4.1);
    m.x+=.17*sin(3.7*m.y+1.3*m.x)+.072*sin(10.7*m.y);
    m.y+=.14*sin(6.2*m.x+.78*m.y)+.055*sin(11.7*m.x+.4);
    m.x+=.071*sin(8.7*m.y+2.4*m.x);
    float d0=9.,d1=9.;
    vec2 dye=vec2(.5);
    for(int y=-1;y<=1;++y) for(int x=-1;x<=1;++x) {
        vec2 id=floor(m)+vec2(x,y), h=marks(id+13.);
        vec2 q=m-id-.26-.48*h;
        float d=dot(q,q);
        if(d<d0) { d1=d0;d0=d;dye=h; }
        else d1=min(d1,d);
    }
    float rim=sqrt(d1)-sqrt(d0);
    float edge=1.-smoothstep(.0,.024,rim);
    float contour=bloom(rim-.054,.016);
    vec3 bath=mix(vec3(.038,.022,.113),vec3(.14,.035,.17),dye.x);
    vec3 fluid=mix(vec3(.037,.33,.37),vec3(.32,.23,.49),dye.y);
    vec3 c=bath+fluid*(.31*bloom(rim,.19)+.10*sat(1.-2.3*d0));
    c+=fluid*(.48*contour+.14*bloom(rim-.086,.01));
    c+=vec3(.33,.74,.73)*edge*(.4+.23*dye.x);
    c+=vec3(.26,.35,.44)*bloom(rim-.019,.006);
    return c;
}

// Granules are pinned to the tissue, with just a small cytoplasmic drift.
float specks(vec2 p,float scale) {
    vec2 z=p*scale, seed=marks(floor(z));
    vec2 q=fract(z)-.21-.58*seed;
    float r=length(q);
    return (.6*exp2(-130.*r*r)+.16*exp2(-24.*r*r))*sq(seed.x);
}

float dorsal(float x,float fill) {
    return .225+.106*fill+(.042-.018*fill)*sq(sin(5.2*x));
}
float ledge(float x,float gap) {
    return .002+gap*pow(max(0.,1.-sq(x/.314)),.735);
}
float roof(float x,float fill) {
    return dorsal(x,fill)*sqrt(max(0.,1.-sq(x/.472)));
}

// A nucleus with a dense nucleolus and two arcs of lenticular chloroplasts.
vec3 inclusions(vec3 base,vec2 q,float side,float fill,float gap) {
    float nx=.29*side;
    vec2 n=q-vec2(nx,.09+.047*fill);
    n=turn(-.46*side)*n;
    float nd=length(n/vec2(.071,.057));
    vec3 nc=vec3(.016,.13,.14)+vec3(.027,.27,.19)*sat(.87-nd*.8+n.y*5.);
    nc+=jade*(.38*bloom(nd-.93,.055)+.13*bloom(nd-.74,.14));
    nc+=vec3(.89,.96,.41)*(.67*ink(length(n-vec2(.012,.008)),.015)+
                           .22*bloom(length(n-vec2(.012,.008)),.013));
    nc+=jade*specks(n,83.)*.86;
    base=mix(base,nc,ink(.057*nd,.057));
    for(int k=0;k<2;++k) {
        float row=float(k);
        float xslot=q.x/.093+row*.44;
        float slot=floor(xslot+.5);
        vec2 seed=marks(vec2(slot+4.5,side*4.1+row));
        float x=.093*(slot-row*.44)+.016*(seed.x-.5);
        float ripple=sin(.68*Time+6.28*seed.y);
        float y=mix(ledge(x,gap)+.053,roof(x,fill)-.049,row);
        y+=(.003+.008*level.y)*ripple+.017*(seed.x-.5);
        vec2 z=q-vec2(x,y);
        float angle=1.22*(seed.y-.5)-x*(.9+.7*row)+.09*ripple;
        vec2 b=turn(angle)*z;
        b/=vec2(.026+.011*seed.y,.016+.008*seed.x);
        float r=length(b);
        float light=sat(.55+.43*b.y-.27*b.x-.18*r);
        float striae=.5+.5*sin(14.*b.y+2.3*sin(2.1*b.x)+seed.x*6.)*
                           (1.-smoothstep(.002,.004,px));
        vec3 body=mix(vec3(.015,.22,.085),vec3(.43+.36*seed.x,.97,.085),light);
        body+=vec3(.32,.43,.04)*striae*sat(1.-r);
        body+=pea*(.52*bloom(r-.91,.084)+.5*bloom(length(b-vec2(-.35,.33)),.18));
        float keep=step(abs(x),.396)*smoothstep(.062,.095,distance(vec2(x,y),vec2(nx,.09+.047*fill)));
        base=mix(base,black,.51*keep*bloom(max(0.,r-.98),.13));
        base=mix(base,body,keep*ink(.021*r,.021));
    }
    return base;
}

// Windows overlap, but no downstream step starts before its upstream cue.
// Opposing corners of the field run at different points of the same cycle.
vec3 signals(vec3 c,vec2 p,float side,float t,float fill) {
    float j=floor(p.x/.095+.5);
    if(abs(j)>3.5) return c;
    float x=j*.095;
    vec2 q=p-vec2(x,roof(x,fill)-.009);
    float stagger=marks(vec2(j+4.,side+4.5)).x;
    float age=t-.32*stagger;
    float low=level.x,mid=level.y,hi=level.z;
    float light=on(age,0.,2.45,.4);
    float receptor=on(age,1.24,3.24,.5);
    float pump=on(age,2.,5.14,.37);
    float uptake=on(age,3.8,7.31,.49);
    float water=on(age,5.66,9.15,.51);

    // Approaching packets of blue light terminate at the outer membrane.
    float front=.37-.208*age;
    float phase=112.*(q.y-front);
    float ray=q.x-(.009+.004*hi)*sin(phase);
    float packet=light*exp2(-sq((q.y-front)/.084))*smoothstep(-.004,.02,q.y);
    c+=packet*(vec3(.17,.39,1.)*(.62+.32*hi)*bloom(q.x,.012)+
               vec3(.42,.94,1.)*ink(abs(ray),.0021+.0008*hi));

    // Alternating H+ pumps (rose) and inward K+ channels (amber).
    bool hydrogen=mod(j,2.)<.5;
    float drive=hydrogen ? pump : uptake;
    vec3 tracer=hydrogen ? vec3(1.,.088,.29) : vec3(1.,.64,.022);
    float port=length(vec2(abs(q.x)-.012,max(0.,abs(q.y)-.008)));
    float hull=length(q);
    vec3 accent=mix(tracer,ice,max(receptor,water));
    float activity=max(drive,max(receptor,water));
    c=mix(c,black,.94*ink(hull,.02));
    c=mix(c,mix(jade*.52,accent,activity),ink(port,.005));
    c+=accent*(.59+.29*mid)*activity*bloom(hull-.018,.008);

    // Three distinct silhouettes cross the boundary with short luminous wakes.
    for(int kind=0;kind<2;++kind) {
        bool wet=kind==1;
        float gate=wet ? water : drive;
        float rate=wet ? .76 : .92;
        float u=fract(age*rate+stagger);
        float alpha=gate*on(u,0.,1.,.175);
        float depth=wet ? .13+.023*low : .081+.023*mid;
        float start=wet ? .213 : .166;
        float y=(!wet && hydrogen) ? mix(-depth,start,u) : mix(start,-depth,u);
        vec2 d=q-vec2(.004*sin(6.283*u)*sin(10.*j+1.),y);
        float r=length(d);
        float glyph=wet ? abs(r-.012)-.0035 :
                    hydrogen ? r-.008 : (abs(d.x)+abs(d.y))*.707-.0098;
        vec3 tint=wet ? ice : tracer;
        float trail=d.y*((!wet && hydrogen) ? -1. : 1.);
        float wake=bloom(d.x,.0038)*bloom(trail,.037)*smoothstep(-.005,.01,trail);
        c+=alpha*tint*(wake*(.87+.3*mid)+.67*bloom(r,.014));
        c=mix(c,black,.88*alpha*ink(glyph,.003));
        c=mix(c,tint,alpha*ink(glyph,.0007));
        c+=vec3(.86,.99,1.)*alpha*.88*ink(glyph,-.002);
    }
    return c;
}

vec3 pairAt(vec3 background,vec2 local,float t,float depth) {
    float side=local.y<0. ? -1. : 1.;
    vec2 p=vec2(local.x,abs(local.y));
    if(p.x<-.57 || p.x>.57 || p.y>.74) return background;
    float turgor=on(t,6.38,12.5,2.78);
    float fill=turgor*(.83+.17*level.x);
    float gap=turgor*(.077+.035*level.x);
    float rim=ledge(p.x,gap);
    float r=dorsal(p.x,fill);
    float outer=(length(p/vec2(.472,r))-1.)*r;
    float inner=p.y-rim;
    float wall=.014+.013*(1.-smoothstep(.19,.34,abs(p.x)));
    vec3 c=background*(1.-.85*bloom(max(outer,0.),.038));
    c+=jade*(.25+.09*level.y)*depth*bloom(outer,.019);
    if(outer<.03) {
        float thick=roof(p.x,fill)-rim;
        float v=sat(inner/max(.01,thick));
        float bank=sin(3.141593*v);
        float swell=.5+.5*sin(22.*p.x+9.*inner+side*2.+Time*.47);
        float bow=atan(p.x,.18+p.y*.64)+.004*swell;
        float ribs=sq(.5+.5*cos(153.*bow+1.6*sin(21.*bow)));
        float threads=sq(.5+.5*cos(369.*bow-1.4*sin(17.*bow)));
        vec3 tissue=mix(vec3(.012,.17,.127),vec3(.07,.55,.26),bank*.77+.17*swell);
        tissue+=vec3(.34,.58,.045)*(.7-v*.55)*(.55+.45*side);
        tissue+=pea*(.082*ribs+.056*threads)*(.45+.55*bank);

        // Expanding vacuole under the cortex. The ventral side retains
        // a conspicuously thicker ledge, with the two cell ends touching.
        float vac=min(inner-wall+.01,-outer)-(.052-.028*fill)
                   +.004*sin(36.*p.x+side+.76*Time);
        vec3 lumen=mix(vec3(.017,.152,.133),vec3(.024,.47,.33),v*.62+.23*fill);
        tissue=mix(tissue,lumen,(.47+.29*fill)*smoothstep(-.01,.021,vac));
        tissue+=jade*.24*bloom(vac,.0035);
        tissue+=pea*(.61*bloom(inner-.005,.0034)+.4*bloom(inner-wall,.0038));
        tissue+=vec3(.88,.96,.27)*.22*bloom(inner-.013,.01);
        tissue+=jade*(.57*bloom(outer+.011,.0036)+.35*bloom(outer+.003,.0017));
        tissue+=vec3(.75,1.,.58)*(.7+.24*side)*bloom(outer,.0029);
        tissue+=jade*(.14+.23*level.z)*specks(p+vec2(.006*sin(.52*Time),side),68.);
        vec3 inside=inclusions(tissue,p,side,fill,gap);
        tissue=mix(tissue,inside,smoothstep(.009,.023,min(inner,-outer)));
        vec3 pore=black*.56+vec3(.14,.31,.11)*bloom(inner,.008);
        vec3 plate=mix(pore,tissue,smoothstep(-px,px,inner));
        c=mix(c,plate*depth,ink(outer,.003));
    }
    vec3 signalled=mix(c,signals(c,p,side,t,fill),depth);
    return mix(signalled,background,smoothstep(.49,.57,abs(p.x)));
}

void main() {
    level=bands();
    // Keep the long axis of the field on the long axis of the display.
    float unit=min(Size.x,Size.y);
    vec2 p=(uv-.5)*Size/unit;
    if(Size.y>Size.x) p=vec2(p.y,-p.x);
    float pixel=1.02/unit;
    px=pixel;
    vec3 art=epidermis(p);
    art+=vec3(.24,.34,.63)*specks(p,42.)*.44;
    px=pixel/.58;
    art=pairAt(art,turn(-.78)*(p-vec2(-.793,-.196))/.58,mod(Time+4.34,12.5),.51);
    px=pixel/.52;
    art=pairAt(art,turn(-.43)*(p-vec2(.735,.195))/.52,mod(Time+8.33,12.5),.63);
    px=pixel;
    art=pairAt(art,turn(.44)*(p-vec2(-.023,.001)),mod(Time,12.5),1.);
    art*=1.-.23*dot(uv-.5,uv-.5);
    art+=(marks(gl_FragCoord.xy).x-.5)*.025;
    color=vec4(clamp(art,0.,1.),1.);
}
