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

// LONG DISTANCE   /   FIVE EARS   /   A relief print of the array response.
// RG integrate detected powers, BA integrate the complex sum.
void main(){
    vec4 v=texture(State,uv);
    vec2 d=1./vec2(textureSize(State,0));
    vec2 grad=vec2(texture(State,uv+vec2(d.x,0.)).g-texture(State,uv-vec2(d.x,0.)).g,
                   texture(State,uv+vec2(0.,d.y)).g-texture(State,uv-vec2(0.,d.y)).g);
    vec3 normal=normalize(vec3(-grad*165.,1.));
    float h=sqrt(max(0.,v.r));
    float f=sqrt(max(0.,v.g));
    float flux=h-f;
    float phase=atan(v.a+1.e-6,v.b+1.e-6);
    // Fold a set of fine phase isolines over broader power bands.
    float veins=15.*f+6.*h+1.1*sin(2.*phase+6.*h);
    float foil=.5+.5*cos(veins);
    float comb=pow(.5+.5*cos(44.*h+2.5*sin(phase*2.)+phase*3.),7.);
    float glint=pow(max(0.,dot(normal,normalize(vec3(-.54,.54,.74)))),19.);
    vec3 dark=vec3(.018,.023,.113);
    vec3 col=mix(dark,vec3(.067,.186,.81),smoothstep(.036,.43,h)*(.34+.66*foil));
    col=mix(col,vec3(.017,.851,.882),smoothstep(.27,.77,f)*(.56+.42*foil));
    col=mix(col,vec3(.985,.994,.880),smoothstep(.78,.98,f));
    col+=vec3(.69,.102,.49)*smoothstep(.001,.118,flux)*(.25+.66*foil);
    col+=vec3(.18,.26,.36)*comb*smoothstep(.02,.23,h);
    col+=vec3(.73,.96,1.)*(.84*glint+.29*pow(foil,20.)*smoothstep(.12,.68,h));
    col*=.80+.24*normal.z+.24*normal.y;
    color=vec4(clamp(col,0.,1.),1.);
}
