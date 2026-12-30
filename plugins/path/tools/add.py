"""add.py "Pack|Title|glsl name" ...   puts new pictures at the end of Path Signal and into their pack in 3Dster.

add.py --bring FILE NAME "who made it" first turns a shader that stands alone (#version 410, inputs of SHADER_RECIPES.md) into glsl/signal_NAME.glsl.
Then: cmake -S . -B build -A x64, build, draw it and look at it, order.py, guide.py, the flash check."""
import os,re,sys
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))).replace("\\","/")+"/"+"src/"
def without(t,name):                                       # no camera picture here: every look at it finds nothing
    t=re.sub(r"textureSize\( *%s *, *0 *\)"%name,"ivec2( 1 )",t); k=re.compile(r"\b(?:texture|textureLod|texelFetch)\( *%s\b"%name)
    while (m:=k.search(t)):
        d=0
        for e in range(t.index("(",m.start()),len(t)):
            d+=(t[e]=="(")-(t[e]==")")
            if d==0: break
        t=t[:m.start()]+"vec4( 0.0 )"+t[e+1:]
    return t
def bring(src,name,credit,sim=None):                       # sim: "@sim 720x944 f32 linear clamp x1", for the rules of a world. "0x540": as wide as the picture's shape asks
    step=os.path.exists(src+".step.glsl")                  # FILE.step.glsl: a step of 960x540 whose world both of them call Last
    t=open(src+((".step" if step else ".sim") if sim else "")+".glsl",encoding="utf-8").read().replace("\r\n","\n"); L=t.split("\n"); assert L[0].startswith("#version 410"),src
    i=1
    while L[i].startswith("//") or not L[i].strip(): i+=1
    has=not sim and re.search(r"^// (@sim .*)$","\n".join(L[:i]),re.M)
    t="\n".join(["#version 410 core",f"// Drawn for this plugin by {credit}, after docs/SHADER_RECIPES.md."]+(["// "+sim] if sim else [])+L[i:]).rstrip()+"\n"
    t=re.sub(r"^uniform sampler2D (Image, *[\w, ]+);",lambda m:"\n".join("uniform sampler2D %s;"%n.strip() for n in m[1].split(",")),t,flags=re.M)
    t=without(re.sub(r"^uniform sampler2D Image;[^\n]*\n","",t,flags=re.M),"Image")
    bare=re.sub(r"//[^\n]*","",t); assert not re.search(r"\bImage\b",bare),src
    if len(re.findall(r"\bLast\b",bare))==1: t=re.sub(r"^uniform sampler2D Last;[^\n]*\n","",t,flags=re.M)
    if not sim: t=re.sub(r"\bLast\b","State" if step else "Past",t)
    t=re.sub(r"//[^\n]*",lambda c:c[0].translate({215:"x",183:"*",8211:"-",8212:"-",8217:"'",176:" degrees",178:"^2",8722:"-",177:"+-"}).encode("ascii","ignore").decode(),t)
    assert not re.search(r"[^\x00-\x7f]",t),src
    open(R+"../glsl/"+("world_" if sim else "signal_")+name+".glsl","w",encoding="utf-8",newline="\n").write(t)
    if has or step and not sim: bring(src,name,credit,has[1] if has else "@sim 0x540 linear clamp x1")
if sys.argv[1]=="--bring":
    bring(sys.argv[2].removesuffix(".glsl"),sys.argv[3],sys.argv[4]); sys.exit()
rd=lambda n:open(R+n,encoding="utf-8",newline="").read()
def wr(n,t): open(R+n,"w",encoding="utf-8",newline="").write(t)
new=[x.split("|") for x in sys.argv[1:]]
s=rd("PathSignal.cpp"); m=rd("PathModel.cpp")
a=re.search(r"(Titles\(\).*?std::string >\{.*?)( \};)",s,re.S); s=s[:a.end(1)]+",\n			"+", ".join('"%s"'%n[1] for n in new)+s[a.end(1):]
a=re.search(r"(others\[\] = \{.*?)( \};)",s,re.S); s=s[:a.end(1)]+",\n			"+", ".join("glsl::"+n[2] for n in new)+s[a.end(1):]
t=re.findall(r'"([^"]+)"',re.search(r"Titles\(\).*?std::string >\{(.*?)\};",s,re.S).group(1)); o=re.findall(r"glsl::\w+",re.search(r"others\[\] = \{(.*?)\};",s,re.S).group(1)); assert len(t)==len(o)+15 and len(set(t))==len(t),(len(t),len(o))
i=m.index("struct Backdrop"); j=m.index("struct Scene"); b=m[i:j]
for p,n,_ in new:
    assert '"%s", 5'%n not in b
    e=([x.end() for x in re.finditer(r'		\{ "%s", .*\n'%p,b)] or [x.end() for x in re.finditer(r'		\{ "\w+", "[^"]+", \d.*\n',b)])[-1]   # a new pack goes to the end
    b=b[:e]+'		{ "%s", "%s", 5, { { "Picture", %d.0f } } },\n'%(p,n,t.index(n))+b[e:]
for p,n,g in new:                                          # a world with "@sim WxH ... xN" gets its row by itself
    w=R+"../glsl/world_"+g.split("_",1)[1]+".glsl"; k=os.path.exists(w) and re.search(r"^// @sim (.*)$",open(w,encoding="utf-8").read(),re.M)
    if k:
        q=re.search(r"(\d+)x(\d+)",k[1]); W,H=q.groups() if q else ("0","0"); x=re.search(r"(?<!\d)x(\d+)",k[1]); e=s.index("\n		};",s.index("static const Living all[]"))+1
        s=s[:e]+'			{ "%s", glsl::world_%s, "", %s, 1, false, 0, %s, %s, %s },\n'%(n,g.split("_",1)[1],x[1] if x else "1",H,W,"true" if "nearest" in k[1] else "false")+s[e:]
wr("PathSignal.cpp",s); wr("PathModel.cpp",m[:i]+b+m[j:]); print(len(t),"pictures;",[(n[1],t.index(n[1])) for n in new])
