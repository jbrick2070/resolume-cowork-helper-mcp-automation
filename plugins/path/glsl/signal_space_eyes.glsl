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

// LONG DISTANCE | Nine Eyes. State is the current RGBA16F tracer field.
float depth(vec4 s){ return s.r+.50*s.g+.37*s.b+.56*(s.a-1.); }
vec3 lacquer(float x){
    vec3 ink=vec3(.035,.015,.042), iron=vec3(.34,.047,.065);
    vec3 oxide=vec3(.93,.225,.074), pollen=vec3(1.,.679,.287);
    vec3 milk=vec3(1.,.955,.81);
    vec3 c=mix(ink,iron,smoothstep(.03,.30,x));
    c=mix(c,oxide,smoothstep(.27,.54,x));
    c=mix(c,pollen,smoothstep(.47,.74,x));
    return mix(c,milk,smoothstep(.72,.98,x));
}
void main(){
    vec2 d=1./vec2(textureSize(State,0));
    vec4 s=texture(State,uv);
    vec2 light=vec2(.72,-.69)*d;
    float a=depth(texture(State,uv+light));
    float b=depth(texture(State,uv-light));
    float c=depth(texture(State,uv+3.5*light));
    float h=depth(s);
    float edges=(a-b)*2.2+(c-h)*.47;
    float grade=.405+1.21*h+.68*s.b+.16*edges;
    vec3 col=lacquer(grade);
    // Shallow relief for the high, pale cloud decks.
    col*=.94+.31*tanh(edges*2.);
    col+=vec3(.088,.081,.067)*smoothstep(.18,.68,edges);
    color=vec4(clamp(col,0.,1.),1.);
}
