#version 410 core
// Drawn for this plugin by Astra in Codex, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform sampler2D State;
uniform float Bass, Mids, Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;

// LONG DISTANCE  /  THE FAR SHORE
// Looking across successive integrations. Left and right banks are separated
// by the unsampled months. Nothing has been drawn across the missing interval.
void main(){
    float t=Time;
    // Screens wider than 16:9 stretch the two banks. Past the last column there is no data.
    float x=(uv.x-.5)*min(1.,Size.x/(Size.y*1.777778));
    float y=uv.y;
    float look=.085*sin(.16*t)+.023*cos(.39*t);
    vec3 dawn=mix(vec3(1.,.79,.56),vec3(.76,.25,.455),smoothstep(.19,.9,y));
    dawn=mix(dawn,vec3(.345,.092,.25),smoothstep(.62,1.16,y));
    float bloom=exp(-abs(x-.04)*9.-abs(y-.47)*6.);
    vec3 col=dawn+vec3(.65,.48,.23)*bloom;
    // Read from far to near so each inked profile occludes those behind it.
    const int layers=66;
    for(int i=0;i<layers;i++){
        float z=float(i)/float(layers-1);
        float u=x/(1.03+.71*z)+.5+look*(z-.48);
        vec4 r=textureLod(State,vec2(u,(.5+z*537.)/540.),0.);
        float baseline=.459-.845*z*z;
        float density=clamp((r.x-.043)*10.9,0.,.52);
        float strata=(.66+.36*r.z)*density;
        float relief=.058*r.y*r.y+.068*r.z;
        float top=baseline+r.w*(strata+relief)*(.81+.53*z);
        float dist=y-top;
        float age=1.-z;
        float alpha=1.-smoothstep(-.0015,.0015,dist);
        float ridge=exp(-abs(dist)*365.);
        float foam=exp(-abs(dist)*51.);
        vec3 bed=mix(vec3(.049,.021,.105),vec3(.76,.189,.305),age*age);
        vec3 ink=mix(vec3(.23,.038,.208),vec3(.975,.296,.368),smoothstep(.38,1.44,r.y));
        vec3 face=mix(bed,ink,foam*r.w);
        face+=vec3(1.,.64,.32)*ridge*(.29+.78*r.y)*r.w;
        face+=.15*vec3(.31,.39,.57)*smoothstep(.35,.87,r.z);
        // With no spectral return, the view opens onto the pale trough.
        face=mix(vec3(.95,.42,.399)+.25*age+.26*bloom,face,r.w);
        face=mix(face,dawn,.57*pow(age,4.));
        col=mix(col,face,alpha);
        col+=vec3(.73,.367,.135)*r.w*foam*(1.-alpha)*(.07+.18*r.y);
    }
    col+=vec3(.11,.065,.04)*bloom;
    color=vec4(clamp(col,0.,1.),1.);
}
