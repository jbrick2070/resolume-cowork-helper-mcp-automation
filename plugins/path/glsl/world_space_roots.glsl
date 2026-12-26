#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
// @sim 0x540 linear clamp x1
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform sampler2D Last;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;
// Stardust, Wild 2. Mature track 147 is 4600 m with seven terminal grains.
// https://ntrs.nasa.gov/api/citations/20140016925/downloads/20140016925.pdf
// RGBA16F stores cavity, compacted rim, mineral deposit and launch impulse.
// One capture is observed on each focal plane. Shift focus before a new shot.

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

void main() {
    ivec2 at = ivec2(gl_FragCoord.xy);
    vec4 old = texelFetch(Last,at,0);
    vec2 p = (uv-.5)*vec2(Size.x/Size.y,1.);
    float x = p.x+.68+.165*p.y;
    float row = floor((p.y+.165*p.x+.151)/.302);
    float key = row + 5.;
    float period = 10.4 + 2.74*sin(key*2.29);
    float delay = row==0. ? 6.24 : (row==1. ? 5.93 : 3.2);
    float cycle = (Time+delay+key*period*.7632)/period;
    int event = int(floor(cycle));
    float age = fract(cycle)*period;
    float spectrum = texture(Sound,vec2(fract(SoundNow-.067*key),.5+.2*row)).r;
    // Sample the packet energy once. Returning to silence cannot move a cavity.
    float impulse = .43*Bass+.22*Mids+.15*Highs+.20*spectrum;
    float drive = (age<.017 || old.w<=0.) ? impulse : old.w-1.;
    ivec2 id = ivec2(int(key)*313,event*107);
    vec2 axis = vec2(dust(id), dust(id+1))-.5;
    float y = p.y+.165*p.x-row*.302 - .055*axis.y - .044*x*axis.x;
    float extent = (row==0. ? 1.335 : .99+.37*dust(id+3))*(.966+.103*drive);
    float f = x/extent;
    float front = min(1.,(1.-exp(-age*(.79+.56*drive)))*1.018);
    float spread = row==0. ? 1. : .57+.3*dust(id+4);
    bool bulb = row==0. || row==-1.;
    float tip = (bulb ? .34 : 1.);
    vec3 scar = vec3(0.);
    // Paint only newly reached glass. A clear state gets a full initial exposure.
    bool arriving = old.w<=0. || f>front-.035;
    if(arriving && f>=0. && f<1.018 && abs(y)<.15) {
        // Silica collapse front. A single compact grain tapers from its mouth.
        float s = clamp(f/tip,0.,1.);
        float r = bulb ? .097*pow(max(0.,4.*s*(1.-s)),.65)*mix(1.13,.71,s)+.022*(1.-s)
                       : .025*pow(1.-s,.81);
        r *= spread*(.951+.168*drive);
        float rough = mist(p*vec2(78,117))-.5;
        float lump = mist(p*vec2(23,36)+key)-.5;
        float q = r*(1.+.28*rough+.27*lump) - abs(y+r*.32*lump);
        float hot = 1.-smoothstep(.0,.0048,abs(q));
        float cut = 1.-smoothstep(tip-.018,tip+.02,f);
        scar.r = smoothstep(-.002,.003,q)*cut*(.83+.14*lump);
        scar.g = (hot+.24*exp(-abs(q)*105.))*cut;
        if(bulb) {
            // Roots diverge downstream. Off-axis fragments stop first.
            for(int i=-3; i<=3; ++i) {
                if(row!=0. && abs(i)>1) continue;
                float k = float(i)/3.;
                float stop = 1.-.192*abs(k)-.31*dust(id+i*7)*sqrt(abs(k));
                float start = .185+.052*dust(id+i*37);
                float u = clamp((f-start)/(stop-start),0.,1.);
                float h = k*(row==0. ? .114 : .19)*(.84+.23*drive);
                float slope = h*(.17+.83*u)+.009*u*sin(float(i)*7.5+axis.x*5.);
                float dy = abs(y-slope + .0015*rough);
                float rr = mix(.013,.00085,u)*spread*(1.+rough*.52);
                float tail = smoothstep(start,start+.062,f)*(1.-smoothstep(stop,stop+.003,f));
                scar.r = max(scar.r,tail*smoothstep(-.002,.002,rr-dy)*.98);
                scar.g = max(scar.g,tail*exp(-abs(dy-rr)*397.)*(.86+.3*lump));
                float grain = length(vec2((f-stop)*extent*.79,dy));
                scar.b = max(scar.b,(1.-smoothstep(.002,.0086,grain))*(.65+.35*dust(id+i+8)));
            }
        } else {
            scar.b = 1.-smoothstep(.003,.008,length(vec2((f-1.)*.7,y)));
        }
        float inclusions = smoothstep(.66,.89,mist(p*vec2(159,345)));
        scar.b += scar.g*inclusions*.44;
        scar *= 1.-smoothstep(front,front+.009,f);
    }
    // Light from one packet reveals a different population of fragments on each pass.
    // Retain all three deposits until the microscope leaves this depth.
    float focus = 1.-smoothstep(period-1.8,period-.16,age);
    color = vec4(min(max(old.rgb,scar),vec3(1.2*focus)),drive+1.);
}
