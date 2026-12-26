#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform sampler2D Past;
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
    return .5*(hist(row,age)+hist(row,age+4.0));
}
float sat(float x){return clamp(x,0.,1.);}
const float PI=3.14159265, TAU=6.28318531;
// Counter-clockwise, column vectors.
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,s,-s,c);}
float mask(float d){float w=.85/Size.y;return 1.-smoothstep(-w,w,d);}
// Title: Kiln for the Past Electron
// Still: 5.1
// Cue: Feed the heater with a low rumble. A high note travels through the two gates to stain the face of the collector.

float hash2(vec2 p){
    vec3 q=fract(p.xyx*vec3(.14371,.17533,.18771));
    q+=dot(q,q.yzx+23.863);
    return fract(q.x*q.z+q.y*q.z);
}
float n2(vec2 p){
    vec2 i=floor(p),s=fract(p); s=s*s*(3.-2.*s);
    return mix(mix(hash2(i),hash2(i+vec2(1,0)),s.x),
               mix(hash2(i+vec2(0,1)),hash2(i+1.),s.x),s.y);
}
float f4(vec2 q){
    mat2 d=mat2(1.7,1.19,-1.19,1.7);
    return .53*n2(q)+.27*n2(d*q)+.135*n2(d*d*q)+.065*n2(d*d*d*q);
}
float bell(float x){return exp(-x*x);}
float sdLine(vec2 p,vec2 a,vec2 b){
    vec2 v=b-a;
    return length(p-a-v*sat(dot(p-a,v)/max(1e-8,dot(v,v))));
}

const vec3 cu=vec3(.94,.39,.139), co=vec3(.11,.46,.76), hot=vec3(1.,.737,.43);
float side;
vec3 polish(float a,float x){
    return mix(vec3(.075,.047,.048),cu,.22+.18*cos(3.*a))
        +hot*(.73*bell(13.*(a-.38))+.35*bell(19.*(a+.66))+.24*bell(5.*(a-1.24)))
        +co*bell(7.*(a+1.23))+.026*sin(863.*x);
}
// x is the axis of the envelope. Drawing the back half first allows wires
// behind the filament to be eclipsed by the front half of the very same cage.
vec3 cage(vec3 c,vec2 p,float radius,float pitch,float k,float dir,float heat){
    float y=p.y/radius;
    if(abs(y)>=1.)return c;
    float a=asin(y),z=dir*radius*cos(a);
    float x=p.x-side*z;
    float winding=x/pitch+(dir>0.?a:PI-a)/TAU-k;
    float d=abs(fract(winding)-.5)*pitch;
    float span=abs(x+.23)-.284;
    float struts=min(abs(p.y-radius*.82),abs(p.y+radius*.82));
    float ends=abs(span+.014);
    float body=max(min(min(d-.0024,struts-.0044),ends-.014),span);
    vec3 metal=polish(a,x)+cu*heat*(.13+.23*bell((x+.22)*8.));
    metal*=.52+.48*smoothstep(-.003,.002,d);
    metal+=hot*.51*bell((ends-.011)*650.)+.42*cu*bell((d-.0014)*1200.);
    c=mix(c,metal*(dir>0.?1.:.43),mask(body));
    return c;
}
void main(){
    float t=Time;
    float bass=.11*Bass+.55*env(2,2.)+.34*env(4,33.);
    float control=.9*env(13,19.)+.1*Mids;
    float flash=hist(25,49.)+.12*Highs;
    float temp=.48+.22*sin(.69*t)+.18*sin(.182*t+.52)+.63*bass;
    side=.23+.14*sin(.23*t);
    vec2 p=rot(.095+.057*cos(t*.11))*((uv-.5)*Size/Size.y);
    float x=p.x,y=p.y;
    float ring=length(vec2(x-clamp(x,-.511,.505),y))-.299;
    float rr=abs(y);
    vec3 c=vec3(.012,.016,.026)+.132*co*bell(ring*14.);
    c+=.24*cu*temp*bell(length(p+vec2(.21,0))*3.7);
    // Glass, re-entrant seals and bus bars.
    for(int i=-1;i<=1;i++){
        float fi=float(i);
        float foot=abs(y-fi*.148);
        c=mix(c,polish(clamp((y-.148*fi)/.012,-1.,1.),x),mask(max(foot-.012,x+.45)));
        float mount=max(abs(x+.634)-.061,foot-.039);
        c=mix(c,polish((y-.148*fi)*27.,x)*.5+vec3(.08,.137,.15),mask(mount));
        c+=.36*hot*mask(max(abs(mount)-.0012,foot-.04));
    }
    float k1=.33*t+.87*control,k2=-.225*t+.26*sin(.59*t);
    c=cage(c,p,.198,.049,k2,-1.,temp);
    c=cage(c,p,.122,.027,k1,-1.,temp);
    // The address of the signal changes along the beam, with the oldest pitch at the plate.
    float u=sat((x+.38)/.935);
    float data=hist(21,52.*u);
    float focus=.015+.127*pow(abs(x-.276+.146*control),1.56)+.014*data;
    float path=sin(7.*x-1.22*t)*.021*sat(2.*x+.5)*(.42+control);
    float beam=bell((y-path)/focus)*smoothstep(-.54,-.26,x)*mask(x-.52);
    c+=mix(cu,co,smoothstep(-.22,.32,x))*beam*(.53+temp+data*.39);
    float coil=abs(y-.062*sin(119.*x-1.4*t+.14*temp));
    float heater=max(coil*.32,abs(x+.24)-.224);
    c+=hot*temp*(.81*bell(heater*232.)+.66*bell(heater*52.));
    // A pair of iris collars pinches the field at the far side of the winding.
    for(int j=0;j<2;j++){
        float r=.13+.09*float(j);
        vec2 e=vec2((x-.136-float(j)*.173)/side,y);
        float rim=length(e);
        float bore=focus*1.22+.015+.021*float(j);
        float d=max(rim-r,bore-rim);
        float rho=clamp(y/r,-1.,1.);
        float barrel=max(abs(e.x)-sqrt(max(0.,r*r-y*y))-.041/side,rr-r);
        vec3 steel=mix(polish(rho,x),co*.57,.31);
        c=mix(c,steel,mask(max(max(barrel,bore-rr),e.x)));
        c=mix(c,steel*.44+.26*hot*bell((rim-bore)*61.),mask(d));
        c+=hot*(.64*bell(d*404.)+.21*bell(d*129.));
    }
    // Collector marks are written radially from past columns.
    vec2 q=vec2((x-.532)/side,y);
    float R=length(q);
    float age=sat(R/.248);
    float reception=env(28,54.*age);
    float ann=sin(R*218.-t*2.5+.93*sin(t*.43))*.5+.5;
    float plate=R-.239;
    vec3 oxide=mix(vec3(.07,.055,.06),co,exp(-9.*R)*(.85+flash));
    oxide+=co*(.12+.28*reception)*ann*bell(5.*(R-.13));
    oxide+=vec3(.71,.85,1.)*bell(R*26.)*(1.+temp)+cu*bell(142.*(R-.22));
    c=mix(c,oxide,mask(plate));
    c+=hot*.65*bell(plate*252.);
    c+=co*.44*bell((x-.487)*21.)*bell((y-path)*10.)*(.38+reception);
    c=cage(c,p,.122,.027,k1,1.,temp);
    c=cage(c,p,.198,.049,k2,1.,temp);
    // Fresnel reflection streaks extend over the middle of the assembly.
    float win=smoothstep(-.5,-.1,x)*(1.-smoothstep(.34,.69,x));
    c+=vec3(.31,.44,.58)*(bell((ring+.019)*137.)*.59+bell(ring*456.)+.25*bell((ring+.031)*392.));
    c+=vec3(.45,.57,.64)*win*(.35*bell((y-.246)*162.)+.23*bell((y-.227)*82.));
    color=vec4(clamp(c+.019*hash2(gl_FragCoord.xy),0.,1.),1.);
}
