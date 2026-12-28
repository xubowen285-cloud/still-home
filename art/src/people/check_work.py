"""Read back the packed Blender source and compare both rigs to the portable assets."""

import bpy, hashlib, json
from base import QA, Out

import sys
from base import art

edition = "--edition" in sys.argv
if edition and art.name != "交付版":
    raise ValueError("Run --edition only from an independent 交付版 directory")
if not edition:
    QA = QA / "work"
QA.mkdir(parents=True, exist_ok=True)
p = Out / ("people.blend" if edition else "grandma_work.blend")
bpy.ops.wm.open_mainfile(filepath=str(p))
d = {
    "sha256": hashlib.sha256(p.read_bytes()).hexdigest(),
    "blender": bpy.app.version_string,
    "rigs": {},
    "maps": {},
}
for m in bpy.data.images:
    if m.source != "FILE" or not m.users:
        continue
    assert m.packed_file is not None, m.name
    d["maps"][m.name] = dict(packed=m.packed_file.size, resolution=list(m.size))
for a in bpy.context.scene.objects:
    if a.type != "ARMATURE":
        continue
    who = a.name.split("_")[0]
    glb = (Out / (who + ("_work" if not edition and who == "grandma" else "") + ".glb")).read_bytes()
    doc = json.loads(glb[20 : 20 + int.from_bytes(glb[12:16], "little")])
    nodes = doc["nodes"]
    idx = doc["skins"][0]["joints"]
    names = {nodes[i]["name"] for i in idx}
    mesh = [o for o in a.children if o.type == "MESH"]
    assert names == set(a.data.bones.keys())
    assert len(mesh) == len(doc["meshes"])
    assert all(any(m.type == "ARMATURE" and m.object == a for m in o.modifiers) for o in mesh)
    d["rigs"][who] = dict(
        bones=len(names),
        same_bone_names=True,
        meshes=len(mesh),
        offset_m=list(a.location),
        glb_sha256=hashlib.sha256(glb).hexdigest(),
    )
assert len(d["rigs"]) == 2
(QA / "blend_check.json").write_text(json.dumps(d, indent=2), encoding="utf8")
print(d["rigs"], len(d["maps"]))
