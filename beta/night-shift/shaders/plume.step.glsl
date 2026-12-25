// steps: 1
uniform sampler2D State;
uniform int Frame;
uniform float Jet, Wind, Stir, Speed;

// Passive tracers in moving air. In our coordinates the upwind edge is
// on the left. Backtrace one step through a crosswind shear and eddies.
// The channels carry total concentration, short puffs and two dye labels.

out vec4 next;
void main(){
    float ar=Size.x/Size.y;
    vec2 p=(uv-.5)*vec2(ar,1.);
    float k=floor(7.*Jet+.5);
    float t=T+1.7*k;
    vec2 v=vec2(.34+.32*Wind,.065*sin(t*1.4+4.*p.x));
    // The tangent vector (-y,x) gives each eddy zero divergence.
    for(int i=0;i<4;i++){
        float j=float(i);
        vec2 c=vec2(-.49+.37*j+.133*sin(.82*t+j),.18*cos(1.1*t+j*4.)+.12*sin(j+k));
        vec2 q=p-c;
        v+=vec2(-q.y,q.x)*(i%2==1?-1.:1.)*(4.+6.*Stir)*exp(-dot(q,q)*(16.+13.*Wind));
    }
    v+=.099*Stir*curl(3.4*p-vec2(.7*t,0.),.51*t);
    vec2 old=uv-v*(Speed*2./60.)/vec2(ar,1.);
    vec2 px=1./Size;
    vec4 m=texture(State,old);
    vec4 near4=texture(State,old+px*vec2(1,0))+texture(State,old-px*vec2(1,0))
              +texture(State,old+px*vec2(0,1))+texture(State,old-px*vec2(0,1));
    m=mix(m,near4*.25,.12)*vec4(.990,.991,.996,.986);
    m*=smoothstep(.0,.018,min(old.x,min(old.y,1.-old.y)))*(1.-smoothstep(.98,1.,old.x));
    // Several sampling geometries of one odour source. The first frame
    // starts with a wind-aligned Gaussian tail to allow a cold pad launch.
    vec2 q=p+vec2(.64,0.);
    float w=.032+.021*Drive;
    float f=.95;
    if(k<.5){
        q.x-=.172;
        float a=atan(q.y,q.x);
        q=vec2(length(q)-.274*(1.+.24*cos(a*5.)),0.);
        // Keep high concentrations at each projecting point.
        f=.12+.88*pow(.5+.5*cos(5.*a),6.);
        w*=.49;
    }else if(k<1.5){
        q.y=abs(q.y)-.187;
        q.x-=.06;
    }else if(k<2.5){
        q.y+=.215*sin(2.15*t);
    }else if(k<3.5){
        q.x-=.24;
        q.y=max(abs(q.y)-.165,0.);
        w*=.58;
    }else if(k<4.5){
        q.y+=.18;
        q.y-=.14*sin(2.*t);
        f=smoothstep(.05,.78,cos(7.2*t));
    }else if(k<5.5){
        q.y=abs(q.y-.06*sin(t))-.232;
        w*=.57;
    }else if(k<6.5){
        q.y-=.19*cos(2.*t);
        q.x-=.29;
    }else{
        q.y=abs(q.y)-.084;
        f=.3+.7*pow(.5+.5*cos(3.1*t),3.);
    }
    // The gap between crosswind packets and the thin rolled curtain
    // require different persistence lengths within the crop.
    if(k==0.)m*=.971;
    if(k==4.)m*=.999;
    if(k==3.)w*=1.34;
    float injection=exp(-dot(q,q)/(w*w))*f;
    float tag=.5+.5*sin(8.*t+29.*p.y+1.9*sin(13.*t-14.*p.x));
    vec4 source=vec4(1.,pow(tag,3.),tag,1.-tag);
    if(Frame==0){
        vec2 g=vec2(min(q.x,.0),q.y+.065*sin(6.*q.x));
        m=vec4(.75,.22,.57,.43)*exp(-dot(g,g)/(.017+w*w)-1.7*max(q.x,0.));
    }
    next=mix(m,source,injection*.52);
}