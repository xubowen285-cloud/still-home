"""Alternate everyday quilted work clothes. Reuses the original elder skin and rig."""

import sys

sys.argv.append("--cpu")
from math import sin, cos, tau, pi, exp, asin
from scipy.interpolate import PchipInterpolator, CubicSpline
import bpy
import elder
import build as b
from base import *

edition = "--edition" in sys.argv
if edition and art.name != "交付版":
    raise ValueError("Run --edition only from an independent 交付版 directory")
who = "grandma" if edition else "grandma_work"
quick = "--quick" in sys.argv


def sheet(name, rows, m, w, u=1, v=1):
    rows = np.asarray(rows)
    nr, n = rows.shape[:2]
    verts = rows.reshape(-1, 3)
    f = [[j, j + 1, j + n + 1, j + n] for j in range(n * (nr - 1)) if j % n != n - 1]
    uv = np.array([(i / (n - 1) * u, j / (nr - 1) * v) for j in range(nr) for i in range(n)])
    return b.bind(name, verts, f, m, w(verts) if callable(w) else w, uv)


def clothes():
    r = b.rig
    coat = b.mat("Washed blue cotton", tex=T / "work_indigo.png")
    apron = b.mat("Smoke-stained work apron", tex=T / "work_apron.png")
    hem = b.mat("Faded cotton binding", (98, 83, 69))
    thread = b.mat("Mended cotton thread", (137, 121, 100))
    cord = b.mat("Blue cotton stitch", (43, 53, 63))
    shadow = b.mat("Inner shadow", (20, 21, 24))
    cloth = b.mat("Washed black twill", tex=T / "charcoal.png")
    button = b.mat("Old resin buttons", (38, 34, 32), rough=0.43)

    def cinch(name, row, radius, material, w):
        b.strand(name, list(row) + [row[0]], radius, material, w, 5)

    def torso(v):
        z = v[:, 2]
        c = np.clip((z - 0.927) / 0.19, 0, 1)
        s = np.clip((z - 0.827) / 0.17, 0, 1)
        return np.column_stack([1 - s, s * (1 - c), s * c]) @ r.fixed(["root", "spine", "chest"])

    def g(v):
        return np.exp(-v * v)

    def seam(name, row, rad=0.001, m=hem):
        b.strand(name, list(row), rad, m, torso, 5)

    # Sections measured upwards in mm. The back rounds towards the nape.
    dims = np.array(
        [
            (790, 158, 109, 7),
            (844, 154, 111, 6),
            (900, 145, 107, 5),
            (955, 130, 100, 0),
            (970, 133, 106, -3),
            (1020, 134, 112, -12),
            (1070, 139, 118, -31),
            (1105, 140, 123, -38),
            (1150, 136, 115, -43),
            (1200, 134, 107, -49),
            (1230, 132, 98, -55),
            (1244, 121, 94, -57),
            (1258, 103, 87, -64),
            (1271, 79, 76, -76),
            (1281, 62, 65, -88),
            (1286, 52, 56, -99),
        ]
    )
    sample = PchipInterpolator(dims[:, 0], dims[:, 1:])

    def pt(a, z, add=0):
        xr, yr, cy = sample(z)
        x = sin(a)
        y = -cos(a)
        loose = g((z - 875) / 63)
        waist = g((z - 986) / 55) + g((z - 923) / 45)
        tension = g((z - 1150) / 88) * abs(x)
        d = 1.05 * sin(8 * a + z * 0.013) + 1.45 * sin(12 * a - z * 0.021) + 0.65 * cos(21 * a + z * 0.022)
        d += loose * (1.7 * sin(a * 9 + z * 0.02) + 1.5 * cos(a * 7 - z * 0.011))
        d += waist * (
            2.75 * cos(10 * a + z * 0.043) + 1.3 * sin(14 * a - z * 0.042) + 1.7 * sin(a * 5 + z * 0.121)
        )
        d += tension * (3.2 * sin(9 * a + z * 0.075) + 1.75 * cos(8 * a - z * 0.081))
        d *= min(1, max(0, (1286 - z) / 60)) * (1 - 0.72 * g((z - 953) / 19))
        h = (
            z
            + max(0, (z - 1210) / 76) * (9 * y + 4 * x - 6 * x * x + 15.5)
            + g((z - 790) / 66) * (3 * sin(a * 4) + 4 * cos(5 * a) + 2 * x)
        )
        return np.array([(xr + d + add) * x, cy + (yr + d + add) * y, h]) * 0.001

    ang = np.arange(76) * tau / 76
    rows = [[pt(a, z) for a in ang] for z in np.linspace(790, 1286, 89)]
    b.ringmesh("Cotton jacket", rows, coat, torso, 2.5, 1.57)
    cinch("Jacket hem", rows[0], 0.0023, cord, torso)
    cinch("Hem stitch", rows[1], 0.00068, cord, torso)
    collar = [
        [(pt(a, 1286, d) + np.array([0, 0, h * 0.001])) for a in ang]
        for d, h in [(1, -10), (2, 2), (-1, 5), (-7, 5), (-17, 2), (-29, -8)]
    ]
    b.ringmesh("Soft round collar", collar, coat, torso, 1, 0.08)
    cinch("Collar selvage", collar[2], 0.0014, cord, torso)
    placket = [
        [pt((x + sin(z * 0.051)) / sample(z)[0], z, 2.6) for x in [-11, -6, 0, 6, 11]]
        for z in np.linspace(790, 1284, 89)
    ]
    sheet("Padded button facing", placket, coat, torso, 0.07, 1.57)
    seam("Front opening", np.array(placket)[:, 0], 0.0015, cord)
    for z in [1262, 1194]:
        P = pt(0, z, 5)
        b.globe("Fastener", P, (0.0075, 0.0022, 0.0075), button, torso, 16, 7)
        seam("Button stitch", [P + np.array([d, -0.0024, -d]) for d in [-0.0015, 0.0015]], 0.00052, cord)

    # The bib and lower panel share garment deformation, stopping the fabric from sliding under the belt.
    def bib(q, z, add=0):
        a = q * np.interp(z, [949, 985, 1060, 1175], [1.16, 0.89, 0.64, 0.69])
        d = 8 + add + 1.75 * cos(q * 9 + z * 0.021) + 1.25 * sin(q * 7 - z * 0.018)
        return pt(a, z, d) + np.array([0, 0, g((z - 1175) / 77) * (0.009 * q * q - 0.003 + 0.002 * q)])

    upper = np.array([[bib(q, z) for q in np.linspace(-1, 1, 47)] for z in np.linspace(949, 1175, 42)])
    sheet("Work apron bib", upper, apron, torso, 0.61, 0.67)
    seam("Bib hem", upper[-1], 0.00195)
    seam("Bib stitch", upper[-2], 0.00062, thread)
    for j in [0, -1]:
        seam("Bib sides", upper[:, j], 0.00139)

    def skirt(q, z, add=0):
        k = max(0, (790 - z) / 268)
        a = q * (1.56 - 0.26 * k)
        fold = (
            (2.5 + 6 * k) * sin(13 * q - 0.007 * z)
            + 2.3 * cos(18 * q + 0.018 * z)
            + 1.9 * sin(9 * q + 0.011 * z)
        )
        P = pt(a, max(z, 790), 11 + add + fold)
        P[2] += 0.001 * (min(0, z - 790) + k * (7 * sin(q * 5) + 5 * cos(q * 8) - 4 * q + 14 * q**6))
        P[1] -= 0.001 * k * (32 + 2 * sin(a * 3) + 9 * abs(q))
        P[0] += 0.001 * k * (10 * q + 4)
        return P

    lower = np.array([[skirt(q, z) for q in np.linspace(-1, 1, 59)] for z in np.linspace(522, 951, 68)])
    sheet("Work apron skirt", lower, apron, torso, 1.36, 1.3)
    seam("Turned apron hem", lower[0], 0.00154)
    seam("Apron hem stitch", lower[1], 0.00073, thread)
    for j in [0, -1]:
        seam("Bound apron edge", lower[:, j], 0.00152)

    def pouch(u, v):
        q = 0.286 + (0.284 - 0.029 * (1 - v) ** 10) * u
        z = 740 + 125 * v - 6 * u + 6 * u**4 * (1 - v) ** 6 - 6 * (1 - u * u) * v
        return skirt(q, z, 3.7 + (1 - u * u) * v * 7)

    pocket = np.array([[pouch(u, v) for u in np.linspace(-1, 1, 26)] for v in np.linspace(0, 1, 27)])
    sheet("Apron pocket", pocket, apron, torso, 0.50, 0.44)
    seam("Pocket turned hem", pocket[-1], 0.0022)
    seam("Pocket stitching", pocket[-3], 0.00072, thread)
    for row in [pocket[0], pocket[:, 0], pocket[:, -1]]:
        seam("Topstitch", row, 0.00082, thread)
    belt = [
        [
            pt(
                a,
                z + 3 * sin(a * 2),
                6.8 + 10.4 * min(1, max(0, (cos(a) + 0.47) * 2.18)) + 1.1 * cos((z - 951) * 0.18),
            )
            for a in ang
        ]
        for z in np.linspace(939, 966, 8)
    ]
    b.ringmesh("Cotton apron ties", belt, apron, torso, 2.34, 0.087)
    for i in [0, -1]:
        cinch("Belt seam", belt[i], 0.00106, hem, torso)
    # Wide woven braces follow the shoulder radius. They cross at the back.
    for s in [-1, 1]:

        def strap(u):
            # Work backwards along a meridian of the jacket. At the shoulder,
            # sample both sides in equal angular intervals to round the crown.
            from scipy.optimize import brentq

            x = 80 + 10.5 * u
            path = []

            def surface(a, z, lift):
                pa = pt(a + 0.003, z) - pt(a - 0.003, z)
                pz = pt(a, z + 0.03) - pt(a, z - 0.03)
                n = np.cross(pa, pz)
                return pt(a, z) + 0.001 * lift * n / np.linalg.norm(n)

            for z in np.linspace(1173, 1244, 17):
                a = s * asin(x / sample(z)[0])
                path.append(surface(a, z, 2.9 + 7.5 * g((z - 1173) / 18)))
            low = asin(x / sample(1244)[0])
            for a in np.linspace(low, pi - low, 25)[1:-1]:
                z = brentq(lambda t: sample(t)[0] * sin(a) - x, 1243, 1286)
                path.append(surface(s * a, z, 2.62))
            for z in np.linspace(1244, 951, 65):
                c = min(1, (1244 - z) / 293)
                a = pi - asin(s * (x - 160 * c) / sample(z)[0])
                path.append(surface(a, z, 3.1 + 3.0 * (s > 0) * g((c - 0.5) / 0.21)))
            return path

        strip = np.array([strap(t) for t in np.linspace(-1, 1, 7)]).transpose(1, 0, 2)
        if s < 0:
            strip = strip[:, ::-1]
        sheet("Apron brace", strip, apron, torso, 0.067, 1.63)
        for i in [0, -1]:
            seam("Brace selvage", strip[:, i], 0.00105)
        # Loose double knot behind the waist.
        path = np.array(
            [
                [0, 117, 953],
                [36 * s, 120, 965],
                [66 * s, 122, 961],
                [54 * s, 125, 946],
                [9 * s, 121, 952],
                [20 * s, 128, 917],
                [25 * s, 128, 849],
                [45 * s, 126, 798 - 27 * s],
            ]
        )
        C = CubicSpline(np.arange(len(path)), path)(np.linspace(0, len(path) - 1, 42)) * 0.001
        D = np.gradient(C, axis=0)
        off = np.stack([D[:, 2], D[:, 1] * 0.08, -D[:, 0]], axis=1)
        off /= np.linalg.norm(off, axis=1, keepdims=True)
        knot = np.array([C + w * 0.009 * off for w in [-1, 0, 1]]).transpose(1, 0, 2)
        sheet("Loose knotted tie", knot, apron, torso, 0.056, 0.9)
        for i in [0, -1]:
            seam("Tie hem", knot[:, i], 0.001)
    b.globe("Apron knot", (0, 0.119, 0.952), (0.014, 0.014, 0.013), apron, torso, 14, 9)
    for s, side in [(-1, ".R"), (1, ".L")]:
        A, B = r.b["arm" + side]
        C = r.b["hand" + side][0]
        z0 = C[2] + (0.031 if s < 0 else 0.015)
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
            P[0] += s * (0.001 - 0.035 * l - 0.009 * g((z - 1.221) / 0.059))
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
                    [0.032, 0.037, 0.042, 0.044, 0.046, 0.048, 0.047, 0.042, 0.037, 0.022, 0.002],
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
        cuffrows = [
            row(z0 + dz, r0) for dz, r0 in [(-0.002, 0.032), (0, 0.034), (0.009, 0.035), (0.012, 0.034)]
        ]
        b.ringmesh("Rolled cuff" + side, cuffrows, coat, sleeve_weight, 1, 0.1)
        cinch("Cuff seam", cuffrows[2], 0.00086, cord, sleeve_weight)
        b.ringmesh(
            "Sleeve lining" + side,
            [row(z0 + dz, r0) for dz, r0 in [(0.018, 0.023), (0.005, 0.026), (-0.002, 0.032)]],
            shadow,
            sleeve_weight,
        )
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
        elder.shoes(b, side, s)


def main():
    for folder in [Out, Preview, QA / "work"]:
        folder.mkdir(exist_ok=True, parents=True)
    b.setup()
    b.make_rig(True)
    elder.body(b)
    clothes()
    b.h.name = who
    b.export()
    b.studio(0.99)
    b.sc.view_settings.exposure = -0.31
    b.sc.cycles.samples = 6 if quick else 13
    b.render(
        Preview / (who + ".png"),
        (0.72, -4, 1.44),
        (0, -0.026, 0.775),
        1.68,
        720 if quick else 1080,
        1176 if quick else 1764,
    )
    if quick:
        return
    b.studio(1.405)
    b.sc.view_settings.exposure = -0.58
    b.sc.cycles.samples = 18
    b.render(
        art / "textures" / ("portrait.png" if edition else "portrait_work.png"),
        (0, -3, 1.397),
        (0, 0, 1.374),
        0.429,
        2050,
        2870,
        True,
    )
    b.studio(0.99)
    b.sc.view_settings.exposure = -0.31
    g = b.coll
    ga = b.arm
    g.hide_render = True
    b.make_rig(False)
    b.body()
    b.clothes()
    b.finish()
    ta = b.arm
    if edition and ("--hero" in sys.argv or not (Out / "hero.glb").exists()):
        b.export()
        b.render(Preview / "hero.png", (0.72, -4, 1.44), (0, -0.026, 0.861), 1.92, 900, 1470)
    g.hide_render = False
    ga.location.x = -0.47
    ta.location.x = 0.47
    b.look(b.sc.camera, (1, -5, 1.52), (0, 0, 0.864))
    b.sc.camera.data.ortho_scale = 1.91
    b.sc.render.resolution_x = 1200
    b.sc.render.resolution_y = 1200
    b.sc.render.image_settings.color_mode = "RGB"
    bpy.ops.file.pack_all()
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(Out / ("people.blend" if edition else "grandma_work.blend")))


if __name__ == "__main__":
    main()
