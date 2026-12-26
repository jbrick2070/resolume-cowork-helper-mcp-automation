#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;
// Pioneer Venus Large Probe neutral mass spectrometer. Detector bands and
// calibration peaks from https://pds.nasa.gov/ds-view/pds/viewContext.jsp?identifier=urn:nasa:pds:context:instrument:pvmp.lp.lnms
// The sector is unfolded to a half circle. Flight paths lie above the rail.
// Entries 5, 13 and 16 are CH3+, Xe++ and Xe+. The rest form a test mixture.
const float mz[18]=float[18](1.,2.,4.,12.,14.,15.035,16.,18.,20.,28.,
                             32.,40.,44.,67.954,84.,100.,135.907,184.);

float dust(ivec2 q) {
    uint b = uint(q.x) * 0xb5297a4du ^ uint(q.y) * 0x68e31da5u;
    b = (b ^ (b >> 16)) * 0x7feb352du;
    b = (b ^ (b >> 15)) * 0x846ca68bu;
    return float(b ^ (b >> 16)) * (1.0 / 4294967296.0);
}
float mist(vec2 p) {
    ivec2 c = ivec2(floor(p));
    vec2 f = fract(p);
    f *= f * (3.0 - 2.0*f);
    return mix(mix(dust(c), dust(c+ivec2(1,0)), f.x),
               mix(dust(c+ivec2(0,1)), dust(c+ivec2(1,1)), f.x), f.y);
}

float pulse(float d, float w) {
    return 1.-smoothstep(w-.00084,w+.00084,abs(d));
}
float bloom(float d, float size) {
    d/=size;
    return 1./(1.+d*d);
}
void main() {
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    float t=Time;
    float tilt=.095+.044*sin(.138*t);
    p=mat2(cos(tilt),-sin(tilt),sin(tilt),cos(tilt))*p;
    p+=vec2(.648,.236);
    float brushed=mist(p*vec2(16.,684.));
    float grit=dust(ivec2(floor(p*1140.)));
    // Voltage sweep. A heavier ion needs less accelerating voltage for
    // the same bend radius. Music offsets the scan and changes beam width.
    float lows=0.;
    for(int j=0;j<10;++j)
        lows+=texture(Sound,vec2(fract(SoundNow-float(j)*.015625),.107)).r*.1;
    float scan=.49+.276*sin(.389*t)+.121*cos(.151*t)+.071*lows+.026*Bass-.013*Mids;
    float target=15.*pow(208./15.,scan);
    float big=.637;
    float small=big*sqrt(mix(1./15.,16./208.,scan));
    float x=p.x, y=p.y;
    vec2 gates=vec2(small,big)*2.;
    vec2 fromGate=abs(vec2(x)-gates);
    float nearest=min(fromGate.x,fromGate.y);
    float socket=min(nearest,abs(x));
    vec3 base=vec3(.033,.012,.077)+vec3(.149,.033,.189)*mist(p*3.)*.53;
    vec2 polar=p-vec2(big,0.);
    float radius=length(polar);
    float angle=atan(polar.y,polar.x+1.e-8);
    float sheen=.5+.5*cos(7.*angle+.69*t+.92*sin(radius*2.7));
    float hatch=sin(1227.*radius);
    base+=vec3(.138,.04,.24)*smoothstep(.43,.79,radius)*(.27+.66*sheen+.06*hatch);
    // Polished magnetic pole and engraved mounting rings.
    float plate=smoothstep(.704,.708,radius);
    float outer=abs(radius-.74);
    base+=vec3(.36,.19,.52)*(pulse(outer-.034,.0013)*.95+bloom(outer-.032,.005)*.29);
    base+=vec3(.27,.145,.42)*plate*(.43*sheen+.07*hatch+.09*brushed);
    float teeth=fract(angle*45.8366);
    base+=vec3(.31,.132,.56)*pulse(teeth-.5,.085)*pulse(radius-.728,.013);
    vec2 grid=abs(fract((p+vec2(.09,.21))*18.)-.5);
    base+=vec3(.111,.05,.163)*(pulse(grid.x,.011)*pulse(grid.y,.078)
                               +pulse(grid.y,.011)*pulse(grid.x,.078));
    vec3 lime=vec3(.598,1.,.084);
    vec3 ultra=vec3(.438,.176,1.);
    vec3 paper=vec3(.88,1.,.698);
    vec3 beams=vec3(0.);
    vec2 accepted=vec2(0.);
    // q v B = m v^2/r and q V = m v^2/2 give r  sqrt((m/q) V).
    for(int i=0;i<18;++i) {
        float k=float(i);
        float r=big*sqrt(mz[i]/target);
        float d=length(p-vec2(r,0.))-r;
        float dist=abs(d);
        // Calibration and sample ions share the same sector.
        bool refGas=i==5 || i==13 || i==16;
        float spectral=texture(Sound,vec2(fract(SoundNow-.009*k),(k+.5)/18.)).r;
        float population=.42+.12*sin(.59*t+k)+.44*spectral+(refGas?.62:.0);
        float slit=.0081+.0035*Highs;
        vec2 hit=max(vec2(0.),1.-smoothstep(vec2(.0),vec2(slit*2.),abs(2.*r-gates)));
        hit.x*=step(mz[i],16.);
        hit.y*=step(15.,mz[i]);
        accepted+=hit*population;
        float selected=max(hit.x,hit.y);
        if(y<-.012 || dist>.106) continue;
        vec3 tint=mix(ultra,lime,refGas ? .98 : .08+.85*selected);
        // Relative speed follows sqrt(V/(m/q)). Markers are ions in transit.
        float arc=atan(max(.0,y),r-x+1.e-7)*r;
        float speed=.046+.19*sqrt(44./mz[i]);
        float phase=arc*(34.+k*.33)-t*speed*12.+k*.85;
        float bead=.5+.5*cos(phase+.57*sin(phase*1.987+k));
        float width=.0012+.0016*spectral+.0007*selected;
        float packet=bead*bead*bead;
        float ray=bloom(dist,width)*(.91+.6*packet);
        float wings=bloom(dist,width*5.)*.224+bloom(dist,.033)*.09;
        float fringe=pulse(dist-width*3.8,.00052)*(.31+.29*packet);
        float silk=.38+.62*mist(vec2(9.*arc-.9*t,530.*d+k));
        float filament=pulse(dist-width*(6.8+1.17*sin(phase*.49)),.00043)*silk;
        beams+=population*(1.-smoothstep(.059,.106,dist))*
                         (tint*(ray+wings+fringe+.45*filament)*(.67+.61*silk)+
                          paper*pow(bead,10.)*bloom(d,width*.54)*.96);
    }
    // Collimated injection and the only two places where ions can exit.
    vec3 c=base+beams*smoothstep(-.004,.002,y);
    if(y<.002) {
        float face=.245+.21*brushed+.08*cos(154.*x)+.076*grit;
        float stepLine=abs(fract(x*22.)-.5);
        float notch=abs(fract(x*81.)-.5);
        vec3 rail=vec3(.34,.19,.55)*face;
        rail+=vec3(.54,.33,.9)*(.74*pulse(y+.005,.003)+.24*bloom(y+.016,.008)
                               +.43*pulse(y+.034,.0012)+.49*pulse(y+.084,.002));
        rail*=1.-.58*pulse(stepLine,.029);
        rail+=vec3(.3,.135,.54)*pulse(notch,.17)*pulse(y+.056,.013);
        float railEnd=smoothstep(.078,.09,-y);
        rail=mix(rail,base*.68,railEnd);
        float wall=.058+.018*smoothstep(.01,.083,-y);
        float housing=pulse(socket,wall);
        float groove=pulse(abs(fract(72.*y)-.5),.072);
        vec3 shell=vec3(.42,.264,.59)*(.42+.48*brushed+.24*groove);
        shell+=vec3(.69,.64,.82)*.61*bloom(socket-wall+.006,.0025);
        shell*=.52+.48*cos(95.*socket);
        float gap=.0076+.0084*smoothstep(.005,.10,-y);
        rail=mix(rail,shell,housing);
        rail*=1.-.89*pulse(socket,gap);
        float receive=dot(accepted,1./(1.+((fromGate/.019)*(fromGate/.019))));
        float feed=bloom(x,.0061);
        float flow=.76+.26*sin(87.*y-3.*t+.77*sin(32.*y));
        rail+=(lime+paper*.52)*flow*feed+vec3(.167,.068,.51)*bloom(x,.038);
        rail+=mix(ultra,lime,.83)*receive*(.78+1.3*bloom(nearest,.004))*flow;
        // Secondary electron cascade in the open detector.
        float chain=nearest+.013*cos(175.*y);
        rail+=paper*(.21+1.45*receive)*bloom(chain,.0016)*smoothstep(.0,.032,-y);
        c=mix(rail,c,smoothstep(-.002,.002,y));
    }
    c+=lime*.27*bloom(length(p),.054);
    c+=vec3(.73,1.,.39)*dot(accepted,vec2(bloom(length(vec2(fromGate.x,y)),.04),
                                          bloom(length(vec2(fromGate.y,y)),.04)));
    c+=(grit-.5)*.026;
    color=vec4(1.-exp(-1.22*max(c,0.)),1.);
}
