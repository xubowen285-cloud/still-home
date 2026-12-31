extends RefCounted
## Preserve the original early R90 ownership and hidden R50 material handoff.
const ORIGINAL="72e91d1779d22cdaf5eb4e611fd2495467eace4803c1c594c917ec213b8361b5"
const OLD="float t=.025+.42*y;"
const NEW="float t=.04+.52*y;"
const KEYS=["albedo_tex","normal_tex","orm_tex","uv_scale","uv_offset"]
var active:=false
var receipt:Dictionary={}
func sha(a:PackedByteArray)->String:
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(a);return h.finish().hex_encode()
func refuse(s:String)->bool:receipt["refusal"]=s;return false
func install(owner:RefCounted)->bool:
 if active or not owner or not owner.get("active") or not owner.get("installed") or owner.get("contact_retired") or not is_instance_valid(owner.root) or owner.root.visible or owner.rows.size()!=3:return refuse("actual early original hidden owner unavailable")
 var staged:Array[Dictionary]=[];var shader:Shader
 for r in owner.rows:
  if not owner.owns(r,true):return refuse("actual original R90 owner mismatch")
  var m:=r.new_material as ShaderMaterial
  if not m or not m.shader or sha(m.shader.code.to_utf8_buffer())!=ORIGINAL or m.shader.code.count(OLD)!=1:return refuse("actual exact early shader")
  var values:Dictionary={}
  for k in KEYS:values[k]=m.get_shader_parameter(k)
  for k in ["albedo_tex","normal_tex","orm_tex"]:
   if values[k]!=owner.mip_textures[k]:return refuse("actual original early mip ownership")
  staged.append({"material":m,"shader":m.shader,"values":values})
  if not shader:
   shader=Shader.new();shader.code=m.shader.code.replace(OLD,NEW)
 for row in staged:
  row.material.shader=shader
  for k in KEYS:row.material.set_shader_parameter(k,row.values[k])
 var ok:=true
 for i in staged.size():
  var row:Dictionary=staged[i]
  if row.material.shader!=shader or not owner.owns(owner.rows[i],true):ok=false
  for k in KEYS:
   if row.material.get_shader_parameter(k)!=row.values[k]:ok=false
 if not ok:
  for row in staged:
   row.material.shader=row.shader
   for k in KEYS:row.material.set_shader_parameter(k,row.values[k])
  return refuse("actual same ownership/readback refused; restored")
 active=true
 receipt={"actual_same_early_owner":true,"actual_exact_three_roles":3,"actual_shader_sha":sha(shader.code.to_utf8_buffer()),"actual_original_mips_unchanged":true,"actual_hidden_application":true}
 return true
func note_original_contact_handoff()->void:
 active=false;receipt["actual_original_owner_retired"]=true
func close()->void:active=false
func proof()->Dictionary:
 var p:=receipt.duplicate(true);p["active"]=active;return p
