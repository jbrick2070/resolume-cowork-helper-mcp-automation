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
    return .5*(hist(row,age)+hist(row,age+4.0));
}
float sat(float x){return clamp(x,0.,1.);}
const float PI=3.14159265, TAU=6.28318531;
// Counter-clockwise, column vectors.
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,s,-s,c);}
float mask(float d){float w=.85/Size.y;return 1.-smoothstep(-w,w,d);}

// Title: A Permit for Night
// Cue: Watch the dark footprint travel independently of the streets. A low note grants more towns the night, then a treble burst returns through a different district.
// Still: 7.55
float dice(vec2 x){
    vec3 v=fract(vec3(x.y,x.x,x.y)*vec3(.113,.117,.199));
    v+=dot(v,v.yzx+21.33);
    return fract((v.x+v.y)*v.z);
}
float val(vec2 v){
    vec2 c=floor(v),f=fract(v);
    f=f*f*(3.-2.*f);
    return mix(mix(dice(c),dice(c+vec2(1,0)),f.x),
               mix(dice(c+vec2(0,1)),dice(c+1.),f.x),f.y);
}
float earth(vec2 p){
    float z=0.;
    const mat2 R=mat2(1.756,-1.056,1.056,1.756);
    float weight=.53;
    for(int i=0;i<5;i++){
        z+=weight*val(p);
        p=R*p+13.78;
        weight*=.486;
    }
    return z;
}
float specks(vec2 p,float k){
    vec2 c=p*k;
    float h=dice(floor(c));
    vec2 d=fract(c)-vec2(.15+.7*dice(floor(c)+14.7),.25+.5*dice(floor(c)+71.));
    return smoothstep(.875,1.,h)*exp(-dot(d,d)*75.);
}
// Distances to street edges and a family of diagonal trunks.
vec2 road(vec2 x){
    vec2 d=abs(fract(x)-.5);
    return vec2(min(min(d.x,d.y),abs(fract(.5*(x.x-x.y))-.5)),abs(fract(.25*(x.y+2.*x.x))-.5));
}
void main(){
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    float t=Time;
    float pull=(env(1,0.)+env(3,8.)+env(2,16.)+env(5,24.))*.25;
    vec2 s=vec2(-.383+.094*sin(.083*t),.284+.077*cos(.079*t));
    float transit=sin(.139*t-.97);
    vec2 occluder=s+vec2(.64*transit,.032*sin(.19*t+.29));
    vec2 center=vec2(.10,-1.394);
    float radius=1.57;
    vec2 a=(p-center)/radius;
    float limb=length(p-center)-radius;
    float r=length(p-s);
    float moonDist=length(p-occluder)-.095;
    float totality=1.-smoothstep(.0,.15,length(s-occluder));
    float warmth=exp(-3.67*r);
    vec3 sky=vec3(.026,.043,.091)+vec3(.094,.136,.164)*exp(-9.*abs(limb));
    sky+=specks(p,68.)*vec3(.48,.47,.51)+specks(p+2.,132.)*.22;
    sky+=vec3(1.,.446,.15)*warmth*.78;
    // Wide solar aureole, partially hidden by the relay.
    sky+=vec3(.97,.56,.15)*exp(-19.*max(0.,r-.075));
    vec3 star=vec3(1.,.971,.814)-vec3(.03,.14,.19)*smoothstep(.05,.081,r);
    sky=mix(sky,star,mask(r-.079));
    vec3 lunar=vec3(.019,.018,.033)+vec3(.051,.045,.048)*earth((p-occluder)*43.);
    sky=mix(sky,lunar,mask(moonDist));
    sky+=vec3(.97,.74,.51)*.75*exp(-256.*abs(moonDist))*(1.-smoothstep(.05,.205,r))*exp(-6.*r);
    float facing=exp(-3.8*abs(s.x-p.x));
    vec3 air=mix(vec3(.28,.59,.89),vec3(1.,.48,.18),facing);
    sky+=air*(.74*exp(-145.*abs(limb))+.36*exp(-41.*abs(limb)));
    if(limb<=.002){
        // Latitude and longitude on a rolling sphere. Local meridian never crosses a pole.
        vec3 n=vec3(a,sqrt(max(.0,1.-dot(a,a))));
        n.yz=rot(.84)*n.yz;
        n.xy=rot(.18*sin(.031*t)+.10)*n.xy;
        vec2 g=vec2(atan(n.x,n.z),asin(clamp(n.y,-.999,.999)));
        g.x-=.029*t;
        vec2 relief=g*vec2(5.83,5.18)+vec2(8.,13.);
        float bed=earth(relief);
        float shelf=smoothstep(.395,.457,bed);
        float ridge=earth(relief*3.6+bed*2.6);
        float slope=clamp(27.*(dFdx(bed)+.39*dFdy(ridge))*Size.y/1080.,-.25,.31)
                 *smoothstep(.0,.064,-limb);
        // The cast footprint has its own scale. The penumbra contains a glow of late calls.
        vec2 shadow=vec2(.17,-.144)+vec2(.79*transit,.16*sin(.137*t-1.9));
        float dist=length((p-shadow)*vec2(.85,1.32));
        float shadowRadius=.303+.157*pull+.078*totality;
        float shade=1.-smoothstep(shadowRadius-.18,shadowRadius+.084,dist);
        float horizon=clamp(-limb*8.,0.,1.);
        float day=(.16+.84*smoothstep(-.54,.11,limb+.058-.32*(p.x-s.x)))*(1.-shade*.998);
        vec3 water=vec3(.026,.094,.148)+vec3(.08,.24,.27)*day*(.63+.3*ridge);
        float gleam=exp(-28.*abs(p.x-s.x+.065*sin(4.*g.y)));
        water+=gleam*vec3(1.,.51,.21)*(.37+ridge*.82)*day;
        vec3 land=mix(vec3(.023,.039,.079),vec3(.63,.39,.26),day*(.24+1.13*ridge+slope));
        vec3 globe=mix(water,land,shelf);
        // Neighbouring long-distance trunks inherit a common programme.
        vec2 b=rot(.39)*(g*34.);
        b+=.9*vec2(sin(1.03*b.y+.17*b.x),cos(b.x*.72-.15*b.y));
        vec2 street=road(b);
        float dens=smoothstep(.35,.73,earth(relief*1.42+3.5));
        float primary=exp(-33.*street.y);
        float secondary=exp(-22.*street.x);
        vec2 lots=b*5.3;
        float lights=val(lots);
        float windows=val(lots*3.9);
        vec2 corners=abs(fract(lots)-.5);
        float blocks=smoothstep(.07,.27,min(corners.x,corners.y));
        float district=dot(b,vec2(.28,.139));
        float travel=.5+.5*cos(.612*district-.76*t);
        float zone=(b.x+b.y*.5)*.5;
        int row=int(mod(floor(zone),12.));
        float k=smoothstep(.1,.9,fract(zone));
        float relay=mix(env(8+row,4.+35.*travel),env(8+(row+1)%12,4.+35.*travel),k);
        float late=env(26,39.+11.*(1.-travel));
        float network=(.14+.91*dens)*(.42+1.24*shelf)*(1.-.91*day);
        float stations=(.26*secondary+.46*primary+smoothstep(.54,.95,lights)*(.32+.66*windows)*(.21+.86*blocks));
        float edge=exp(-17.*abs(dist-shadowRadius));
        float flux=(.52+.67*travel+.6*relay+.23*late);
        flux*=.65+.34*sin(2.1*district-.84*t+2.)+.37*relay;
        vec3 fire=mix(vec3(1.,.48,.146),vec3(1.,.884,.57),lights);
        vec3 city=fire*network*stations*flux*(.96+.12*Mids);
        city+=vec3(.237,.8,.99)*(.16+late)*primary*edge*(.77+.38*Highs);
        city+=vec3(1.,.56,.38)*network*.13*dens*(.46+relay);
        globe+=min(city,vec3(1.23))*(.95+.09*Bass)*(.07+.93*horizon);
        // Wisps cross over both the old and new street lights.
        float cloud=earth(g*vec2(4.8,12.7)+vec2(.032*t,.04*t)+4.*bed);
        float veil=smoothstep(.547,.756,cloud)*(.16+.6*day);
        globe=mix(globe,mix(vec3(.22,.36,.48),vec3(.98,.777,.566),day),veil);
        globe+=air*(.79*exp(-74.*abs(limb))+.31*exp(-12.*abs(limb)));
        globe+=vec3(.59,.21,.065)*facing*exp(-4.6*abs(limb))*(1.-.8*totality);
        sky=mix(sky,globe,mask(limb));
    }
    sky+=vec3(.29,.14,.063)*warmth*(.8-.46*totality);
    sky+=.023*(dice(floor(uv*Size))-.5);
    color=vec4(clamp(sky,0.,1.),1.);
}
