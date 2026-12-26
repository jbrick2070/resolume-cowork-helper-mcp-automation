"""packs.py FOLDER   draws every shader of 3Dster and lays them out by pack in FOLDER/packs.png. Pictures already in FOLDER/pk are used again."""
import re,subprocess,os,sys,concurrent.futures as cf
from PIL import Image,ImageDraw,ImageFont
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))).replace("\\","/")+"/"; S=sys.argv[1].rstrip("/")+"/"
t=open(R+"src/PathModel.cpp",encoding="utf-8").read(); t=t[t.index("Backdrops()"):t.index("int BackdropNamed")]
rows=re.findall(r'\{ "(\w+)", "([^"]+)", \d',t); print(len(rows))
os.makedirs(S+"pk",exist_ok=True)
def shot(i):
    f=S+"pk/"+rows[i-1][1]+".png"
    if os.path.exists(f): return f
    subprocess.run([R+"build/bin/Release/PathPlayer.exe","--shot","3Dster Model=1 Shader=%d Drive=0.2~bass:0.8"%i,"--out",f,"--frames","420","--size","960x540","--drive","0.7"],capture_output=True,timeout=90); return f
with cf.ThreadPoolExecutor(3) as ex: files=list(ex.map(shot,range(1,len(rows)+1)))
W,H,C,G=384,216,6,6; bold=lambda n:ImageFont.truetype("C:/Windows/Fonts/seguibl.ttf",n)
packs=[]; [packs.append(p) for p,_ in rows if p not in packs]
h=sum(76+-(-sum(1 for q,_ in rows if q==p)//C)*(H+G) for p in packs)
im=Image.new("RGB",(C*(W+G)+G,h+G),(10,10,12)); d=ImageDraw.Draw(im); y=0
for p in packs:
    d.text((G+4,y+12),"%s  ·  %d"%(p.upper(),sum(1 for q,_ in rows if q==p)),font=bold(44),fill=(255,255,255)); y+=76
    k=0
    for (q,n),f in zip(rows,files):
        if q!=p: continue
        x=G+(k%C)*(W+G); yy=y+(k//C)*(H+G); im.paste(Image.open(f).convert("RGB").resize((W,H),Image.LANCZOS),(x,yy)); d.text((x+10,yy+H-36),n,font=bold(24),fill="white",stroke_width=4,stroke_fill="black"); k+=1
    y+=-(-k//C)*(H+G)
im.save(S+"packs.png"); print(im.size)
