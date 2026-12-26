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

// LONG DISTANCE  /  THE FAR SHORE  /  Voyager 1, PWS
// Fpe (Hz), first 18 records in order, 22 Oct - 30 Nov 2012 and 9 - 29 Apr 2013.
// https://pds-ppi.igpp.ucla.edu/data/voyager-pws-vlism-density/data/vg1-vlism-density-2012-2025.csv
// Kurth, Granroth & Faden / NASA PDS. The remaining spectrum is synthesized.
const float peak[18]=float[18](2106.,2124.,2142.,2088.,2106.,2142.,
    2142.,2160.,2142.,2160.,2196.,2178.,2538.,2538.,2538.,2556.,2592.,2610.);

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

void main(){
    // One detector read per column, per frame. Old rows travel towards the viewer.
    ivec2 pixel=ivec2(gl_FragCoord.xy);
    if(pixel.y>0 && texelFetch(Last,ivec2(0),0).r>0.){
        color=texelFetch(Last,pixel-ivec2(0,1),0);
        return;
    }
    // Prime empty history from the same quiet receiver at earlier times.
    float x=uv.x, t=Time-float(pixel.y)/60.;
    bool late=x>.54;
    float idx=late ? 12.+5.*clamp((x-.591)/.41,0.,1.) : 11.*min(x/.499,1.);
    int a=int(floor(idx));
    float f=mix(peak[a],peak[min(a+1,17)],smoothstep(0.,1.,fract(idx)));
    float gap=1.-smoothstep(.498,.509,x)+smoothstep(.578,.591,x);
    float live=pixel.y==0?textureLod(Sound,vec2(fract(SoundNow-x*.83),x),0.).r:0.;
    float broad=field(vec2(x*9.6-.42*t,.51*t));
    float narrow=field(vec2(x*53.+1.4*t,.77*t)+2.5*broad);
    float solar=.58*broad+.42*narrow;
    float fade=smoothstep(.16,.70,solar+(pixel.y==0?.13*Bass:0.));
    float strength=gap*(.24+.9*fade+.31*live);
    float width=22.+(pixel.y==0?21.*Mids:0.)+7.*narrow;
    // Model imperfect reception and find the strongest bin in detector power.
    // The estimator never reads the known line location, only its noisy samples.
    float best=-1., hz=0., sum=0.;
    for(int i=0;i<57;i++){
        float bin=1920.+15.*float(i);
        float z=(bin-f)/width;
        float rf=field(vec2(x*149.+.83*t,t*1.1)+float(i)*vec2(23.1,11.7));
        float power=strength*exp(-.5*z*z)+(.19+(pixel.y==0?.33*Highs:0.))*rf*rf;
        sum+=power;
        if(power>best){best=power; hz=bin;}
    }
    // f_pe ~= 8980 sqrt(n_e) Hz for density in electrons per cm^3.
    float density=(hz/8980.)*(hz/8980.);
    float excess=max(best-sum/57.,0.)*gap;
    vec4 readout=vec4(density,excess,solar*gap,gap);
    vec4 prev=texelFetch(Last,pixel,0);
    color=prev.a>0.?mix(prev,readout,vec4(.081,.18,.16,1.)):readout;
}
