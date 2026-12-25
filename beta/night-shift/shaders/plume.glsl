// name: Night Air
// params: Jet=0.34 Wind=0.53 Stir=0.72 Part=0 Speed=0.34
// memory: half
// steps: 1
uniform sampler2D State;
uniform float Jet,Wind,Stir,Part,Speed;
out vec4 fragColor;
float glint(float d,float k){return exp2(-abs(d)*k);}
void main(){
    vec2 p=(uv-.5)*vec2(Size.x/Size.y,1.);
    vec4 m=texture(State,uv);
    float c=sqrt(max(m.x,0.));
    vec2 slope=vec2(dFdx(c),dFdy(c))*Size.y;
    float light=shade(slope,.085,2.32);
    float k=floor(7.*Jet+.5);
    vec3 azure=vec3(.075,.46,1.), violet=vec3(.51,.23,1.), ice=vec3(.68,1.,1.);
    vec3 col;
    if(Part<.5){
        vec3 dye=mix(azure,violet,clamp(m.z/(m.x+.09),0.,1.));
        col=dye*c*(.58+.48*light)+.37*ice*m.x*m.x;
        col+=azure*.28*min(1.,length(slope)*.11)*c;
        float seam=glint(m.z-.24,31.)+glint(m.w-.20,27.);
        col+=vec3(.22,.53,.93)*seam*(k==3.?.49:.24)*c;
    }else{
        // Isoconcentration contours and a pulse label reveal breaks in
        // the plume. Use the concentration AT the antenna for its response.
        float x=5.4*c;
        float isoline=glint(fract(x+.5)-.5,15.-6.*Drive)*smoothstep(.12,.24,x);
        float puff=glint(m.y-.31,18.);
        col=ice*(.76*isoline+.55*puff)*(.74+.36*c)+violet*m.y*.74;
        if(k==0.){
            vec2 bud=p+vec2(.468,0.);
            float angle=atan(bud.y,bud.x);
            float r=length(bud);
            float d=r-.274*(1.+.24*cos(angle*5.));
            float spokes=glint(fract(angle*5./TAU+.5)-.5,32.);
            col=.38*col+ice*glint(d,144.)+violet*glint(d,29.)*.64+
                (d<0.?1.:0.)*spokes*azure*(.78+.21*sin(r*33.-T*2.));
        }
        // A sparse concentration sample on a fixed optical grid. Diameter
        // encodes concentration, so the holes in a plume remain empty.
        if(k==2.||k==4.){
            float pitch=k==2.?38.:23.;
            vec2 g=p*pitch;
            float spot=length(fract(g)-.5);
            float filled=smoothstep(.09,.56,c);
            float point=1.-smoothstep(.28*filled,.062+.28*filled,spot);
            col=col*(k==2.?.48:.22)+ice*point*filled*(1.+.48*Drive)
                +azure*glint(spot-.33,25.)*filled;
        }
        if(k==3.)col+=ice*.63*glint(fract(c*12.)-.5,19.)*c;
        if(k>=5.){
            float s=k==5.?.87:k==6.?1.58:1.06;
            vec2 q=p/s;
            col*=k==6.?.30:.63;
            float a=clamp((.76-q.x)/.97,0.,1.);
            float y=.043+.29*sin(a*1.78)+.033*sin(a*5.+T)*a;
            if(k==6.)y=.088*sin(4.6*a+.24*T)-.125;
            if(k==7.)y-=.115*sin(2.1*a);
            float d=(k==6.?q.y:abs(q.y))-y;
            float mask=smoothstep(-.22,-.20,q.x)*(1.-smoothstep(.74,.78,q.x));
            float width=.006+.012*sin(2.6*a);
            float joint=glint(fract(a*42.)-.5,6.);
            float fine=k==6.?28.:75.;
            float row=a*fine+d*(k==6.?6.:17.);
            float h=hash2(vec2(floor(row),0.)).x;
            float extent=(k==6.?.16:.065)*(.6+.55*h);
            float v=clamp(d/extent,0.,1.);
            float shaftDist=abs(fract(row)-.5);
            float hair=glint(shaftDist,9.+13.*v)*step(.0,d)*(1.-smoothstep(.87,1.,v));
            float bulb=glint(shaftDist,9.)*glint(d-extent,315.);
            vec2 sensor=vec2(p.x,sign(q.y)*s*y);
            if(k==6.)sensor.y=s*y;
            float signal=texture(State,sensor/vec2(Size.x/Size.y,1.)+.5).x;
            float prong=glint(d+.032+.102*signal,320.)*smoothstep(.12,.49,signal);
            col+=mask*(ice*bulb*(.42+1.6*m.x)+azure*prong);
            vec3 shaft=mix(vec3(.24,.57,1.),ice,joint+.45*glint(d+width*.47,300.));
            col+=mask*(shaft*(1.-smoothstep(width,width+.004,abs(d)))+hair*ice+
                 (.28+1.5*signal)*glint(d,46.)*violet+ice*glint(d-width,315.)*.7);
        }
    }
    fragColor=opaque(col);
}