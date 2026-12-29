extends RefCounted
## R25 actual south exterior; 12 reused native roof meshes, optional one original tree.
## Existing South window, room lighting, story, floor marks and camera remain unchanged.
const TREE_SOURCE=preload("res://remake25/original_village_tree_source.gd")
const EXT_LAYER:=1<<16
const NEAR_PREFIX:="R7 east adjoining house "
const FAR_PREFIX:="R7 west neighbouring roof "
const NEAR_PIVOT:=Vector3(12.75,0.,3.0)
const FAR_PIVOT:=Vector3(8.8,0.,-.35)
const NEAR_AT:=Vector3(-2.05,.40,8.1)
const FAR_AT:=Vector3(4.7,.30,12.8)
var tree_enabled:=true
var exterior_sky_enabled:=true
var actual_report:Dictionary={}
var error_message:=""
func fail(msg:String)->bool:
 error_message=msg;push_error("R25 south exterior: "+msg);return false
func vec(v:Vector3)->Array:return [v.x,v.y,v.z]
func canon(s:String)->String:return s.to_lower().replace(" ","").replace("_","")
func box_receipt(b:AABB)->Array:return [vec(b.position),vec(b.end)]
func exact_clone(root:Node3D,src:MeshInstance3D,placement:Transform3D,label:String)->MeshInstance3D:
 var m:=MeshInstance3D.new();m.name=label
 m.mesh=src.mesh # exact shared native Resource; no copies or new textures
 m.material_override=src.material_override
 for i in src.mesh.get_surface_count():
  var mat:=src.get_surface_override_material(i)
  if mat:m.set_surface_override_material(i,mat)
 m.layers=EXT_LAYER;m.cast_shadow=src.cast_shadow
 root.add_child(m);m.global_transform=placement*src.global_transform
 return m
func moved_group(root:Node3D,source:Array[MeshInstance3D],pivot:Vector3,at:Vector3,label:String)->Dictionary:
 var r:=Basis(Vector3.UP,PI*.5)
 var placement:=Transform3D(r,at-r*pivot)
 var combined:AABB
 var all_names:Array=[]
 for i in source.size():
  var src:=source[i]
  var m:=exact_clone(root,src,placement,label+str(i))
  var bounds:=m.global_transform*m.get_aabb()
  combined=bounds if i==0 else combined.merge(bounds)
  all_names.append({"source":str(src.name),"instance":str(m.name),"same_mesh_resource":m.mesh==src.mesh,"bounds":box_receipt(bounds)})
 return {"name":label,"pivot":vec(pivot),"new_at":vec(at),"angle_deg":90.,"bounds":box_receipt(combined),"meshes":all_names}
func apply(game:Node3D)->bool:
 if not actual_report.is_empty():return fail("do not stack module")
 var house:=game.get("house") as Node3D
 var cam:=game.get("cam") as Camera3D
 if not house or not cam:return fail("missing native room/camera")
 var win:=house.find_child("polySurface16_M_MainParts_0",true,false) as MeshInstance3D
 if not win:return fail("missing exact source south glazing")
 var wb:=win.global_transform*win.get_aabb()
 if wb.get_center().distance_to(Vector3(1.14674,1.70754,3.43567))>.006:return fail("actual window bounds changed")
 if (cam.cull_mask&EXT_LAYER)==0:return fail("camera cannot see reserved exterior layer")
 for node in game.find_children("*","GeometryInstance3D",true,false):
  var instance:=node as GeometryInstance3D
  if instance and (instance.layers&EXT_LAYER)!=0:return fail("reserved exterior-only layer already occupied")
 var near:Array[MeshInstance3D]=[]
 var far:Array[MeshInstance3D]=[]
 for node in house.find_children("*","MeshInstance3D",true,false):
  var m:=node as MeshInstance3D
  if canon(str(m.name)).begins_with(canon(NEAR_PREFIX)):near.append(m)
  elif canon(str(m.name)).begins_with(canon(FAR_PREFIX)):far.append(m)
 if near.size()!=6 or far.size()!=6:return fail("expected two original six-mesh roof groups")
 var source_tree:Mesh
 var tree_bounds:AABB
 var tree_pose:Transform3D
 var tree_world_bounds:AABB
 if tree_enabled:
  # Do not call village_trees.build(): only one original distant-tree geometry,
  # original authored vertex-color material, no whole village, no 1600 instances.
  var builder= TREE_SOURCE.new()
  var rng:=builder.get("_rng") as RandomNumberGenerator
  rng.seed=23041207+2501
  builder.set("_dry",builder.call("_material"))
  source_tree=builder.call("_tree",4) as Mesh
  builder.free()
  if not source_tree:return fail("original single tree generation failed")
  tree_bounds=source_tree.get_aabb()
  if tree_bounds.size.y<2.3 or tree_bounds.size.y>7.0:return fail("original tree bounds not plausible")
  var sc:=Vector3(.82,.90,.82)
  tree_pose=Transform3D(Basis(Vector3.UP,.41).scaled(sc),Vector3(2.45,-tree_bounds.position.y*sc.y,6.8))
  tree_world_bounds=tree_pose*tree_bounds
  if tree_world_bounds.position.z<4.18:return fail("actual tree would approach the house too closely")
 # Existing lighting semantics are preserved for all already existing layers.
 # Clear only unused exterior bit from existing lights, so interior moon/floor
 # bounce cannot produce an artificial bright light patch on the far houses.
 var lights:Array=[]
 for node in game.find_children("*","Light3D",true,false):
  var light:=node as Light3D
  if not light:continue
  var old:=light.light_cull_mask;light.light_cull_mask=old&~EXT_LAYER
  lights.append({"light":str(light.name),"old_mask":old,"new_mask":light.light_cull_mask})
 var root:=Node3D.new();root.name="R25_ActualSouthVillageDepth";game.add_child(root)
 actual_report["near"]=moved_group(root,near,NEAR_PIVOT,NEAR_AT,"R25_NearRoof_")
 actual_report["far"]=moved_group(root,far,FAR_PIVOT,FAR_AT,"R25_FarRoof_")
 actual_report["window_bounds"]=box_receipt(wb)
 actual_report["old_light_masks_only_reserved_bit"]=lights
 if tree_enabled:
  var tree:=MeshInstance3D.new();tree.name="R25_OriginalLocustSingleDistant";tree.mesh=source_tree
  tree.layers=EXT_LAYER;root.add_child(tree)
  tree.global_transform=tree_pose
  var world_box:=tree_world_bounds
  var indices:=0
  var mesh_array:=source_tree as ArrayMesh
  for i in mesh_array.get_surface_count():
   indices+=mesh_array.surface_get_array_index_len(i)
  actual_report["tree"]={"source":"original Still Home village_trees.gd (_tree(4), no build())","count":1,"triangles":indices/3,"bounds":box_receipt(world_box),"actual_position":vec(tree.global_position),"no_collision_outside_unreachable_window":true}
 if exterior_sky_enabled:
  # Local broad cold outdoor diffuse proxy: new exterior alone receives this.
  # No camera-facing interior light, no exposure adjustment, no painted background.
  var sky:=DirectionalLight3D.new();sky.name="R25_OutsideOvercastMoonDiffuse"
  root.add_child(sky);sky.global_position=Vector3(2.5,7.0,12.0)
  sky.look_at(Vector3(-1.5,1.0,6.5),Vector3.UP)
  sky.light_cull_mask=EXT_LAYER;sky.light_color=Color(.57,.68,.86)
  sky.light_energy=.34;sky.light_specular=.05;sky.shadow_enabled=false
  actual_report["exterior_light"]={"only_layer":EXT_LAYER,"direction":vec(-sky.global_basis.z),"energy":sky.light_energy,"scope":"broad exterior sky diffuse; no room brightness/tone change"}
 actual_report["unchanged"]=["existing glass and frame","all existing room geometry/collision","R23c indoor lighting/light switch","R24 physical mark and actor","story/camera/global exposure"]
 return true
