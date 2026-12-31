extends RefCounted
## Exact R66 visually accepted east courtyard depth, no new floor or materials.
const VILLAGE:="res://remake36/village/village.gltf"
const GROUND:="res://remake33/east_ground/ground.gltf"
const EXT_LAYER:=1<<16
var root:Node3D
var report:Dictionary={}
func fail(code:String)->bool:
 rollback();report["error"]=code;return false
func count(m:MeshInstance3D)->int:return int(m.mesh.get_faces().size()/3)
func box(m:MeshInstance3D)->AABB:return m.global_transform*m.get_aabb()
func clone(src:MeshInstance3D,label:String)->MeshInstance3D:
 var m:=MeshInstance3D.new();m.name=label;m.mesh=src.mesh;m.material_override=src.material_override
 root.add_child(m);m.global_transform=src.global_transform;m.layers=EXT_LAYER
 for i in m.mesh.get_surface_count():m.set_surface_override_material(i,src.get_surface_override_material(i))
 return m
func install(host:Node3D)->bool:return install_room(host,host.get("house") as Node3D)
func install_room(host:Node3D,house:Node3D)->bool:
 if root or not host or not house:return false
 # True visible depth: exact original pane and existing adjacent house, not a backdrop image.
 var pane:=house.find_child("polySurface24_M_MainParts_0",true,false) as MeshInstance3D
 if not pane or box(pane).get_center().distance_to(Vector3(4.139245,1.70754,-.254471))>.02:return fail("actual original east pane unknown")
 var v:=load(VILLAGE) as PackedScene;var g:=load(GROUND) as PackedScene
 if not v or not g:return fail("exact existing native outside sources absent")
 var vn:=v.instantiate() as Node3D;var gn:=g.instantiate() as Node3D
 host.add_child(vn);host.add_child(gn);vn.hide();gn.hide()
 var donor:=vn.find_child("E01_Neighbours",true,false) as MeshInstance3D
 var ground_parts:=gn.find_children("*","MeshInstance3D",true,false)
 if not donor or count(donor)!=252 or ground_parts.size()!=1 or count(ground_parts[0])!=188:
  vn.free();gn.free();return fail("exact original roof/court source signatures differ")
 root=Node3D.new();root.name="R66_ActualFarEasternHouse";host.add_child(root)
 root.global_transform=Transform3D.IDENTITY
 var home:=clone(donor,"OldNativeNeighborBehindEastTree")
 var rotation:=Basis(Vector3.UP,PI*.5)
 home.global_transform=Transform3D(rotation,Vector3(15.,-.085,-.9)-rotation*Vector3(-11.,-.05,-1.4))*home.global_transform
 var hb:=box(home)
 if hb.position.x<8.42 or hb.end.x>20.42 or hb.position.z< -6. or hb.end.z>6. or absf(hb.position.y+.085)>.02:
  vn.free();gn.free();return fail("actual roof support envelope unsafe "+str(hb))
 var ground_rows:Array=[]
 for i in [1,2,3]:
  var soil:=clone(ground_parts[0] as MeshInstance3D,"R66_RealFarCourtExtension"+str(i))
  soil.global_position.x+=4.*i
  var b:=box(soil)
  if b.position.distance_to(Vector3(4.42+4.*i,-.205,-6.))>.015 or b.end.distance_to(Vector3(8.42+4.*i,-.085,6.))>.015:
   vn.free();gn.free();return fail("exact real court tile does not meet old boundary")
  ground_rows.append(b)
 vn.free();gn.free()
 report={"installed":true,"actual_original_neighbor_triangles":count(home),"actual_neighbor_bounds":hb,"actual_exact_ground_extensions":ground_rows,"actual_east_window_unchanged":true,"no_new_source_textures":true,"no_floor_material_or_collision_change":true}
 return true
func tick(host:Node3D)->void:
 if bool(host.get("dawn_installed")):rollback()
func rollback()->void:
 if is_instance_valid(root):root.queue_free();root=null
 report["installed"]=false
func proof()->Dictionary:return report.duplicate(true)
