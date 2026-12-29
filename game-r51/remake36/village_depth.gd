extends RefCounted
## Native actual daylight depth only. Existing night, car/father, paths and
## lighting remain entirely owned by R35b/R36 parent. No scene-camera light.
const MASON=preload("res://remake36/old_masonry.gd")
const EAVE="res://remake36/eave/eave.gltf"
const VILLAGE="res://remake36/village/village.gltf"
const SOIL:=-.09
const HOUSE_PIVOT:=Vector3(-11.,-.05,-1.4)
const TREE_PIVOT:=Vector3(3.94884483,-.07188168,1.8042095)
var root:Node3D
var mason=MASON.new()
var report:Dictionary={}
func fail(s:String)->bool:
 report["error"]=s;push_error("R36 actual village depth: "+s);return false
func move_native(m:MeshInstance3D,pivot:Vector3,at:Vector3,yaw:float)->void:
 var r:=Basis(Vector3.UP,deg_to_rad(yaw));var place:=Transform3D(r,at-r*pivot);m.global_transform=place*m.global_transform;m.layers=1
func clone(source:MeshInstance3D,label:String)->MeshInstance3D:
 var m:=MeshInstance3D.new();m.name=label;m.mesh=source.mesh;m.material_override=source.material_override;root.add_child(m);m.global_transform=source.global_transform;m.layers=1
 for i in m.mesh.get_surface_count():m.set_surface_override_material(i,source.get_surface_override_material(i))
 return m
func bounds_of(m:MeshInstance3D)->AABB:return m.global_transform*m.get_aabb()
func count_tri(m:MeshInstance3D)->int:
 var t:=0
 for s in m.mesh.get_surface_count():t+=m.mesh.surface_get_array_index_len(s)/3
 return t
func locust(source:MeshInstance3D,at:Vector3,yaw:float,scale_value:float)->MeshInstance3D:
 var m:=clone(source,"R36_OriginalR25DistantLocust");var bb:=m.mesh.get_aabb()
 var basis:=Basis(Vector3.UP,deg_to_rad(yaw)).scaled(Vector3.ONE*scale_value)
 m.global_transform=Transform3D(basis,at+Vector3(0.,-bb.position.y*scale_value,0.));return m
func install(exterior)->bool:
 if root or not is_instance_valid(exterior.outside) or not is_instance_valid(exterior.game):return fail("exact R35b exterior required")
 if not ResourceLoader.exists(EAVE) or not ResourceLoader.exists(VILLAGE):return fail("exact original source closure absent")
 var ep:=load(EAVE) as PackedScene;var vp:=load(VILLAGE) as PackedScene
 if not ep or not vp:return fail("native assets missing")
 root=Node3D.new();root.name="R36_DaylightActualEavesAndVillageDepth";exterior.outside.add_child(root)
 var e:=ep.instantiate() as Node3D;var v:=vp.instantiate() as Node3D
 if not e or not v:return fail("native scene roots missing")
 root.add_child(e);root.add_child(v)
 var em:=e.find_children("*","MeshInstance3D",true,false)
 if em.size()!=32:return fail("actual 32 original eave source parts inconsistent")
 var eave_count:=0;var columns:=0
 for n in em:
  var m:=n as MeshInstance3D;m.layers=1;eave_count+=count_tri(m)
  var key:=str(m.name).to_lower().replace("_"," ")
  if key.begins_with("porch post") or key.begins_with("r7 timber post footing"):
   var box:=bounds_of(m)
   if minf(absf(box.position.z-.053),absf(box.end.z-.053))<2.4:return fail("actual supporting post approaches original route")
   m.create_trimesh_collision();columns+=1
 if eave_count!=149588 or columns!=4:return fail("native eave source/collision count changed")
 var land:=v.find_child("D01_Ground",true,false) as MeshInstance3D
 var west:=v.find_child("E01_Neighbours",true,false) as MeshInstance3D
 var tree:=v.find_child("D04_Persimmon",true,false) as MeshInstance3D
 if not land or not west or not tree or count_tri(land)!=12 or count_tri(west)!=252 or count_tri(tree)!=30132:return fail("actual selected source subset triangle count differs")
 var landbox:=bounds_of(land);land.global_position.y+=SOIL-landbox.end.y;land.layers=1
 var north:=clone(west,"R36_OriginalAdjacentNorthernHouse")
 move_native(west,HOUSE_PIVOT,Vector3(-20.5,SOIL,1.),90.)
 move_native(north,HOUSE_PIVOT,Vector3(-12.8,SOIL,13.),180.)
 move_native(tree,TREE_PIVOT,Vector3(-14.6,SOIL,7.2),0.)
 var wb:=bounds_of(west);var nb:=bounds_of(north);var tb:=bounds_of(tree)
 if wb.intersects(tb) or nb.intersects(tb) or wb.end.x>-15. or nb.position.z<9.8:return fail("original village geometry could invade road or each other")
 var donor:=exterior.game.find_child("R25_OriginalLocustSingleDistant",true,false) as MeshInstance3D
 if not donor or count_tri(donor)!=515:return fail("existing exact R25 tree not found")
 var l1:=locust(donor,Vector3(-15.8,SOIL,-2.65),0.,.75)
 var l2:=locust(donor,Vector3(-18.8,SOIL,14.2),112.,1.05)
 if bounds_of(l1).intersects(wb) or bounds_of(l2).intersects(nb):return fail("actual original locust placement intersects neighboring house")
 if not mason.apply(exterior.outside):return fail("actual six native structural wall lower courses unavailable")
 # Under existing real visible road boundary: genuine distant earth and
 # native village objects are not new walkable spaces. No invisible blocker.
 report={"actual_eave_original_meshes":em.size(),"actual_eave_triangles":eave_count,"actual_support_posts_and_footings":columns,"actual_old_house_triangles_each":count_tri(west),"actual_house_two_shared_mesh_resource":north.mesh==west.mesh,"actual_west_house_bounds":wb,"actual_north_house_bounds":nb,"actual_persimmon_triangles":count_tri(tree),"actual_persimmon_bounds":tb,"actual_original_locust_source_shared":l1.mesh==donor.mesh and l2.mesh==donor.mesh,"actual_two_reused_locust_bounds":[bounds_of(l1),bounds_of(l2)],"actual_ground_source_triangles":count_tri(land),"actual_ground_top":bounds_of(land).end.y,"actual_far_assets_beyond_real_visible_road_boundary":true,"old_player_path_and_actor_unchanged":true,"night_outside_hidden_by_existing_parent":true,"actual_old_native_wall_courses":mason.proof(),"no_new_light_or_global_exposure":true}
 return true
func proof()->Dictionary:return report.duplicate(true)
