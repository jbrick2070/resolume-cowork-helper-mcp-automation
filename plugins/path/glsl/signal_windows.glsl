#version 410 core
// Drawn for this plugin by Codex (GPT-6.3 Astra) after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

const float turn = 6.28318530718;
float px;
float ink(float d){ return 1.-smoothstep(-.8*px,.8*px,d); }
float box(vec2 q,vec2 halfSize,float r){
    vec2 v=abs(q)-halfSize+r;
    return length(max(v,0.))+min(0.,max(v.x,v.y))-r;
}

float grain(vec2 q){
    uvec2 s=uvec2(ivec2(floor(q)));
    uint k=(s.x*73856093u)^(s.y*19349663u);
    k=(k^(k>>13))*2654435769u;
    return float((k^(k>>17))&1023u)/1023.-.5;
}

// 04  Eight Windows  /  sync-locked oscillators into an amplitude classifier.
// #3 Colour, #5 Bend the space. Each preview taps the actual mask of its band.
const vec3 off=vec3(.024,.019,.062);
const vec3 ivory=vec3(1.,.962,.81);
const vec3 dye[8]=vec3[8](
    vec3(.053,.029,.126),vec3(.205,.082,.434),vec3(.508,.107,.519),vec3(.831,.154,.341),
    vec3(1.,.346,.182),vec3(1.,.623,.222),vec3(1.,.815,.376),vec3(1.,.957,.824));
const vec3 liveDye[8]=vec3[8](
    vec3(.025,.045,.109),vec3(.058,.157,.410),vec3(.084,.291,.614),vec3(.103,.422,.589),
    vec3(.128,.572,.551),vec3(.44,.757,.469),vec3(.81,.905,.352),vec3(1.,.994,.721));
vec3 channel(int i){
    float drive=.46*Bass+.30*Mids+.24*Highs;
    // Stagger the palette control along the sound history. Each bank
    // integrates an eight-column neighbourhood, like a damped fader.
    float memory=0.;
    int first=int(floor(fract(SoundNow)*64.))-i*6;
    for(int n=0;n<8;n++)
        memory+=texelFetch(Sound,ivec2((first-n)&63,i*4),0).r;
    float m=clamp(.30*drive+.119*memory,0.,1.);
    // Interpolate colour on a linear-light bus. Preserve the luma ordering.
    return sqrt(mix(dye[i]*dye[i],liveDye[i]*liveDye[i],m));
}
float carrier(vec2 st){
    vec2 q=(st-.5)*vec2(2.34,1.);
    float t=.24*Time;
    q+=vec2(.088*sin(3.25*q.y-t),.14*sin(2.9*q.x+t));
    vec2 u=q-vec2(.24*cos(.64*t),.108*sin(.54*t));
    float r=length(u);
    float a=atan(u.y,u.x+1e-6);
    // Horizontal and vertical oscillators cross-modulate in a polar patch.
    float petal=sin(5.*a+3.7*r-t+.30*sin(3.*a+t));
    float fold=sin(3.*a-5.3*r+t);
    float bend=(.094+.009*Bass)*petal+.068*fold;
    float phase=turn*(r+bend*smoothstep(.0,.37,r));
    float low=cos(2.05*phase-t);
    float high=cos(3.06*phase+t*.72+.62*low);
    float light=.50+.332*low+.147*high+.061*cos(6.2*u.x+5.2*u.y-t);
    light+=.012*Mids*sin(phase*3.+t)+.006*Highs*sin(6.*phase-2.*t);
    return clamp(light,.001,.999);
}
vec3 program(vec2 st){
    float l=carrier(st);
    float pos=8.*l;
    float width=clamp(fwidth(pos)*.62,.006,.31);
    int k=clamp(int(floor(pos+.5)),1,7);
    float edge=pos-float(k);
    float gate=smoothstep(-width,width,edge);
    vec3 c=mix(channel(k-1),channel(k),gate);
    c*=.938+.064*smoothstep(-.43,.39,edge);
    // Fine bright shoulder and dark undershoot at each comparator edge.
    c+=.054*exp2(-abs(edge-width)*14.);
    c*=1.-.27*exp2(-abs(edge+width)*19.);
    // A narrow moving split shows the monochrome feed before the keys.
    float wipe=.128+.056*sin(.221*Time)+.024*Mids;
    float seam=(st.x-wipe)*Size.x;
    c=mix(vec3(.048,.058,.075)+vec3(.80,.79,.79)*l,c,smoothstep(-1.,1.,seam));
    c=mix(off,c,smoothstep(1.8,4.,abs(seam)));
    c=mix(c,ivory,1.-smoothstep(.5,1.5,abs(seam)));
    return c;
}
vec3 bank(vec2 at){
    int bin=int(clamp(floor(at.x/240.),0.,7.));
    vec3 swatch=channel(bin);
    vec2 q=vec2(mod(at.x,240.)-120.,at.y);
    float panel=.105+.032*cos(q.y*.028)+.05*exp2(-.13*(206.-q.y));
    vec3 c=panel*vec3(.92,.9,1.18);
    c*=.65+.35*smoothstep(0.,4.,120.-abs(q.x));
    vec2 local=q-vec2(0,119);
    float bezel=box(local,vec2(106,58),9.);
    c=mix(c,vec3(.35,.33,.39),ink(bezel-4.));
    c=mix(c,off,ink(bezel-2.));
    vec2 scan=local/vec2(199.,102.)+.5;
    float l=8.*carrier(scan);
    float w=clamp(.56*fwidth(l),.02,.5);
    float key=1.-smoothstep(.50-w,.50+w,abs(l-float(bin)-.5));
    vec3 matte=.56*off+mix(vec3(.74,.80,.88),swatch,.56)*key;
    matte*=.87+.13*sin(q.y*1.39);
    matte+=.045*exp2(-.028*abs(local.x+local.y*.53+47.));
    c=mix(c,matte,ink(bezel+5.));
    // Each illuminated paddle is the RGB voltage assigned to this key.
    float keycap=box(q-vec2(0,29),vec2(100.,15.),4.);
    c=mix(c,vec3(.012),ink(keycap-4.));
    c=mix(c,swatch*(.87+.11*sin(q.y*.15)),ink(keycap));
    c=mix(c,swatch*.73+.27,ink(max(abs(q.x)-94.,abs(q.y-40.)-1.5)));
    c+=swatch*(.08*exp2(-abs(keycap)*.11));
    return c;
}
void main(){
    px=1080./Size.y;
    vec2 at=uv*vec2(1920,1080);
    vec2 screen=vec2(uv.x,(at.y-210.)/870.);
    vec3 c;
    if(at.y<205.) c=bank(at);
    else {
        c=program(screen);
        c*=.956+.044*cos(gl_FragCoord.y*2.46);
        c*=.83+.17*smoothstep(0.,155.,min(1080.-at.y,at.y-210.));
        c=mix(off,c,smoothstep(209.,216.,at.y));
    }
    color=vec4(c+.034*grain(gl_FragCoord.xy),1.);
}
