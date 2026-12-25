// name: Seed Rain
// params: Stage=1 Growth=0.88 Dry=0.93 Split=0.75 Turn=0.5 Speed=0.31
// memory: off
uniform float Stage,Growth,Dry,Split,Turn,Speed;
out vec4 fragColor;
float ridge(float x,float k){return exp2(-abs(x)*k);}
vec3 tea=vec3(.55,.28,.047),gold=vec3(1.,.86,.32),ivory=vec3(1.,1.,.74);
vec3 seed(vec2 q,float scale,float tilt){
    if(dot(q,q)>scale*scale*2.)return vec3(0);
    vec2 p=rot(tilt)*q/scale;
    p.y*=1.2;
    // Hilum makes an indentation on the inner curve. Maturing coats
    // darken, so pit edges pick up the low-angle light instead.
    float r=length(p)+Dry*.54*exp(-11.*dot(p-vec2(-.62,0),p-vec2(-.62,0)));
    float s=flow(6.*p,.0);
    float d=r-1.+.034*s;
    float pits=ridge(s+.11,6.);
    float l=.48+.25*p.y-.17*p.x+.29*ridge(d+.18,12.);
    vec3 coat=mix(mix(gold,ivory,.57),tea*.66,Dry)*l;
    coat+=gold*(.17+.28*Dry)*pits*(.7+.3*l);
    float line=ridge(d,21.);
    return coat*(1.-smoothstep(-.04,.018,d))+ivory*line*(.82+.35*Drive)+
           gold*.35*ridge(d,4.);
}
void main(){
    int k=int(round(Stage*7.));
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    float tilt=(Turn-.5)*TAU+.036*sin(T*.77);
    p=rot(tilt)*p/(.57+.48*Growth+.038*Drive);
    vec3 c=vec3(0);
    if(k==0)p.y+=.23;
    float s=Split*(.91+.08*sin(.68*T)+.18*Drive);
    if(k==2||k==5){
        // Transverse view. Two rows on the placenta in each quadrant.
        vec2 q=abs(p)-.093*s;
        for(int i=0;i<3;i++){
            float a=.33+.46*float(i);
            vec2 v=vec2(cos(a),sin(a));
            c+=seed(q-v*.221,.052,-a);
            if(i<2)c+=seed(q-rot(.22)*v*.128,.038,-a-.22);
        }
    }else if(k==7){
        // Gravity acts down the frame. A fresh group enters above the crop.
        for(int i=0;i<20;i++){
            float j=float(i);
            vec2 h=hash2(vec2(i,41));
            float u=fract(T*.31+h.x);
            vec2 center=vec2((h.y-.5)*(.82+.79*u),.75-1.64*u*u);
            c+=seed(p-center,.039+.057*h.y,j+u*8.);
        }
    }else if(k==4){
        c=seed(p+vec2(.316,.02),.224,T*.17)+seed(p-vec2(.258,.063),.171,-T*.29);
    }else{
        for(int i=0;i<5;i++){
            float y=-.207+.1035*float(i);
            float x=.067+.024*cos(y*9.)+s*pow(smoothstep(-.36,.38,y),2.)*.42;
            c+=seed(vec2(abs(p.x)-x,p.y-y),k==0?.036:k==1?.045:.059,1.2+.41*sin(float(i)));
        }
    }
    fragColor=opaque(c);
}