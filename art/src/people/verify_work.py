"""Round-trip deformation and render inspection from portable GLB files."""

import bpy, sys, os, hashlib, math, json
from mathutils import Vector, Matrix, Quaternion
from mathutils.bvhtree import BVHTree
import build as b
from base import *
from PIL import Image
import io

sys.argv.append("--cpu")
edition = "--edition" in sys.argv
if edition and art.name != "交付版":
    raise ValueError("Run --edition only from an independent 交付版 directory")
if not edition:
    QA = QA / "work"
QA.mkdir(parents=True, exist_ok=True)
P = Preview / ("people" if edition else "work")
P.mkdir(exist_ok=True)
high = "--hd" in sys.argv


def apply(n, axis, deg):
    pb = arm.pose.bones[n]
    q = pb.bone.matrix_local.to_quaternion()
    pb.rotation_mode = "QUATERNION"
    pb.rotation_quaternion = q.inverted() @ Quaternion(axis, math.radians(deg)) @ q


def pose(k):
    for p in arm.pose.bones:
        p.matrix_basis = Matrix.Identity(4)
    if k == "nod":
        apply("neck", (1, 0, 0), 9)
        apply("head", (1, 0, 0), 14)
    if k == "turn":
        apply("head", (0, 0, 1), -38)
        apply("neck", (0, 0, 1), -11)
    if k == "bend":
        apply("spine", (1, 0, 0), 15)
        apply("chest", (1, 0, 0), 11)
        apply("neck", (1, 0, 0), 4)
        apply("arm.R", (1, 0, 0), -18)
        apply("arm.L", (1, 0, 0), -18)
    if k == "lift":
        apply("arm.R", (1, -0.28, 0), -44)
        apply("forearm.R", (1, 0, 0), -69)
        apply("hand.R", (1, 0, 0), -14)
    if k == "fist":
        for j in range(2, 6):
            for t, angle in enumerate([53, 70, 33] if old else [60, 78, 36]):
                apply(f"finger{j}-{t + 1}.R", (0.06 * (3.5 - j), -1, 0.117), angle)
        apply("finger1-1.R", (0, -0.16, 1), 21 if old else 24)
        apply("finger1-2.R", (1, 0, 0), 34 if old else 39)
        apply("finger1-3.R", (1, 0, 0), 23 if old else 26)
    bpy.context.view_layer.update()


def mesh(o):
    dep = bpy.context.evaluated_depsgraph_get()
    ev = o.evaluated_get(dep)
    m = ev.data
    return [ev.matrix_world @ v.co for v in m.vertices], [list(p.vertices) for p in m.polygons]


def stats(pose_name):
    d = {}
    obs = [o for o in b.sc.objects if o.type == "MESH" and o.parent == arm]
    pts = []
    coll = []
    for o in obs:
        v, f = mesh(o)
        pts += v
        if (
            "hands" in o.name
            or "Silver_Bangle" in o.name
            or "Cotton jacket" in o.name
            or "Wadded jacket" in o.name
            or "Quilted sleeve" in o.name
            or "Rolled cuff" in o.name
            or "face_neck" in o.name
            or any(
                x in o.name
                for x in [
                    "Work apron",
                    "Apron brace",
                    "Twill trousers",
                    "Soft round collar",
                    "Apron pocket",
                ]
            )
        ):
            coll.append((o.name, BVHTree.FromPolygons(v, f)))
    xy = np.array(pts)
    assert np.isfinite(xy).all()
    d["min"] = xy.min(0).round(5).tolist()
    d["max"] = xy.max(0).round(5).tolist()
    d["tested_pair_triangle_contacts"] = {}
    for (an, a), (bn, t) in itertools.combinations(coll, 2):
        if not any(
            x in an + bn for x in ["hands", "Work apron", "Apron brace", "face_neck", "Silver_Bangle"]
        ):
            continue
        d["tested_pair_triangle_contacts"][an + " x " + bn] = len(a.overlap(t))
    if pose_name == "fist":
        for p in arm.pose.bones:
            if p.name.startswith("finger") and p.name.endswith(".R"):
                print("joint", p.name, np.array(p.head).round(3), np.array(p.tail).round(3))
        for o in obs:
            if "hands" in o.name:
                v, f = mesh(o)
                a = BVHTree.FromPolygons(v, f)
                print("hand bbox", np.array(v).min(0), np.array(v).max(0))
                for n, t in coll:
                    if "jacket" in n and a.overlap(t):
                        ix, iy = zip(*a.overlap(t))
                        points = np.array([v[i] for j in ix for i in f[j]])
                        print("collision range", n, points.min(0), points.max(0))
    d["rotated_bones"] = {
        p.name: round(math.degrees(p.matrix_basis.to_quaternion().angle), 2)
        for p in arm.pose.bones
        if p.matrix_basis.to_quaternion().angle > 0.001
    }
    return d


def picture(name, loc, pt, scale, sz, qa=False):
    cyc.rotation_euler[2] = math.atan2(loc[0], -loc[1])
    fn = (QA if qa or not high else P) / (who + "_" + name + ".png")
    w, h = sz if high else [int(x * 0.40) for x in sz]
    if "--stats" not in sys.argv:
        b.render(fn, loc, pt, scale, w, h)
    return str(fn.relative_to(art))


def setup_set():
    b.setup()
    b.studio(1.05)
    b.sc.cycles.samples = 14 if high else 5
    b.sc.view_settings.exposure = -0.22
    global cyc
    rows = (
        [(-9, -0.001), (1.95, -0.001)]
        + [
            (1.95 + 0.71 * math.sin(t), 0.71 * (1 - math.cos(t)) - 0.001)
            for t in np.linspace(0.05, math.pi / 2, 32)
        ]
        + [(2.66, 8)]
    )
    v = [(x, y, z) for y, z in rows for x in [-10, 10]]
    f = [(i, i + 1, i + 3, i + 2) for i in range(0, len(v) - 2, 2)]
    mesh = bpy.data.meshes.new("Cyclorama")
    mesh.from_pydata(v, [], f)
    mesh.update()
    cyc = bpy.data.objects.new("Photostudio", mesh)
    b.sc.collection.objects.link(cyc)
    mesh.materials.append(b.mat("Studio backdrop", (106, 116, 120)))
    for poly in mesh.polygons:
        poly.use_smooth = True
    b.sc.world.node_tree.nodes["Background"].inputs[1].default_value = 0.39


for who in ["grandma" if edition else "grandma_work"]:
    old = True
    bpy.ops.wm.read_factory_settings(use_empty=True)
    b.sc = bpy.context.scene
    file = Out / (who + ".glb")
    blob = file.read_bytes()
    doc = json.loads(blob[20 : 20 + int.from_bytes(blob[12:16], "little")])
    info = dict(
        file=file.name,
        sha256=hashlib.sha256(blob).hexdigest(),
        importer="Blender " + bpy.app.version_string,
        meshes=len(doc["meshes"]),
        materials=len(doc["materials"]),
        bones=len(doc["skins"][0]["joints"]),
        textures={},
        poses={},
    )
    for image in doc["images"]:
        view = doc["bufferViews"][image["bufferView"]]
        j = 28 + int.from_bytes(blob[12:16], "little") + view.get("byteOffset", 0)
        info["textures"][image["name"]] = Image.open(io.BytesIO(blob[j : j + view["byteLength"]])).size
    bpy.ops.import_scene.gltf(filepath=str(file))
    arm = next(o for o in b.sc.objects if o.type == "ARMATURE")
    assert len(arm.pose.bones) == 49
    assert all(
        len([p for p in arm.pose.bones if p.name.startswith("finger") and p.name.endswith(s)]) == 15
        for s in [".L", ".R"]
    )
    info["verts"] = sum(len(o.data.vertices) for o in b.sc.objects if o.type == "MESH" and o.parent == arm)
    info["triangles"] = sum(
        len(o.data.loop_triangles) for o in b.sc.objects if o.type == "MESH" and o.parent == arm
    )
    info["unweighted_vertices"] = sum(
        1
        for o in b.sc.objects
        if o.type == "MESH" and o.parent == arm
        for v in o.data.vertices
        if abs(sum(g.weight for g in v.groups) - 1) > 0.002
    )
    print("WEIGHTS", info["unweighted_vertices"], flush=True)
    setup_set()
    z = 0.775 if old else 0.866
    S = 1.73 if old else 1.93
    pt = (0, -0.036, z)
    head = 1.391 if old else 1.564
    wrist = arm.pose.bones["hand.R"].head
    w = arm.matrix_world @ wrist
    hand = (w.x - 0.012, w.y - 0.025, w.z - 0.062)
    for k in ["fist"] if "--fist" in sys.argv else ["rest", "turn", "bend", "lift", "fist", "nod"]:
        pose(k)
        d = stats(k)
        images = []
        if k == "rest" and "--actions" not in sys.argv:
            for n, loc in [("front", (0, -3, z)), ("side", (-3, -0.036, z)), ("back", (0, 3, z))]:
                images.append(picture(n, loc, pt, S, (1250, 2100)))
            images.append(picture("face", (-0.67, -4, head + 0.024), (0, -0.06, head), 0.413, (1440, 1728)))
            images.append(
                picture("hand", (-3.5, -1.72, hand[2] - 0.32), hand, 0.308 if old else 0.342, (1440, 1728))
            )
        if k == "turn":
            images.append(
                picture(k, (-0.21, -3, head + 0.12), (0, -0.06, head - 0.07), 0.59, (1440, 1440), True)
            )
        if k == "nod":
            images.append(picture(k, (-2.86, -1.42, 1.44), (0, -0.081, 1.344), 0.49, (1440, 1440), True))
        if k == "bend":
            images.append(
                picture(k, (-3, -1.09, 1.36), (0, -0.189, z - 0.02), S * 1.025, (1216, 1536), True)
            )
        if k == "lift":
            images.append(
                picture(
                    k, (-3, -2.25, head + 0.04), (-0.135, -0.233, head - 0.216), 0.965, (1440, 1440), True
                )
            )
        if k == "fist":
            images.append(
                picture(
                    k,
                    (-1.21, -1.66, hand[2] - 0.59),
                    (hand[0] + 0.032, hand[1], hand[2] + 0.01),
                    0.263,
                    (1440, 1440),
                    True,
                )
            )
        d["renders"] = images
        info["poses"][k] = d
    (QA / (who + ("_verified.json" if high else "_trial.json"))).write_text(
        json.dumps(info, ensure_ascii=False, indent=2), encoding="utf8"
    )
    print("FINISHED", who)
