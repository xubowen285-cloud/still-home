from pathlib import Path
import numpy as np, json, re, itertools
from scipy.spatial import cKDTree
from scipy.spatial.transform import Rotation
from functools import lru_cache

root = Path(__file__).resolve().parent
D = root / "data"
art = root.parents[1]
QA = art / "qa" / "people"
T = art / "textures" / "people"
Out = art / "models"
Preview = art / "previews"


@lru_cache(None)
def obj(name):
    v = []
    uv = []
    faces = []
    ids = []
    group = ""
    for line in (D / (name + ".obj")).read_text(encoding="utf8").splitlines():
        k = line.split()
        if not k:
            continue
        if k[0] == "v":
            v.append(list(map(float, k[1:4])))
        if k[0] == "vt":
            uv.append(list(map(float, k[1:3])))
        if k[0] == "g":
            group = k[1]
        if k[0] == "f" and (name != "base" or group == "body"):
            pairs = [a.split("/") for a in k[1:]]
            faces.append([int(a[0]) - 1 for a in pairs])
            ids.append([int(a[1]) - 1 for a in pairs])
    return np.array(v), np.array(uv), faces, ids


J = json.loads((D / "default.mhskel").read_text(encoding="utf8"))
W = json.loads((D / "default_weights.mhw").read_text(encoding="utf8"))["weights"]


class Human:
    def __init__(self, old):
        self.old = old
        self.name = "grandma" if old else "hero"
        v = obj("base")[0].copy()
        self.n = max(max(x) for x in obj("base")[2]) + 1
        a = "female-old" if old else "male-young"
        d = np.loadtxt(D / ("asian-" + a + ".target"))
        v[d[:, 0].astype(int)] += d[:, 1:]
        self.v = v
        self.origin = v[: self.n, 1].min()
        self.scale = ((1.53 - 0.024) if old else (1.74 - 0.055)) / (v[: self.n, 1].max() - self.origin)
        self.ground = 0.018 if old else 0.022
        self.body = self.xyz(v)
        self.b = {
            name: np.array([self.body[J["joints"][f[k]]].mean(0) for k in ["head", "tail"]])
            for name, f in J["bones"].items()
        }

    def xyz(self, a):
        b = a[:, [0, 2, 1]].copy()
        b[:, 1] *= -1
        b[:, 2] -= self.origin
        b *= self.scale
        b[:, 2] += self.ground
        return b

    def fit(self, name):
        lines = (D / (name + ".mhclo")).read_text(encoding="utf8").splitlines()
        rows = []
        sc = np.ones(3)
        started = False
        for l in lines:
            if l.startswith("delete_verts"):
                break
            a = l.split()
            if not a:
                continue
            if a[0].endswith("_scale"):
                k = "xyz".index(a[0][0])
                sc[k] = abs(self.v[int(a[1]), k] - self.v[int(a[2]), k]) / float(a[3])
            if a[0] == "verts":
                started = True
            if started and a[0].isdigit():
                rows.append(list(map(float, a)))
        q = np.array(rows)
        assert len(q) == len(obj(name)[0]), (name, len(q), len(obj(name)[0]))
        if q.shape[1] == 1:
            return self.xyz(self.v[q[:, 0].astype(int)])
        return self.xyz(np.sum(self.v[q[:, :3].astype(int)] * q[:, 3:6, None], 1) + sc * q[:, 6:9])


def components(name, V):
    links = [set([i]) for i in range(len(V))]
    for a in obj(name)[2]:
        for i in a:
            links[i].update(a)
    rest = set(range(len(V)))
    result = []
    while rest:
        comp = set()
        q = [rest.pop()]
        while q:
            i = q.pop()
            comp.add(i)
            q.extend(links[i] & rest)
            rest -= links[i]
        result.append(sorted(comp))
    return sorted(result, key=len, reverse=True)


# Collapse helper joints to a compact deform skeleton, preserving all finger chains.
class Rig:
    def __init__(self, h):
        self.h = h
        self.b = {}
        self.parent = {}
        self.transform = {}
        self.bone_names = []

        def add(n, p, head, tail, rot=None):
            P = self.transform.get(p, np.eye(4))
            m = np.eye(4)
            if rot is not None:
                m[:3, :3] = rot
                m[:3, 3] = head - rot @ head
            self.transform[n] = M = P @ m
            self.b[n] = np.array([M[:3, :3] @ v + M[:3, 3] for v in [head, tail]])
            self.parent[n] = p
            self.bone_names.append(n)

        a = h.b
        add("root", None, a["root"][0], a["spine05"][1])
        add("spine", "root", a["spine05"][1], a["spine03"][1])
        add("chest", "spine", a["spine03"][1], a["neck01"][0])
        add("neck", "chest", a["neck01"][0], a["head"][0])
        add("head", "neck", *a["head"])
        for sn, s in [(".L", 1), (".R", -1)]:

            def z(n):
                return n + sn

            def vec(n):
                return a[z(n)][0]

            def bn(n, p, f, t, rot=None):
                add(z(n), z(p) if p not in ["chest", "root"] else p, vec(f), vec(t), rot)

            bn("clavicle", "chest", "clavicle", "upperarm01")
            R1 = Rotation.from_euler("y", s * (29 if h.old else 30), degrees=True).as_matrix()
            R2 = Rotation.from_euler("x", 36, degrees=True).as_matrix()
            bn("arm", "clavicle", "upperarm01", "lowerarm01", R1)
            bn("forearm", "arm", "lowerarm01", "wrist", R1.T @ R2 @ R1)
            bn("hand", "forearm", "wrist", "finger3-1")
            for digit in range(1, 6):
                prev = "hand"
                for k in range(1, 4):
                    n = f"finger{digit}-{k}"
                    add(z(n), z(prev), *a[z(n)])
                    prev = n
            bn(
                "thigh",
                "root",
                "upperleg01",
                "lowerleg01",
                Rotation.from_euler("y", s * 3.5, degrees=True).as_matrix(),
            )
            bn("shin", "thigh", "lowerleg01", "foot")
            add(
                z("foot"),
                z("shin"),
                *a[z("foot")],
                Rotation.from_euler("y", -s * 3.5, degrees=True).as_matrix(),
            )
        self.mats = np.array(list(self.transform.values()))

        def remap(n):
            for src, dst in [
                ("pelvis", "root"),
                ("breast", "chest"),
                ("spine05", "root"),
                ("spine04", "spine"),
                ("spine03", "spine"),
                ("spine", "chest"),
                ("neck", "neck"),
            ]:
                if n.startswith(src):
                    return dst
            for src, dst in [
                ("clavicle", "clavicle"),
                ("shoulder", "clavicle"),
                ("upperarm", "arm"),
                ("lowerarm", "forearm"),
                ("wrist", "hand"),
                ("metacarpal", "hand"),
                ("upperleg", "thigh"),
                ("lowerleg", "shin"),
                ("toe", "foot"),
                ("foot", "foot"),
            ]:
                if n.startswith(src):
                    return dst + n[-2:]
            return n if n.startswith("finger") else "head"

        self.w = np.zeros((h.n, len(self.b)))
        for n, v in W.items():
            t = np.array(v)
            t = t[t[:, 0] < h.n]
            self.w[t[:, 0].astype(int), self.bone_names.index(remap(n))] += t[:, 1]
        self.w = np.maximum(self.w, 0)
        self.w /= np.maximum(self.w.sum(1, keepdims=True), 1e-8)
        self.tree = cKDTree(h.body[: h.n])
        self.v = self.apply(h.body[: h.n], self.w)

    def weights(self, v, k=10):
        d, i = self.tree.query(v, k=k)
        w = (d + 0.002) ** -3
        w /= w.sum(1, keepdims=True)
        return (self.w[i] * w[:, :, None]).sum(1)

    def apply(self, v, w):
        return np.einsum(
            "nij,nj->ni", np.einsum("nb,bij->nij", w, self.mats[:, :3, :]), np.c_[v, np.ones(len(v))]
        )

    def fixed(self, names):
        return np.eye(len(self.b))[[self.bone_names.index(n) for n in names]]
