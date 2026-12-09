"""مكتبة صغيرة تبني مجسمات ثلاثية الأبعاد وتحفظها بصيغة glb (glTF 2.0) بدون أي اعتماد خارجي غير numpy."""
import json
import math
import struct

import numpy as np


def srgb(hexcolor, alpha=1.0):
    h = hexcolor.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    lin = [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]
    return [round(v, 5) for v in lin] + [alpha]


class Material:
    def __init__(self, color, rough=0.55, metal=0.0, alpha=1.0, emissive=None, name=None):
        self.color = srgb(color, alpha)
        self.rough, self.metal, self.alpha = rough, metal, alpha
        self.emissive = srgb(emissive)[:3] if emissive else None
        self.name = name or color


class Mesh:
    def __init__(self, v, n, f):
        self.v = np.asarray(v, dtype=np.float64).reshape(-1, 3)
        self.n = np.asarray(n, dtype=np.float64).reshape(-1, 3)
        self.f = np.asarray(f, dtype=np.int64).reshape(-1, 3)

    def apply(self, m):
        m = np.asarray(m, dtype=np.float64)
        v = np.c_[self.v, np.ones(len(self.v))] @ m.T
        nm = np.linalg.inv(m[:3, :3]).T
        n = self.n @ nm.T
        ln = np.linalg.norm(n, axis=1, keepdims=True)
        ln[ln == 0] = 1
        flip = np.linalg.det(m[:3, :3]) < 0
        f = self.f[:, ::-1] if flip else self.f
        return Mesh(v[:, :3], n / ln, f)


def merge(meshes):
    vs, ns, fs, off = [], [], [], 0
    for m in meshes:
        vs.append(m.v)
        ns.append(m.n)
        fs.append(m.f + off)
        off += len(m.v)
    return Mesh(np.vstack(vs), np.vstack(ns), np.vstack(fs))


# ---------- مصفوفات التحويل ----------
def T(x=0, y=0, z=0):
    m = np.eye(4)
    m[:3, 3] = [x, y, z]
    return m


def S(x=1, y=None, z=None):
    y = x if y is None else y
    z = x if z is None else z
    return np.diag([x, y, z, 1.0])


def R(axis, deg):
    a = np.asarray(axis, dtype=float)
    a = a / np.linalg.norm(a)
    t = math.radians(deg)
    c, s = math.cos(t), math.sin(t)
    x, y, z = a
    m = np.eye(4)
    m[:3, :3] = [[c + x * x * (1 - c), x * y * (1 - c) - z * s, x * z * (1 - c) + y * s],
                 [y * x * (1 - c) + z * s, c + y * y * (1 - c), y * z * (1 - c) - x * s],
                 [z * x * (1 - c) - y * s, z * y * (1 - c) + x * s, c + z * z * (1 - c)]]
    return m


def chain(*ms):
    out = np.eye(4)
    for m in ms:
        out = out @ m
    return out


# ---------- الأشكال الأساسية ----------
def sphere(r=1.0, seg=32, rings=18):
    vs, ns, fs = [], [], []
    for i in range(rings + 1):
        phi = math.pi * i / rings
        for j in range(seg + 1):
            th = 2 * math.pi * j / seg
            x, y, z = math.sin(phi) * math.cos(th), math.cos(phi), math.sin(phi) * math.sin(th)
            vs.append((r * x, r * y, r * z))
            ns.append((x, y, z))
    for i in range(rings):
        for j in range(seg):
            a = i * (seg + 1) + j
            b = a + seg + 1
            fs += [(a, a + 1, b), (a + 1, b + 1, b)]
    return Mesh(vs, ns, fs)


def lathe(profile, seg=48, a0=0.0, a1=2 * math.pi):
    """يدور منحنى [(نصف قطر، ارتفاع)...] حول المحور Y. الاتجاه من الأسفل إلى الأعلى."""
    pts = np.asarray(profile, dtype=float)
    k = len(pts)
    tang = np.zeros((k, 2))
    for i in range(k):
        p0, p1 = pts[max(i - 1, 0)], pts[min(i + 1, k - 1)]
        tang[i] = p1 - p0
    # العمودي الخارجي في المستوى (r, y)
    nr = np.c_[tang[:, 1], -tang[:, 0]]
    ln = np.linalg.norm(nr, axis=1, keepdims=True)
    ln[ln == 0] = 1
    nr /= ln
    vs, ns, fs = [], [], []
    for j in range(seg + 1):
        th = a0 + (a1 - a0) * j / seg
        c, s = math.cos(th), math.sin(th)
        for i in range(k):
            r, y = pts[i]
            vs.append((r * c, y, r * s))
            ns.append((nr[i, 0] * c, nr[i, 1], nr[i, 0] * s))
    for j in range(seg):
        for i in range(k - 1):
            a = j * k + i
            b = (j + 1) * k + i
            fs += [(a, a + 1, b), (b, a + 1, b + 1)]
    m = Mesh(vs, ns, fs)
    # التأكد من أن الوجوه إلى الخارج
    c = m.v.mean(axis=0)
    tri = m.v[m.f]
    nrm = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    cen = tri.mean(axis=1) - c
    if (np.einsum("ij,ij->i", nrm, cen) < 0).sum() > len(nrm) / 2:
        m.f = m.f[:, ::-1]
    return m


def cylinder(r0=1.0, r1=None, h=1.0, seg=40, caps=True):
    """أسطوانة أو مخروط مقطوع على المحور Y من -h/2 إلى h/2؛ r0 السفلى وr1 العليا."""
    r1 = r0 if r1 is None else r1
    prof = [(0, -h / 2)] * caps + [(r0, -h / 2), (r1, h / 2)] + [(0, h / 2)] * caps
    if caps:
        side = lathe([(r0, -h / 2), (r1, h / 2)], seg)
        bottom = lathe([(0, -h / 2), (r0, -h / 2)], seg)
        bottom.n[:] = (0, -1, 0)
        top = lathe([(r1, h / 2), (0, h / 2)], seg)
        top.n[:] = (0, 1, 0)
        out = [side, bottom, top]
        for m in out[1:]:
            tri = m.v[m.f]
            nrm = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
            want = m.n[m.f[:, 0]]
            if (np.einsum("ij,ij->i", nrm, want) < 0).sum() > len(nrm) / 2:
                m.f = m.f[:, ::-1]
        return merge(out)
    return lathe([(r0, -h / 2), (r1, h / 2)], seg)


def torus(R_=1.0, r=0.2, seg=48, side=16):
    vs, ns, fs = [], [], []
    for i in range(seg + 1):
        u = 2 * math.pi * i / seg
        for j in range(side + 1):
            v = 2 * math.pi * j / side
            x = (R_ + r * math.cos(v)) * math.cos(u)
            z = (R_ + r * math.cos(v)) * math.sin(u)
            y = r * math.sin(v)
            vs.append((x, y, z))
            ns.append((math.cos(v) * math.cos(u), math.sin(v), math.cos(v) * math.sin(u)))
    for i in range(seg):
        for j in range(side):
            a = i * (side + 1) + j
            b = (i + 1) * (side + 1) + j
            fs += [(a, b, a + 1), (a + 1, b, b + 1)]
    return Mesh(vs, ns, fs)


def flat_faces(faces, center=None):
    """مجسم بوجوه مسطحة؛ كل وجه قائمة رؤوس محدبة. الوجوه توجه إلى الخارج تلقائيا."""
    allv = np.vstack([np.asarray(f, dtype=float) for f in faces])
    c = allv.mean(axis=0) if center is None else np.asarray(center, dtype=float)
    vs, ns, fs = [], [], []
    for face in faces:
        p = np.asarray(face, dtype=float)
        nrm = np.cross(p[1] - p[0], p[2] - p[0])
        nrm /= np.linalg.norm(nrm)
        order = list(range(len(p)))
        if np.dot(nrm, p.mean(axis=0) - c) < 0:
            nrm = -nrm
            order = order[::-1]
        base = len(vs)
        for idx in order:
            vs.append(p[idx])
            ns.append(nrm)
        for k in range(1, len(p) - 1):
            fs.append((base, base + k, base + k + 1))
    return Mesh(vs, ns, fs)


def box(sx=1.0, sy=1.0, sz=1.0):
    x, y, z = sx / 2, sy / 2, sz / 2
    c = [(-x, -y, -z), (x, -y, -z), (x, y, -z), (-x, y, -z), (-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z)]
    idx = [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (3, 2, 6, 7), (0, 3, 7, 4), (1, 2, 6, 5)]
    return flat_faces([[c[i] for i in f] for f in idx], center=(0, 0, 0))


def rounded_box(sx, sy, sz, n=5.0, seg=40, rings=24):
    """صندوق بزوايا مدورة (superellipsoid) للخلية النباتية."""
    def f(w, e):
        return math.copysign(abs(w) ** e, w)
    vs, ns, fs = [], [], []
    e = 2.0 / n
    for i in range(rings + 1):
        phi = -math.pi / 2 + math.pi * i / rings
        for j in range(seg + 1):
            th = -math.pi + 2 * math.pi * j / seg
            cp, sp, ct, st = math.cos(phi), math.sin(phi), math.cos(th), math.sin(th)
            x, y, z = f(cp, e) * f(ct, e), f(sp, e), f(cp, e) * f(st, e)
            vs.append((sx / 2 * x, sy / 2 * y, sz / 2 * z))
            ns.append((f(cp, 2 - e) * f(ct, 2 - e) / (sx / 2), f(sp, 2 - e) / (sy / 2), f(cp, 2 - e) * f(st, 2 - e) / (sz / 2)))
    for i in range(rings):
        for j in range(seg):
            a = i * (seg + 1) + j
            b = a + seg + 1
            fs += [(a, b, a + 1), (a + 1, b, b + 1)]
    m = Mesh(vs, ns, fs)
    ln = np.linalg.norm(m.n, axis=1, keepdims=True)
    ln[ln == 0] = 1
    m.n = m.n / ln
    tri = m.v[m.f]
    nrm = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    if (np.einsum("ij,ij->i", nrm, tri.mean(axis=1)) < 0).sum() > len(nrm) / 2:
        m.f = m.f[:, ::-1]
    return m


def tube(points, radius, seg=20, caps=True):
    """أنبوب يمر بنقاط (نصف قطر ثابت أو قائمة أنصاف أقطار)، مع إطار انتقال متوازٍ."""
    P = np.asarray(points, dtype=float)
    k = len(P)
    rad = np.full(k, radius, dtype=float) if np.isscalar(radius) else np.asarray(radius, dtype=float)
    tans = np.zeros((k, 3))
    for i in range(k):
        tans[i] = P[min(i + 1, k - 1)] - P[max(i - 1, 0)]
        tans[i] /= np.linalg.norm(tans[i])
    ref = np.array([0.0, 0.0, 1.0]) if abs(tans[0][2]) < 0.9 else np.array([1.0, 0.0, 0.0])
    nrm = np.cross(tans[0], ref)
    nrm /= np.linalg.norm(nrm)
    vs, ns, fs = [], [], []
    for i in range(k):
        if i > 0:
            axis = np.cross(tans[i - 1], tans[i])
            sn = np.linalg.norm(axis)
            if sn > 1e-9:
                ang = math.atan2(sn, float(np.dot(tans[i - 1], tans[i])))
                nrm = (R(axis / sn, math.degrees(ang))[:3, :3] @ nrm)
        bin_ = np.cross(tans[i], nrm)
        for j in range(seg + 1):
            a = 2 * math.pi * j / seg
            d = math.cos(a) * nrm + math.sin(a) * bin_
            vs.append(P[i] + rad[i] * d)
            ns.append(d)
    for i in range(k - 1):
        for j in range(seg):
            a = i * (seg + 1) + j
            b = a + seg + 1
            fs += [(a, b, a + 1), (a + 1, b, b + 1)]
    out = [Mesh(vs, ns, fs)]
    if caps:
        for idx, sgn in ((0, -1), (k - 1, 1)):
            base = idx * (seg + 1)
            ring = np.array(vs[base:base + seg])
            c = P[idx]
            cv = [c] + list(ring)
            n_ = tans[idx] * sgn
            f_ = [(0, 1 + (j + 1) % seg, 1 + j) if sgn > 0 else (0, 1 + j, 1 + (j + 1) % seg) for j in range(seg)]
            out.append(Mesh(cv, [n_] * len(cv), f_))
    return merge(out)


# ---------- الكتابة ----------
class Scene:
    def __init__(self):
        self.parts = []  # (name, [(Mesh, Material)])

    def add(self, name, items):
        self.parts.append((name, items))

    def save(self, path):
        mats, mat_idx = [], {}
        buf = bytearray()
        views, accs, meshes, nodes = [], [], [], []

        def add_view(arr, target):
            while len(buf) % 4:
                buf.append(0)
            views.append({"buffer": 0, "byteOffset": len(buf), "byteLength": arr.nbytes, "target": target})
            buf.extend(arr.tobytes())
            return len(views) - 1

        for name, items in parts_sorted(self.parts):
            prims = []
            for mesh, mat in items:
                if id(mat) not in mat_idx:
                    mat_idx[id(mat)] = len(mats)
                    d = {"name": mat.name,
                         "pbrMetallicRoughness": {"baseColorFactor": mat.color, "metallicFactor": mat.metal,
                                                  "roughnessFactor": mat.rough},
                         "doubleSided": True}
                    if mat.alpha < 1:
                        d["alphaMode"] = "BLEND"
                    if mat.emissive:
                        d["emissiveFactor"] = mat.emissive
                    mats.append(d)
                v = mesh.v.astype("<f4")
                n = mesh.n.astype("<f4")
                f = mesh.f.astype("<u4").reshape(-1)
                vi, ni, fi = add_view(v, 34962), add_view(n, 34962), add_view(f, 34963)
                accs.append({"bufferView": vi, "componentType": 5126, "count": len(v), "type": "VEC3",
                             "min": [float(x) for x in v.min(axis=0)], "max": [float(x) for x in v.max(axis=0)]})
                pa = len(accs) - 1
                accs.append({"bufferView": ni, "componentType": 5126, "count": len(n), "type": "VEC3"})
                na = len(accs) - 1
                accs.append({"bufferView": fi, "componentType": 5125, "count": len(f), "type": "SCALAR"})
                ia = len(accs) - 1
                prims.append({"attributes": {"POSITION": pa, "NORMAL": na}, "indices": ia,
                              "material": mat_idx[id(mat)]})
            meshes.append({"name": name, "primitives": prims})
            nodes.append({"name": name, "mesh": len(meshes) - 1})
        while len(buf) % 4:
            buf.append(0)
        gltf = {"asset": {"version": "2.0", "generator": "rehlat-timss"},
                "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}],
                "nodes": nodes, "meshes": meshes, "materials": mats, "accessors": accs,
                "bufferViews": views, "buffers": [{"byteLength": len(buf)}]}
        js = json.dumps(gltf, separators=(",", ":")).encode()
        while len(js) % 4:
            js += b" "
        total = 12 + 8 + len(js) + 8 + len(buf)
        with open(path, "wb") as fh:
            fh.write(struct.pack("<III", 0x46546C67, 2, total))
            fh.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
            fh.write(struct.pack("<II", len(buf), 0x004E4942) + bytes(buf))


def parts_sorted(parts):
    # الأجزاء الشفافة آخرا حتى تعرض بشكل صحيح
    def opaque_first(p):
        return any(m.alpha < 1 for _, m in p[1])
    return sorted(parts, key=opaque_first)
