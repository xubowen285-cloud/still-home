"""Bake surface maps from scene-space detail fields to the visible UV islands."""

from base import *
from PIL import Image
from scipy.ndimage import gaussian_filter, maximum_filter, distance_transform_edt
import math, sys


def put(name, a):
    p = T / (name + ".png")
    Image.fromarray(np.clip(a, 0, 255).astype("uint8")).save(p, compress_level=3)
    return p


def raster(uv, ids, fs, v, sz=2048):
    points = np.zeros((sz, sz, 3), np.float32)
    u = uv.copy()
    u[:, 1] = 1 - u[:, 1]
    u = u * sz - 0.5
    for f, i in zip(fs, ids):
        for b in range(1, len(i) - 1):
            ix = [0, b, b + 1]
            lo = u[np.array(i)[ix]]
            verts = v[np.array(f)[ix]]
            a, c = lo[0]
            dx, dy = lo[1] - lo[0]
            gx, gy = lo[2] - lo[0]
            det = dx * gy - dy * gx
            if abs(det) < 1.0e-7:
                continue
            x0, y0 = np.maximum(np.ceil(lo.min(0)).astype(int), 0)
            x1, y1 = np.minimum(np.floor(lo.max(0)).astype(int) + 1, sz)
            if x1 <= x0 or y1 <= y0:
                continue
            xx = np.arange(x0, x1)[None, :] - a
            yy = np.arange(y0, y1)[:, None] - c
            w1 = (xx * gy - yy * gx) / det
            w2 = (yy * dx - xx * dy) / det
            sel = (w1 >= 0) & (w2 >= 0) & (w1 + w2 <= 1)
            points[y0:y1, x0:x1][sel] = (
                verts[0] + w1[sel, None] * (verts[1] - verts[0]) + w2[sel, None] * (verts[2] - verts[0])
            )
    return points


def pbr(name, rgb, h, rough, merge=False):
    if not merge:
        put(name, rgb)
    y, x = np.gradient(h)
    n = np.stack((-x, y, np.ones_like(h)), axis=-1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    put(name + "_normal", 127.5 + 127.5 * n)
    put(
        name + "_orm",
        np.stack((np.full_like(rough, 255), np.clip(rough, 0, 1) * 255, np.zeros_like(rough)), axis=2),
    )


def skin(old):
    human = Human(old)
    rig = Rig(human)
    v = rig.v
    x, y, z = v.T
    sel = ((z > (1.265 if old else 1.39)) & ((np.abs(x) < 0.098) | (z > (1.308 if old else 1.49)))) | (
        (np.abs(x) > (0.169 if old else 0.196)) & (z < (0.952 if old else 0.973)) & (z > 0.5)
    )
    v0, uv, fs, ids = obj("base")
    keep = [k for k, ff in enumerate(fs) if all(sel[j] for j in ff)]
    f = [fs[k] for k in keep]
    ids = [ids[k] for k in keep]
    world = raster(uv, ids, f, v)
    name = human.name + "_skin"
    rng = np.random.default_rng(20 + old)
    coords = world[:, :, 2] > 0
    ij = np.nonzero(coords)
    X, Y, Z = world[ij].T
    x = abs(X)
    u = x * 1000
    z = Z * 1000
    y = Y * 1000
    face = Z > 1.12
    hand = ~face
    front = np.clip((-y - 89) / 44, 0, 1) * face

    def g(t):
        return np.exp(-t * t)

    # Pressure, sun, freckles and veins are evaluated in millimetres, including the creases over finger joints.
    center = 1427 if old else 1595
    eye = g((z - center + 4) / 9) * g((u - 30) / 20) * front
    q = Z * 0
    freckle = q.copy()
    wr = q.copy()
    vein = q.copy()
    shadows = q.copy()
    if old:
        for k in range(4):
            zz = (
                1458
                + k * 6.7
                + 0.76 * np.sin(X * 135 + k * 1.1)
                + 1.8 * np.sin(X * 36 + 0.7 * k)
                - 0.0011 * u * u
            )
            wr += g((z - zz) / 0.59) * g(u / 43) * front * 0.52
        for k in range(4):
            zz = 1427 - 1.2 * k + (u - 42) * (0.22 - 0.215 * k) + 0.6 * np.sin(X * 201 + k)
            wr += g((z - zz) / 0.52) * g((u - 49) / 9) * front * 0.8
        for k in range(2):
            wr += g((z - 1418 + 2.9 * k - 0.026 * (u - 30) ** 2) / 0.55) * g((u - 29) / 14) * front * 0.57
            wr += g((u - 16 - 0.36 * (1402 - z) - k * 2.1) / 0.93) * g((z - 1383) / 20) * front * 0.47
            wr += g((u - 5 - 0.12 * (z - 1444) - k * 4.5) / 0.76) * g((z - 1444) / 9) * front * 0.56
        for k in range(7):
            wr += (
                g((z - 1366 + 0.005 * u * u - k * 2.56 + np.sin(X * 142 + k)) / 0.6)
                * g((u - 33) / 14)
                * front
                * 0.25
            )
        for s in [-1.0, 1.0]:
            for k in range(36):
                a = rng.uniform(19, 61)
                b = rng.uniform(1374, 1484)
                rad = min(rng.exponential(0.61) + 0.53, 2.54)
                mask = (abs(X * 1000 - s * a) < 3 * rad) & (abs(z - b) < 3 * rad) & (y < -115) & face
                freckle[mask] += (
                    g((X[mask] * 1000 - s * a) / rad) * g((z[mask] - b) / rad) * rng.uniform(0.3, 1.3)
                )
        for k in range(4):
            vein += (
                g((y + 89 + k * 17 + 1.6 * np.sin(z * 0.175 + k) + 0.19 * (z - 750)) / 1.41)
                * g((z - 796) / 46)
                * hand
                * np.clip((u - 238) / 17, 0, 1)
            )
        for k in range(64):
            a = rng.uniform(-144, -81)
            b = rng.uniform(731, 845)
            rad = min(rng.exponential(1) + 0.26, 3.5)
            mask = (abs(y - a) < 3 * rad) & (abs(z - b) < 3 * rad) & (u > 238) & hand
            freckle[mask] += g((y[mask] - a) / rad) * g((z[mask] - b) / rad) * rng.uniform(0.3, 1.4)
    for k in range(1, 6):
        for n in [1, 2, 3]:
            pt = 1000 * rig.b["finger%d-%d.L" % (k, n)][0]
            ds = np.linalg.norm(np.column_stack((u, y, z)) - pt, axis=1)
            shadows += g(ds / 13) * hand
            for dx in [-2.1, 0, 1.8]:
                wr += g((z - pt[2] + dx + np.sin(y * 0.4) * 0.7) / 0.61) * g(ds / 11) * hand * 0.95
    for k in range(3):
        wr += g((z - (831 if old else 862) - k * 3.1 + 0.9 * np.sin(y * 0.2)) / 0.74) * hand * 0.59
    base = np.array(Image.open(T / (human.name + "_exposed_skin.png")).convert("RGB"), np.float32)
    sel = base[ij].copy()
    tex = base.mean(2)
    signal = tex - gaussian_filter(tex, 1.2)
    noise = rng.normal(size=base.shape[:2]).astype("f")
    cloud = gaussian_filter(noise, 9) * 29
    sel *= np.array([0.907, 0.89, 0.844] if old else [0.89, 0.872, 0.842])
    intensity = (
        1 - 0.092 * shadows - 0.103 * eye - (0.205 if old else 0.139) * wr - 0.161 * freckle - 0.055 * vein
    )
    sel *= np.clip(intensity, 0.46, 1.1)[:, None]
    sel += signal[ij][:, None] * (0.9 if old else 0.6)
    sel += noise[ij][:, None] * 2.4 + cloud[ij][:, None] * 3.9
    sel -= np.stack((vein * 17, freckle * 4, freckle * 8), axis=1)
    base[ij] = sel
    he = np.zeros_like(tex)
    ro = np.full_like(tex, 0.6)
    he[ij] = signal[ij] * 0.018 + noise[ij] * 0.025 + vein * 0.48 - wr * 0.435
    ro[ij] = 0.591 - eye * 0.13 + cloud[ij] * 0.043 + noise[ij] * 0.021 + 0.09 * hand
    pbr(name, base, he, ro)


def mud():
    h = Human(False)
    r = Rig(h)
    s = "shoes05"
    v = h.fit(s)
    w = r.weights(v)
    q = r.apply(v, w)
    q[:, 2] -= q[:, 2].min()
    _, uv, fs, ids = obj(s)
    pos = raster(uv, ids, fs, q)
    z = pos[:, :, 2]
    u = pos[:, :, 1]
    rng = np.random.default_rng(923)
    noise = rng.standard_normal(z.shape, dtype=np.float32)
    field = gaussian_filter(noise, 6) * 22 + gaussian_filter(noise, 2) * 4
    mask = (z > 0) & (z < 0.122)
    soil = np.clip((0.037 - z) / 0.04 + 0.33 * field + 0.14 * noise, 0, 0.86) * mask
    soil += np.clip((0.059 - z) / 0.093, 0, 0.34) * mask
    soil = np.minimum(soil, 1)
    a = np.array(Image.open(D / (s + "_diffuse.png")).convert("RGB").resize((2048, 2048)), dtype="f") * 0.84
    rgb = a * (1 - soil[:, :, None]) + (np.array([86, 68, 53]) + field[:, :, None] * 8) * soil[:, :, None]
    pbr("dirty_shoes", rgb, soil * 0.47 + noise * 0.026, 0.735 + soil * 0.154)


def weave(name, base):
    rgb = np.array(Image.open(T / (name + ".png")).convert("RGB"), dtype="f")
    luma = rgb.mean(2)
    rng = np.random.default_rng(836)
    n = luma.shape[0]
    x = np.arange(n, dtype="f")[None, :]
    y = x.T
    noise = rng.standard_normal(luma.shape, dtype=np.float32)
    a = np.cos(x * 2.01 + 0.6 * np.sin(y * 0.29))
    b = np.cos(y * 2.68 + np.sin(x * 0.44))
    weave = a * b + 0.33 * a + 0.13 * b
    thread = gaussian_filter(noise, (0.45, 12)) * 10
    he = weave * 0.104 + thread * 0.043 + noise * 0.038 + (luma - gaussian_filter(luma, 2.4)) * 0.011
    ro = base + weave * 0.035 + noise * 0.022
    rgb += (weave * 5 + thread * 2 + noise * 2.5)[:, :, None]
    pbr(name, rgb, he, ro)


if __name__ == "__main__":
    if "skin" in sys.argv:
        skin(True)
        skin(False)
    if "clothes" in sys.argv:
        source = np.asarray(Image.open(D / "male_casualsuit05_diffuse.png"), dtype=float)
        tone = source[:, :, :3] @ np.array([0.30, 0.55, 0.15])
        for name, tint in [("hero_trousers", (0.40, 0.46, 0.55)), ("wadded_canvas", (2.02, 2.09, 2.12))]:
            put(name, tone[:, :, None] * np.asarray(tint))
            weave(name, 0.813)
        mud()

