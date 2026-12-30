"""Draws one shader without building the plugin: bench.py NAME out.png [--frames N] [--size WxH] [--music 0..1] [--at T0] [--set Left=10] [--strip K --gap F] [--world high:rounds:fine]

NAME stands for glsl/time_NAME.glsl or signal_NAME.glsl, with world_NAME.glsl as its simulation if there is one. The music is made up.
NAME can also be the path of a shader somebody else wrote (stands alone, with the inputs of SHADER_RECIPES.md).
Needs moderngl, numpy and Pillow."""
import sys,math,time,re,os
import moderngl, numpy as np
from PIL import Image
G=os.path.dirname(os.path.dirname(os.path.abspath(__file__))).replace("\\","/")+"/"+"glsl/"
def r(n):
    t=open(n if os.path.isabs(n) else G+n,encoding="utf-8").read()
    return re.sub(r"[^\x00-\x7f]","-",re.sub(r"\bLast\b","Past",t)) if os.path.isabs(n) else t
a=sys.argv; name=a[1]; out=a[2]
if os.path.isfile(name) and (os.path.splitext(name)[1] or os.path.dirname(name)): name=os.path.abspath(name)   # a file of one's own, not a NAME
def opt(k,d): return a[a.index(k)+1] if k in a else d
N=int(opt("--frames","300")); W,H=map(int,opt("--size","1920x1080").split("x")); music=float(opt("--music","0.6")); t0=float(opt("--at","0")); strip=int(opt("--strip","1"))
sets=dict(x.split("=") for x in opt("--set","").split(",") if x); high,rounds,fine=map(int,opt("--world","288:1:1").split(":"))
V="#version 410 core\nout vec2 uv; void main(){ vec2 p=vec2(gl_VertexID%2,gl_VertexID/2)*2.0-1.0; uv=p*.5+.5; gl_Position=vec4(p,0,1);}"
c=moderngl.create_standalone_context(require=410)
def prog(t):
    try: return c.program(vertex_shader=V,fragment_shader=t)
    except Exception as e: print(str(e)[:1500]); sys.exit(1)
common=r("common.glsl"); FILE=name if os.path.isabs(name) else "time_%s.glsl"%name if os.path.exists(G+"time_%s.glsl"%name) else "signal_%s.glsl"%name; wn="world_%s.glsl"%name; living=not os.path.isabs(name) and os.path.exists(G+wn)
pre=common+(r("world.glsl") if living else "")+(r("letters.glsl") if "glyphSDF" in r(FILE) else "")
show=prog(("" if r(FILE).startswith("#version") else pre)+r(FILE)); glass=prog(common+r("signal_out.glsl"))
vs=c.vertex_array(show,[]); vg=c.vertex_array(glass,[])
def tex(w,h,f="f2"):
    t=c.texture((w,h),4,dtype=f); t.filter=(moderngl.LINEAR,moderngl.LINEAR); return t
past=[tex(W,H),tex(W,H)]; fp=[c.framebuffer([x]) for x in past]
for f in fp: f.clear()
snd=c.texture((64,32),1); snd.filter=(moderngl.LINEAR,moderngl.LINEAR); snd.repeat_y=False
data=np.zeros((32,64),np.uint8); head=0
if living:
    rules=prog(common+r("world.glsl")+r(wn)); vr=c.vertex_array(rules,[]); ww=min(max(fine*high*W//H,64)&~1,2048)
    ab=[[tex(ww,high,"f4"),tex(ww,high,"f4")] for _ in (0,1)]; fw=[c.framebuffer(x) for x in ab]; [f.clear() for f in fw]; cells=tex(64,32,"f4")
    for x in ab:
        for y in x: y.repeat_x=True; y.repeat_y=False
front=0; rnd=0; fo=c.framebuffer([c.texture((W,H),4)])
Ramp=[(0.12,0.02,-0.05),(0.35,0.08,-0.12),(0.6,0.15,0.0),(0.8,0.08,0.12),(0.95,0.0,0.03)]
def st(p,k,v):
    if k in p: p[k].value=v
bass=mids=highs=0.0; travel=0.0; since=100.0; armed=True; q=c.query(time=True); cost=0; shots=[]
for i in range(N):
    dt=1/60; t=t0+i*dt
    beat=math.exp(-6*(t*2%1)); m2=0.5+0.5*math.sin(t*3.1); h2=math.exp(-14*(t*4%1))
    target=(music*beat,music*0.8*m2*(0.6+0.4*math.sin(t*0.7)),music*0.7*h2)
    bass+= (target[0]-bass)*(0.9 if target[0]>bass else 0.12); mids+=(target[1]-mids)*0.2; highs+=(target[2]-highs)*(0.9 if target[2]>highs else 0.2)
    drive=music*0.6; travel+=dt*(0.3+1.2*max(drive,bass)); since+=dt
    if bass>0.5*music+0.01 and armed and since>0.5: since=0; armed=False
    if bass<0.3*music: armed=True
    if int(t*42.7)!=int((t-dt)*42.7):
        head=(head+1)%64; y=np.arange(32)
        v=music*(np.exp(-((y-3)/3.0)**2)*beat+0.9*np.exp(-((y-(12+5*math.sin(t*1.3)))/2.2)**2)*m2+0.7*np.exp(-((y-26)/3.5)**2)*h2+0.25*np.exp(-((y-19-3*math.sin(t*2.1))/1.4)**2))
        data[:,head]=np.clip(255*v,0,255)
    snd.write(data.tobytes())
    def common_u(p,w,h):
        for k,v in dict(Time=t,T=t,Size=(w,h),Bass=bass,Mids=mids,Highs=highs,Drive=drive,Travel=travel,SinceHit=min(since,100),SoundNow=(head+.5)/64,Zoom=1.0,Wear=0.5,Keep=math.exp(-9*dt),KeepLong=math.exp(-dt/1.6),Now=75600+t,Left=float(sets.get("Left",1e6))-t if "Left" in sets else 1e6,Year=2027,Sound=1).items(): st(p,k,v)
    snd.use(1); q.__enter__()
    if living:
        for k in range(rounds if rnd else 1):
            fw[1-front].use(); common_u(rules,ww,high); st(rules,"World",(ww,high)); st(rules,"Round",rnd); st(rules,"A",5); st(rules,"B",6); st(rules,"Cells",7)
            ab[front][0].use(5); ab[front][1].use(6); cells.use(7); vr.render(moderngl.TRIANGLE_STRIP,4); front=1-front; rnd+=1
        ab[front][0].use(5); ab[front][1].use(6); cells.use(7); st(show,"World",(ww,high)); st(show,"Round",rnd); st(show,"A",5); st(show,"B",6); st(show,"Cells",7)
    fp[(i+1)%2].use(); past[i%2].use(0); st(show,"Past",0); common_u(show,W,H); vs.render(moderngl.TRIANGLE_STRIP,4); q.__exit__(None,None,None)
    if i>N//2: cost+=q.elapsed/1e6
    if i>=N-1-(strip-1)*int(opt("--gap","60")) and (N-1-i)%int(opt("--gap","60"))==0:
        x=past[(i+1)%2]; x.build_mipmaps(); x.filter=(moderngl.LINEAR_MIPMAP_LINEAR,moderngl.LINEAR); fo.use(); x.use(0); common_u(glass,W,H)
        for k,v in dict(Past=0,Picture=99,Hue=0.0,Night=0.0,Shine=1.2,Lift=0.0).items(): st(glass,k,v)
        if "Ramp" in glass: glass["Ramp"].value=Ramp
        vg.render(moderngl.TRIANGLE_STRIP,4); x.filter=(moderngl.LINEAR,moderngl.LINEAR); shots.append(Image.frombytes("RGB",(W,H),fo.read(components=3)).transpose(Image.FLIP_TOP_BOTTOM))
if strip>1:
    cw=960; ch=cw*H//W; cols=2 if strip<=4 else 3; rows=(len(shots)+cols-1)//cols; o=Image.new("RGB",(cw*cols,ch*rows))
    for i,s in enumerate(shots): o.paste(s.resize((cw,ch),Image.LANCZOS),(cw*(i%cols),ch*(i//cols)))
    o.save(out)
else: shots[-1].save(out)
m=np.asarray(shots[-1]).mean()/255
print(os.path.basename(name),"%.2f ms"%(cost/max(1,N-N//2-1)),"level %.3f"%m)
