"""Second art pass • sculpt and fit a small-framed, weathered elder."""

from base import *
from math import sin, cos, exp, pi, tau
import random


def sculpt(V):
    # Local millimetres before the stoop and tilt. Deform attached brow and eye geometry together.
    X, Y, Z = (V * 1000).T
    x = np.abs(X)
    s = np.sign(X)

    def g(t):
        return np.exp(-t * t)

    def patch(cx, cz, sx, sz):
        return g((x - cx) / sx) * g((Z - cz) / sz)

    face = np.clip((-Y - 64) / 56, 0, 1)
    # Bone volume and tissue loss in the masseter and temples.
    dx = -4.4 * patch(48, 1352, 22, 27) - 3.15 * patch(55, 1378, 19, 21) - 3.1 * patch(62, 1448, 15, 22)
    dx += 1.3 * patch(54, 1407, 16, 15) + 2.7 * patch(14, 1388, 9, 12) - 2.0 * patch(22, 1338, 12, 13)
    dy = 4.3 * patch(46, 1374, 16, 21) - 4.3 * patch(43, 1405, 18, 13) + 2.1 * patch(51, 1447, 17, 24)
    dy -= 3.7 * patch(0, 1336, 20, 11) + 2.3 * patch(0, 1391, 18, 12) + 1.1 * patch(13, 1386, 8, 8)
    dy += 2.4 * patch(0, 1362, 23, 12) + 1.2 * patch(30, 1427, 15, 9)
    # Drooping outer corners, sagging cheeks, lower eyelid pad, shorter red lip.
    dz = -0.48 * patch(43, 1427, 10, 12) + 0.58 * patch(16, 1427, 8, 11) - 2.8 * patch(46, 1439, 20, 10)
    dz -= 3.2 * patch(18, 1384, 22, 15) + 5.2 * patch(34, 1361, 16, 24) + 2.5 * patch(29, 1338, 21, 19)
    dz += 1.7 * patch(22, 1362, 8, 8) - 0.31 * (Z - 1362) * patch(0, 1362, 22, 8)
    dy -= 1.31 * patch(28, 1416, 12, 4) + 1.6 * patch(27, 1350, 11, 15)
    dy += 0.84 * patch(28, 1410, 13, 2.5)
    # Layer relief into the nasolabial and marionette folds, with mild asymmetry.
    d = x - 18 - 0.395 * (1386 - Z) - 1.9 * np.sin((1387 - Z) * 0.116)
    dy += (1.84 * g(d / 2.2) - 1.24 * g((d - 3.7) / 3.1)) * g((1371 - Z) / 16)
    dy += 1.4 * g((x - 21 - 0.24 * (1360 - Z)) / 2.7) * g((Z - 1352) / 10)
    dz += s * (0.41 * patch(28, 1427, 15, 11) + 1.15 * patch(19, 1361, 11, 13))
    dy += 5.5 * patch(0, 1391, 17, 14) + 2.6 * patch(0, 1414, 11, 20) - 2.7 * patch(0, 1363, 21, 10)
    dz += 0.27 * (Z - 1427.1) * patch(28, 1427, 16, 7.5) - 0.32 * (Z - 1362.2) * patch(0, 1362.2, 20, 3.4)
    # Separate the two lip edges across the speech controller's 1363–1365 mm band.
    dz += (1.53 + 0.25 * np.tanh((Z - 1363.5) * 2.1) - 0.65 * s * patch(17, 1362, 10, 8)) * patch(
        0, 1363, 22, 9
    )
    return V + np.column_stack((s * dx, dy, dz)) * 0.001 * face[:, None]


def export_uv(old=True):
    import surfaces

    human = Human(old)
    rig = Rig(human)
    v = rig.v
    x, y, z = v.T
    mask = (
        ((z > 1.263) & ((np.abs(x) < 0.067) | (z > 1.308)))
        if old
        else ((z > 1.364) & ((np.abs(x) < 0.077) | (z > 1.49)))
    )
    _, uv, faces, ids = obj("base")
    keep = [k for k, f in enumerate(faces) if all(mask[j] for j in f)]
    f = [faces[i] for i in keep]
    t = [ids[i] for i in keep]
    p = sculpt(v) if old else v
    n = np.zeros_like(v)
    for k in f:
        a, b, c = p[k[:3]]
        m = np.cross(b - a, c - a)
        n[k] += m / max(np.linalg.norm(m), 0.00000001)
    n /= np.maximum(1.0e-8, np.linalg.norm(n, axis=1)[:, None])
    world = surfaces.raster(uv, t, f, p)
    normal = surfaces.raster(uv, t, f, n)
    np.savez_compressed(QA / ("head_uv.npz" if old else "hero_uv.npz"), world=world, normal=normal)
    print(
        (world[:, :, 2] > 0).sum(), np.quantile(normal[:, :, 1][world[:, :, 1] < -0.14], [0.01, 0.5, 0.99])
    )


if __name__ == "__main__":
    export_uv()


# The hands rest in a loose curl. Local rotations are cumulative down each finger.
def handform(rig, V, s, side, W=None):
    old = rig.ref
    center = old["hand" + side][0]
    q = V - center
    scale = 0.91
    if W is not None:
        deform = np.zeros_like(q)
        amount = np.zeros(len(q))
        for j in range(1, 6):
            mat = np.eye(3)
            off = np.zeros(3)
            for t in range(3):
                n = f"finger{j}-{t + 1}" + side
                anchor = old[n][0] - center
                bend = [1, 2, 1][t] * (0.62 + 0.115 * j)
                # Little finger relaxes more than the index.
                adduct = ([0, 4, 0, -2.5, -5][j - 1]) if t == 0 else 0
                m = Rotation.from_euler(
                    "xyz", ([1, 2, 1][t], 0, -2 * s) if j == 1 else (adduct, s * bend, 0), degrees=True
                ).as_matrix()
                off += mat @ (anchor - m @ anchor)
                mat = mat @ m
                k = W[:, rig.bone_names.index(n)]
                deform += (q @ mat.T + off) * k[:, None]
                amount += k
        q = q * (1 - amount[:, None]) + deform
    R = Rotation.from_euler("xyz", (0, 0, 0), degrees=True).as_matrix()
    return q @ R.T * scale + rig.b["hand" + side][0]


def tilt(V):
    # Preserve Chapter One’s authored blink and speech bands exactly in world height.
    return V + np.array([0, -0.056, 0])


def posture(rig):
    rig.ref = {n: z.copy() for n, z in rig.b.items()}
    r = rig.b
    r["root"] += np.array([0, 0.012, 0])
    r["spine"][0] = r["root"][1]
    r["spine"][1] = [0.003, -0.01, 1.042]
    r["chest"][0] = r["spine"][1]
    r["chest"][1] = [0.002, -0.093, 1.29]
    r["neck"][0] = r["chest"][1]
    r["head"] = tilt(r["head"])
    r["neck"][1] = r["head"][0]
    for s, side in [(-1, ".R"), (1, ".L")]:
        A = [0.121 * s, -0.062 if s < 0 else -0.069, 1.217 if s < 0 else 1.226]
        B = [0.164 * s, -0.061 if s < 0 else -0.056, 1.017]
        C = [0.194 * s, -0.143 if s < 0 else -0.122, 0.836 if s < 0 else 0.823]
        r["arm" + side][:] = [A, B]
        r["forearm" + side][:] = [B, C]
        r["clavicle" + side][0] = [s * 0.029, -0.071, 1.224]
        r["clavicle" + side][1] = A
        r["hand" + side][0] = C
        r["hand" + side][1] = handform(rig, rig.ref["hand" + side], s, side)[1]
        for n in r:
            if n.startswith("finger") and n.endswith(side):
                r[n] = handform(rig, rig.ref[n], s, side, rig.fixed([n, n]))
        A = [s * 0.078, 0.005, 0.815]
        B = [s * 0.078, -0.055 if s < 0 else -0.029, 0.456]
        C = [s * 0.083, -0.035 if s < 0 else 0.026, 0.084]
        r["thigh" + side][:] = [A, B]
        r["shin" + side][:] = [B, C]
        r["foot" + side][:] = [C, [s * 0.089, C[1] - 0.064, 0.051]]


def body(b):
    from collections import Counter

    h = b.h
    r = b.rig
    v = r.v.copy()
    x, y, z = v.T
    neck = (z > 1.263) & ((np.abs(x) < 0.067) | (z > 1.308))
    hands = (
        (np.abs(x) > 0.169)
        & (z < 0.952)
        & (z > 0.5)
        & (
            r.w[
                :, [k for k, n in enumerate(r.bone_names) if n.startswith(("forearm", "hand", "finger"))]
            ].sum(1)
            > 0.2
        )
    )
    d = np.clip((1.361 - z) / 0.059, 0, 1)
    x[neck] *= 1 - 0.59 * d[neck]
    y[neck] = -0.052 + (y[neck] + 0.052) * (1 - 0.28 * d[neck])
    edges = Counter(
        tuple(sorted((i, j)))
        for ff in obj("base")[2]
        if all(neck[m] for m in ff)
        for i, j in zip(ff, ff[1:] + ff[:1])
    )
    ix = np.unique([j for k, n in edges.items() if n == 1 for j in k])
    v[ix, 2] = np.minimum(v[ix, 2], 1.276)
    v[ix, 0] *= 0.77
    v[ix, 1] = (v[ix, 1] + 0.052) * 0.70 - 0.052
    v[neck] = tilt(sculpt(v[neck]))
    for s, side in [(-1, ".R"), (1, ".L")]:
        subset = hands & (s * x > 0)
        fingers = handform(r, v[subset], s, side, r.w[subset])
        C = r.b["hand" + side][0]
        B = r.b["forearm" + side][0]
        dz = fingers[:, 2] - C[2]
        delta = np.clip((dz + 0.009) / 0.025, 0, 1)
        center = C + (B - C) * (dz / (B[2] - C[2]))[:, None]
        fingers[:, 0] += s * delta * np.clip(dz * 0.176, 0, 0.017)
        fingers[:, 1] -= 0.001 * delta
        vector = fingers[:, :2] - center[:, :2]
        rad = np.linalg.norm(vector / np.array([0.0177, 0.0206]), axis=1)
        scale = 1 - delta + delta / np.maximum(rad, 1)
        fingers[:, :2] = center[:, :2] + vector * scale[:, None]
        v[subset] = fingers
    source = T / "elder.png"
    skin = b.mat("Elder skin", tex=source if source.exists() else T / "grandma_skin.png", rough=0.61)
    for name, sel in [("grandma_face_neck", neck), ("grandma_hands", hands)]:
        ob = b.part(name, "base", v, r.w, skin, sel)
        sub = ob.modifiers.new("Fine contours", "SUBSURF")
        sub.levels = 2 if "face" in name else 1
        sub.render_levels = sub.levels
        b.bpy.context.view_layer.objects.active = ob
        b.bpy.ops.object.modifier_apply(modifier=sub.name)
    v = h.fit("high-poly")
    sel = np.zeros(len(v), bool)
    for c in components("high-poly", v)[:2]:
        sel[c] = True
    v[:, 1] -= 0.00055
    eyes(b, v, sel)
    lashes(b)
    hairstyle(b)


def lashes(b):
    # Upper-lid lashes kept separate for the game's blink blend shape.
    rng = np.random.default_rng(583)
    v = []
    f = []
    for s in (-1, 1):
        for a in np.linspace(19, 38, 48):
            x = a + rng.uniform(-0.17, 0.17)
            y = np.interp(x, [19, 23, 27, 31, 34, 38], [-154.8, -156.05, -156.3, -155.9, -154, -151])
            z = np.interp(x, [19, 23, 27, 31, 34, 38], [1428.5, 1429.7, 1430.1, 1429.9, 1429.8, 1429.3])
            start = len(v)
            length = rng.uniform(2, 3.15)
            for u in [0, 0.31, 0.65, 1.0]:
                p = np.array([s * (x + u * (x - 26) * 0.079), y + 0.65 - length * u, z - 0.58 * u + u * u])
                d = 0.067 * (1 - u * 0.92)
                v.extend([p + [d, 0, 0], p + [0, 0, d], p + [-d, 0, 0]])
            for k in range(3):
                for j in range(3):
                    a = start + k * 3 + j
                    c = start + k * 3 + (j + 1) % 3
                    f.append([a, c, c + 3, a + 3])
    b.bind(
        "grandma_eyelashes",
        tilt(sculpt(np.asarray(v) / 1000)),
        f,
        b.mat("Fine gray lashes", (54, 43, 40)),
        "head",
    )


def hairstyle(b):
    from scipy.interpolate import RectBivariateSpline

    # Paths from the slightly off-centre part through temples to the nape. Each column is a comb stroke.
    grid = np.array(
        [
            [
                (0, -159, 1481),
                (1, -140, 1518),
                (2, -105, 1532),
                (1, -69, 1535),
                (0, -27, 1524),
                (0, 3, 1494),
                (0, 11, 1457),
                (0, 8, 1412),
                (0, -2, 1372),
            ],
            [
                (23, -157, 1483),
                (28, -136, 1514),
                (30, -102, 1527),
                (29, -68, 1529),
                (29, -31, 1519),
                (24, -1, 1491),
                (20, 8, 1456),
                (17, 6, 1414),
                (11, -3, 1373),
            ],
            [
                (43, -145, 1474),
                (51, -129, 1498),
                (55, -104, 1510),
                (55, -71, 1511),
                (51, -38, 1503),
                (45, -12, 1484),
                (36, 1, 1452),
                (28, 1, 1411),
                (21, -5, 1375),
            ],
            [
                (54, -133, 1459),
                (62, -121, 1477),
                (67, -100, 1487),
                (68, -73, 1488),
                (65, -46, 1482),
                (57, -26, 1467),
                (48, -11, 1441),
                (39, -5, 1407),
                (31, -11, 1373),
            ],
            [
                (59, -117, 1435),
                (66, -110, 1450),
                (72, -98, 1460),
                (74, -76, 1460),
                (71, -55, 1458),
                (65, -38, 1452),
                (55, -24, 1434),
                (49, -14, 1403),
                (42, -17, 1372),
            ],
            [
                (61, -105, 1410),
                (67, -104, 1426),
                (72, -94, 1439),
                (74, -79, 1444),
                (71, -62, 1440),
                (66, -48, 1429),
                (61, -36, 1413),
                (55, -26, 1394),
                (46, -27, 1374),
            ],
        ],
        float,
    )
    fields = [RectBivariateSpline(np.arange(6) / 5, np.arange(9) / 8, g) for g in grid.transpose(2, 0, 1)]

    def brush(s, u, t):
        p = np.stack([f.ev(u, t) for f in fields], axis=-1)
        p[..., 0] *= s
        p[..., 0] -= s * np.exp(-((u / 0.125) ** 2)) * 2.4
        p[..., 0] -= s * (np.clip((u - 0.7) / 0.3, 0, 1) ** 3) * 7.6 * np.sin(t * pi)
        p[..., 0] += s * 3 * np.sin(t * pi) * np.sin(u * pi) * np.cos(6 * t)
        p[..., 2] -= np.clip((u - 0.67) / 0.33, 0, 1) ** 2 * 22 * np.sin(np.minimum(1, t * 1.3) * pi)
        p[..., 2] += 4.1 * np.exp(-t / 0.085) * np.cos(13 * u) * np.sin(4 * u)
        p[..., 1] -= 2.5 * np.sin(t * 3.14) * np.sin(6 * u)
        p[..., 0] += np.sin(t * 6.28 + 0.4) * np.cos(u * 1.8) * 2.47 + 0.64 * np.sin(2 * u + 7 * t)
        p[..., 2] += np.sin(u * 17 + t * 14) * 0.81 + s * 1.7 * np.sin(u * 3.14)
        return p

    def surface(s, u, t):
        u = np.clip(u, 0.006, 0.989)
        t = np.clip(t, 0.006, 0.994)
        p = brush(s, u, t)
        normal = (
            np.cross(
                brush(s, u + 0.001, t) - brush(s, u - 0.001, t),
                brush(s, u, t + 0.001) - brush(s, u, t - 0.001),
            )
            * s
        )
        normal /= np.maximum(np.linalg.norm(normal, axis=-1, keepdims=True), 1e-12)
        normal = np.clip(normal, -1, 1)
        return p, normal

    palette = [
        (32, 28, 27),
        (60, 55, 50),
        (85, 79, 74),
        (124, 120, 114),
        (160, 156, 151),
        (192, 192, 188),
        (215, 214, 211),
    ]
    rng = np.random.default_rng(1909)
    mats = [b.mat("Pepper and salt " + str(i), c, rough=0.605) for i, c in enumerate(palette)]
    objects = [([], []) for _ in mats]

    def add_ribbon(P, N, width, index):
        side = np.cross(np.gradient(P, axis=0), N)
        side /= np.maximum(1.0e-9, np.linalg.norm(side, axis=1)[:, None])
        side *= width[:, None]
        v, f = objects[index]
        start = len(v)
        v.extend(np.stack([P - side, P + side], axis=1).reshape(-1, 3))
        f.extend([[j, j + 1, j + 3, j + 2] for j in range(start, len(v) - 2, 2)])

    for s in [-1, 1]:
        U, Q = np.meshgrid(np.linspace(0, 1, 28), np.linspace(0, 1, 36))
        P, N = surface(s, U, Q)
        P -= N * (1.8 + np.exp(-Q / 0.115) * 14.8)[:, :, None]
        P[:, :, -1] += np.clip((U - 0.91) / 0.09, 0, 1) * 1.8
        P[:, :, 0] *= 1 - np.clip((U - 0.9) / 0.1, 0, 1) * 0.08
        f = [[j, j + 1, j + 29, j + 28][::s] for j in range(35 * 28) if j % 28 != 27]
        b.bind("Inner hair volume", tilt(P.reshape(-1, 3) / 1000), f, mats[1], "head")
        # Densely spaced tapering ribbons, then thin flyaways. Broad dark fibres support the silhouette.
        n = 674
        ss = np.linspace(0, 1, 19)
        V = ss[None, :]
        start = rng.uniform(-0.024, 0.025, n)[:, None]
        U = np.linspace(0, 1.022, n)[:, None] + rng.uniform(-0.007, 0.007, (n, 1))
        W = U + 0.011 * np.sin(V * 10 + rng.uniform(-3, 3, (n, 1))) * np.sin(pi * V)
        L = start + V * (1 - start)
        P, N = surface(s, W, L)
        offsets = (
            rng.uniform(-0.38, 1.36, (n, 1))
            + 0.65 * np.sin(U * 65 + L * 5)
            + 0.59 * np.sin(U * 33 - L * 7)
            + 1.52 * np.sin(L * 5 + 1)
        )
        wide = rng.uniform(0.078, 0.21, n)
        wide[::4] *= 2.37
        loose = tuple(range(4, n, 14))
        offsets[list(loose)] += rng.uniform(2.2, 7.8, (len(loose), 1)) * np.sin(
            pi * L[list(loose)] * 1.18 + 0.2
        )
        wide[list(loose)] *= 0.67
        levels = rng.choice(len(mats), n, p=[0.09, 0.19, 0.26, 0.17, 0.13, 0.11, 0.05])
        levels[::4] = np.clip(levels[::4] - 2, 0, 4)
        levels[U[:, 0] > 0.916] = rng.integers(2, 7, np.count_nonzero(U[:, 0] > 0.916))
        P += N * (offsets - 14 * np.exp(-V / 0.044) - 2 * np.exp(-(1 - V) / 0.05))[:, :, None]
        P[:, 0, 1] += rng.uniform(4, 10, n)
        # Loose temple wisps and baby hairs crossing the forehead
        for k in range(140):
            u0 = rng.uniform(0.21, 0.993)
            tp = np.linspace(-0.024, rng.uniform(0.1, 0.32), 11)
            up = u0 - 0.052 * np.sin(tp * 9) + tp * 0.29
            if k > 94:
                up += 0.04
                up *= 0.97 / u0
            B, C = surface(s, up, tp)
            B += C * (rng.uniform(-0.4, 1.6) + np.sin(tp * 22) * 1.2 - 5.3 * np.exp(-tp / 0.043))[:, None]
            B[:, 2] -= rng.uniform(1, 10) * np.exp(-tp / 0.09)
            B[:, 1] += rng.uniform(-2, 3) * np.exp(-tp / 0.06)
            add_ribbon(B, C, np.sin(np.linspace(0.02, 3, 11)) * 0.079, rng.integers(0, 7))
        for i in range(n):
            add_ribbon(
                P[i],
                N[i],
                wide[i] * (0.15 + 0.85 * np.power(np.maximum(np.sin(pi * ss), 0), 0.38)),
                levels[i],
            )
    # A low, flattened oval chignon with a curved overlap. Fibres follow the turn rather than radiating outwards.
    center = np.array([1, -3, 1383])
    b.globe("Low tucked chignon", tilt(center * 0.001), (0.049, 0.022, 0.029), mats[1], "head", 32, 24)
    ss = np.linspace(0, 1, 26)
    t = ss * pi * 1.27 - 0.24
    for j in range(380):
        a = t * 0.59 + j * tau / 380
        N = np.stack((np.cos(a) * np.sin(t), -np.cos(t), np.sin(a) * np.sin(t)), axis=-1)
        P = center + N * (np.array([54, 30, 34]) + rng.uniform(0.21, 2.1))
        P[:, 2] += 0.16 * P[:, 0] + 4 * np.cos(t * 2.4)
        P[:, 0] += 4 * np.cos(t)
        add_ribbon(
            P,
            N,
            (0.15 + 0.85 * np.sin(pi * ss)) * rng.uniform(0.09, 0.59),
            rng.choice(len(mats), p=[0.1, 0.25, 0.28, 0.13, 0.14, 0.07, 0.03]),
        )
    for m, (v, f) in zip(mats, objects):
        b.bind("Comb strokes", tilt(np.asarray(v) * 0.001), f, m, "head")


def eyes(b, v, sel):
    from surfaces import put

    target = T / "umber.png"
    if not target.exists():
        y, x = np.mgrid[-1:1:2048j, -1:1:2048j].astype("f")
        r = np.hypot(x, y)
        a = np.arctan2(y, x)
        rng = np.random.default_rng(653)
        grain = rng.standard_normal(r.shape, dtype="f")
        fiber = (
            2.7 * np.sin(a * 162 + 0.54 * np.cos(r * 39))
            + 3.2 * np.sin(a * 75 - r * 23)
            + 2.41 * np.sin(a * 211 + r * 11)
            + 1.68 * grain
        )
        iris = np.array([42, 34, 27]) + fiber[..., None]
        iris += (np.exp(-(((r - 0.195) / 0.058) ** 2)) * 12 - 14 * np.exp(-(((r - 0.324) / 0.041) ** 2)))[
            :, :, None
        ]
        pupil = np.clip((r - 0.114) / 0.029, 0, 1)[:, :, None]
        iris = iris * pupil + (1 - pupil) * np.array([8, 8, 8])
        sclera = np.array([157, 143, 137]) + grain[:, :, None] * 1.84
        ring = np.clip((r - 0.331) / 0.041, 0, 1)[:, :, None]
        put("umber", iris * (1 - ring) + sclera * ring)
    mat = b.mat("Dark umber iris", tex=target, rough=0.218)
    mat.node_tree.nodes["Principled BSDF"].inputs["Specular IOR Level"].default_value = 0.25
    ix, f, ids, uv = b.subset("high-poly", sel)
    V = v[ix]
    uv = np.stack([(0.5 + (abs(V[:, 0]) - 0.0277) / 0.032), (0.5 + (V[:, 2] - 1.4273) / 0.032)], axis=1)
    b.bind("grandma_eyes", tilt(sculpt(V)), f, mat, "head", uv)


def clothes(b):
    from scipy.interpolate import PchipInterpolator

    r = b.rig
    coat = b.mat("Printed indigo homespun", tex=T / "calico.png")
    piping = b.mat("Indigo selvage", tex=T / "woven_edge.png")
    cord = b.mat("Silk piping", (33, 42, 58), rough=0.67)
    frog = b.mat("Cotton braid", (81, 94, 107), rough=0.74)
    thread = b.mat("Seam thread", (103, 103, 96), rough=0.68)
    lining = b.mat("Inner quilt", (74, 71, 66))
    shadow = b.mat("Inner shadow", (20, 21, 24))
    cloth = b.mat("Washed black twill", tex=T / "charcoal.png")

    def cinch(name, row, radius, material, w):
        b.strand(name, list(row) + [row[0]], radius, material, w, 5)

    def torso(v):
        z = v[:, 2]
        c = np.clip((z - 0.927) / 0.19, 0, 1)
        s = np.clip((z - 0.827) / 0.17, 0, 1)
        return np.column_stack((1 - s, s * (1 - c), s * c)) @ r.fixed(["root", "spine", "chest"])

    def g(v):
        return np.exp(-v * v)

    # The coat falls freely over a low waist. Its front and back profiles follow different arcs.
    dims = np.array(
        [
            (764, 180, 121, 7),
            (770, 179, 122, 7),
            (804, 175, 122, 7),
            (854, 171, 121, 7),
            (902, 162, 117, 5),
            (969, 151, 112, 1),
            (1000, 149, 111, -5),
            (1027, 149, 116, -14),
            (1070, 154, 127, -31),
            (1101, 153, 132, -38),
            (1136, 150, 127, -43),
            (1170, 149, 115, -46),
            (1218, 151, 104, -50),
            (1233, 146, 99, -51),
            (1248, 128, 94, -54),
            (1261, 108, 89, -60),
            (1273, 84, 81, -68),
            (1282, 69, 75, -79),
            (1287, 60, 67, -88),
            (1293, 58, 60, -95),
            (1315, 57, 57, -102),
        ]
    )
    sample = PchipInterpolator(dims[:, 0], dims[:, 1:])
    Z = np.linspace(764, 1315, 90)
    T0 = np.arange(72) * tau / 72

    def pt(a, z, add=0):
        xr, yr, cy = sample(z)
        xr -= 7.4 * g((z - 1146) / 116) + 18.5 * g((z - 1232) / 41)
        x = sin(a)
        y = -cos(a)
        h = min(1, max(0, (1276 - z) / 55))
        slope = min(1, max(0, (z - 1180) / 80))
        k0 = np.clip((900 - z) / 137, 0, 1)
        k1 = np.clip((z - 1250) / 56, 0, 1)
        # uneven compression across the chest, a slumped shoulder and hand-pressed crease down each flank
        d = (
            2.1 * sin(14 * a + z * 0.011 + 0.64 * sin(a * 3))
            + 1.23 * sin(26 * a - 0.008 * z)
            + 0.79 * sin(33 * a + z * 0.014)
            + 1.42 * sin(6 * a + z * 0.044)
        )
        d += 4.4 * cos(9 * a + z * 0.005) * k0 + 4.5 * g((z - 997 + 24 * x) / 53) * sin(
            z * 0.124 + 3 * x + 1.3 * sin(a * 4)
        )
        d += 3.25 * g((z - 1087 + 37 * x) / 43) * sin(z * 0.094 + a * 5 + 1.2 * sin(a * 3))
        d += 3.3 * g((z - 1164 + 27 * x) / 66) * sin(a * 17 - z * 0.034)
        d *= h
        d += add
        X = (xr + d) * x + 2.8 * sin(z * 0.012)
        Y = cy + (yr + d) * y - 2 * g((z - 1080) / 61) * g((abs(x) - 0.4) / 0.34)
        H = (
            z
            - 5 * k1
            + 18.5 * slope * (1 - k1) * (1 + 0.24 * x * x)
            - 9 * x * x * slope
            + 5 * x * slope
            - 14 * x * x * x * x * slope * (1 - k1)
            + 5.2 * sin(4 * a + 0.6) * k0
            - 6 * cos(a) * k0
            + 6.2 * y * k1
            + 1.27 * sin(z * 0.053 + a * 7) * h
        )
        return np.array([X, Y, H]) * 0.001

    rows = np.array([[pt(a, z) for a in T0] for z in Z])
    b.ringmesh("Cotton jacket", rows, coat, torso, 3.75, 2.28)
    cinch("Lower binding", rows[0], 0.00235, cord, torso)
    cinch("Shoulder piping", rows[-6], 0.0016, cord, torso)
    cinch("Collar piping", rows[-1], 0.0021, cord, torso)
    inner = np.array(
        [
            [pt(a, z, d) for a in T0]
            for z, d in [(1294, -7), (1314, -4), (1320, -6), (1321, -8), (1312, -10)]
        ]
    )
    b.ringmesh("Linen undercollar", inner, lining, "chest")
    cinch("Collar stitching", inner[2], 0.0012, thread, "chest")
    # Subtle shadow line under the hem and a slanted placket over the front panel.
    b.ringmesh(
        "Quilt hem",
        [[pt(a, z, d) for a in T0] for z, d in [(785, -7), (767, -5), (764, 0)]],
        piping,
        torso,
        3,
        0.11,
    )

    def edge(z):
        return 0.54 - 0.546 * min(1, max(0, (z - 1160) / 122)) ** 1.44 + 0.027 * sin(z * 0.016)

    closure = np.array([pt(edge(z), z, 2.1) for z in Z])
    b.strand("Slant fastening", closure, 0.0035, cord, torso, 7)
    b.strand(
        "Hand-rolled placket", np.array([pt(edge(z) + 0.037, z, 2.4) for z in Z]), 0.00142, frog, torso, 5
    )
    for s in [-1, 1]:
        A = np.linspace(0, 1, 20)
        pocket = np.array([pt(s * (0.738 + 0.453 * t), 891 + 76 * t, 3.4) for t in A])
        b.strand("Slanted inset pocket", pocket, 0.0057, cord, torso, 7)
        b.strand("Narrow welt", pocket + np.array([s * 0.001, -0.001, 0.0035]), 0.0037, piping, torso, 7)
    for j, z in enumerate([1303, 1248, 1183, 1108, 1022, 933, 843]):
        a = edge(z)
        w = sample(z)[0]
        f = 0.9 if j == 0 else 1

        def knot(x, y, d):
            return pt(a + x / w * f, z + y * f, d)

        # Flat loops and double-lobed frog knots anchored at both tails.
        for side in [-1, 1]:
            for k in [-1, 1]:
                t = np.linspace(0.09, tau - 0.06, 16)
                path = [
                    knot(
                        side * (5 + 24 * (1 - cos(u)) * 0.5),
                        k * (3.45 + 3.5 * sin(u) + 0.83 * cos(u)),
                        4.6 + 0.42 * sin(u),
                    )
                    for u in t
                ]
                b.strand("Braid loop", path, 0.0015, frog, torso, 5)
            for i in range(2):
                t = np.linspace(-pi * 0.48, pi * 0.48, 8)
                b.strand(
                    "Braid tie",
                    [knot(side * (20 + 2 * i), 6.8 * sin(u), 4.3 + 2 * cos(u)) for u in t],
                    0.0008,
                    thread,
                    torso,
                    5,
                )
        P = knot(0, 0, 8.4)
        b.globe("Cloth knot", P, (0.0055, 0.005, 0.0054), frog, torso, 10, 7)
        b.strand(
            "Interlocked bight",
            [knot(4.8 * cos(t), 4.8 * sin(t), 9.8 + 2.4 * cos(t * 2)) for t in np.linspace(0, tau, 19)],
            0.00154,
            cord,
            torso,
            5,
        )
    for s, side in [(-1, ".R"), (1, ".L")]:
        A, B = r.b["arm" + side]
        C = r.b["hand" + side][0]
        z0 = C[2] + (0.024 if s < 0 else 0.003)
        phi = np.arange(40) * tau / 40

        def sleeve_weight(v):
            z = v[:, 2]
            u = np.clip((z - B[2] + 0.067) / 0.14, 0, 1)
            t = np.clip((z - A[2] + 0.035) / 0.079, 0, 1) * 0.69
            return np.column_stack([1 - u, u * (1 - t), u * t]) @ r.fixed(
                ["forearm" + side, "arm" + side, "chest"]
            )

        def row(z, radius=None):
            P = (
                A + (A - B) * (z - A[2]) / (A[2] - B[2])
                if z > B[2]
                else B + (C - B) * (B[2] - z) / (B[2] - C[2])
            )
            l = np.clip((z - A[2] + 0.006) / 0.052, 0, 1)
            P[0] += s * (0.001 - 0.035 * l)
            P[1] += l * 0.003
            R = (
                np.interp(
                    z,
                    [
                        z0,
                        z0 + 0.032,
                        0.964,
                        1.012,
                        1.067,
                        1.15,
                        A[2] - 0.025,
                        A[2],
                        A[2] + 0.012,
                        A[2] + 0.027,
                        A[2] + 0.035,
                    ],
                    [0.041, 0.043, 0.048, 0.049, 0.051, 0.054, 0.055, 0.051, 0.041, 0.022, 0.002],
                )
                if radius is None
                else radius
            )
            elbow = g((z - 1.048) / 0.086)
            cuff = g((z - z0 - 0.061) / 0.049)
            p = phi
            X = np.cos(p)
            Y = np.sin(p)
            f = 0.0018 * np.sin(p * 7 + z * 14) + 0.0014 * np.cos(p * 5 - z * 11)
            k = (0.0038 * np.sin(z * 123 + Y * 4 + X * 1.2) + 0.0018 * np.cos(95 * z - X * 3.9)) * (
                elbow + 0.66 * cuff
            )
            t = np.clip((z - z0 - 0.012) / 0.056, 0, 1)
            D = (f + k * t) * (1 - l)
            return np.stack(
                [
                    P[0] + X * (R + D),
                    P[1] + Y * (R * 1.06 + D),
                    z + (-0.0038 * X * s + 0.002 * np.sin(p * 4 + z * 26)) * (1 - l) - 0.0043 * Y,
                ],
                axis=1,
            )

        rows = np.array([row(z) for z in np.linspace(z0, A[2] + 0.035, 62)])
        b.ringmesh("Quilted sleeve" + side, rows, coat, sleeve_weight, 1.34, 1.64)
        b.strand("Sleeve seam", rows[:, 0 if s > 0 else 20], 0.0011, cord, sleeve_weight, 5)
        for j in range(2 if s < 0 else 1):
            z = z0 + 0.018 * j
            rs = [
                row(z + dz, r0 + j * 0.0025)
                for dz, r0 in [
                    (-0.004, 0.044),
                    (-0.002, 0.051),
                    (0.001, 0.0525),
                    (0.014, 0.054),
                    (0.018, 0.053),
                    (0.021, 0.049),
                ]
            ]
            b.ringmesh("Rolled cuff" + side, rs, piping, sleeve_weight, 1.36, 0.13)
            cinch("Cuff seam", rs[1], 0.00112, frog, sleeve_weight)
            cinch("Cuff piping", rs[4], 0.00132, cord, sleeve_weight)
        lining_rows = [
            row(z0 + dz, r0)
            for dz, r0 in [(0.021, 0.0235), (0.012, 0.027), (0.004, 0.034), (-0.002, 0.048)]
        ]
        b.ringmesh("Sleeve lining" + side, lining_rows, shadow, sleeve_weight)
        if s < 0:
            silver = b.mat("Old silver", (169, 162, 146), rough=0.405)
            silver.node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value = 0.82
            ring = [
                C
                + np.array(
                    [
                        0.0248 * cos(t) + 0.0013,
                        0.029 * sin(t) + 0.005,
                        0.011 - 0.001 * sin(t) + 0.0011 * cos(t),
                    ]
                )
                for t in np.linspace(0, tau, 55)
            ]
            ob = b.strand("Grandma_Silver_Bangle", ring, 0.00313, silver, "forearm.R", 9)
            ob["game_prop"] = "Removable bangle, granny’s right wrist"

        def leg_weight(v):
            z = v[:, 2]
            u = np.clip((z - 0.39) / 0.145, 0, 1)
            k = np.clip((z - 0.731) / 0.12, 0, 1)
            return np.stack([1 - u, u * (1 - k), u * k], axis=1) @ r.fixed(
                ["shin" + side, "thigh" + side, "root"]
            )

        hip, knee = r.b["thigh" + side]
        foot = r.b["shin" + side][1]
        profile = PchipInterpolator(
            [0.084, 0.093, 0.119, 0.155, 0.226, 0.331, 0.43, 0.485, 0.60, 0.697, 0.803, 0.88],
            [0.061, 0.061, 0.059, 0.063, 0.061, 0.059, 0.059, 0.061, 0.065, 0.073, 0.081, 0.078],
        )
        p = np.arange(40) * tau / 40
        X = np.cos(p)
        Y = np.sin(p)

        def trouser(z):
            P = (
                hip + (hip - knee) * (z - hip[2]) / (hip[2] - knee[2])
                if z > knee[2]
                else knee + (foot - knee) * (knee[2] - z) / (knee[2] - foot[2])
            )
            r0 = profile(z)
            P[1] = P[1] * (1 - np.clip((z - 0.651) / 0.113, 0, 1)) + 0.003 * np.clip(
                (z - 0.651) / 0.113, 0, 1
            )
            P[0] -= s * 0.014 * np.clip((z - 0.67) / 0.087, 0, 1)
            r0 -= 0.014 * np.clip((z - 0.695) / 0.062, 0, 1)
            footfold = g((z - 0.145) / 0.063)
            kink = g((z - 0.431) / 0.068)
            D = (
                0.0026 * np.sin(9 * p + z * 6)
                + 0.0014 * np.cos(5 * p - z * 8)
                + 0.0032 * np.sin(4 * p - z * 3)
                + 0.0015 * np.cos(18 * p + z * 11)
            )
            D += footfold * (0.0053 * np.cos(156 * z + X * 4.6) + 0.003 * np.sin(235 * z + Y * 4))
            D += kink * (0.0045 * np.sin(116 * z + 3 * X + Y * 1.7) + 0.003 * np.sin(196 * z - 4 * X + Y))
            D += 0.0027 * np.cos(31 * z + 4 * X + 3 * Y)
            D *= (
                np.clip((z - 0.079) / 0.039, 0.26, 1) * 0.77 * (1 - 0.66 * np.clip((z - 0.64) / 0.11, 0, 1))
            )
            return np.stack(
                [
                    P[0] + X * (r0 + D),
                    P[1] + Y * (r0 * 1.04 + 0.004 * np.clip((z - 0.51) / 0.22, 0, 1) + D),
                    z - 0.006 * Y + 0.005 * np.sin(2 * p + z * 18) - 0.009 * g((z - 0.082) / 0.06),
                ],
                axis=1,
            )

        rows = np.array([trouser(k) for k in np.linspace(0.085, 0.872, 84)])
        b.ringmesh("Twill trousers" + side, rows, cloth, leg_weight, 1.6, 2.89)
        cinch("Trouser hem", rows[0], 0.00164, shadow, leg_weight)
        cinch("Trouser stitching", rows[1], 0.00089, cord, leg_weight)
        b.strand("Outseam", rows[:, 0 if s > 0 else 20], 0.0014, shadow, leg_weight, 5)
        shoes(b, side, s)


def shoes(b, side, s):
    bone = "foot" + side
    foot = b.rig.b[bone][0]

    def material(n, col=None, tex=None):
        return b.bpy.data.materials.get(n) or b.mat(n, col or (255, 255, 255), tex=tex)

    edge = material("Cotton edging", (24, 23, 26))
    sole = material("Pressed soles", (77, 70, 63))
    worn = material("Stained cotton welt", (111, 102, 84))
    thread = material("Cotton stitching", (151, 137, 110))
    socks = material("Gray knitted sock", (74, 68, 62))
    canvas = material("Washed canvas", tex=T / "black_canvas.png")
    A = np.arange(52) * tau / 52
    X = np.sin(A)
    Y = -np.cos(A)
    alpha = s * (0.168 if s < 0 else 0.235)

    def row(z, k, q):
        x = (
            k * (X * (0.043 - 0.0035 * Y + 0.006 * Y * Y) - s * 0.0015 * Y + 0.003 * X**3)
            - s * 0.0027 * Y**2
        )
        y = (-0.063 + 0.113 * Y) * (1 - q) + 0.042 * Y * q
        h = (
            z
            + 0.009 * np.maximum(0, -Y) ** 7 * (1 - q)
            - 0.011 * np.maximum(-Y, 0) * np.clip((z - 0.033) / 0.021, 0, 1)
            + 0.0047 * np.sin(A * 4 + 0.5) * np.clip((z - 0.032) / 0.045, 0, 1)
        )
        return np.stack(
            [foot[0] + x * cos(alpha) - y * sin(alpha), foot[1] + x * sin(alpha) + y * cos(alpha), h],
            axis=1,
        )

    def stripe(name, pts, r, m):
        b.strand(name, list(pts) + [pts[0]], r, m, bone, 5)

    rows = [
        row(z, k, 0) for z, k in [(0, 0.929), (0.002, 0.986), (0.009, 1.0), (0.013, 0.996), (0.015, 0.974)]
    ]
    b.ringmesh("Layered cloth sole" + side, rows, sole, bone, caps=True)
    stripe("Welt ridge", rows[2], 0.0022, worn)
    stripe("Sole thread", rows[3], 0.00085, thread)
    rows = [
        row(z, k, q)
        for z, k, q in [
            (0.014, 0.945, 0),
            (0.022, 1, 0),
            (0.033, 0.983, 0.029),
            (0.042, 0.965, 0.088),
            (0.049, 0.939, 0.139),
            (0.053, 0.927, 0.204),
            (0.057, 0.911, 0.325),
            (0.061, 0.86, 0.489),
            (0.066, 0.837, 0.659),
            (0.069, 0.794, 0.836),
            (0.067, 0.727, 0.881),
        ]
    ]
    b.ringmesh("Cloth shoe" + side, rows, canvas, bone, 1.6, 0.52)
    stripe("Piped opening", rows[-2], 0.0024, edge)
    stripe("Front stitch", rows[-3], 0.00094, sole)
    v = [
        row(z, k, 1)
        for z, k in [(0.025, 0.664), (0.056, 0.749), (0.078, 0.77), (0.111, 0.826), (0.15, 0.76)]
    ]
    b.ringmesh("Gray knit sock" + side, v, socks, bone)
