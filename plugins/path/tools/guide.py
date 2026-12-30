"""Brings numbers, the table of packs and the credits in the guides up to what the source says. Can be run again."""
import os,re
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))).replace("\\","/")+"/"
ASTRA,CLAUDE,NEON,FABLE=78,73,12,0                                 # who wrote how many: raise these by hand
# The web page: brand/page/ where the plugin is made, 3dster/ in the public repository. Every file is looked for before any is written.
PAGE="brand/page/index.html" if os.path.isfile(R+"brand/page/index.html") else "../../3dster/index.html"
gone=[n for n in ("src/PathModel.cpp","src/PathSignal.cpp","3DSTER.md","brand/install.html","brand/release.py","README.md","built_in.txt",PAGE) if not os.path.isfile(R+n)]
if gone: raise SystemExit("nothing written, missing under "+R+": "+", ".join(gone))
out={}
rd=lambda n:open(R+n,encoding="utf-8",newline="").read()
def wr(n,t): out[n]=t                                              # written at the end, all or none
m=rd("src/PathModel.cpp"); s=rd("src/PathSignal.cpp")
back=re.findall(r'^		\{ "(\w+)", "([^"]+)", \d,',m,re.M); sc=re.findall(r'^		\{ "(\w+)", "([^"]+)", "[^"]*", \{',m,re.M)
sig=len(re.findall(r'"([^"]+)"',re.search(r"std::string >\{(.*?)\};",s,re.S).group(1)))      # the list inside Titles()
packs=[]; [packs.append(p) for p,_ in back if p not in packs]
N,C,K=len(back),len(sc),len(packs); print(N,"shaders",C,"scenes",K,"packs",sig,"in Path Signal")
NUM={5:"five",9:"nine",10:"ten",11:"eleven",12:"twelve"}
t=rd("3DSTER.md"); nl="\r\n" if "\r\n" in t else "\n"
M=sum(1 for l in rd("built_in.txt").splitlines() if l.strip() and l[0] not in "#=")   # = marks words and shapes, not models
t=re.sub(r"\d+ models and \d+ shaders","%d models and %d shaders"%(M,N),t); t=re.sub(r"Each of the \d+ scenes","Each of the %d scenes"%C,t)
t=re.sub(r"one of the \d+ shaders","one of the %d shaders"%N,t); t=re.sub(r"\| \d+ finished settings","| %d finished settings"%C,t); t=re.sub(r"\| \d+ moving pictures","| %d moving pictures"%N,t)

a=t.index("| pack | shaders |"); b=t.index(nl+nl,a)
t=t[:a]+nl.join(["| pack | shaders |","|---|---|"]+["| **%s** (%d) | %s |"%(p,sum(q==p for q,_ in back),", ".join(n for q,n in back if q==p)) for p in packs])+t[b:]
a=t.index("All ",t.index("## What is in it")); b=t.index("Astra also designed",a)
t=t[:a]+("All %d shaders were written for this project with AI models: %d by Astra (GPT-6.3, in Codex), %d by Claude%s and %d by"%(N,ASTRA,CLAUDE,", %d by Claude Fable"%FABLE if FABLE else "",NEON)+nl+"Neon (Gemini 4, in Antigravity). ")+t[b:]
assert ASTRA+CLAUDE+NEON+FABLE==N
if "**Auto**" not in t:
    row=re.search(r"^\| \*\*Shader\*\*, \*\*Next Shader\*\*.*$",t,re.M); e=row.end()
    t=t[:e].rstrip("\r")+nl+"| **Auto** | goes on by itself: through the shaders of the pack, through all shaders, the models or the scenes. It waits for a moment when the music comes back in, never changes twice within 16 seconds, and stays put in silence. Off at the start |"+t[e:]
wr("3DSTER.md",t)
t=rd("brand/install.html"); t=re.sub(r"Each of the \d+ scenes","Each of the %d scenes"%C,t); t=re.sub(r"one of \d+ moving pictures","one of %d moving pictures"%N,t); wr("brand/install.html",t)
t=rd("brand/release.py"); t=re.sub(r"Shaders \(\d+\)","Shaders (%d)"%N,t); wr("brand/release.py",t)
t=rd("README.md"); t=re.sub(r"\| Path Signal \| \d+ shaders that show how things carry signals: [^|]*?\. The same","| Path Signal | %d shaders: television, records, circuits, machines, stage, paper, the world, time and living things. The same"%sig,t); wr("README.md",t)
t=rd(PAGE); t=re.sub(r"<b>\d+</b>models inside","<b>%d</b>models inside"%M,t)
for words,n in (("3D models",M),("scenes at one press",C)): t=re.sub(r"<b>\d+</b>"+words,"<b>%d</b>%s"%(n,words),t)
t=re.sub(r"\d+ models, \d+ shaders","%d models, %d shaders"%(M,N),t); t=re.sub(r"\d+ models and \d+ shaders","%d models and %d shaders"%(M,N),t); t=re.sub(r"All \d+ models","All %d models"%M,t); t=re.sub(r"<b>\d+</b>one-touch","<b>%d</b>one-touch"%C,t); t=re.sub(r"<b>\d+</b>shaders","<b>%d</b>shaders"%N,t)
t=re.sub(r"\d+ built-in models","%d built-in models"%M,t); t=re.sub(r"- \d+ shaders in \w+ packs","- %d shaders in %s packs"%(N,NUM.get(K,K)),t); t=re.sub(r"- \d+ one-touch","- %d one-touch"%C,t); wr(PAGE,t)
for n,t in out.items(): open(R+n,"w",encoding="utf-8",newline="").write(t)
