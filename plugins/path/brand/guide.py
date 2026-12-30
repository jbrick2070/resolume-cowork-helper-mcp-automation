"""python guide.py: the quick guides of guide/*.md as one page with a menu of languages, out/GUIDE.html. It needs no internet.
Before that it checks that every language has what the English one has: headings, steps, rows, names of knobs and files."""
import glob
import html
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
NAMES = {"en": "English", "ja": "日本語", "zh": "中文", "ko": "한국어", "de": "Deutsch", "fr": "Français", "es": "Español", "pt": "Português",
         "it": "Italiano", "nl": "Nederlands", "tr": "Türkçe", "th": "ไทย", "ar": "العربية"}
TALK = os.environ.get("TALK", "b4tr0RL_wtc")                  # the eleven letters of the talk film on YouTube. Empty: no film in the guide.
STORY = {"en": "Film: the story of 3Dster (33 minutes)", "ja": "映像：3Dsterの物語（33分、英語）", "zh": "影片：3Dster 的故事（33 分钟，英语）", "ko": "영상: 3Dster 이야기 (33분, 영어)",
         "de": "Film: die Geschichte von 3Dster (33 Minuten, Englisch)", "fr": "Film : l’histoire de 3Dster (33 minutes, en anglais)", "es": "Película: la historia de 3Dster (33 minutos, en inglés)",
         "pt": "Filme: a história do 3Dster (33 minutos, em inglês)", "it": "Film: la storia di 3Dster (33 minuti, in inglese)", "nl": "Film: het verhaal van 3Dster (33 minuten, Engels)",
         "tr": "Film: 3Dster'ın hikâyesi (33 dakika, İngilizce)", "th": "ภาพยนตร์: เรื่องราวของ 3Dster (33 นาที ภาษาอังกฤษ)", "ar": "فيلم: قصة 3Dster (33 دقيقة، بالإنجليزية)"}
PAGE = """<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><title>3Dster: quick guide</title><meta name="viewport" content="width=device-width">
<style>
:root { color-scheme: light dark; --paper: light-dark(#fff, #101114); --ink: light-dark(#17181b, #f1f1f3); --soft: light-dark(#f1efea, #24262b); --line: light-dark(#d9d6ce, #3a3d44) }
* { box-sizing: border-box }
body { margin: 0; background: var(--paper); color: var(--ink); font: 17px/1.6 "Segoe UI", "Yu Gothic UI", "Microsoft YaHei UI", "Malgun Gothic", "Leelawadee UI", sans-serif }
nav { position: sticky; top: 0; display: flex; flex-wrap: wrap; gap: 6px; padding: 12px max(16px, 50vw - 390px); background: #000 }
nav a { color: #fff; font-weight: 600; text-decoration: none; padding: 4px 12px; border-radius: 6px; border: 1px solid #555 }
nav a[aria-current] { background: #ff9622; border-color: #ff9622; color: #101114 }
nav a:focus-visible { outline: 3px solid #00c8d8; outline-offset: 2px }
@media (max-width: 699px), (max-height: 499px) { nav { position: static } }
article { scroll-margin-top: 200px; max-width: 812px; margin: 0 auto; padding: 24px 16px 64px }
h1 { font-size: 34px; line-height: 1.2; margin: 12px 0 16px } h2 { font-size: 23px; margin: 36px 0 10px }
li { margin: 6px 0 } ul, ol { padding-inline-start: 1.5em }
table { border-collapse: collapse; width: 100%% } td, th { text-align: start; vertical-align: top; padding: 9px 12px; border-bottom: 1px solid var(--line) } td:first-child { width: 38%% }
code { font: 600 .92em Consolas, monospace; background: var(--soft); padding: 1px 6px; border-radius: 4px; overflow-wrap: anywhere; unicode-bidi: isolate }
b { unicode-bidi: isolate }
.film { margin: 24px 0 } .film iframe { display: block; width: 100%%; aspect-ratio: 16 / 9; border: 0; border-radius: 8px; background: #000; margin-bottom: 10px }
.film a { color: inherit; font-weight: 600 }
</style></head><body>
<nav>%s</nav>
%s
<script>
const pages = [...document.querySelectorAll("article")], links = [...document.querySelectorAll("nav a")];
function show(id) {
  if (!pages.some(p => p.id === id)) id = "en";
  pages.forEach(p => p.hidden = p.id !== id);
  links.forEach(a => a.hash === "#" + id ? a.setAttribute("aria-current", "true") : a.removeAttribute("aria-current"));
  document.documentElement.lang = id; scrollTo(0, 0);
  // The player stands in the open language only, and only on the web: YouTube refuses pages opened from a disk. There the link is left.
  document.querySelectorAll(".film iframe").forEach(f => f.remove());
  const film = document.querySelector("article:not([hidden]) .film");
  if (film && location.protocol.startsWith("http")) {
    const f = document.createElement("iframe");
    f.src = "https://www.youtube-nocookie.com/embed/" + film.dataset.id; f.title = film.textContent.trim(); f.loading = "lazy";
    f.allow = "fullscreen; picture-in-picture"; f.allowFullscreen = true; f.referrerPolicy = "strict-origin-when-cross-origin";
    film.prepend(f);
  }
}
addEventListener("hashchange", () => show(location.hash.slice(1)));
show(location.hash.slice(1) || (navigator.languages || []).map(l => l.slice(0, 2)).find(l => pages.some(p => p.id === l)));
</script>
</body></html>
"""
# What a Mac calls things. Taken in this order, on the Markdown here and by the switch on the web page.
MAC = {"Windows'ta": "macOS'te", "Windows": "macOS", "3Dster.dll": "3Dster.bundle", "3DsterFX.dll": "3DsterFX.bundle",
       "Documents\\Resolume Avenue\\Extra Effects": "Documents/Resolume Avenue/Extra Effects", "`%LOCALAPPDATA%\\3Dster`": "`~/Library/Caches/3Dster` + `~/Library/Application Support/3Dster`"}
# Windows | Mac, on the web only: a guide opened from a disk came in a download and already names the files of that download.
SWITCH = """<style>
#system { display: flex; gap: 6px; margin-inline-start: auto }
#system button { font: inherit; font-weight: 600; color: #fff; background: none; padding: 4px 12px; border-radius: 6px; border: 1px solid #555; cursor: pointer }
#system button[aria-pressed="true"] { background: #ff9622; border-color: #ff9622; color: #101114 }
#system button:focus-visible { outline: 3px solid #00c8d8; outline-offset: 2px }
</style>
<script>
if (location.protocol.startsWith("http")) {
  const names = Object.entries(@MAC@), texts = [], codes = [];
  for (const article of pages) {
    // A name in backticks is a whole <code> here, and what takes its place may be two of them.
    for (const code of article.querySelectorAll("code")) {
      const found = names.find(([a]) => a === "`" + code.textContent + "`");
      if (found) codes.push([code, found[1].split("`").map((s, i) => {
        if (!(i % 2)) return document.createTextNode(s);
        const c = document.createElement("code"); c.dir = "ltr"; c.textContent = s; return c;
      }).filter(n => n.textContent)]);
    }
    const walk = document.createTreeWalker(article, NodeFilter.SHOW_TEXT);
    for (let node; (node = walk.nextNode());) {
      let mac = node.data;
      for (const [a, b] of names) if (a[0] !== "`") mac = mac.split(a).join(b);
      if (mac !== node.data) texts.push([node, node.data, mac]);
    }
  }
  const group = document.createElement("span");
  group.id = "system"; group.setAttribute("role", "group"); group.setAttribute("aria-label", "Windows | Mac");
  const buttons = ["Windows", "Mac"].map(name => {
    const b = document.createElement("button");
    b.type = "button"; b.textContent = name; b.onclick = () => use(name === "Mac");
    group.append(b); return b;
  });
  function use(mac) {
    for (const [node, windows, other] of texts) node.data = mac ? other : windows;
    for (const [code, other] of codes) {
      const [from, to] = mac ? [[code], other] : [other, [code]];
      if (from[0].isConnected) { from[0].before(...to); from.forEach(n => n.remove()); }
    }
    buttons.forEach((b, i) => b.setAttribute("aria-pressed", String(i === +mac)));
  }
  document.querySelector("nav").append(group);
  use(/Mac|iPhone|iPad/.test(navigator.platform));
}
</script>
"""


def bones(text):
    """What must be the same in every language."""
    names = [w for w in re.findall(r"\*\*([^*]+)\*\*", text) if re.fullmatch(r"[A-Z3][A-Za-z ]*", w)]
    counts = [len(re.findall(p, text, re.M)) for p in (r"^## ", r"^\d\. ", r"^- ", r"^\|")]
    return counts, sorted(re.findall(r"`([^`]+)`", text)), sorted(names), [text.count(n) for n in ("163", "76", "38", "40", "7.4")]


def inline(s):
    s = re.sub(r"`([^`]+)`", r'<code dir="ltr">\1</code>', html.escape(s, quote=False))
    return re.sub(r"\*\*([^*]+)\*\*", r"<b>\1</b>", s)


def page(text):
    out, inside = [], ""
    for line in text.split("\n") + [""]:
        kind = "ol" if re.match(r"\d\. ", line) else "ul" if line.startswith("- ") else "table" if line.startswith("|") else ""
        if kind != inside:
            out += ["</%s>" % inside] * bool(inside) + ["<%s>" % kind] * bool(kind)
        if kind == "table":
            if not line.startswith("|--"):
                cell = "td" if inside == "table" else "th"
                out.append("<tr>%s</tr>" % "".join("<%s>%s</%s>" % (cell, inline(c.strip()), cell) for c in line.strip("|").split("|")))
        elif kind:
            out.append("<li>%s</li>" % inline(line.split(" ", 1)[1]))
        elif line.startswith("#"):
            level = len(line.split(" ")[0])
            out.append("<h%d>%s</h%d>" % (level, inline(line[level + 1:]), level))
        elif line:
            out.append("<p>%s</p>" % inline(line))
        inside = kind
    return "\n".join(out)


def film(code):
    """The talk film, after the first lines of the guide."""
    return '<div class="film" data-id="%s"><a href="https://www.youtube.com/watch?v=%s">%s</a></div>' % (TALK, TALK, html.escape(STORY[code])) if TALK else ""


def article(code, text):
    body = page(text)
    cut = body.index("<h2>")
    return '<article id="%s" lang="%s"%s>\n%s\n</article>' % (code, code, ' dir="rtl"' if code == "ar" else "", body[:cut] + film(code) + "\n" * bool(TALK) + body[cut:])


def main():
    texts = {}
    for path in glob.glob(os.path.join(os.path.dirname(HERE), "guide", "*.md")):
        with open(path, encoding="utf-8") as f:
            texts[os.path.basename(path)[:-3]] = f.read()
    if set(texts) != set(NAMES):
        sys.exit("These languages do not fit: %s" % (set(texts) ^ set(NAMES)))
    for code, text in texts.items():
        if bones(text) != bones(texts["en"]):
            sys.exit("%s.md does not say the same as en.md:\n%s\n%s" % (code, bones(text), bones(texts["en"])))
    out = os.path.join(HERE, "out", "GUIDE.html")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        whole = PAGE % (" ".join('<a href="#%s" lang="%s">%s</a>' % (c, c, n) for c, n in NAMES.items()),
                        "\n".join(article(c, texts[c]) for c in NAMES))
        f.write(whole.replace("</body>", SWITCH.replace("@MAC@", json.dumps(MAC)) + "</body>"))
    return out


if __name__ == "__main__":
    print(main())
