extends RefCounted
## R56 local actual cabinet paint replacement. Same original scan-derived
## wear, exact normal/ORM, original UV/geometry/hardware and physical collision.
const BODY:="cabinets_M_Kitchen_0"
const DOORS:=[3,4,6,7,9,10,11,13,14,15,16]
const ASSET_ROOT:="res://remake56/oldhome_assets"
var ready:=false
var rows:Array=[]
var receipt:Dictionary={}
var textures:Dictionary={}
func fail(s:String)->bool:
 receipt={"installed":false,"reason":s};return false
func acquire(root:String,filename:String,expected:String)->Texture2D:
 var path:=root.path_join(filename)
 if path.begins_with("res://") and ResourceLoader.exists(path):
  var imported:=load(path) as Texture2D
  if imported:return imported
 # Native independent QA can read the exact derivative directly without
 # changing the existing project import state. Production uses imported PCK.
 if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=expected:return null
 var img:=Image.load_from_file(path)
 if img.is_empty():return null
 img.generate_mipmaps()
 return ImageTexture.create_from_image(img)
func install(host:Node3D,root:String=ASSET_ROOT)->bool:
 return install_room(host.get("house") as Node3D,root)
func install_room(house:Node3D,root:String=ASSET_ROOT)->bool:
 if ready or not house:return fail("actual unique house missing or installed")
 var specs:Dictionary={
  "M_Kitchen":"cabinet_body_old_ochre.png",
  "CC0_real_old_white_paint_donor_1":"donor_1_diff_old_ochre.png",
  "CC0_real_old_white_paint_donor_2":"donor_2_diff_old_ochre.png"}
 var manifest=JSON.parse_string(FileAccess.get_file_as_string(root.path_join("PROVENANCE.json")))
 if not manifest is Dictionary or manifest.files.size()!=3:return fail("actual derivative provenance incomplete")
 for one in manifest.files:
  var t:=acquire(root,str(one.new_file),str(one.new_sha256))
  if not t or t.get_width()!=int(one.size[0]) or t.get_height()!=int(one.size[1]):return fail("exact derivative texture failed "+str(one.new_file))
  textures[one.new_file]=t
 var nodes:Array[MeshInstance3D]=[]
 var body:=house.find_child(BODY,true,false) as MeshInstance3D
 if not body or body.mesh.get_surface_count()!=1 or int(body.mesh.surface_get_array_index_len(0)/3)!=198:return fail("actual cabinet carcass topology differs")
 nodes.append(body)
 # Overlays may be a sibling of the original room in production; use the
 # exact unique node names from the same world host, never broad material edits.
 var search:=house.get_parent()
 if not search:search=house
 for code in DOORS:
  var name:="CabinetDoor_%02d_overlay"%code
  var door:=search.find_child(name,true,false) as MeshInstance3D
  if not door:return fail("actual overlay absent "+name)
  var tri:=0
  for i in door.mesh.get_surface_count():tri+=int(door.mesh.surface_get_array_index_len(i)/3)
  if tri!=38:return fail("actual real overlay topology differs "+name)
  nodes.append(door)
 var material_counts:Dictionary={}
 var materials:Dictionary={}
 for node in nodes:
  if node.material_override:return fail("unexpected shared material override")
  for i in node.mesh.get_surface_count():
   var orig:=node.get_active_material(i) as BaseMaterial3D
   if not orig:return fail("unexpected actual native PBR type")
   var role:=orig.resource_name
   if node==body and role!="M_Kitchen":return fail("actual body material role differs")
   if node!=body and not (specs.has(role) or role=="Old_paint_panel_thin_return_edge_no_normal"):return fail("actual donor face/return role differs "+role)
   if not materials.has(orig):
    var new:=orig.duplicate() as BaseMaterial3D
    if specs.has(role):
     if not orig.albedo_texture or not orig.normal_texture or not orig.roughness_texture:return fail("exact original paint PBR missing")
     if role=="M_Kitchen" and not orig.albedo_texture.resource_path.contains("4d6fe281dd8c5b9fb9f6ea8db40862e1bce69490ccce7c7f84f1a0851b983edd"):return fail("actual body atlas source differs")
     new.albedo_texture=textures[specs[role]]
    else:
     new.albedo_color=Color(.39,.30,.21)
    new.resource_name="R56_OriginalScanAgedOchre_"+role
    materials[orig]=new
   var ref:BaseMaterial3D=materials[orig]
   rows.append({"node":node,"surface":i,"before":node.get_surface_override_material(i),"original":orig,"new":ref,"mesh":node.mesh})
   material_counts[role]=int(material_counts.get(role,0))+1
 # Atomic visual-only material changes after all source topology gates.
 if material_counts.get("M_Kitchen",0)!=1 or material_counts.get("Old_paint_panel_thin_return_edge_no_normal",0)!=11:return fail("actual donor surface count differs")
 for row in rows:row.node.set_surface_override_material(row.surface,row.new)
 for row in rows:
  if row.node.mesh!=row.mesh or row.new.normal_texture!=row.original.normal_texture or row.new.roughness_texture!=row.original.roughness_texture or row.new.ao_texture!=row.original.ao_texture:
   restore();return fail("original geometry/normal/ORM equality failed")
 ready=true
 receipt={"installed":true,"actual_original_cabinet_body_triangles":198,"actual_original_11_donor_panel_triangles":418,"original_native_mesh_identity":true,"original_native_pbr_normal_and_orm_identity":true,"all_original_uv_and_physics_unchanged":true,"original_hardware_source_not_modified":true,"material_counts":material_counts,"changed_surface_count":rows.size(),"unique_local_materials":materials.size(),"actual_derivative_source_files":manifest.files,"no_new_light_camera_or_global_adjustment":true,"no_external_download":true}
 return true
func restore()->void:
 for row in rows:
  if is_instance_valid(row.node):row.node.set_surface_override_material(row.surface,row.before)
 ready=false
func proof()->Dictionary:return receipt.duplicate(true)
