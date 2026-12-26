"""Brings numbers, the table of packs and the credits in the guides up to what the source says. Can be run again."""
import os,re
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))).replace("\\","/")+"/"
ASTRA,CLAUDE,NEON,FABLE=66,56,12,0                                 # who wrote how many: raise these by hand
rd=lambda n:open(R+n,encoding="utf-8",newline="").read()
def wr(n,t): open(R+n,"w",encoding="utf-8",newline="").write(t)
m=rd("src/PathModel.cpp"); s=rd("src/PathSignal.cpp")
back=re.findall(r'^		\{ "(\w+)", "([^"]+)", \d,',m,re.M); sc=re.findall(r'^		\{ "(\w+)", "([^"]+)", "[^"]*", \{',m,re.M)
sig=len(re.findall(r'"([^"]+)"',re.search(r"Titles\(\).*?=\s*\{(.*?)\};",s,re.S).group(1)))
packs=[]; [packs.append(p) for p,_ in back if p not in packs]
N,C,K=len(back),len(sc),len(packs); print(N,"shaders",C,"scenes",K,"packs",sig,"in Path Signal")
NUM={5:"five",9:"nine",10:"ten",11:"eleven"}
t=rd("3DSTER.md"); nl="\r\n" if "\r\n" in t else "\n"
t=re.sub(r"33 models and \d+ shaders","33 models and %d shaders"%N,t); t=re.sub(r"Each of the \d+ scenes","Each of the %d scenes"%C,t)
t=re.sub(r"one of the \d+ shaders","one of the %d shaders"%N,t); t=re.sub(r"\| \d+ finished settings","| %d finished settings"%C,t); t=re.sub(r"\| \d+ moving pictures","| %d moving pictures"%N,t)

a=t.index("| pack | shaders |"); b=t.index(nl+nl,a)
t=t[:a]+nl.join(["| pack | shaders |","|---|---|"]+["| **%s** (%d) | %s |"%(p,sum(q==p for q,_ in back),", ".join(n for q,n in back if q==p)) for p in packs])+t[b:]
a=t.index("All ",t.index("## What is in it")); b=t.index("Astra also designed",a)
t=t[:a]+("All %d shaders were written for this project with AI models: %d by Astra (GPT-6.3, in Codex), %d by Claude Opus,%s and %d by"%(N,ASTRA,CLAUDE," %d by Claude Fable"%FABLE if FABLE else "",NEON)+nl+"Neon (Gemini 4, in Antigravity). ")+t[b:]
assert ASTRA+CLAUDE+NEON+FABLE==N
if "**Auto**" not in t:
    row=re.search(r"^\| \*\*Shader\*\*, \*\*Next Shader\*\*.*$",t,re.M); e=row.end()
    t=t[:e].rstrip("\r")+nl+"| **Auto** | goes on by itself: through the shaders of the pack, through all shaders, the models or the scenes. It waits for a moment when the music comes back in, never changes twice within 16 seconds, and stays put in silence. Off at the start |"+t[e:]
wr("3DSTER.md",t)
t=rd("brand/install.html"); t=re.sub(r"Each of the \d+ scenes","Each of the %d scenes"%C,t); t=re.sub(r"one of \d+ moving pictures","one of %d moving pictures"%N,t); wr("brand/install.html",t)
t=rd("brand/release.py"); t=re.sub(r"Shaders \(\d+\)","Shaders (%d)"%N,t); wr("brand/release.py",t)
t=rd("README.md"); t=re.sub(r"\| Path Signal \| \d+ shaders that show how things carry signals: [^|]*?\. The same","| Path Signal | %d shaders: television, records, circuits, machines, stage, paper, the world, time and living things. The same"%sig,t); wr("README.md",t)
M=sum(1 for l in rd("built_in.txt").splitlines() if l.strip() and l[0]!="#")
t=rd("brand/page/index.html"); t=re.sub(r"<b>\d+</b>models inside","<b>%d</b>models inside"%M,t); t=re.sub(r"<b>\d+</b>one-touch","<b>%d</b>one-touch"%C,t); t=re.sub(r"<b>\d+</b>shaders","<b>%d</b>shaders"%N,t)
t=re.sub(r"\d+ built-in models","%d built-in models"%M,t); t=re.sub(r"- \d+ shaders in \w+ packs","- %d shaders in %s packs"%(N,NUM.get(K,K)),t); t=re.sub(r"- \d+ one-touch","- %d one-touch"%C,t); wr("brand/page/index.html",t)
