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

// The head may be an integer column or a normalized texel centre.
int head(){
    return int(floor(SoundNow>=1.0 ? SoundNow+0.5 : SoundNow*64.0)) & 63;
}
float tap(int row, int age){
    return clamp(texelFetch(Sound,ivec2((head()-clamp(age,0,63))&63,clamp(row,0,31)),0).r,0.0,1.0);
}
// Four samples with a sliding fractional delay. Age counts backwards.
float hist(int row, float age){
    float a=clamp(age,0.0,59.0);
    int k=int(a);
    float f=fract(a);
    return .25*((1.0-f)*tap(row,k)+tap(row,k+1)+tap(row,k+2)+tap(row,k+3)+f*tap(row,k+4));
}
float env(int row,float age){
    // Convolve two temporal windows before moving high-contrast boundaries.
    // The 12 and 16 column means overlap in four-column groups.
    float a=clamp(age*.72,0.,39.);
    return (hist(row,a)+2.*hist(row,a+4.)+3.*hist(row,a+8.)
        +3.*hist(row,a+12.)+2.*hist(row,a+16.)+hist(row,a+20.))/12.;
}
float sat(float x){return clamp(x,0.,1.);}
const float PI=3.14159265, TAU=6.28318531;
// Counter-clockwise, column vectors.
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,s,-s,c);}
float mask(float d){float w=.85/Size.y;return 1.-smoothstep(-w,w,d);}

// Title: The Teeth of the Press
// Cue: Give the machine a bass note to chew, then follow the strip to the left. Older highs can break a line of print even after the jaws open.
// Still: 6.0
// B2. A mouth built from the keys of an upright piano.
float hash(vec2 p) {
    vec3 a=fract(p.xyx*vec3(.1273,.1173,.1197));
    a+=dot(a,a.zyx+13.2);
    return fract((a.x+a.y)*a.z);
}
float square(vec2 p,vec2 b,float r){
    vec2 q=abs(p)-b+r;
    return length(max(q,0.))+min(max(q.x,q.y),0.)-r;
}
float glint(float x,float center,float w){
    return exp(-dot(abs((x-center)/w),abs((x-center)/w)));
}
vec3 metal(float x){
    float bands=.52+.25*sin(x*7.-.1)+.14*sin(x*14.+1.)+.15*cos(x*23.);
    vec3 m=mix(vec3(.06,.055,.07),vec3(.88,.96,.94),bands);
    return m+vec3(.24,.16,.1)*glint(x,.68,.24);
}
// The teeth and the damaged print share one continuous jaw cycle.
float bite(float t,float low){
    return smoothstep(-1.16,.98,.72*sin(1.62*t)+.31*sin(.47*t+2.)+.39*low);
}
float command(float key,float t,float pitch){
    return .5+.31*sin(1.94*t+key*.8)+.17*sin(.85*t-key*.94)-.22*pitch;
}
void main(){
    float t=Time;
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    float film=hash(floor(uv*Size))-.5;
    float y=p.y+.057*cos(5.*p.x+.42*sin(.53*t))-.011;
    float s=y>=0.?1.:-1.;
    // Arch projection makes the central incisors wider.
    float axis=p.x*(6.28+3.*p.x*p.x);
    float j=floor(axis+.5);
    float x=axis-j;
    float low=.985*env(2,0.)+.015*Bass;
    float mid=.96*env(9+int(j),abs(j)*2.)+.04*Mids;
    float high=.95*env(24-int(j),19.+2.*abs(j))+.05*Highs;
    float close=bite(t,low);
    float jaw=.071+.105*(1.-close);
    float dent=.067*command(j,t,mid);
    float cusp=jaw+dent-.049*close+.007*s*cos(.84*t+j);
    float d=abs(y)-cusp;
    float backlight=exp(-2.9*dot(p,p));
    vec3 c=mix(vec3(.016,.006,.029),vec3(.17,.023,.053),backlight);
    // The rubber bed, black keys and the backing bar.
    float socket=abs(y)-jaw-.127;
    float groove=fract(axis)-.5;
    c+=vec3(.37,.044,.066)*smoothstep(-.12,.1,socket);
    c*=.62+.34*glint(socket,.103,.046)+.13*glint(socket,.21,.052);
    float blackKey=square(vec2(groove,socket*3.2-.35),vec2(.17,.41),.064);
    vec3 ebony=vec3(.055,.026,.051)+vec3(.24,.2,.24)*glint(groove,-.128,.021);
    c=mix(c,ebony,mask(blackKey));
    c=mix(c,metal((socket-.233)*34.),mask(abs(socket-.233)-.024));
    float axle=length(vec2(groove*.12,socket-.233));
    c=mix(c,.4*metal(axle*170.),mask(axle-.014));
    // Transport is right to left. Pinch compresses the carrier as it passes.
    float feed=p.x+.23*t+.022*sin(.61*t);
    float crease=cos(TAU*axis);
    float gap=.007*sin(feed*16.)+.013*sin(feed*6.25);
    float level=env(14+int(j),18.+8.*sin(3.*p.x));
    float height=.091+.016*sin(feed*7.)+.005*level;
    height-=.038*close*(.43+.57*smoothstep(-.31,.65,crease));
    float v=(y-gap)/height;
    float gone=smoothstep(.035,.8,-p.x);
    float age=clamp(-p.x*53.,0.,48.);
    float memory=bite(t+min(0.,p.x)/.23,env(2,age));
    float past=env(27,age+4.);
    float tear=gone*(.15+.83*memory)*(.76+.47*past);
    float ragged=hash(floor(vec2(feed*173.,v*11.)));
    float paper=max(abs(v)-1.+tear*(.27*ragged+.22*cos(71.*feed)+.27),
                    tear*.33-length(vec2((fract(feed*5.6)-.5)*1.27,v-.21*sin(feed*12.))));
    vec3 signal=vec3(1.,.223,.038)*(.89-.17*v+.094*sin(v*6.+4.));
    float ink=v-.42*sin(feed*12.7+.55*sin(feed*31.));
    float channel=abs(fract(2.65*ink)-.5);
    signal=mix(signal,vec3(.99,.93,.653),smoothstep(.274,.306,channel));
    signal=mix(signal,vec3(.188,.036,.02),1.-smoothstep(.022,.056,abs(ink)));
    signal=mix(signal,vec3(.085,.027,.018),1.-smoothstep(.081,.096,length(vec2(fract(feed*14.)-.5,(abs(v)-.836)))));
    signal*=.91+.1*crease*close-.19*tear;
    c=mix(c,signal,smoothstep(-.012,.014,-paper));
    c*=.48+.52*smoothstep(0.,.038,-d);
    // Enamel is gently concave across the lip, with a bevel, a porous
    // yellow heel and a brass clamp that travels with its key.
    float h=.213+.014*cos(j*.77);
    float u=d/h;
    vec2 z=vec2(x*.15,d-.5*h);
    float width=.0715-.016*(u-.13)*(u-.13);
    float body=square(z,vec2(max(.044,width),.5*h),.026);
    float polish=sat(-body/.013);
    float streak=hash(vec2(floor((.4+x)*181.),j));
    float diffuse=(1.-.61*x*x)*(.72+.19*cos(3.*u-.5)+.05*s+.038*streak);
    vec3 ivory=mix(vec3(.90,.933,.905),vec3(.91,.663,.464),smoothstep(.45,.98,u));
    ivory=mix(ivory,vec3(.87,.486,.129),float(j==-3.&&s>0.));
    ivory*=diffuse*mix(.62,1.,sqrt(polish));
    ivory+=vec3(.115,.127,.147)*glint(x,-.27+.121*u,.074)*glint(u,.31,.49);
    ivory+=.19*glint(body,-.003,.0017)*sat(-x+.33-.2*s);
    ivory+=.09*glint(u,.09,.041);
    ivory*=1.-.3*glint(u,.667,.1);
    c=mix(c,ivory,mask(body));
    float post=square(vec2(x*.15,d-.676*h),vec2(.033,.031),.007);
    c=mix(c,metal(x*4.)*.85,mask(post));
    c=mix(c,vec3(.077,.036,.041),mask(post+.006));
    float lever=abs(y)-jaw-.14-.036-.0035*sin(5.*axis+t);
    c=mix(c,metal(lever*136.),mask(abs(lever)-.006));
    float pin=length(vec2(x*.15,d-.675*h));
    c=mix(c,metal(pin*93.),mask(pin-.018));
    c=mix(c,vec3(.083,.037,.055),mask(pin-.01));
    c=mix(c,vec3(.85,.38,.06)+high*vec3(.18,.46,.08),mask(pin-.005));
    c*=.992-.46*dot(p,p);
    color=vec4(clamp(c+film*.041,0.,1.),1.);
}
