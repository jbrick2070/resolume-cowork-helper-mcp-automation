#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

// LONG DISTANCE   /   BURNT SIENNA   /   Mariner 4
// https://science.nasa.gov/mars/triumph-of-mariner-4/
// 0 is white. 63 is black. Our landscape, our hand, their process.

float grain(ivec2 p) {
    uint x = uint(p.x)*0x9e3779b9u ^ uint(p.y)*0x85ebca6bu;
    x ^= x >> 16; x *= 0x7feb352du;
    x ^= x >> 15; x *= 0x846ca68bu;
    return float(x ^ (x >> 16)) * (1.0/4294967296.0);
}
float field(vec2 p) {
    ivec2 k = ivec2(floor(p));
    vec2 f = fract(p);
    f *= f*(3.-2.*f);
    return mix(mix(grain(k),grain(k+ivec2(1,0)),f.x),
               mix(grain(k+ivec2(0,1)),grain(k+1),f.x),f.y);
}

float dry(vec2 p){
    return field(p)*.51+field(2.12*p-3.)*.29+field(5.06*p+5.)*.14+.06*field(11.3*p);
}
// A four by seven stencil. Dilate the footprint with a dark keyline.
float type(int shade, vec2 f){
    const int letter[10]=int[10](0x6999996,0x2622227,0x691268f,0xe11611e,0x1399f11,
                                0xf88e11e,0x688e996,0xf112244,0x6996996,0x6997116);
    int n=letter[f.x<0.?shade/10:shade%10];
    vec2 p=f*vec2(11.5,10.)+vec2(f.x<0.?4.6:-.6,3.5);
    ivec2 h=ivec2(floor(p));
    float d=2.;
    for(int y=-1;y<=1;++y) for(int x=-1;x<=1;++x){
        ivec2 i=h+ivec2(x,y);
        int bit=4*i.y+3-i.x;
        if(i.x>=0 && i.x<4 && i.y>=0 && i.y<7 && ((n>>clamp(bit,0,27))&1)!=0){
            vec2 v=abs(p-vec2(i)-.5)-.39;
            d=min(d,length(max(v,0.))+min(max(v.x,v.y),0.));
        }
    }
    return d-.19;
}
vec3 sticks(float x) {
    vec3 p=mix(vec3(1.,.88,.59),vec3(1.,.57,.11),smoothstep(.04,.28,x));
    p=mix(p,vec3(.88,.214,.074),smoothstep(.24,.49,x));
    p=mix(p,vec3(.44,.058,.108),smoothstep(.46,.68,x));
    return mix(p,vec3(.118,.065,.132),smoothstep(.65,.91,x));
}
void main(){
    float t=Time;
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    float inclination=.138+.056*sin(t*.081);
    p=mat2(cos(inclination),-sin(inclination),sin(inclination),cos(inclination))*p;
    // Each row moves right to left from bit assembly, through type, under pastel.
    float feed=1.84*t+.6*sin(.36*t);
    float row=23.*p.y+12.;
    row+=.013*sin(p.x*11.+t*.37)+.008*field(p*90.);
    float j=floor(row);
    float seed=grain(ivec2(j,712));
    float x=23.*p.x+feed+seed*.29;
    vec2 cell=vec2(floor(x),j);
    vec2 local=fract(vec2(x,row))-.5;
    vec2 world=vec2(x,row);
    float live=texture(Sound,vec2(fract(SoundNow-.64*seed),fract((j+1.5)/32.))).r;
    float head=14.4+seed*3.+2.4*sin(j*.36+t*.49)+1.45*Mids;
    float age=(head+feed-cell.x-.5)/1.84;
    // A grazing pass over a ridged escarpment. The ground keeps going beyond the crop.
    vec2 r=(cell-vec2(0,11))/23.;
    float crest=.069+.15*sin(r.x*2.09)-.05*cos(r.x*4.86)+.045*sin(.68*r.x);
    float above=r.y-crest;
    vec2 w=vec2(r.x*.96,r.y*2.4+field(r*4.)*.22);
    float clay=dry(w*2.8+1.4*dry(w*1.7));
    float gouge=abs(.5-dry(vec2(w.x*8.,w.y*.94+clay)));
    float exposed=.036+.57*clay+.26*gouge+.26*sin(above*13.+clay*5.);
    exposed+=.064*grain(ivec2(cell))-.115*exp(-abs(above+.026)*18.);
    float tone=mix(exposed,.984-clay*.17,smoothstep(-.027,.017,above));
    int source=int(round(63.*clamp(tone,0.,1.)));
    // A parallel bank of six-bit paper strips. Missing low bits wait for ink.
    int count=clamp(int(floor(max(0.,age)*(25./3.))),0,6);
    int word=(source>>(6-count))<<(6-count);
    float k=float(word)/63.;
    float complete=smoothstep(.72,1.,age);
    float wax=grain(ivec2(floor(world*49.)));
    float tooth=field(world*vec2(23.,34.));
    float chalk=field(vec2(world.x*4.+world.y*2.7,world.y*37.-world.x*9.));
    float grit=.55*wax+.22*tooth+.23*chalk;
    vec3 stock=vec3(.976,.903,.771)*(.975+.09*(grit-.5)-.048*seed);
    // Ragged strokes bridge the cell borders in runs of varying pressure.
    float stroke=dry(vec2(world.x*.25,world.y*1.7+.2*sin(world.x)));
    float edge=7.35+2.45*sin(j*.29+t*.38)+2.1*seed-2.45*Bass-1.18*live;
    float touch=age-edge-local.x*.54+(stroke-.5)*2.1+.36*(chalk-.5);
    float painted=smoothstep(-.23,.39,touch)*complete;
    float deposit=smoothstep(.071,.48,grit+.22*(stroke-.5)+.085*Highs+.094*k);
    vec3 pigment=sticks(k+.086*(stroke-.5)+.04*(chalk-.5));
    pigment*=.83+.24*stroke+.15*grit;
    vec3 col=mix(stock,pigment,painted*(.75+.25*deposit));
    float typeD=type(word,local)+.13*(wax-.5);
    float aa=clamp(112./Size.y,.05,.4);
    float legible=complete*(1.-.945*painted);
    col=mix(col,vec3(.104,.045,.041),legible*(1.-smoothstep(.17-aa,.17+aa,typeD)));
    col=mix(col,vec3(.58,.211,.11),legible*(1.-smoothstep(-aa,aa,typeD))*.74);
    // The advancing teeth are the actual six arriving bits, MSB first.
    int ix=clamp(int(floor((local.x+.5)*6.)),0,5);
    if(ix<count && abs(local.y)<.24 && fract((local.x+.5)*6.)<.71)
        col=mix(col,((word>>(5-ix))&1)==1?vec3(.28,.06,.05):vec3(.94,.53,.19),1.-complete);
    float cut=fract(row);
    col*=1.-.29*exp(-cut*18.)-.078*exp(-cut*4.);
    col+=.083*exp(-(1.-cut)*45.);
    col*=1.-.125*dot(p,p);
    color=vec4(clamp(col,0.,1.),1.);
}
