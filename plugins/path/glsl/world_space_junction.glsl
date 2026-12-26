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
// Curiosity MMRTG. 8 fins x 2 modules x 48 couples.
// https://ntrs.nasa.gov/api/citations/20120000731/downloads/20120000731.pdf#page=14
// Lower-left 768 x 24 texels, one radial heat equation per column.
// R temperature, G normalized electromotive force, B charge phase, A occupied.
float conduct(int edge) {
    return (edge>=5 && edge<11) ? .139 : .332;
}
void main() {
    ivec2 id=ivec2(gl_FragCoord.xy);
    int i=id.x;
    int j=id.y;
    if(i>=768 || j>=24) {color=vec4(0.);return;}
    vec4 here=texelFetch(Last,id,0);
    float fin=float(i/96);
    float lane=float(i%96)/96.;
    float f=float(j);
    float wind=texture(Sound,vec2(fract(SoundNow-lane*.57),.0625+fin*.125)).r;
    float theta=.78539816*(fin+lane-.5);
    float gust=.5+.49*cos(theta-.534*Time+.72*sin(.294*Time-lane));
    float loss=.0053+.016*gust+.027*wind+.016*Bass;
    float air=.076+.033*sin(.68*Time+theta)+.044*Highs;
    // A fixed hot boundary represents the slow isotope heat source.
    // Only the fin is exposed. Abutting metal faces conduct equal, opposite flux.
    float t=here.x;
    float lo=texelFetch(Last,ivec2(i,max(j-1,0)),0).x;
    float hi=texelFetch(Last,ivec2(i,min(j+1,23)),0).x;
    t+=conduct(j-1)*(lo-t)+conduct(j)*(hi-t);
    if(j>=11) t-=(t-air)*loss;
    if(here.w==0.) t=1.-.82*smoothstep(0.,17.,f);
    if(j==0) t=1.;
    // Seebeck relation with normalized material coefficient. Mids load the circuit.
    float hot=texelFetch(Last,ivec2(i,5),0).x;
    float cold=texelFetch(Last,ivec2(i,11),0).x;
    float e=max(.0,hot-cold);
    float phase=fract(here.z+e*(.013+.019*Mids));
    color=vec4(t,e,phase,1.);
}
