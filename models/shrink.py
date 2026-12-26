"""python models/shrink.py in.glb out.glb [side]: the same model with smaller pictures, for the models inside the plugin.

Pictures longer than `side` are scaled down and stored as JPEG; those with holes in them stay PNG. The shape is not touched."""
import io, json, struct, sys
import numpy as np
from PIL import Image


def lean(doc, data, new):
    """Normals in 16 bits, colours in 8, and no places on a picture where there is no picture."""
    views, accessors = doc["bufferViews"], doc["accessors"]
    kinds = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5126: np.float32}
    count = {"VEC2": 2, "VEC3": 3, "VEC4": 4}
    done = set()

    def rewrite(index, make):
        if index in done:
            return
        a = accessors[index]
        if "bufferView" not in a or "sparse" in a:          # stored as changes to something else: it stays as it is
            return
        view = views[a["bufferView"]]
        n, kind = count[a["type"]], kinds[a["componentType"]]
        stride = view.get("byteStride", n * kind().itemsize)
        start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        rows = np.lib.stride_tricks.as_strided(np.frombuffer(data, np.uint8, offset=start), (a["count"], n * kind().itemsize), (stride, 1))
        values = np.frombuffer(rows.tobytes(), kind).reshape(a["count"], n)
        if kind is not np.float32:
            values = values.astype(np.float32) / np.iinfo(kind).max
        out, component = make(values)
        new[len(views)] = out.tobytes()
        a.update(bufferView=len(views), componentType=component, normalized=True, byteOffset=0)
        a.pop("min", None), a.pop("max", None)
        views.append({"buffer": 0, "target": 34962, "byteStride": out.shape[1] * out.itemsize})
        done.add(index)

    def normals(v):
        v = v / np.maximum(np.linalg.norm(v, axis=1, keepdims=True), 1e-9)
        return np.pad(np.rint(v * 32767), ((0, 0), (0, 1))).astype(np.int16), 5122

    def colours(v):
        return np.pad(np.rint(np.clip(v, 0, 1) * 255), ((0, 0), (0, 4 - v.shape[1])), constant_values=255).astype(np.uint8), 5121

    for mesh in doc["meshes"]:
        for part in mesh["primitives"]:
            attributes = part["attributes"]
            material = json.dumps(doc["materials"][part["material"]]) if "material" in part else ""
            if "Texture" not in material:
                attributes.pop("TEXCOORD_0", None)
            attributes.pop("TANGENT", None)
            for target in part.get("targets", []):          # a shape key moves only what is there
                for key in [k for k in target if k not in attributes]:
                    target.pop(key)
            if "NORMAL" in attributes:
                rewrite(attributes["NORMAL"], normals)
            if "COLOR_0" in attributes:
                rewrite(attributes["COLOR_0"], colours)
    for key in ("extensionsUsed", "extensionsRequired"):
        doc[key] = sorted(set(doc.get(key, [])) | {"KHR_mesh_quantization"})
    #Every user of an accessor is told its new number; what nobody uses is left behind.
    users = [(p["attributes"], k) for m in doc["meshes"] for p in m["primitives"] for k in p["attributes"]]
    users += [(t, k) for m in doc["meshes"] for p in m["primitives"] for t in p.get("targets", []) for k in t]
    users += [(p, "indices") for m in doc["meshes"] for p in m["primitives"] if "indices" in p]
    users += [(s, "inverseBindMatrices") for s in doc.get("skins", []) if "inverseBindMatrices" in s]
    users += [(s, k) for d in doc.get("animations", []) for s in d["samplers"] for k in ("input", "output")]
    kept = sorted({holder[key] for holder, key in users})
    for holder, key in users:
        holder[key] = kept.index(holder[key])
    doc["accessors"] = [accessors[a] for a in kept]


def stored(doc):
    """Everything that names a stretch of the file: accessors, the changes sparse ones consist of, and pictures."""
    parts = [part for a in doc["accessors"] for part in (a, *(a["sparse"][k] for k in ("indices", "values") if "sparse" in a))]
    return [user for user in [*parts, *doc.get("images", [])] if "bufferView" in user]


def shrink(src: bytes, side: int) -> bytes:
    length = struct.unpack_from("<I", src, 12)[0]
    doc = json.loads(src[20:20 + length])
    at = 20 + length
    size = struct.unpack_from("<I", src, at)[0]
    data = src[at + 8:at + 8 + size]
    bumps = {doc["textures"][m["normalTexture"]["index"]].get("source") for m in doc.get("materials", []) if "normalTexture" in m}
    new = {}
    for i, image in enumerate(doc.get("images", [])):
        if "bufferView" not in image:
            continue
        view = doc["bufferViews"][image["bufferView"]]
        raw = data[view.get("byteOffset", 0):view.get("byteOffset", 0) + view["byteLength"]]
        picture = Image.open(io.BytesIO(raw))
        clear = picture.mode in ("RGBA", "LA", "P") and picture.convert("RGBA").getextrema()[3][0] < 250
        picture = picture.convert("RGBA" if clear else "RGB")
        if max(picture.size) > side:
            scale = side / max(picture.size)
            picture = picture.resize((max(1, round(picture.width * scale)), max(1, round(picture.height * scale))), Image.LANCZOS)
        out = io.BytesIO()
        if clear:
            picture.save(out, "PNG", optimize=True)
        else:
            picture.save(out, "JPEG", quality=92 if i in bumps else 87, subsampling=0 if i in bumps else 2, optimize=True)
        if out.tell() < len(raw):
            new[image["bufferView"]] = out.getvalue()
            image["mimeType"] = "image/png" if clear else "image/jpeg"
    lean(doc, data, new)
    body, views, place = bytearray(), [], {}
    for i in sorted({user["bufferView"] for user in stored(doc)}):
        view = doc["bufferViews"][i]
        part = new[i] if i in new else data[view.get("byteOffset", 0):view.get("byteOffset", 0) + view["byteLength"]]
        body += b"\0" * (-len(body) % 4)
        place[i] = len(views)
        views.append({**view, "byteOffset": len(body), "byteLength": len(part)})
        body += part
    for user in stored(doc):
        user["bufferView"] = place[user["bufferView"]]
    doc["bufferViews"] = views
    body += b"\0" * (-len(body) % 4)
    doc["buffers"] = [{"byteLength": len(body)}]
    head = json.dumps(doc, separators=(",", ":")).encode()
    head += b" " * (-len(head) % 4)
    return struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(head) + 8 + len(body)) + struct.pack("<I4s", len(head), b"JSON") + head + struct.pack("<I4s", len(body), b"BIN\0") + bytes(body)


if __name__ == "__main__":
    done = shrink(open(sys.argv[1], "rb").read(), int(sys.argv[3]) if len(sys.argv) > 3 else 1024)
    open(sys.argv[2], "wb").write(done)
