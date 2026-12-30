// steps: 1
uniform sampler2D State;
uniform int Frame;
uniform float Stage, Bend, Speed;
out vec4 next;
// A tube extends at its apex. Store the absolute transverse position of
// each new piece of wall, its birth time, and its thickness. Once laid,
// the wall cannot follow the tip or change shape with the next beat.
void main(){
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    int k=int(round(Stage*7.));
    vec4 last=texture(State,uv);
    // Beside the tip the alpha keeps the stage, as tip+2k, the same all over: another stage begins anew.
    bool fresh=Frame==0||int(floor(last.a*.5))!=k;
    if(fresh)last=vec4(0);
    float start=k==2?-.481:k==3?-.60:-.93;
    float stop=k==2?.29:k==5?.208:k==6?-.061:k==7?-.40:.91;
    float u=clamp((p.x-start)/(stop-start),0.,1.);
    float advance=Speed*(.0041+.0046*Drive);
    float tip=fresh?(k>=6?.995:.21):min(1.,last.a-2.*float(k)+advance);
    float dist=100.;
    for(int i=-1;i<=1;i++){
        if(k!=3&&i!=0)continue;
        float j=float(i);
        float bow=(.052+.13*Bend)*sin((k==4?3.:2.)*3.14159*u+.6*j);
        float y=(k==3?.224*j:0.)+(k==3?.26:1.)*bow*sin(3.14159*u);
        y+=.021*sin(17.*u+3.*j)*sin(3.14159*u);
        if(k==5)y-=.26*(1.-u)*(1.-u);
        float d=p.y-y;
        if(abs(d)<abs(dist))dist=d;
    }
    float radius=k==3?.025:k==4?.076:.044;
    if(k>=2&&last.b==0.&&u<=tip&&p.x>=start&&p.x<=stop){
        // A small, permanently recorded variation in tube calibre.
        last.rgb=vec3(abs(dist),T,radius*(.87+.19*Drive+.03*sin(35.*u)));
    }
    next=vec4(last.rgb,tip+2.*float(k));
}