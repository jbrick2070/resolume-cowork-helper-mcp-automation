// Night Flower. Drawn by Astra (GPT-6.3) for the composition The Night Shift, whose knobs are fixed here.
const float View = 0.53;
const float Open = 0.9;
const float Turn = 0.54;
const float Zoom = 0.48;
const float Offset = 0.5;
const float Part = 0.0;
const float Dusk = 0.0;
const float Speed = 0.32;
out vec4 fragColor;

// The two plates share coordinates. Turquoise for the joined tissue,
// silver for its ridges and gold for the pollen-bearing anthers.
float glow(float d,float a){return exp2(-abs(d)*a);}
float ink(float d,float w){return 1.-smoothstep(w,w+1.4/Size.y,abs(d));}
vec3 silver=vec3(.76,1.,.93), jade=vec3(.11,.71,.58), pollen=vec3(1.,.79,.31);
vec3 tip(vec2 p,float size){
    p/=size;
    float d=length(vec2(p.x,p.y*2.65));
    float c=1.-smoothstep(.88,1.14,d);
    return pollen*(c*(.68+.34*cos(9.*p.y))+.41*glow(d,1.3))+
           silver*.68*glow(d-.86,7.);
}
vec3 face(vec2 p,float o,float time){
    float r=length(p), a=atan(p.y,p.x)+.22;
    // Five fused sectors. The residual twist is strongest in the folded bud.
    float phase=a+(.15+1.45*(1.-o))*r*3.+.04*sin(9.*r-time);
    float fold=abs(fract(5.*phase/TAU+.5)-.5)*2.;
    float R=(.20+.27*o)*(1.-.27*sqrt(fold)+.034*cos(a*10.+time*.39));
    float u=r/R, d=r-R;
    float keep=1.-smoothstep(0.,.004,d);
    float ridges=pow(.5+.5*cos(fold*3.14159),3.);
    float crease=glow(fold,21.);
    float g=fract(fold*7.+.42*sin(11.*r+fold*7.)+.4*r);
    float fibre=glow(g-.5,16.);
    float shade1=.50+.27*sin(phase*5.+.5)+.16*ridges+.09*fibre;
    float lip=glow(d,155.);
    if(Part<.5){
        vec3 c=mix(jade*.42,silver,clamp(shade1*u*u+.21*o,0.,1.))*(.50+.50*shade1);
        c*=smoothstep(.045,.54,u);
        c+=jade*(.11+.14*sin(5.*phase+u*6.-time*.45))*smoothstep(.14,.47,u);
        c+=silver*.31*crease*smoothstep(.05,.20,u);
        return keep*c+silver*(.51*lip+.14*glow(d,26.));
    }
    float band=glow(u-.42-.18*sin(phase*5.-time),12.);
    vec3 lace=keep*(jade*(.16+fibre*.7+.46*band)*ridges+silver*(crease*.90+.26*fibre))*
                    smoothstep(.14,.4,u);
    // Radial filaments end inside the throat.
    float b=(fract((a-.27)*5./TAU+.5)-.5)*TAU/5.;
    vec2 z=vec2(cos(b),sin(b))*r;
    float h=R*(.34+.03*sin(5.*a+time));
    float shaft=ink(z.y+.037*z.x*sin(24.*r),.003)*(1.-smoothstep(h,h+.004,r));
    return lace+silver*(shaft+.44*lip)+tip(z-vec2(h,0),.043)+
           jade*glow(r-.016,180.);
}
vec3 trumpet(vec2 p,float o,float time){
    float t=clamp(p.x+.54,0.,1.);
    float flare=t*t*t*t;
    float y=p.y-.069*sin(3.4*t)+.02*sin(6.*t+time)*t*t;
    float w=.025+.029*t+.044*sin(t*3.)+flare*.324*o;
    float u=y/w;
    float twist=u+(.18+.79*(1.-o))*t+.14*sin(3.7*t+.16*time);
    float rib=cos(9.4*twist);
    float pleat=pow(.5+.5*rib,4.);
    float end=.45+.046*rib-.038*u*u-.16*(1.-o)*abs(u);
    float d=max(abs(y)-w,p.x-end);
    float shell=1.-smoothstep(-.001,.003,d);
    float stripe=glow(fract(23.*twist+.18*sin(8.*t))-.5,13.);
    float rim=glow(d,178.);
    float tooth=.025+.132*(.5+.5*cos(9.4*u+1.8*t));
    float calyx=(1.-smoothstep(.22+tooth,.23+tooth,t));
    if(Part<.5){
        vec3 skin=mix(jade*.43,silver,t*.94)*(.74+.19*sin(9.4*twist+.8)+.09*stripe+.18*pleat);
        skin=mix(skin,jade*(.28+.42*pleat),calyx);

        if(View>.8)skin*=.16+.84*smoothstep(.53,.74,abs(u));
        return skin*shell+silver*(.50*rim+.13*glow(d,32.));
    }
    vec3 c=shell*(jade*(.07+.38*stripe)+silver*.65*pleat)+silver*.46*rim;
    if(o>.34){
        for(int i=-2;i<=2;i++){
            float j=float(i);
            float h=.34-.04*abs(j)+.018*sin(j*8.+time);
            float v=y-j*o*(.011+.074*t*t);
            float mask=smoothstep(-.29,-.13,p.x)*(1.-smoothstep(h,h+.006,p.x));
            c+=mask*(silver*ink(v,.003)+jade*.24*glow(v,70.))+tip(vec2(p.x-h,v),.049);
        }
    }
    if(View>.97){
        // Style emerging between the filaments with a two-lobed stigma.
        float distanceToStyle=y+.057*t;
        float stain=1.-smoothstep(.414,.436,p.x);
        c*=.38;
        c+=silver*stain*(ink(distanceToStyle,.006)+.38*glow(distanceToStyle,118.));
        vec2 lobes=vec2(p.x-.427,abs(distanceToStyle)-.015);
        c+=vec3(1.,1.,.65)*(ink(length(lobes),.018)+.57*glow(length(lobes),46.));
    }
    return c;
}
void main(){
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    p.x-=(Offset-.5)*1.3;
    p=rot(-TAU*(Turn-.5)+.036*sin(.88*T))*p/(.49+1.02*Zoom);
    float o=clamp(Open+.056*sin(.81*T)+.087*Drive,0.,1.);
    vec3 c;
    if(View<.13||View>.8)c=trumpet(p,o,T);
    else if(View<.32){
        c=trumpet(rot(-.32)*(p-vec2(-.21,.12))*1.36,o,T)+
          trumpet(rot(-.06)*(p-vec2(.19,-.16))*1.66,o*.42,T+.7);
    }else if(View<.7){
        if(View>.57)p.x*=1.51;
        c=face(p,o,T);
    }else{
        c=face(p*1.38+vec2(.41,-.09),o,T)+face(p*1.89-vec2(.60,-.13),o*.86,T+.73);
    }
    c*=1.+Drive*(Part>.5?.29:.12);
    c=mix(c,vec3(1.,.46,.19)*dot(c,vec3(.25,.61,.14))+.21*c.r*vec3(.34,.7,.54),Dusk);
    if(View>.97)c+=silver*.73*max(0.,c.r-.43);
    fragColor=opaque(c);
}