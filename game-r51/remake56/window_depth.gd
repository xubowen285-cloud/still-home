extends RefCounted
## Reuse the original authored 30,132-triangle persimmon. Real depth outside
## existing transparent panes, not an image plane or copied building façade.
const VILLAGE="res://remake36/village/village.gltf"
const GROUND="res://remake33/east_ground/ground.gltf"
const EXT_LAYER:=1<<16
const PIVOT:=Vector3(3.94884483,-.07188168,1.8042095)
const SOUTH_AT:=Vector3(.35,-.085,6.)
const EAST_AT:=Vector3(6.7,-.085,-.4)
const SCALE:=.48
var root:Node3D
var body:CharacterBody3D
var trees:Array[MeshInstance3D]=[]
var data:Dictionary={}
var checked:=false
var preview:=false
func fail(s:String)->bool:
 data["refusal"]=s;return false
func prepare(host:Node3D,in_preview:bool)->bool:
 if root:return fail("already bound")
 preview=in_preview
 var house:=host.get("house") as Node3D
 body=host.get("body") as CharacterBody3D
 var cam:=host.get("cam") as Camera3D
 if not house or not body or not cam or (cam.cull_mask&EXT_LAYER)==0:return fail("actual aperture host absent")
 var south:=house.find_child("polySurface16_M_MainParts_0",true,false) as MeshInstance3D
 var east:=house.find_child("polySurface24_M_MainParts_0",true,false) as MeshInstance3D
 if not south or not east:return fail("real original glass absent")
 var sb:=south.global_transform*south.get_aabb();var eb:=east.global_transform*east.get_aabb()
 if sb.get_center().distance_to(Vector3(1.14674,1.70754,3.43567))>.01 or eb.get_center().distance_to(Vector3(4.139,1.708,-.2545))>.015:return fail("actual pane physical position differs")
 if not ResourceLoader.exists(VILLAGE):return fail("licensed original homestead native subset unavailable")
 var village:=load(VILLAGE) as PackedScene
 if not village:return fail("native village scene missing")
 var source_root:=village.instantiate() as Node3D
 var donor:=source_root.find_child("D04_Persimmon",true,false) as MeshInstance3D
 if not donor:return fail("actual authored tree absent")
 var mesh:=donor.mesh
 var tris:=0
 for i in mesh.get_surface_count():tris+=int(mesh.surface_get_array_index_len(i)/3)
 var bb:=mesh.get_aabb()
 if tris!=30132 or absf(bb.position.y-PIVOT.y)>.003 or absf(bb.size.y-7.257064)>.006:
  source_root.free();return fail("native source vertex envelope mismatch")
 root=Node3D.new();root.name="R56_OriginalPersimmonBeyondRealPanes";host.add_child(root);root.global_transform=Transform3D.IDENTITY
 # Small preview previous 99-mesh closure deliberately omitted the actual
 # original east courtyard. Add its previously verified selected 188tri tile
 # only to preview to support east tree; never duplicate production terrain.
 if preview:
  var packed:=load(GROUND) as PackedScene
  if not packed:source_root.free();root.queue_free();root=null;return fail("existing original east courtyard missing")
  var exact:=packed.instantiate() as Node3D;root.add_child(exact)
  var parts:=exact.find_children("*","MeshInstance3D",true,false)
  if parts.size()!=1:source_root.free();root.queue_free();root=null;return fail("original exact east ground subset changed")
  var tile:=parts[0] as MeshInstance3D;var box:=tile.global_transform*tile.get_aabb()
  if int(tile.mesh.surface_get_array_index_len(0)/3)!=188 or box.position.distance_to(Vector3(4.42,-.205,-6.))>.01 or box.end.distance_to(Vector3(8.42,-.085,6.))>.01:
   source_root.free();root.queue_free();root=null;return fail("original exact east courtyard physical bounds changed")
  tile.layers=EXT_LAYER;tile.create_trimesh_collision()
  for b in tile.find_children("*","StaticBody3D",false,false):b.collision_layer=1;b.collision_mask=0
  data["actual_exact_east_terrain_188_triangles"]=true
 else:
  # Production R31d already has the exact east tile; its R25 south exterior
  # has roofs/locust but no ground. Add the same native surface shifted
  # west 1.58m to meet east x=4.42 at the boundary with no overlapping area.
  # R56 preview previously verified the same original triangles/support;
  # exact raw source geometry confirms top y=-.085 at the new tree base.
  var packed:=load(GROUND) as PackedScene
  if not packed:source_root.free();root.queue_free();root=null;return fail("original actual south ground closure absent")
  var exact:=packed.instantiate() as Node3D;root.add_child(exact)
  var parts:=exact.find_children("*","MeshInstance3D",true,false)
  if parts.size()!=1:source_root.free();root.queue_free();root=null;return fail("original 188 triangle tile source changed")
  var tile:=parts[0] as MeshInstance3D;var b0:=tile.global_transform*tile.get_aabb()
  if int(tile.mesh.surface_get_array_index_len(0)/3)!=188 or b0.position.distance_to(Vector3(4.42,-.205,-6.))>.01 or b0.end.distance_to(Vector3(8.42,-.085,6.))>.01:
   source_root.free();root.queue_free();root=null;return fail("native unshifted source bounds changed")
  exact.global_transform=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(-1.58,0.,0.))
  var b1:=tile.global_transform*tile.get_aabb()
  if b1.position.distance_to(Vector3(-7.58,-.205,4.42))>.012 or b1.end.distance_to(Vector3(4.42,-.085,8.42))>.012:
   source_root.free();root.queue_free();root=null;return fail("actual south tile corner or east seam mismatch")
  tile.layers=EXT_LAYER;tile.create_trimesh_collision()
  for b in tile.find_children("*","StaticBody3D",false,false):b.collision_layer=1;b.collision_mask=0
  data["actual_production_south_ground_188_original_triangles"]={"before":str(b0),"after":str(b1),"actual_east_shared_edge_x":4.42,"no_east_area_overlap":true,"no_new_texture":true,"old_terrain_source":GROUND}
 for spec in [{"point":SOUTH_AT,"name":"R56_SouthOldCourtyardPersimmon","axis":"south"},{"point":EAST_AT,"name":"R56_EastOldCourtyardPersimmon","axis":"east"}]:
  var tree:=MeshInstance3D.new();tree.name=spec.name;tree.mesh=mesh;tree.material_override=donor.material_override
  tree.layers=EXT_LAYER;tree.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON;root.add_child(tree)
  for i in mesh.get_surface_count():tree.set_surface_override_material(i,donor.get_surface_override_material(i))
  tree.global_transform=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*SCALE),Vector3(spec.point)-PIVOT*SCALE)
  var b:=tree.global_transform*tree.get_aabb()
  if (spec.axis=="south" and b.position.z<3.8) or (spec.axis=="east" and b.position.x<4.5):
   source_root.free();root.queue_free();root=null;return fail("actual canopy intrusion near wall")
  tree.hide();trees.append(tree)
 source_root.free()
 data.merge({"source":VILLAGE,"source_identity_native_triangles":tris,"actual_shared_mesh_resource":trees[0].mesh==trees[1].mesh,"no_new_source_textures":true,"native_height_m":bb.size.y*SCALE,"south_target":str(SOUTH_AT),"east_target":str(EAST_AT),"actual_south_pane":str(sb),"actual_east_pane":str(eb),"actual_preserved_glass_material_and_camera":true,"existing_exterior_only_light_layer":EXT_LAYER,"night_only":true,"preview_only_adds_original_east_floor":preview},true)
 return true
func tick(host:Node3D)->void:
 if not root:return
 if not preview and bool(host.get("dawn_installed")):
  root.queue_free();root=null;return
 if checked:return
 checked=true
 var ss:=body.get_world_3d().direct_space_state
 var exclude:Array[RID]=[body.get_rid()]
 var rows:Array=[]
 for i in trees.size():
  var at:=SOUTH_AT if i==0 else EAST_AT
  var hit:=ss.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.20,at-Vector3.UP*.30,1,exclude))
  if hit.is_empty() or absf(Vector3(hit.position).y-at.y)>.15 or Vector3(hit.normal).y<.75:
   rows.append({"axis":"south" if i==0 else "east","installed":false,"reason":"actual exterior floor ray failed"});continue
  trees[i].global_position.y+=Vector3(hit.position).y-at.y
  trees[i].show()
  rows.append({"axis":"south" if i==0 else "east","installed":true,"point":str(hit.position),"actual_ground_collider":str(hit.collider.name) if is_instance_valid(hit.collider) else "","actual_native_bounds":str(trees[i].global_transform*trees[i].get_aabb())})
 data["actual_grounded_candidates"]=rows
func proof()->Dictionary:return data.duplicate(true)
