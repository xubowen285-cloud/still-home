"""Build clothed game characters. Run with Python 3.11, bpy 4.5, scipy, Pillow, numpy 1.x."""

from base import *
import elder
import bpy, sys, os, math, io, zipfile, random, shutil
from math import pi, sin, cos, exp, tau
from mathutils import Vector, Matrix
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, maximum_filter

sc = bpy.context.scene
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
os.environ["OPENBLAS_NUM_THREADS"] = "1"
random.seed(312)
np.random.seed(312)


def srgb(c):
    return tuple((x / 255 / 12.92 if x <= 10 else ((x / 255 + 0.055) / 1.055) ** 2.4) for x in c)


def mat(name, col=(255, 255, 255), tex=None, rough=0.77, cut=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    tree = m.node_tree
    bs = tree.nodes.get("Principled BSDF")
    bs.inputs["Roughness"].default_value = rough
    bs.inputs["Base Color"].default_value = (*srgb(col), 1)
    m.diffuse_color = (*srgb(col), 1)
    if tex:
        t = tree.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(str(tex), check_existing=True)
        t.location = (-500, 330)
        tree.links.new(t.outputs[0], bs.inputs["Base Color"])
        npth = tex.with_name(tex.stem + "_normal.png")
        opth = tex.with_name(tex.stem + "_orm.png")
        if npth.exists():
            normal = tree.nodes.new("ShaderNodeTexImage")
            normal.location = (-810, -325)
            normal.image = bpy.data.images.load(str(npth), check_existing=True)
            normal.image.colorspace_settings.name = "Non-Color"
            nm = tree.nodes.new("ShaderNodeNormalMap")
            nm.location = (-330, -340)
            nm.inputs["Strength"].default_value = 0.74
            tree.links.new(normal.outputs[0], nm.inputs["Color"])
            tree.links.new(nm.outputs[0], bs.inputs["Normal"])
            packed = tree.nodes.new("ShaderNodeTexImage")
            packed.location = (-800, 35)
            packed.image = bpy.data.images.load(str(opth), check_existing=True)
            packed.image.colorspace_settings.name = "Non-Color"
            split = tree.nodes.new("ShaderNodeSeparateRGB")
            split.location = (-330, 30)
            tree.links.new(packed.outputs[0], split.inputs[0])
            tree.links.new(split.outputs["G"], bs.inputs["Roughness"])
            tree.links.new(split.outputs["B"], bs.inputs["Metallic"])
        if cut:
            a = tree.nodes.new("ShaderNodeMath")
            a.operation = "GREATER_THAN"
            a.inputs[1].default_value = (
                (0.47 if h.old else 0.29) if "eyebrow" in name else (0.63 if "eyelashes" in name else 0.18)
            )
            a.location = (-240, -215)
            tree.links.new(t.outputs[1], a.inputs[0])
            tree.links.new(a.outputs[0], bs.inputs["Alpha"])
    return m


def bind(name, v, f, m, w, uv=None, idx=None, smooth=True):
    global rig, arm, coll
    if isinstance(w, str):
        w = rig.fixed([w] * len(v))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(v, [], f)
    mesh.update()
    ob = bpy.data.objects.new(name, mesh)
    coll.objects.link(ob)
    ob.parent = arm
    mesh.materials.append(m)
    if smooth:
        mesh.polygons.foreach_set("use_smooth", np.ones(len(f), np.bool_))
    if uv is not None:
        layer = mesh.uv_layers.new(name="UVMap")
        layer.data.foreach_set(
            "uv",
            np.ascontiguousarray(
                uv[np.array(list(itertools.chain.from_iterable(idx if idx is not None else f)))].reshape(
                    -1
                ),
                dtype="f",
            ),
        )
    if w is not None:
        w = np.maximum(w, 0)
        k = np.argsort(w, axis=1)[:, -4:]
        q = np.take_along_axis(w, k, axis=1)
        q[q < 0.002] = 0
        q /= np.maximum(q.sum(1, keepdims=True), 1.0e-9)
        assert np.all(q.sum(1) > 0.999), name
        for j in np.unique(k[q > 0]):
            g = ob.vertex_groups.new(name=rig.bone_names[j])
            a, b = np.where((k == j) & (q > 0))
            full = q[a, b] > 0.999999
            if full.any():
                g.add(a[full].tolist(), 1.0, "REPLACE")
            for i, l in zip(a[~full], b[~full]):
                g.add([int(i)], float(q[i, l]), "REPLACE")
        mod = ob.modifiers.new("Armature", "ARMATURE")
        mod.object = arm
    return ob


def subset(source, sel):
    _, uv, faces, ids = obj(source)
    keep = [k for k, ff in enumerate(faces) if all(sel[i] for i in ff)]
    ids = [ids[k] for k in keep]
    f = [faces[k] for k in keep]
    ix = np.unique(list(itertools.chain.from_iterable(f)))
    remap = dict(zip(ix, range(len(ix))))
    return ix, [[remap[j] for j in ff] for ff in f], ids, uv


def part(name, source, v, w, m, sel=None):
    if sel is None:
        sel = np.ones(len(v), bool)
    ix, fs, ids, uv = subset(source, sel)
    return bind(name, v[ix], fs, m, w if isinstance(w, str) else w[ix], uv, ids)


def ringmesh(name, rings, m, w, ux=1, vy=1, reverse=False, caps=False):
    nr, n, _ = np.shape(rings)
    v = np.reshape(rings, (-1, 3))
    f = []
    ids = []
    uv = np.array([(i / n * ux, j / (nr - 1) * vy) for j in range(nr) for i in range(n + 1)])
    for j in range(nr - 1):
        for i in range(n):
            p = j * n
            t = j * (n + 1) + i
            b = (i + 1) % n
            f.append([p + i, p + b, p + n + b, p + n + i])
            ids.append([t, t + 1, t + n + 2, t + n + 1])
    if caps:
        f.extend([list(reversed(range(n))), list(range(n * (nr - 1), nr * n))])
        ids.extend([list(range(n)), list(range(n))])
    if reverse:
        f = [a[::-1] for a in f]
        ids = [a[::-1] for a in ids]
    if callable(w):
        w = w(v)
    return bind(name, v, f, m, w, uv, ids)


def strand(name, path, r, m, w, n=6):
    path = np.array(path)
    t = np.gradient(path, axis=0)
    t /= np.linalg.norm(t, axis=1)[:, None]
    axis = np.eye(3)[np.argmin(np.abs(t[0]))]
    rings = []
    for j, V in enumerate(path):
        u = np.cross(t[j], axis)
        u /= np.linalg.norm(u)
        axis = np.cross(u, t[j])
        s = r[j] if isinstance(r, (list, np.ndarray)) else r
        rings.append([V + s * (axis * cos(x) + u * sin(x)) for x in np.arange(n) * tau / n])
    return ringmesh(name, rings, m, w, caps=True)


def globe(name, o, r, m, w, n=20, k=13):
    return ringmesh(
        name,
        [
            [
                (o[0] + r[0] * cos(t) * cos(a), o[1] + r[1] * sin(t) * cos(a), o[2] + r[2] * sin(a))
                for t in np.arange(n) * tau / n
            ]
            for a in np.linspace(-pi * 0.499, pi * 0.499, k)
        ],
        m,
        w,
        caps=True,
    )


def make_rig(old):
    global rig, arm, coll, h
    h = Human(old)
    rig = Rig(h)
    if old:
        elder.posture(rig)
    coll = bpy.data.collections.new(h.name)
    sc.collection.children.link(coll)
    da = bpy.data.armatures.new(h.name + "_skeleton")
    arm = bpy.data.objects.new(h.name + "_rig", da)
    coll.objects.link(arm)
    arm.show_in_front = False
    da.display_type = "STICK"
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (tip, end) in rig.b.items():
        t = da.edit_bones.new(name)
        t.head = tip
        t.tail = end
        parent = rig.parent[name]
        if parent:
            t.parent = da.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    arm.select_set(False)


def body():
    old = h.old
    name = h.name
    v = rig.v.copy()
    x, y, z = v.T
    neck = (z > (1.364)) & ((np.abs(x) < (0.077)) | (z > (1.49)))
    hands = (np.abs(x) > (0.196)) & (z < (0.973)) & (z > 0.5)
    hands &= (
        rig.w[
            :, [k for k, n in enumerate(rig.bone_names) if n.startswith(("forearm", "hand", "finger"))]
        ].sum(1)
        > 0.2
    )
    d = np.clip((1.479 - z) / 0.068, 0, 1)
    x[neck] *= 1 - 0.23 * d[neck]
    y[neck] = (y[neck] - 0.006) * (1 - 0.08 * d[neck]) + 0.006
    # Relax the lower neckline into the collar, preserving the head and jaw topology.
    from collections import Counter

    edges = Counter(
        tuple(sorted((i, j)))
        for ff in obj("base")[2]
        if all(neck[m] for m in ff)
        for i, j in zip(ff, ff[1:] + ff[:1])
    )
    ix = np.unique([j for k, n in edges.items() if n == 1 for j in k])
    v[ix, 2] = np.minimum(v[ix, 2], 1.404)
    v[ix, 0] *= 0.83
    v[ix, 1] = (v[ix, 1] + (0.008)) * 0.79 - (0.008)
    m = mat(name + "_skin", tex=T / "hero_detail.png", rough=0.54)
    for tag, mask in [("face_neck", neck), ("hands", hands)]:
        ob = part(name + "_" + tag, "base", v, rig.w, m, mask)
        sub = ob.modifiers.new("Soft contours", "SUBSURF")
        sub.levels = 1
        sub.render_levels = 1
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier=sub.name)
    eye = mat("Dark hazel iris", tex=T / "umber.png", rough=0.24)
    eye.node_tree.nodes["Principled BSDF"].inputs["Specular IOR Level"].default_value = 0.26
    v = h.fit("high-poly")
    sel = np.zeros(len(v), bool)
    for c in components("high-poly", v)[:2]:
        sel[c] = True
    v[:, 1] -= 0.001
    ix, f, ids, uv = subset("high-poly", sel)
    V = v[ix]
    uv = np.stack([0.5 + (abs(V[:, 0]) - 0.0304) / 0.035, 0.5 + (V[:, 2] - 1.5949) / 0.035], axis=1)
    bind("hero_eyes", V, f, eye, "head", uv)
    prop = "eyelashes01"
    m = mat(name + "_" + prop, tex=D / (prop + ".png"), cut=True)
    v = h.fit(prop)
    v[:, 1] -= 0.0008
    v[:, 2] = (v[:, 2] - 1.595) * 0.76 + 1.595
    part(name + "_" + prop, prop, v, "head", m)
    hair = "short01"
    v = h.fit(hair)
    file = D / (hair + "_diffuse.png")
    m = mat(name + "_hair", tex=file, cut=True)
    part(name + "_hair", hair, v, "head", m)

    hero_hairline()


def hero_hairline():
    rng = np.random.default_rng(211)
    v = []
    f = []
    path = np.array(
        [
            [-70, -91, 1590],
            [-66, -98, 1615],
            [-64, -101, 1627],
            [-57, -110, 1645],
            [-48, -117, 1652],
            [-38, -125, 1657],
            [-29, -127, 1661],
            [-17, -130, 1663],
            [-9, -129, 1667],
            [0, -129, 1668],
            [9, -129, 1668],
            [18, -128, 1667],
            [23, -127, 1667],
            [28, -125, 1663],
            [39, -122, 1659],
            [48, -117, 1652],
            [58, -109, 1637],
            [62, -106, 1631],
            [67, -97, 1610],
            [71, -91, 1587],
        ]
    )
    for x in np.linspace(-68, 68, 568):
        y, z = [np.interp(x, path[:, 0], col) for col in path.T[1:]]
        k = len(v)
        m = rng.uniform(0.06, 0.25)
        dx = 1.1 + 0.095 * x + rng.uniform(-2, 2)
        dz = rng.uniform(1.5, 7.3) + 1.3 * sin(x * 0.52)
        curve = rng.uniform(1, 4.2)
        off = rng.uniform(-0.47, 0.47)
        for a in np.linspace(0, 1, 6):
            X = x + dx * (a - 0.29) + 1.22 * sin(a * 5.1) + off
            Y = y - curve * sin(a * 3.14) - 0.83 + 2.2 * a
            Z = z - dz + a * (dz + 10)
            width = m * (0.08 + 0.92 * sin(a * 3.14))
            v.extend([[X - width, Y, Z], [X + width, Y, Z]])
        f.extend([[j, j + 1, j + 3, j + 2] for j in range(k, k + 10, 2)])
    bind("hero_hairline", np.asarray(v) / 1000, f, mat("Temple hair", (34, 29, 27), rough=0.735), "head")


def setup():
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 14
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 5
    sc.cycles.transparent_max_bounces = 16
    sc.cycles.diffuse_bounces = 2
    sc.cycles.seed = 32
    try:
        if "--cpu" in sys.argv:
            sc.render.threads_mode = "FIXED"
            sc.render.threads = 18
            raise RuntimeError("CPU requested")
        c = bpy.context.preferences.addons["cycles"].preferences
        c.compute_device_type = "OPTIX"
        c.get_devices()
        for d in c.devices:
            d.use = d.type == "OPTIX"
        if any(d.use for d in c.devices):
            sc.cycles.device = "GPU"
    except Exception:
        pass
    sc.world = bpy.data.worlds.new("Studio")
    sc.world.use_nodes = True
    sc.world.node_tree.nodes["Background"].inputs[0].default_value = (0.27, 0.30, 0.35, 1)
    sc.world.node_tree.nodes["Background"].inputs[1].default_value = 0.48
    sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "AgX"
    sc.view_settings.look = "AgX - Medium High Contrast"
    sc.view_settings.exposure = 0.2
    sc.render.resolution_percentage = 100
    cam = bpy.data.cameras.new("Portrait lens")
    ob = bpy.data.objects.new("Portrait lens", cam)
    sc.collection.objects.link(ob)
    sc.camera = ob


def look(ob, origin, target):
    ob.location = origin
    ob.rotation_euler = (Vector(target) - Vector(origin)).to_track_quat("-Z", "Y").to_euler()


def light(loc, point, strength, diam, col):
    d = bpy.data.lights.new("Softbox", "AREA")
    o = bpy.data.objects.new("Softbox", d)
    sc.collection.objects.link(o)
    d.shape = "DISK"
    d.size = diam
    d.energy = strength
    d.color = col
    look(o, loc, point)
    return o


def render(file, loc, pt, span, w, h, gray=False):
    sc.camera.data.type = "ORTHO"
    sc.camera.data.ortho_scale = span
    look(sc.camera, loc, pt)
    sc.render.resolution_x = w
    sc.render.resolution_y = h
    sc.render.image_settings.color_mode = "BW" if gray else "RGB"
    sc.render.filepath = str(file)
    bpy.ops.render.render(write_still=True)


def studio(z):
    for o in list(sc.objects):
        if o.type == "LIGHT":
            bpy.data.objects.remove(o, do_unlink=True)
    pt = (0, 0, z)
    light((-1.5, -1.5, z + 1.1), pt, 98, 1.5, (1, 0.86, 0.75))
    light((1.6, -1, z + 0.2), pt, 42, 1.4, (0.79, 0.9, 1.0))
    light((0.4, 1.4, z + 0.71), pt, 168, 0.83, (1, 0.9, 0.82))
    light((0, -1.5, z + 0.1), pt, 9, 0.45, (1, 1, 1))


def portrait():
    studio(1.405)
    sc.view_settings.exposure = -0.58
    sc.cycles.samples = 22
    render(art / "textures" / "portrait.png", (0, -3, 1.397), (0, 0, 1.374), 0.429, 2050, 2870, True)


def clothes():
    old = h.old
    source = "male_casualsuit05"
    v = h.fit(source)
    w = rig.weights(v)
    q = rig.apply(v, w)
    c = components(source, v)
    mask = np.zeros(len(v), bool)
    mask[c[1]] = True

    def tint(path, rgb):
        tex = T / (path + ".png")
        if tex.exists():
            return tex
        orig = Image.open(D / (source + "_diffuse.png"))
        data = np.asarray(orig).astype(float)
        tone = data[:, :, :3] @ np.array([0.3, 0.55, 0.15])
        res = np.clip(tone[:, :, None] * np.array(rgb), 0, 255)
        Image.fromarray(res.astype("uint8")).save(tex)
        return tex

    pants = mat(h.name + "_pants", tex=tint(h.name + "_trousers", (0.40, 0.46, 0.55)))
    part(h.name + "_trousers", source, q, w, pants, mask)
    j = mat("Light gray winter jacket", tex=tint("wadded_canvas", (2.02, 2.09, 2.12)))
    shirt = mat("Checked lining", tex=D / (source + "_diffuse.png"))
    mask[:] = False
    mask[c[0]] = True
    # Open the lining at each wrist. The original base garment includes a solid cap.
    x0, y0, z0 = q.T
    wx = np.abs(x0) - 0.281
    wy = y0 + 0.047
    wrist = (np.abs(x0) > 0.212) & (z0 < 0.882)
    d = np.sqrt((wx / 0.044) ** 2 + (wy / 0.056) ** 2)
    mask &= ~(wrist & (d < 0.535))
    ix = np.where(wrist)[0]
    q[ix, 1] = -0.061 + wy[ix] * 1.05
    q[ix, 0] = np.sign(x0[ix]) * (0.281 + wx[ix] * 1.08)
    part("Wadded jacket", source, q, w, j, mask)
    mask[:] = False
    mask[c[2] + c[3]] = True
    part("Undershirt", source, q, w, shirt, mask)
    fray = mat("Unravelling threads", (202, 201, 181))
    for k in range(5):
        x = -0.262 - k * 0.0026
        strand(
            "Loose thread",
            [
                (x, -0.085, 0.873),
                (x - 0.006, -0.119, 0.862),
                (x - 0.008, -0.122, 0.851),
                (x - 0.006 + 0.0013 * k, -0.122, 0.84 - 0.002 * k),
            ],
            0.00041,
            fray,
            "forearm.R",
            5,
        )
    s = "shoes05"
    v = h.fit(s)
    w = rig.weights(v)
    q = rig.apply(v, w)
    q[:, 2] -= q[:, 2].min()
    shoe = mat("Old sneakers", tex=T / "dirty_shoes.png")
    part("Muddy running shoes", s, q, w, shoe)


def export():
    bpy.ops.object.select_all(action="DESELECT")
    for o in coll.objects:
        if o.type == "MESH" and any(len(p.vertices) > 4 for p in o.data.polygons):
            import bmesh

            data = bmesh.new()
            data.from_mesh(o.data)
            bmesh.ops.triangulate(data, faces=[p for p in data.faces if len(p.verts) > 4])
            data.to_mesh(o.data)
            data.free()
        if o.type == "MESH":
            o.parent = None
        o.select_set(True)
    bpy.context.view_layer.objects.active = arm
    if "--preserve" not in sys.argv:
        bpy.ops.export_scene.gltf(
            filepath=str(Out / (h.name + ".glb")),
            export_format="GLB",
            use_selection=True,
            export_yup=True,
            export_apply=False,
            export_animations=False,
            export_skins=True,
            export_tangents=True,
            export_extras=True,
            export_materials="EXPORT",
            export_image_format="AUTO",
        )
    for o in coll.objects:
        if o.type == "MESH":
            o.parent = arm
    bpy.ops.object.select_all(action="DESELECT")


def finish():
    m = mat("Charcoal undershirt", (27, 30, 33))
    rows = [
        [
            (0.066 * cos(a), -0.01 + 0.061 * sin(a), z - 0.017 * sin(a + pi) ** 2)
            for a in np.arange(36) * tau / 36
        ]
        for z in [1.342, 1.446]
    ]
    ringmesh("Cotton crew collar", rows, m, "chest")
    strand("Ribbed neckline", list(rows[1]) + rows[1][:1], 0.0035, m, "chest")
    # Keep a neutral stance while adding small folds at knees, ankles and elbows.
    for o in coll.objects:
        if o.type != "MESH" or not (o.name.endswith("_trousers") or o.name == "Wadded jacket"):
            continue
        leg = o.name.endswith("_trousers")
        for p in o.data.vertices:
            x, y, z = p.co
            ax = abs(x)
            s = 1 if x > 0 else -1
            cx = 0.125 if leg else 0.244
            cy = -0.036 if leg else -0.028
            d = (
                (math.exp(-(((z - 0.16) / 0.079) ** 2)) + 0.81 * math.exp(-(((z - 0.48) / 0.081) ** 2)))
                if leg
                else math.exp(-(((z - 1.06) / 0.106) ** 2)) * min(1, max(0, (ax - 0.192) / 0.048))
            )
            wave = 0.061 * d * math.sin(114 * z + 17 * x + y * 19) + 0.031 * d * math.sin(210 * z - 20 * x)
            p.co.x += s * (ax - cx) * wave
            p.co.y += (y - cy) * wave


def make(old):
    make_rig(old)
    if old:
        elder.body(sys.modules[__name__])
        elder.clothes(sys.modules[__name__])
    else:
        body()
        clothes()
        finish()
    if old and "--faces" in sys.argv:
        studio(1.415)
        sc.view_settings.exposure = -0.4
        sc.cycles.samples = 11
        for label, loc in [
            ("frontal", (0, -3, 1.43)),
            ("lateral", (-3, -0.14, 1.43)),
            ("rear", (1, 3, 1.45)),
        ]:
            render(QA / (label + ".png"), loc, (0, -0.134, 1.411), 0.32, 968, 968)
        sys.exit()
    if not "--draft" in sys.argv:
        export()
    if old and "--portrait" in sys.argv:
        portrait()
    studio(0.99)
    sc.view_settings.exposure = -0.31
    sc.cycles.samples = 10
    render(
        Preview / (h.name + ".png"),
        (0.72, -4, 1.44),
        (0, -0.026, 0.775 if old else 0.861),
        1.68 if old else 1.92,
        900,
        1470,
    )
    if "--preserve" in sys.argv:
        return coll, arm
    render(
        QA / (h.name + "_side.png"),
        (3, 0, 1.1),
        (0, -0.026, 0.775 if old else 0.861),
        1.68 if old else 1.92,
        512,
        960,
    )
    render(
        QA / (h.name + "_head.png"), (-0.5, -3, 1.43), (0, -0.06, 1.395 if old else 1.548), 0.428, 672, 768
    )
    return coll, arm


if __name__ == "__main__":
    setup()
    g, ga = make(True)
    if "--elder" in sys.argv:
        sys.exit()
    g.hide_render = True
    t, ta = make(False)
    g.hide_render = False
    ga.location.x = -0.47
    ta.location.x = 0.47
    look(sc.camera, (1, -5, 1.52), (0, 0, 0.864))
    sc.camera.data.ortho_scale = 1.91
    sc.render.resolution_x = 1200
    sc.render.resolution_y = 1200
    if "--draft" in sys.argv:
        sys.exit()
    bpy.ops.file.pack_all()
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(Out / "people.blend"))
