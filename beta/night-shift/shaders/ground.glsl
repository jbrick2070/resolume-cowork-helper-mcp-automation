// name: Ground Glass
// params: Site=0.0 Magnify=0.46 Cut=0.2 Angle=0.56 Speed=0.23
// memory: off
uniform float Site, Magnify, Cut, Angle, Speed;
out vec4 fragColor;

// An oblique cut through the material at each stop. Distances in frame heights.
float beam(float d,float k){return exp2(-k*abs(d));}
float repeatLine(float x){return abs(fract(x+.5)-.5);}
vec3 leaf(vec2 p){
    // A midrib, alternate secondary veins and finer veins between them.
    p.y+=.17*sin(1.8*p.x+.32*T);
    float s=sign(p.y), y=abs(p.y), x=p.x-.63*y-.22*y*y;
    float v=x*2.4+s*.27, u=y*8.+1.25*repeatLine(v)+.18*sin(v*5.);
    float vein=beam(y,38.)+.67*beam(repeatLine(v),29.)*exp(-.65*y)
                    +.20*beam(repeatLine(u),14.)+.07*beam(repeatLine(4.*v+.26*u),8.);
    float lit=.5+.24*flow(1.84*p,T*.44)+.10*sin(v*TAU)+.05*flow(6.*p,.1*T);
    float sap=pow(.5+.5*cos(6.*x+11.*y-T*1.7),4.);
    return vec3(.008,.075,.101)+vec3(.032,.44,.33)*lit+
        vec3(.18,.53,.29)*vein*(.64+sap*(.37+.75*Drive))+
        vec3(.02,.09,.065)*beam(y,6.);
}
vec3 air(vec2 p){
    // Parallel dye filaments rolled up by two finite vortices.
    for(int i=0;i<3;i++){
        float j=float(i);
        vec2 c=vec2(.95*(j-1.),.38*sin(12.*Cut+3.4*j+.4*T));
        vec2 r=p-c;
        p=c+rot((3.7+.62*sin(.57*T+j))*exp(-5.*dot(r,r))*(i==1?-1.:1.))*r;
    }
    p.y+=.14*sin(p.x*3.-.45*T+Cut*8.)+.03*flow(p*3.,T*.15);
    float a=flow(vec2(p.x*.58-T*.19,p.y*3.),.36*T), h=p.y*26.+1.3*a;
    float lace=beam(repeatLine(h),12.)*(.42+.37*sin(floor(h+.5)*9.4+p.x*4.5-T*2.));
    float bands=.5+.5*sin(12.*p.y+a*3.);
    return vec3(.026,.038,.16)+vec3(.068,.21,.51)*(.46+.28*a+.56*bands)+
        vec3(.12,.52,.87)*(lace*(.36+.40*Drive)+.27*beam(repeatLine(.15*h),8.));
}
vec3 scales(vec2 p){
    // Overlapping scales with a rounded, toothed distal fringe.
    vec2 q=p*vec2(6.,4.6);
    q.y+=.35*sin(q.x*.65+Cut*10.)+.07*sin(q.x+T);
    vec3 color=vec3(0);
    for(int i=0;i<2;i++){
        float row=floor(q.y)+float(i);
        float x=q.x+.5*row, id=floor(x);
        vec2 h=hash2(vec2(id,row));
        float u=fract(x)-.5;
        float v=q.y-row+.12*h.y-.11;
        float ridge=repeatLine(10.*u+.05*v);
        float edge=v+.68-.95*u*u-.09*ridge;
        float band=.5+.5*cos(1.2*row+.67*id+2.8*sin(.54*id+9.*Cut)+h.x);
        float gloss=.5+.5*cos(.84*id+.63*row-.85*T+h.y*3.);
        vec3 c=mix(vec3(.17,.048,.07),vec3(.68,.30,.094),band)*(.69+.40*h.y+.16*v);
        c+=vec3(.44,.28,.13)*(.39*beam(ridge,8.)+.69*beam(edge,26.))*(.6+gloss*(.35+Drive));
        color=mix(color,c,smoothstep(-.018,.015,edge));
    }
    return color;
}
vec3 cells(vec2 p){
    // Nearest growth centres share a wall on their bisector.
    vec2 q=p*5.2+.16*vec2(sin(5.*p.y+.27*T),cos(5.*p.x+.21*T));
    float a=10., b=10.;
    vec2 rel=vec2(0), seed=vec2(0);
    for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++){
        vec2 g=floor(q)+vec2(i,j), h=hash2(g);
        vec2 r=q-g-.18-.64*h;
        float d=dot(r,r);
        b=min(b,max(a,d));
        if(d<a){a=d;rel=r;seed=h;}
    }
    float wall=sqrt(b)-sqrt(a);
    float n=length(rel+.19*vec2(sin(5.*seed.x+.5*T),cos(6.*seed.y+.5*T)));
    float light=clamp(.6-.36*rel.y+.43*seed.y-.58*wall,0.,1.);
    return mix(vec3(.12,.014,.14),vec3(.57,.117,.29),light)+
        vec3(.56,.21,.33)*(.46*beam(wall,18.)+.22*beam(wall-.067,36.)+
        (.35+.56*Drive)*beam(n-.103,25.)+.11*beam(n,5.));
}
vec3 husk(vec2 p){
    // Elliptical grain around the axis of a drying valve, interrupted by pits.
    float h=flow(p*2.,T*.15);
    float r=length(vec2(p.x*.42,p.y+.063*h));
    float layer=r*24.+.4*sin(p.x*3.+h);
    vec2 q=vec2(p.x*5.,layer);
    float slit=length(vec2(fract(q.x+hash2(vec2(floor(layer),1)).x)-.5,
                           1.22*(fract(layer)-.5)));
    float shine=.5+.5*cos(6.*r+.63*T+Cut*14.);
    float x=.47+.27*h+.12*sin(layer*2.)+.13*shine;
    return vec3(.065,.059,.01)+vec3(.43,.43,.125)*x+
        vec3(.43,.43,.18)*(.45*beam(repeatLine(layer),11.)+.18*beam(repeatLine(layer*3.),14.)+
        (.27+Drive*.48)*beam(slit-.154,25.)) - vec3(.20,.18,.03)*beam(slit,7.);
}
void main(){
    vec2 v=(uv-.5)*vec2(Size.x/Size.y,1.);
    vec2 p=rot((Angle-.5)*TAU)*v*mix(3.4,.87,Magnify);
    p+=vec2(.27*sin(7.*Cut+.25*T),.52*cos(5.*Cut+.18*T));
    vec3 c;
    if(Site<.125)c=leaf(p);
    else if(Site<.375)c=air(p);
    else if(Site<.625)c=scales(p);
    else if(Site<.875)c=cells(p);
    else c=husk(p);
    float l=.90+.21*flow(p*1.8,.32*T)+.11*sin(4.*p.x-3.*p.y-.37*T);
    // Lighter at the shoulders, reserve the middle and the type rail.
    l*=1.03-.27*exp(-10.*dot(v,v))-.18*smoothstep(.31,.50,abs(v.y));
    // Keep the field bright near the shoulders but quiet under the specimen.
    float focus=exp(-dot(v*vec2(1.82,3.8),v*vec2(1.82,3.8)));
    if(Site>.37 && Site<.875){
        c=mix(c,Site<.625?vec3(.12,.043,.066):vec3(.165,.026,.102),focus*.84);
        l*=.962;
    }else if(Site>.875)l*=.89-.36*focus;
    else if(Site>.125)l*=.96-.37*focus;
    fragColor=opaque(c*l+vec3(.014,.008,.013)*flow(p*71.,.015*T));
}
