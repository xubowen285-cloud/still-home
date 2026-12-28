"""Mirror the game's world-space eyelid and speech masks on the exported mesh."""

import build as b
from base import QA, Out
import bpy, numpy as np, json, hashlib, sys


def ramp(a, c, x):
    f = np.clip((x - a) / (c - a), 0.0, 1.0)
    return f * f * (3.0 - 2.0 * f)


def deform(v, action, skin):
    X, Y, Z = v.T
    x = np.abs(X)
    y = -Y
    if action == "blink":
        lid = ramp(1.4244, 1.4285, Z) * (1 - ramp(1.4305, 1.439, Z)) if skin else 1.0
        lower = ramp(1.416, 1.423, Z) * (1 - ramp(1.424, 1.427, Z)) if skin else 0.0
        w = (1 - ramp(0.006, 0.016, abs(x - 0.028))) * ramp(0.187, 0.205, y)
        return (
            v
            + np.array([0, -0.0012, -0.0067]) * (w * lid)[:, None]
            + np.array([0, -0.0005, 0.00093]) * (w * lower)[:, None]
        )
    if not skin:
        return v
    if action == "jaw":
        w = (
            (1 - ramp(1.363, 1.365, Z))
            * ramp(1.299, 1.337, Z)
            * ramp(0.125, 0.206, y)
            * (1 - ramp(0.003, 0.033, x))
        )
        return v + np.array([0, 0.0011, -0.0065]) * w[:, None]
    front = ramp(0.153, 0.197, y)
    corner = np.exp(-(((x - 0.019) / 0.012) ** 2) - ((Z - 1.364) / 0.014) ** 2) * front
    cheek = np.exp(-(((x - 0.034) / 0.019) ** 2) - ((Z - 1.396) / 0.023) ** 2) * front
    return v + np.stack(
        [np.sign(X) * 0.0018 * corner, 0.0014 * corner - 0.0012 * cheek, 0.0036 * corner + 0.0021 * cheek],
        axis=1,
    )


if "--work" in sys.argv:
    QA = QA / "work"
QA.mkdir(exist_ok=True, parents=True)
file = Out / ("grandma_work.glb" if "--work" in sys.argv else "grandma.glb")
bpy.ops.import_scene.gltf(filepath=str(file))
b.setup()
b.studio(1.39)
b.sc.view_settings.exposure = -0.36
b.sc.cycles.samples = 11
parts = [bpy.data.objects[n] for n in ("grandma_face_neck", "grandma_eyelashes")]
base = {o: np.array([v.co[:] for v in o.data.vertices]) for o in parts}
info = {
    "source": "game/grandma.gd _morphs equivalent offsets, Blender render",
    "sha256": hashlib.sha256(file.read_bytes()).hexdigest(),
}
for action in ["blink", "jaw", "smile"]:
    info[action] = {}
    for o in parts:
        v = base[o]
        target = deform(v, action, o == parts[0])
        diff = np.linalg.norm(target - v, axis=1)
        touched = diff > 0.00005
        info[action][o.name] = {
            "affected_vertices": int(touched.sum()),
            "max_offset_mm": round(diff.max() * 1000, 3),
            "affected_height_m": np.round([v[touched, 2].min(), v[touched, 2].max()], 5).tolist()
            if touched.any()
            else [],
        }
        o.data.vertices.foreach_set("co", target.ravel().astype("f"))
        o.data.update()
    bpy.context.view_layer.update()
    b.render(QA / ("grandma_" + action + ".png"), (0, -3, 1.4), (0, -0.194, 1.402), 0.213, 1024, 1024)
(QA / "facial_masks.json").write_text(json.dumps(info, indent=2), encoding="utf8")
