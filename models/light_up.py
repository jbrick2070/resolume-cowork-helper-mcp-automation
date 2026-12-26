"""python models/light_up.py in.glb out.glb [lights=S,V] [strength=X] [metal=M,R] [tint=r,g,b]

Gives a generated model with one colour picture what such models lack: lamps that shine, metal that is metal.
  lights=S,V   every place of the picture at least that saturated (S) and that bright (V), 0..1, becomes a light of its own colour
  strength=X   how strong these lights are (1.5)
  metal=M,R    metalness and roughness of the whole surface
  tint=r,g,b   multiplies the colour (linear)
3Dster lets the lights of a model move with the music."""
import io, json, struct, sys
import numpy as np
from PIL import Image, ImageFilter


def main(source, target, *options):
    options = dict(o.split("=") for o in options)
    raw = open(source, "rb").read()
    size = struct.unpack("<I", raw[12:16])[0]
    doc, data = json.loads(raw[20:20 + size]), bytearray(raw[28 + size:])
    material = doc["materials"][0]
    surface = material.setdefault("pbrMetallicRoughness", {})
    if "metal" in options:
        surface["metallicFactor"], surface["roughnessFactor"] = map(float, options["metal"].split(","))
        surface.pop("metallicRoughnessTexture", None)
    if "tint" in options:
        surface["baseColorFactor"] = [*map(float, options["tint"].split(",")), 1.0]
    if "lights" in options:
        least, bright = map(float, options["lights"].split(","))
        view = doc["bufferViews"][doc["images"][doc["textures"][surface["baseColorTexture"]["index"]]["source"]]["bufferView"]]
        start = view.get("byteOffset", 0)
        picture = Image.open(io.BytesIO(data[start:start + view["byteLength"]])).convert("RGB")
        c = np.asarray(picture, np.float32) / 255
        top, low = c.max(2), c.min(2)
        mask = ((top - low) / np.maximum(top, 1e-3) >= least) & (top >= bright)
        #Single dots are noise of the picture, not lamps.
        soft = Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(5)).filter(ImageFilter.GaussianBlur(0.8))
        deep = np.clip(c - 0.75 * low[..., None], 0, 1)
        deep *= (top / np.maximum(deep.max(2), 1e-3))[..., None]
        glow = Image.fromarray((np.clip(deep, 0, 1) * (np.asarray(soft, np.float32) / 255)[..., None] * 255).astype(np.uint8))
        out = io.BytesIO()
        glow.save(out, "JPEG", quality=90)
        data += b"\0" * (-len(data) % 4)
        doc["bufferViews"].append({"buffer": 0, "byteOffset": len(data), "byteLength": out.tell()})
        data += out.getvalue()
        doc["images"].append({"mimeType": "image/jpeg", "bufferView": len(doc["bufferViews"]) - 1, "name": "lights"})
        doc["textures"].append({**doc["textures"][surface["baseColorTexture"]["index"]], "source": len(doc["images"]) - 1})
        material["emissiveTexture"] = {"index": len(doc["textures"]) - 1}
        material["emissiveFactor"] = [1.0, 1.0, 1.0]
        material.setdefault("extensions", {})["KHR_materials_emissive_strength"] = {"emissiveStrength": float(options.get("strength", 1.5))}
        used = doc.setdefault("extensionsUsed", [])
        if "KHR_materials_emissive_strength" not in used:
            used.append("KHR_materials_emissive_strength")
        print("%.1f %% of the picture shines" % (100 * mask.mean()))
    data += b"\0" * (-len(data) % 4)
    doc["buffers"][0]["byteLength"] = len(data)
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(target, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(data)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(data), b"BIN\0") + data)


if __name__ == "__main__":
    main(*sys.argv[1:])
