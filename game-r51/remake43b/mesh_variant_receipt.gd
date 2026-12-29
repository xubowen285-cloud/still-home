extends RefCounted
## Exact existing R39 native actor-install receipt schema. Validate both
## affected entries before writing either, including safe rollback on missing
## sources; no model/skin/light changes or invented receipt aliases.
const PARTS:=["grandmafaceneck","grandmaeyes"]
func set_derived(report:Dictionary,derived:bool)->bool:
 var rows=report.get("original_complete_source_meshes")
 if not rows is Dictionary:return false
 for key in PARTS:
  var row=rows.get(key)
  if not row is Dictionary or not row.has("native_mesh_resource_unchanged") or not row["native_mesh_resource_unchanged"] is bool:return false
 for key in PARTS:rows[key]["native_mesh_resource_unchanged"]=not derived
 return true
