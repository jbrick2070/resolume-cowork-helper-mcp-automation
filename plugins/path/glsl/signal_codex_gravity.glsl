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

float note(int age, int row)
{
    int newest = int(SoundNow*64.) & 63;
    return texelFetch(Sound, ivec2((newest-age)&63,row),0).r;
}

vec2 massCenter(int i, float t)
{
    if (i == 0) return vec2(-.51 + .14*sin(.28*t), .105 + .094*cos(.34*t));
    if (i == 1) return vec2(.08 + .16*sin(.24*t+1.6), -.08 + .12*cos(.32*t+1.0));
    return vec2(.54 + .13*sin(.38*t+3.), .13 + .078*cos(.41*t+2.3));
}

// A softened depression and its analytic slope. The third component is height.
vec3 pressure(vec2 p, vec2 center, float strength, float radius)
{
    vec2 r = (p-center)*vec2(1.,1.43);
    float inv = inversesqrt(dot(r,r)+radius*radius);
    float height = -strength*inv;
    return vec3(-height*inv*inv*r*vec2(1.,1.43),height);
}

float grit(vec2 p)
{
    vec3 q = fract(p.xyx * .10917);
    q += dot(q,q.zxy+15.13);
    return fract((q.x+q.z)*q.y);
}

float mask(float d, float px)
{
    return 1.0 - smoothstep(-px,px,d);
}

void main()
{
    vec2 v = (uv-.5)*vec2(Size.x/Size.y,1.0);
    float px = 1.15/Size.y;
    vec2 p = v + vec2(.08*v.y, -.034) ;
    float t = Time;
    vec3 top = vec3(0.0);
    float shade = 1.0;
    vec2 centers[3];
    float sizes[3];
    vec3 scars = vec3(0.);
    for (int i=0;i<3;++i)
    {
        float f = float(i);
        float slow = .54*note(47-i*7,4+i*7) + .46*note(58-i*4,5+i*8);
        float mid = note(14+i*9,9+i*5);
        float r = .119-.026*f+(.022*Bass+.017*mid);
        vec2 now = massCenter(i,t);
        vec2 echo = massCenter(i,t-(3.8+f*1.7+slow*1.8));
        centers[i] = now;
        sizes[i] = r;
        top += pressure(p,now,.010-r*.037 + .0019*Bass,r*.70);
        scars += pressure(p,echo,.0015+slow*.0019,.079+.014*f);
        vec2 shadow = (p-now-vec2(.026,-.024))*vec2(1.0,1.30);
        shade *= 1.0-.65*exp(-dot(shadow,shadow)/(r*r*1.5));
    }
    top += scars;
    float pulse = sin(23.0*p.x + 4.1*p.y - .71*t + 47.*top.z);
    float shelf = exp(-4.9*dot(p*vec2(.51,1.28),p*vec2(.51,1.28)));
    vec2 skewed = vec2(p.x + .034*top.x, p.y*1.2 + 1.43*top.z + .022*pulse);
    vec2 weave = skewed * vec2(82.,57.);
    float weft = .5+.5*cos(6.283185*weave.y);
    float warp = .5+.5*cos(6.283185*weave.x);
    float stitch = mix(weft,warp,.39+.20*cos(3.14159*(weave.x+weave.y)));
    float filament = smoothstep(.35,.89,stitch);
    float slope = dot(normalize(vec3(-top.xy*1.8,1.0)),normalize(vec3(-.48,.78,.52)));
    float sheen = smoothstep(.20,.74,slope);
    float stain = smoothstep(.017,.125,length(scars.xy));
    float glint = (.6+.28*Highs+.12*note(33,27))*filament;
    vec3 linen = mix(vec3(.049,.034,.040), vec3(.27,.215,.20), shelf);
    linen += ((.024+.44*glint)*sheen)*vec3(.98,.71,.49)*shelf;
    linen += stain*vec3(.108,.23,.26) * (.40+.59*filament);
    linen *= shade;
    linen += .020*grit(gl_FragCoord.xy);
    float seam = abs(p.y - .428 - .035*p.x);
    linen += vec3(.14,.08,.053)*mask(seam-.0025,px) * (.8-.35*cos(weave.x*6.283));
    seam = abs(p.y + .431 + .028*p.x);
    linen += vec3(.12,.072,.049)*mask(seam-.0025,px);

    vec3 c = linen;
    for (int i=0;i<3;++i)
    {
        float r = sizes[i];
        vec2 q = (p-centers[i])*vec2(1.,1.37);
        q.x += q.y * (float(i)-1.0)*.21;
        float gritBand = .0024*sin(q.x*91.+q.y*77.)*sin(q.y*55.-q.x*41.);
        float d = length(q*vec2(1.,1.05)) - r + gritBand;
        float hemisphere = sqrt(max(.0,1.-dot(q/r,q/r)));
        vec3 n = normalize(vec3(q/r,hemisphere+.0001));
        float gloss = pow(max(0.,dot(n,normalize(vec3(-.45,.52,.74)))),18.);
        float facet = smoothstep(.46,.68,sin(79.*q.x-27.*q.y + 2.4*hemisphere)
                                      + .38*sin(129.*q.y + 35.*q.x));
        float ore = smoothstep(.81,.97,grit(floor(gl_FragCoord.xy*.71)));
        vec3 body = vec3(.039,.030,.034);
        body += (hemisphere*.036+ore*.045)*vec3(.67,.73,.76);
        body += gloss * vec3(.67,.51,.36) * (.58+.34*facet);
        body += facet*.029*max(.0,hemisphere+.8*n.y)*vec3(.9,.46,.28);
        body += (1.-smoothstep(.001,.006,abs(d))) *
                (.12+.075*Mids)*vec3(.95,.68,.43) * smoothstep(-.2,.7,n.y-n.x);
        c = mix(c,body,mask(d,px));
    }
    c *= 1.0-.23*smoothstep(.39,1.1,length(v));
    color = vec4(clamp(c,0.,1.),1.);
}
