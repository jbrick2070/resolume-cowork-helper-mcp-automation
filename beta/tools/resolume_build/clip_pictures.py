"""Small pictures for clips, in the form Avenue itself saves them.

Avenue keeps a clip's picture in the composition: <PreloadData><EmbeddedThumbnail encoding="LZF" width height bitdepth="32" data="..."/></PreloadData>,
the pixels as blue, green, red, alpha from the top left, packed with LZF and written as base64. A clip without one shows the picture of its plugin,
so a deck full of clips with the same plugin looks like the same clip eight times."""
import base64
import html
import re


def pack(raw):
    """LZF, the simple way: a literal run or a match of at most 264 bytes, at most 8192 bytes back"""
    out, seen, i, n, lit = bytearray(), {}, 0, len(raw), 0

    def literals(end):
        k = lit
        while k < end:
            m = min(32, end - k)
            out.append(m - 1)
            out.extend(raw[k:k + m])
            k += m
    while i < n - 2:
        key = raw[i:i + 3]
        at = seen.get(key, -1)
        seen[key] = i
        if at >= 0 and i - at <= 8192:
            m, most = 3, min(264, n - i)
            while m < most and raw[at + m] == raw[i + m]:
                m += 1
            literals(i)
            d, m2 = i - at - 1, m - 2
            if m2 < 7:
                out.append(m2 << 5 | d >> 8)
            else:
                out.append(7 << 5 | d >> 8)
                out.append(m2 - 7)
            out.append(d & 255)
            i += m
            lit = i
        else:
            i += 1
    literals(n)
    return bytes(out)


def unpack(b):
    o, i = bytearray(), 0
    while i < len(b):
        c = b[i]
        i += 1
        if c < 32:
            o += b[i:i + c + 1]
            i += c + 1
        else:
            m = c >> 5
            if m == 7:
                m += b[i]
                i += 1
            d = ((c & 31) << 8 | b[i]) + 1
            i += 1
            for _ in range(m + 2):
                o.append(o[-d])
    return bytes(o)


def element(image, size=(120, 90), steps=16):
    """the XML for one PIL picture. Fewer steps of brightness make the file smaller; nobody sees it at the size of a clip"""
    from PIL import Image
    im = image.convert("RGB")
    w, h = size
    f = max(w / im.width, h / im.height)
    im = im.resize((max(w, round(im.width * f)), max(h, round(im.height * f))), Image.LANCZOS)
    x, y = (im.width - w) // 2, (im.height - h) // 2
    im = im.crop((x, y, x + w, y + h)).point([min(255, round(v * (steps - 1) / 255) * 255 // (steps - 1)) for v in range(256)] * 3)
    r, g, b = im.split()
    raw = Image.merge("RGBA", (b, g, r, Image.new("L", size, 255))).tobytes()
    data = pack(raw)
    assert unpack(data) == raw
    return '<EmbeddedThumbnail encoding="LZF" width="%d" height="%d" bitdepth="32" data="%s" />' % (w, h, base64.b64encode(data).decode())


def put(text, choose):
    """gives the clips of a composition their pictures. choose(clip's XML) returns an element or None"""
    def one(m):
        clip = m.group(0)
        if "<PreloadData>" in clip:
            return clip
        e = choose(clip)
        return clip if not e else m.group(1) + m.group(2) + "\t<PreloadData>" + m.group(2) + "\t\t" + e + m.group(2) + "\t</PreloadData>" + clip[m.end(1) - m.start(0):]
    return re.sub(r'(<Clip name="Clip"[^>]*>)(\r?\n[ \t]*?)(?=\t<).*?</Clip>', one, text, flags=re.S)


def words(text, size):
    """a text clip: its words, bold, on black"""
    from PIL import Image, ImageDraw, ImageFont
    im = Image.new("RGB", (size[0] * 2, size[1] * 2))
    d, lines = ImageDraw.Draw(im), text.upper().split(" ")
    try:
        big = min(ImageFont.truetype("ariblk.ttf", 100).getlength(w) for w in [max(lines, key=lambda w: ImageFont.truetype("ariblk.ttf", 100).getlength(w))])
        n = int(min(100 * (im.width - 16) / big, (im.height - 10) / len(lines) / 1.08, 64))
        f = ImageFont.truetype("ariblk.ttf", n)
    except OSError:                                        # no Arial Black here: Avenue's own picture stays
        return None
    for k, w in enumerate(lines):
        d.text((im.width / 2, im.height / 2 + (k - (len(lines) - 1) / 2) * n * 1.08), w, font=f, fill="white", anchor="mm")
    return im


def from_folder(text, folder, size=(120, 90)):
    """FOLDER/<clip name>.jpg goes into the clip of that name, FOLDER/row1/<clip name>.jpg into one of layer 1. "Name x12" gets a crowd of it, "Name Light" its outline in colour,
    and a Text Animator without a picture gets its own words."""
    import os
    from PIL import Image, ImageFilter, ImageOps
    done = {}

    def picture(name, kind, row):
        crowd = re.match(r"(.*) x(\d+)$", name)
        big = name.startswith("Big ")
        base = crowd.group(1) if crowd else name[:-6] if name.endswith(" Light") else name[4:] if big else name
        path = os.path.join(folder, "row%d" % row, base + ".jpg")
        if not os.path.exists(path):
            path = os.path.join(folder, base + ".jpg")
        if not os.path.exists(path) and base != name:      # a long name was cut off to make room for "Light"
            path = ([os.path.join(folder, f) for f in sorted(os.listdir(folder)) if f.startswith(base)] + [path])[0]
        if kind == "Text Animator":
            return words(name, size)
        if not os.path.exists(path):
            return None
        im = Image.open(path).convert("RGB")
        if crowd:
            w, h = size[0] * 2 // 3, size[1]
            small, im = im.resize((w * 5 // 4, h * 5 // 4), Image.LANCZOS), Image.new("RGB", (size[0] * 2, size[1] * 2))
            small = small.crop((w // 8, h // 8, w // 8 + w, h // 8 + h))
            for k in range(6):
                im.paste(small, (k % 3 * w, k // 3 * h))
        elif big:
            w, h = im.size
            im = im.crop((w // 5, h // 5, w - w // 5, h - h // 5))
        elif base != name:
            im = ImageOps.colorize(ImageOps.autocontrast(im.convert("L").filter(ImageFilter.FIND_EDGES).filter(ImageFilter.GaussianBlur(0.8))), "black", "white", "#38c8ff")
        return im

    def choose(clip):
        name = re.search(r'<Param name="Name"[^>]*value="([^"]*)"', clip).group(1)
        key = (name, "Text Animator" if re.search(r'type="TextAnimator|name="Text ?Animator"|TextGenerator', clip) else "", int(re.search(r'layerIndex="(\d+)"', clip).group(1)) + 1)
        if key not in done:
            im = picture(html.unescape(name), *key[1:])
            done[key] = element(im, size) if im else None
        return done[key]
    return put(text, choose)
