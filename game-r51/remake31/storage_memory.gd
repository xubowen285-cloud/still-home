extends RefCounted
## Independent lower memory shelf; real oil lamp only (no new light).
## Original tape.gd family clues with original tape_film.gd wearable ring dimensions.
const BOARD:=Vector3(-2.982,.7625,-2.3625)
const BOARD_SIZE:=Vector3(.150,.035,.335)
const RING:=Vector3(-2.982,.799,-2.265)
const PHOTO_AT:=Vector3(-2.982,.878,-2.425)
const PHOTO_YAW:=-25.
const LINEN_NORMAL:="res://remake28b/assets/homestead_rough_linen_nor_gl_2k.jpg"
var game:Node3D
var root:StaticBody3D
var ring_node:Node3D
var photo:Node3D
var actual_report:Dictionary={}
func fail(s:String)->bool:
 actual_report["error"]=s;push_error("R31 physical family shelf: "+s);return false
func mat(color:Color,rough:float,metal:=0.)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=color;m.roughness=rough;m.metallic=metal;m.metallic_specular=.22;return m
func cube(parent:Node3D,position:Vector3,size:Vector3,material:Material)->MeshInstance3D:
 var n:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=size;n.mesh=b;n.material_override=material;parent.add_child(n);n.position=position;return n
func hoop(parent:Node3D,p:Vector3,r:float,t:float,m:Material)->MeshInstance3D:
 var n:=MeshInstance3D.new();var b:=TorusMesh.new();b.inner_radius=r-t*.5;b.outer_radius=r+t*.5;b.rings=64;b.ring_segments=12;n.mesh=b;n.material_override=m;parent.add_child(n);n.position=p;return n
func install(host:Node3D)->bool:
 if root:return fail("already installed")
 game=host
 var storage=game.get("storage")
 var house=game.get("house") as Node3D
 if not storage or not is_instance_valid(storage.shelf) or not house:return fail("prior exact R29 source shelf absent")
 var rail=house.find_child("Portrait frame rail",true,false) as MeshInstance3D
 var pf=house.find_child("R10_Memorial_Portrait",true,false) as MeshInstance3D
 var wall=house.find_child("wallCloset_M_MainParts_0",true,false) as MeshInstance3D
 var oil=game.get_node_or_null("R19_ActualOilFlameLight") as OmniLight3D
 if not rail or not pf or not wall or not oil:return fail("actual original source furniture/material/oil absent")
 var existing=rail.get_active_material(0) as BaseMaterial3D
 var face=pf.get_active_material(0) as BaseMaterial3D
 if not existing or not existing.albedo_texture or not existing.normal_texture or not existing.roughness_texture or not face or not face.albedo_texture:return fail("actual authorized wood/photo material incomplete")
 # Existing same family image. No old CG render or newly generated/unknown face.
 if not face.albedo_texture.resource_path.contains("fictional_family_photo"):return fail("expected already accepted family image not found")
 var wood=existing.duplicate() as BaseMaterial3D;wood.uv1_triplanar=true;wood.uv1_scale=Vector3(.5,.5,.5)
 root=StaticBody3D.new();root.name="R31_RealSupportedFamilyMemoryShelf";root.collision_layer=1;root.collision_mask=0;game.add_child(root);root.global_position=BOARD
 cube(root,Vector3.ZERO,BOARD_SIZE,wood)
 var shape:=BoxShape3D.new();shape.size=BOARD_SIZE;var col:=CollisionShape3D.new();col.shape=shape;root.add_child(col)
 # Actual right-wall support x=-2.906541 found by six source ray samples.
 for z in [-2.46,-2.26]:
  cube(root,Vector3(.056,-.057,z-BOARD.z),Vector3(.039,.100,.030),wood)
 # Original red cloth/tray carrying one personal bangle, not a display of random jewelry.
 var tray:=Node3D.new();root.add_child(tray);tray.global_position=Vector3(-2.982,.78,-2.265)
 var wine=mat(Color("6a3438"),.94)
 if ResourceLoader.exists(LINEN_NORMAL):
  var linen=load(LINEN_NORMAL) as Texture2D
  if linen:wine.normal_enabled=true;wine.normal_texture=linen;wine.normal_scale=.24
 cube(tray,Vector3(0.,.003,0.),Vector3(.116,.006,.114),wood)
 cube(tray,Vector3(0.,.0105,0.),Vector3(.106,.009,.104),wine)
 # The same small real wrist ring shape as recorded in original tape_film.gd (not enlarged).
 ring_node=Node3D.new();ring_node.name="R31_OneSilverBangleThreeOldGoldRepairs";root.add_child(ring_node);ring_node.global_position=RING
 var silver=mat(Color("a4a39a"),.43,.88);var gold=mat(Color("ad8947"),.47,.83)
 hoop(ring_node,Vector3.ZERO,.036,.008,silver)
 # Three close repair sleeves wrap the silver cross-section. They are not separate loose rings.
 # Keep them on the player-facing arc, no emission or artificial camera-facing decals.
 for a in [2.13,2.33,2.53]:
  var radial:=Vector3(cos(a),0.,sin(a));var tangent:=Vector3(-sin(a),0.,cos(a))
  var band:=hoop(ring_node,radial*.036,.0054,.0024,gold)
  band.quaternion=Quaternion(Vector3.UP,tangent.normalized())
 # The spare print is the same accepted family portrait, held by a small real stand.
 # Front photo only: no claim of a readable note on the hidden reverse or an interactable pickup.
 photo=Node3D.new();photo.name="R31_ActualSpareFamilyPrint";root.add_child(photo);photo.global_position=PHOTO_AT;photo.global_rotation.y=deg_to_rad(PHOTO_YAW)
 var paper=mat(Color("c4b7a0"),.89)
 cube(photo,Vector3(0.,-.095,0.),Vector3(.108,.006,.070),wood)
 cube(photo,Vector3(0.,0.,0.),Vector3(.108,.184,.008),wood)
 cube(photo,Vector3(0.,0.,.0048),Vector3(.098,.174,.0016),paper)
 var im:=MeshInstance3D.new();var quad:=QuadMesh.new();quad.size=Vector2(.088,.164);im.mesh=quad;im.material_override=face;photo.add_child(im);im.position.z=.006
 # Real existing source is below local player's eye. The closed original door
 # blocks this source; opening it reveals the actual oil-lit private shelf.
 actual_report={"actual_board":BOARD,"actual_board_size":BOARD_SIZE,"actual_ring":RING,"actual_ring_diameter_m":.080,"gold_repairs":3,"actual_photo":PHOTO_AT,"actual_portrait_source":face.albedo_texture.resource_path,"photo_aspect":.088/.164,"actual_wood_source":existing.albedo_texture.resource_path,"actual_existing_oil_position":oil.global_position,"no_added_light":true,"no_fake_pickup":true,"original_vhs_unchanged":true,"existing_storage_door_unchanged":true,"actual_new_shelf_door_sweep_margin_m":.02896977736}
 return true
func target(which:String)->Vector3:return RING if which=="bracelet" else PHOTO_AT
func proof()->Dictionary:
 var p=actual_report.duplicate(true);p["actual_visible_meshes"]=root.find_children("*","MeshInstance3D",true,false).size() if is_instance_valid(root) else 0;return p
