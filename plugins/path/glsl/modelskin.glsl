// Twelve pictures of sound and waves, drawn on the surface of the model. By Astra (Codex), 25 December 2026, for this plugin.
// GLSL 4.10 fragment include. p is the undeformed unit-ball coordinate.
// a and b are linear primaries. Keep the selector uniform across a draw.
// Frequencies in t are integer multiples of .01 radians per second so the
// audition clock can wrap after 200*pi without a phase jump.
struct Skin { vec3 colour; float metal, rough; vec3 glow; float height; };

const float skTau = 6.28318530718;

uniform sampler2D Sound;  // the music itself: pitches upwards, and the last second, the newest column at SoundNow.x
uniform vec2 SoundNow;    // and how much of it there is: without any, the skins draw what they imagine
float skHeard(float age, float pitch)
{
    return texture(Sound,vec2(SoundNow.x-min(age,.95),(31.0*clamp(pitch,0.0,1.0)+.5)/32.0)).r;
}

// An oblique cut through the volume keeps a continuous field across UV seams.
// Varying depth shears the pattern around the sides without camera projection.
vec2 skPlane(vec3 p) { return p.xy + p.z * vec2(.43, -.29); }
float skStroke(float d, float r, float w)
{
    w = max(.0001, w);
    return (1.0 - smoothstep(max(0.0,r-w),r+w,abs(d))) * min(1.0,2.0*r/w);
}
float skResolve(float px) { return 1.0 - smoothstep(.19,.54,px); }
// Filter the unwrapped phase, never the sawtooth discontinuity.
float skRail(float phase, float r, float px)
{
    return mix(2.0*r, skStroke(fract(phase+.5)-.5,r,.52*px), skResolve(px));
}
float skPixel(vec2 q) { return max(fwidth(q.x), fwidth(q.y)); }
float skGain(float beat) { return .76 + .34*beat; }

// 01 / Chladni. Exchange two plate modes. The narrow bright deposits sit
// on the zeros, with a wider fringe of sand where the slope is shallow.
Skin skin1(vec3 p, vec3 n, float t, float beat, vec3 a, vec3 b)
{
    vec2 q = skPlane(p)*7.6;
    vec2 low = cos(q), high = 2.0*low*low - 1.0;
    float still = low.x*high.y - high.x*low.y;
    float v = still + .43*sin(.61*t)*(high.x*high.y-low.x*low.y);
    float w = fwidth(v)*.57;
    float ok = skResolve(skPixel(q)*.4);
    float deposit = mix(.16,skStroke(v,.155,w),ok);
    float bank = mix(.32,skStroke(v,.37,w),ok);
    vec3 sand = mix(b,vec3(1.0,.86,.55),.52);
    return Skin(.009+.055*a+bank*.11*b+deposit*.32*sand, .37,
                .29+.34*bank, skGain(beat)*(.64*deposit*sand+.06*bank*b), deposit);
}

// 02 / Standing waves. Mirror the instantaneous displacement of a
// vibrating string about equilibrium. The crossings stay pinned.
Skin skin2(vec3 p, vec3 n, float t, float beat, vec3 a, vec3 b)
{
    vec2 q = skPlane(p);
    float s = sin(10.4*q.x);
    float dy = s*(.31+.12*cos(1.56*t));
    float row = q.y*2.65;
    float u = skRail(row-dy,.056,fwidth(row-dy));
    float v = skRail(row+dy,.056,fwidth(row+dy));
    float x = max(u,v);
    vec3 light = a*u+b*v+vec3(.38)*min(u,v);
    return Skin(.014+.035*a+.09*light,.48,.31,
                skGain(beat)*(.86*light+.052*s*s*a),x);
}

// 03 / Turing-like coat. A narrow spatial frequency band folds under
// a slower vector wave. Its changing bias takes islands into labyrinths.
Skin skin3(vec3 p, vec3 n, float t, float beat, vec3 a, vec3 b)
{
    vec3 q = p*20.0;
    q += 1.35*sin(q.yzx*.47 + .43*t + cos(.39*q.zxy));
    float v = dot(sin(q),cos(q.zxy*.76)) + .42*sin(4.3*p.y+.37*t);
    float w = .085+.54*fwidth(v);
    float ok = skResolve(.25*max(skPixel(q.xy),fwidth(q.z)));
    float body = mix(.42,smoothstep(.17-w,.17+w,v),ok);
    float lip = mix(.1,skStroke(v-.17,.13,w),ok);
    return Skin(mix(.013+.049*b,.41*a+.034,body),.14,.48-.21*lip,
                skGain(beat)*(.14*body*a+.38*lip*b),body);
}

// 04 / Dragonfly. Voronoi sites on a strained triangular lattice. The
// two closest sites must be in the two closest columns of these three rows.
// A small F2^2-F1^2 marks the fine supporting veins.
Skin skin4(vec3 p, vec3 n, float t, float beat, vec3 a, vec3 b)
{
    vec2 q = skPlane(p)*vec2(4.7,6.3);
    q += .32*sin(q.yx*1.54+vec2(.36,-.29)*t)+.13*cos(q*2.3);
    float row = floor(q.y/.8660254+.5);
    vec2 best = vec2(10.0);
    for(int i=-1;i<=1;++i)
    {
        float y = row+float(i);
        float x = abs(fract(q.x-.5*y+.5)-.5);
        float h = q.y-.8660254*y;
        vec2 d = vec2(x,1.0-x);
        d = d*d+h*h;
        best = vec2(min(best.x,d.x),min(min(best.y,d.y),max(best.x,d.x)));
    }
    float w = skPixel(q);
    float vein = mix(.20,skStroke(best.y-best.x,.092,w),skResolve(w));
    float film = .5+.5*cos(4.7*p.y+3.6*p.z+.52*t+best.x*5.0);
    vec3 wing = mix(a,b,film);
    return Skin(mix(.026+.31*wing,vec3(.006),vein),.52,.23+.31*vein,
                skGain(beat)*(.17+.20*film)*wing*(1.0-vein),1.0-vein);
}

// 05 / Dual phosphor oscilloscope. With music its curve is made of five notes
// of it, as loud as they are now. A slow writing head with a long afterimage. The trace is still present ahead of the beam.
Skin skin5(vec3 p, vec3 n, float t, float beat, vec3 a, vec3 b)
{
    vec2 q = skPlane(p);
    float x = q.x*12.0-.83*t;
    float y = 2.26*q.y;
    float curve = .30*sin(x+.7*sin(.51*t))+.092*sin(2.0*x+.4);
    if(SoundNow.y > 0.0)
    {
        float played = .06*sin(x);
        for(int i = 0; i < 5; ++i)
            played += (.34-.05*float(i))*skHeard(.04,.08+.17*float(i))*sin(x*(1.0+float(i))+1.7*float(i));
        curve = mix(curve,played,SoundNow.y);
    }
    float trace = y-curve;
    float echo = y+.23*sin(x+.91);
    float line1 = skRail(trace,.043,fwidth(trace));
    float line2 = skRail(echo,.024,fwidth(echo));
    vec2 g = q*9.04;
    float grid = max(skRail(g.x,.027,fwidth(g.x)),skRail(g.y,.027,fwidth(g.y)));
    float head = .5+.5*cos(6.8*q.x-1.74*t);
    head *= head; head *= head;
    vec3 ink = (.84+.88*head)*line1*(a+.06)+.38*line2*b;
    return Skin(.005+(.026+grid*.08)*a,.18,.38,
                skGain(beat*(1.0-SoundNow.y))*(ink+.085*grid*a),line1);
}

// 06 / Magnetic flux. In a 2D pole pair, the difference of the two
// bearings is constant along a field line. Rotate the pair, not the field index.
Skin skin6(vec3 p, vec3 n, float t, float beat, vec3 a, vec3 b)
{
    vec2 q = skPlane(p);
    float angle = .58*sin(.47*t);
    q = mat2(cos(angle),sin(angle),-sin(angle),cos(angle))*q;
    vec2 z = vec2(dot(q,q)-.1024,.64*q.y);
    float pole = length(vec2(abs(q.x)-.32,q.y));
    float phase = atan(z.y,z.x+1e-7)*18.0/skTau;
    float px = skPixel(q)*1.834/max(.016,length(z));
    float field = skRail(phase,.115,px);
    float hub = 1.0-smoothstep(.035,.10,pole);
    vec3 flux = mix(a,b,smoothstep(-.32,.32,q.x));
    return Skin(.012+.07*flux+.12*field,.43,.24,
                skGain(beat)*(.53*field*flux+hub*(flux+.45)),max(field,hub));
}

// 07 / Record. One continuous spiral with a label, a runout ring,
// unequal track spacing and a rotating pair of reflected light fans.
Skin skin7(vec3 p, vec3 n, float t, float beat, vec3 a, vec3 b)
{
    vec2 q = p.xy + vec2(.14,-.08)*p.z;
    float r = length(q), px = skPixel(q);
    vec2 dir = q/max(.001,r);
    float ang = atan(q.y,q.x+1e-7);
    float spiral = 26.0*r + .18*sin(39.0*r) - (ang-.49*t)/skTau;
    float groove = skRail(spiral,.14,px*28.0);
    float label = 1.0-smoothstep(.166-px,.17+px,r);
    float ring = skStroke(r-.205,.010,px);
    float paper = label*smoothstep(.018-px,.029+px,r);
    float fan = dot(dir,vec2(cos(.49*t),sin(.49*t)));
    fan *= fan; fan *= fan;
    float spec = (.12+.88*fan*fan)*(.16+.84*groove);
    vec3 vinyl = .011 + a*(.035+.47*spec);
    return Skin(mix(vinyl,.38*b+.024,paper),.68-.46*label,.29-.12*groove,
                skGain(beat)*(.47*spec*a*(1.0-label)+(.27*paper+.6*ring)*b),
                mix(groove,.55,label));
}

// 08 / Two point sources. Sum of equal cylindrical waves factored
// into moving elliptical crests and a stationary hyperbolic envelope.
Skin skin8(vec3 p, vec3 n, float t, float beat, vec3 a, vec3 b)
{
    vec2 q = skPlane(p);
    vec2 source = vec2(.246,.098);
    float u = length(q-source), v = length(q+source);
    float carrier = 3.85*(u+v)-1.62*t/skTau;
    float envelope = 3.85*(u-v);
    float amp = cos(skTau*envelope);
    float power = mix(.5,amp*amp,skResolve(fwidth(envelope)*2.0));
    float wave = sin(skTau*carrier)*amp;
    float crest = skStroke(1.0-abs(wave),.25,.04+.5*fwidth(wave));
    float ok = skResolve(fwidth(carrier)*2.0);
    crest = mix(.25*power,crest,ok);
    vec3 ink = mix(a,b,.5+.5*wave*ok);
    return Skin(.012+.16*power*ink,.26,.30,
                skGain(beat)*(.13*power+crest*.93)*ink,crest);
}

// 09 / Spectrogram. The music that plays: low notes below, high ones above, and
// every moment runs from the middle outwards. Without music, synthetic frequency
// rows, with several pitched ridges and staggered columns of energy.
Skin skin9(vec3 p, vec3 n, float t, float beat, vec3 a, vec3 b)
{
    vec2 q = skPlane(p)*vec2(19.0,21.0);
    vec2 px = fwidth(q);
    vec2 id = mix(q,floor(q)+.5,vec2(skResolve(px.x),skResolve(px.y)));
    float x = id.x*.34-.69*t;
    float y = id.y*.37+.89*sin(x)+.24*sin(2.0*x+.31*t);
    float ridge = .5+.5*cos(1.84*y);
    float heat = (.048+.95*ridge*ridge)*(.71+.19*cos(x*2.0)+.10*cos(y+x*4.0));
    float age = .05*abs(id.x);
    if(SoundNow.y > 0.0)
        heat = mix(heat,.03+(.7-.25*age)*smoothstep(.06,.85,skHeard(age,.5+.026*id.y)),SoundNow.y);
    heat = mix(.26,heat,skResolve(max(px.x,px.y)*.75));
    float gate = skRail(q.x-.5,.45,px.x)*skRail(q.y-.5,.42,px.y);
    vec3 bin = mix(a,b,smoothstep(.30,.70,heat))+vec3(.68)*smoothstep(.61,.95,heat);
    return Skin(.004+.015*a+.17*heat*bin*gate,.21,.35,
                skGain(beat*(1.0-SoundNow.y))*bin*heat*gate*1.35,heat*gate);
}

// 10 / Circuit board. Three parallel traces per bus. Each dogleg
// steps sideways by one pitch. A staggered via picks up the travelling pulse.
Skin skin10(vec3 p, vec3 n, float t, float beat, vec3 a, vec3 b)
{
    vec2 q = skPlane(p)*8.8;
    float x = q.x + clamp(q.y+2.5,0.0,1.8)-clamp(q.y-1.3,0.0,1.8);
    float lane = floor(x+.5);
    float y = q.y+mod(lane,3.0)*1.57;
    float px = max(fwidth(x),fwidth(q.y));
    float track = skRail(x,.071,fwidth(x));
    vec2 pad = vec2(x-lane,6.0*(fract(y/6.0+.5)-.5));
    float via = skStroke(length(pad)-.237,.064,px)*skResolve(px);
    float hole = skStroke(length(pad),.19,px);
    float pulse = skRail((y+.8*lane)/6.0-.98*t/skTau,.066,px/6.0);
    float copper = max(via,track*(1.0-hole));
    vec3 light = (.28+.82*pulse)*a*copper + .76*b*via;
    return Skin(.007+.026*a+.22*copper*b,.34+.38*copper,.33,
                skGain(beat)*light,copper);
}

// 11 / Quasicrystal. Five unit wave vectors spaced at 72 degrees.
// A common phase folds the star into nested pentagons and back.
Skin skin11(vec3 p, vec3 n, float t, float beat, vec3 a, vec3 b)
{
    vec2 q = skPlane(p)*18.0;
    float phase = .57*t;
    vec2 pair1 = vec2(.309017*q.x+phase,.951057*q.y);
    vec2 pair2 = vec2(-.809017*q.x+phase,.587785*q.y);
    float v = cos(q.x+phase)+2.0*(cos(pair1.x)*cos(pair1.y)+cos(pair2.x)*cos(pair2.y));
    float w = .55*fwidth(v);
    float ok = skResolve(skPixel(q)*.23);
    float seam = mix(.17,skStroke(abs(v)-1.36,.25,w),ok);
    float star = mix(.12,smoothstep(1.9-w,3.2+w,abs(v)),ok);
    vec3 jewel = mix(a,b,smoothstep(-.72,.72,v*ok));
    return Skin(.012+(.054+.39*star)*jewel,.49,.27,
                skGain(beat)*(seam*(jewel+.13)+.36*star*jewel),max(star,seam));
}

// 12 / Flow. Level sets of a stream function. A pair of smooth
// vortices deflects a transverse current; tracer light runs down the filaments.
Skin skin12(vec3 p, vec3 n, float t, float beat, vec3 a, vec3 b)
{
    vec2 q = skPlane(p);
    vec2 d = vec2(.285,.17+.086*sin(.65*t));
    vec2 u = q-d, v = q+d;
    float psi = q.y+.32*q.x+.171*log((.025+dot(u,u))/(.025+dot(v,v)));
    float phase = 7.2*psi;
    float px = fwidth(phase);
    float silk = skRail(phase,.108,px);
    float fine = skRail(phase-.26,.033,px);
    float trail = .5+.5*sin(7.0*q.x+2.0*psi-1.53*t);
    vec3 stream = mix(a,b,smoothstep(-.31,.31,psi));
    return Skin(.008+.045*stream+.12*silk*stream,.44,.28,
                skGain(beat)*((.38+.74*trail)*silk*stream+.28*fine*(stream+.22)),silk);
}

Skin scienceSkin(int id, vec3 p, vec3 n, float t, float beat, vec3 a, vec3 b)
{
    switch(id)
    {
        case 1: return skin1(p,n,t,beat,a,b);
        case 2: return skin2(p,n,t,beat,a,b);
        case 3: return skin3(p,n,t,beat,a,b);
        case 4: return skin4(p,n,t,beat,a,b);
        case 5: return skin5(p,n,t,beat,a,b);
        case 6: return skin6(p,n,t,beat,a,b);
        case 7: return skin7(p,n,t,beat,a,b);
        case 8: return skin8(p,n,t,beat,a,b);
        case 9: return skin9(p,n,t,beat,a,b);
        case 10: return skin10(p,n,t,beat,a,b);
        case 11: return skin11(p,n,t,beat,a,b);
        case 12: return skin12(p,n,t,beat,a,b);
    }
    return Skin(vec3(.17),0.0,.6,vec3(0.0),0.0);
}

