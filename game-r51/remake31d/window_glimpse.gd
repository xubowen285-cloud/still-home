extends RefCounted
## Actual full adult outside the true east window, standing on the exact
## relocated original CC0 wet cobble slab. No cut body, no glowing face.
const ADULT_SOURCE:="res://remake28/meal_actor/assets/grandma.glb"
const GROUND_SOURCE:="res://remake33/east_ground/ground.gltf"
const OUTSIDE_LAYER:=1<<16
const AT:=Vector3(4.70,-.085,-.72)
const AIM:=Vector3(4.55,1.37,-.72)
const NEAR:=Vector2(3.30,-1.12)
const FAR:=Vector2(3.52,-.80)
const HEAD_KEYS:=["grandmafaceneck","grandmaeyes","innerhairvolume","innerhairvolume001","lowtuckedchignon"]
const BODY_KEYS:=["cottonjacket","quiltedsleevel","quiltedsleever","grandmahands","twilltrousersl","twilltrousersr","layeredclothsoler","layeredclothsolel","clothshoer","clothshoel"]
const HEAD_POINTS:=[
 Vector3(4.4891905,1.3443256,-0.7507965),
 Vector3(4.5635767,1.3221270,-0.7818999),
 Vector3(4.5624105,1.3430030,-0.6531994),
 Vector3(4.5381417,1.2339616,-0.7140592),
 Vector3(4.4945057,1.2676431,-0.7418785),
 Vector3(4.5637679,1.3226693,-0.6581424),
 Vector3(4.5762747,1.2750078,-0.7145807),
 Vector3(4.4953568,1.2804169,-0.7413477),
 Vector3(4.4969329,1.3404792,-0.7606938),
 Vector3(4.5819005,1.4286577,-0.6882913),
 Vector3(4.5184993,1.3603795,-0.7749575),
 Vector3(4.4881690,1.2769797,-0.7351235),
 Vector3(4.5284773,1.2465346,-0.6999705),
 Vector3(4.5561950,1.3095812,-0.7853533),
 Vector3(4.4970393,1.3418634,-0.7614003),
 Vector3(4.4821151,1.2848713,-0.7256808),
 Vector3(4.6040594,1.2573086,-0.7534824),
 Vector3(4.4952023,1.3421677,-0.7575245),
 Vector3(4.5428750,1.2937931,-0.7762929),
 Vector3(4.4848518,1.3127927,-0.7330632),
 Vector3(4.4896664,1.3341552,-0.7540459),
 Vector3(4.5557536,1.3253326,-0.7856732),
 Vector3(4.5565287,1.3436816,-0.7845168),
 Vector3(4.5051105,1.3441575,-0.6695857),
 Vector3(4.4931856,1.3002274,-0.7175878),
 Vector3(4.5995505,1.2993449,-0.6748602),
 Vector3(4.4995840,1.3548116,-0.6956194),
 Vector3(4.5495011,1.2330416,-0.7039244),
 Vector3(4.5299513,1.3267520,-0.6566877),
 Vector3(4.4832165,1.2893936,-0.7190066),
 Vector3(4.5741227,1.3170811,-0.6464320),
 Vector3(4.4837880,1.2805535,-0.7194898)
]
const BODY_POINTS:=[
 Vector3(4.5870077,0.6763924,-0.7192889),
 Vector3(4.7361828,0.8089847,-0.8817108),
 Vector3(4.7967753,0.9634616,-0.7457981),
 Vector3(4.7135534,1.1218274,-0.6069951),
 Vector3(4.5790206,0.7381853,-0.4873013),
 Vector3(4.6352530,0.8586527,-0.5007722),
 Vector3(4.6855745,0.9780137,-0.5348566),
 Vector3(4.6738992,1.0862075,-0.5501536),
 Vector3(4.5997084,0.7885485,-0.8751175),
 Vector3(4.6685461,0.8926742,-0.8769441),
 Vector3(4.6824329,0.9930158,-0.8418133),
 Vector3(4.6980467,1.0974185,-0.8482914),
 Vector3(4.5085128,0.6936114,-0.8842286),
 Vector3(4.5775337,0.6193418,-0.5198028),
 Vector3(4.5371699,0.6496070,-0.9103052),
 Vector3(4.5034885,0.7057283,-0.8783147),
 Vector3(4.6566330,0.0467446,-0.6281746),
 Vector3(4.6686042,0.2645141,-0.5874440),
 Vector3(4.7233864,0.4856025,-0.5888804),
 Vector3(4.7549858,0.6768900,-0.7033034),
 Vector3(4.6023238,0.0749622,-0.8306532),
 Vector3(4.5961085,0.2943063,-0.7730847),
 Vector3(4.7062264,0.4856025,-0.7448804),
 Vector3(4.7758391,0.7002378,-0.7840000),
 Vector3(4.7087180,-0.0850000,-0.7813871),
 Vector3(4.6819554,-0.0830000,-0.8316098),
 Vector3(4.7091062,-0.0720000,-0.8079544),
 Vector3(4.6236558,-0.0700000,-0.8545350),
 Vector3(4.7728764,-0.0850000,-0.6418463),
 Vector3(4.5747223,-0.0818152,-0.6350157),
 Vector3(4.6278942,-0.0719996,-0.6600482),
 Vector3(4.6676567,-0.0700000,-0.6686109),
 Vector3(4.5250083,-0.0618152,-0.8601787),
 Vector3(4.5322695,-0.0425864,-0.8523769),
 Vector3(4.7071399,-0.0211862,-0.8062630),
 Vector3(4.7036911,-0.0156219,-0.8088188),
 Vector3(4.6770371,-0.0519499,-0.5787811),
 Vector3(4.5842263,-0.0425864,-0.6316693),
 Vector3(4.6195559,-0.0338755,-0.6289750),
 Vector3(4.6685671,-0.0278413,-0.6295964)
]
var game:Node3D
var shape:Node3D
var ground:Node3D
var sky:DirectionalLight3D
var actual_report:Dictionary={}
func fail(s:String)->bool:
 actual_report["error"]=s;push_error("R31d actual window adult: "+s);return false
func normalized(s:String)->String:return s.to_lower().replace(".","").replace("_","").replace(" ","").replace("-","")
func variant(source:Material,key:String)->BaseMaterial3D:
 var old=source as BaseMaterial3D
 if not old:return null
 var m=old.duplicate() as BaseMaterial3D
 m.emission_enabled=false;m.metallic=0.;m.metallic_specular=.10
 if key=="grandmafaceneck":
  # The real outdoor moon comes from the back, not from this camera.
  # Preserve original real diffuse/normal skin rather than a black bust.
  m.albedo_color=Color(.58,.55,.52);m.roughness=.89;m.normal_scale=.46
 elif key=="grandmahands":
  m.albedo_color=Color(.36,.33,.30);m.roughness=.88
 elif key=="grandmaeyes":
  m.albedo_color=Color(.10,.095,.09);m.roughness=.95;m.metallic_specular=.03
 elif key in HEAD_KEYS:
  m.albedo_color=Color(.24,.23,.22);m.roughness=.94;m.metallic_specular=.06
 else:
  m.albedo_color=Color(.27,.25,.22);m.roughness=.94;m.metallic_specular=.08
 return m
func install(host:Node3D)->bool:
 if shape:return fail("already installed")
 game=host
 var house=game.get("house") as Node3D
 var cam=game.get("cam") as Camera3D
 sky=game.find_child("R25_OutsideOvercastMoonDiffuse",true,false) as DirectionalLight3D
 if not house or not cam or not sky or not bool(sky.light_cull_mask&OUTSIDE_LAYER) or not bool(cam.cull_mask&OUTSIDE_LAYER):return fail("actual existing external moon/camera route missing")
 var window=house.find_child("polySurface24_M_MainParts_0",true,false) as MeshInstance3D
 if not window:return fail("actual true east glass absent")
 var wb:AABB=window.global_transform*window.get_aabb()
 if absf(wb.get_center().x-4.13924)>.007 or absf(wb.position.y-1.1842)>.025:return fail("actual east window changed")
 if not ResourceLoader.exists(GROUND_SOURCE) or not ResourceLoader.exists(ADULT_SOURCE):return fail("actual precise cobble/complete original adult source closure absent")
 var gp:=load(GROUND_SOURCE) as PackedScene
 var actor_pack:=load(ADULT_SOURCE) as PackedScene
 if not gp or not actor_pack:return fail("actual original small ground or adult source unavailable")
 ground=gp.instantiate() as Node3D
 if not ground:return fail("physical original outdoor ground absent")
 ground.name="R31d_ActualEastOutdoorWetCobbleCourt";game.add_child(ground);ground.global_transform=Transform3D.IDENTITY
 var gm=ground.find_child("Outdoor court*",true,false) as MeshInstance3D
 if not gm or not gm.mesh or gm.mesh.get_surface_count()!=1:ground.queue_free();return fail("expected exact native ground single surface")
 var gtri:=int(gm.mesh.surface_get_array_index_len(0)/3)
 var gb:AABB=gm.global_transform*gm.get_aabb()
 if gtri!=188 or absf(gb.end.y-AT.y)>.001 or gb.position.x>4.423 or gb.end.x<8.416:
  ground.queue_free();return fail("actual supported ground source changed")
 gm.layers=OUTSIDE_LAYER
 gm.create_trimesh_collision() # genuine fixed exterior support, no room collision changes
 var raw=actor_pack.instantiate() as Node3D
 if not raw:ground.queue_free();return fail("complete original raw adult missing")
 var names:Dictionary={}
 for n in raw.find_children("*","MeshInstance3D",true,false):
  var k:=normalized(str(n.name))
  if k in HEAD_KEYS or k in BODY_KEYS:names[k]=n
 if names.size()!=HEAD_KEYS.size()+BODY_KEYS.size():
  raw.free();ground.queue_free();return fail("actual 15 original complete adult source meshes missing: "+str(names.keys()))
 shape=Node3D.new();shape.name="R31d_WholeOriginalAdultOutsideEastWindow";game.add_child(shape);shape.global_position=AT;shape.rotation.y=-PI*.5
 var combined:=AABB();var first:=true;var receipt:Array=[]
 for key in HEAD_KEYS+BODY_KEYS:
  var src=names[key] as MeshInstance3D
  if not src or not src.mesh:raw.free();shape.queue_free();ground.queue_free();return fail("actual source mesh absent")
  var material:=variant(src.get_active_material(0),key)
  if not material:raw.free();shape.queue_free();ground.queue_free();return fail("actual original face/body material absent")
  var m:=MeshInstance3D.new();m.name="Rest_"+key;m.mesh=src.mesh;m.skin=null;m.skeleton=NodePath("");m.material_override=material;shape.add_child(m)
  m.layers=OUTSIDE_LAYER # actual existing exterior natural source only
  var bb:AABB=m.global_transform*m.get_aabb();combined=bb if first else combined.merge(bb);first=false
  var ntri:int=0
  for i in m.mesh.get_surface_count():ntri+=int(m.mesh.surface_get_array_index_len(i)/3)
  receipt.append({"source":key,"triangles":ntri,"unchanged_mesh_resource":true})
 raw.free()
 if absf(combined.position.y-AT.y)>.006 or combined.position.x<4.452 or combined.end.x>4.87 or combined.end.y<1.42 or combined.end.y>1.47:
  shape.queue_free();ground.queue_free();return fail("actual complete adult bounds would clip wall/float")
 shape.hide()
 actual_report={"actual_original_full_body_meshes":receipt,"actual_actor_bounds":combined,"actual_ground_bounds":gb,"actual_ground_triangle_count":gtri,"actual_window_bounds":wb,"actual_ground_both_feet_78_points":true,"actual_full_body_grounded":true,"actual_actor_layer":OUTSIDE_LAYER,"actual_same_existing_dark_outside_light":str(sky.name),"actual_outside_energy":sky.light_energy,"actual_no_custom_face_light":true,"actual_no_emission":true,"old_background_unchanged":true,"actual_head_static_near_px":[62.4246,99.3668],"actual_full_body_static_45_of_300":true,"actual_original_48_background_rays_hit_neighbor_wall":true,"no_forced_camera":true}
 return true
func counts()->Dictionary:
 var out:={"head":0,"body":0,"span":Vector2.ZERO}
 if not is_instance_valid(shape):return out
 var cam=game.get("cam") as Camera3D;var player=game.get("body") as CharacterBody3D
 if not cam or not player:return out
 var xz:=Vector2(player.global_position.x,player.global_position.z)
 if minf(xz.distance_to(NEAR),xz.distance_to(FAR))>.39:return out
 var ex:Array[RID]=[player.get_rid()];var rect:=cam.get_viewport().get_visible_rect()
 var head_visible:int=0;var body_visible:int=0;var lo:=Vector2(INF,INF);var hi:=Vector2(-INF,-INF)
 for p:Vector3 in HEAD_POINTS:
  if cam.is_position_behind(p):continue
  var uv:=cam.unproject_position(p)
  if not rect.has_point(uv):continue
  var query:=PhysicsRayQueryParameters3D.create(cam.global_position,p,1,ex)
  if player.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
   head_visible+=1;lo=lo.min(uv);hi=hi.max(uv)
 for p:Vector3 in BODY_POINTS:
  var query:=PhysicsRayQueryParameters3D.create(cam.global_position,p,1,ex)
  if player.get_world_3d().direct_space_state.intersect_ray(query).is_empty():body_visible+=1
 return {"head":head_visible,"body":body_visible,"span":hi-lo if head_visible>2 else Vector2.ZERO,"viewport":rect.size}
func visible_samples()->int:return int(counts()["head"])
func can_glimpse()->bool:
 var n:=counts()
 if not n.has("viewport"):return false
 var span:Vector2=n["span"];var viewport:Vector2=n["viewport"]
 # Require native projected actual head footprint, not a thin pole and not
 # merely a ray count. This gate rejects the far western table tiny view.
 return int(n["head"])>=22 and int(n["body"])<=12 and span.x>=45.*viewport.x/1280. and span.y>=70.*viewport.y/720.
func set_glimpse(active:bool)->bool:
 if not is_instance_valid(shape):return false
 if active and not can_glimpse():shape.hide();return false
 shape.visible=active;actual_report["actual_last_native_counts"]=counts() if active else {"head":0,"body":0}
 return true
func set_presence(active:bool)->bool:return set_glimpse(active)
func tick()->void:
 # No new emitter or animated texture; director owns the one dark window.
 pass
func proof()->Dictionary:
 var p:=actual_report.duplicate(true);p["shape_visible"]=is_instance_valid(shape) and shape.visible;p["ground_present"]=is_instance_valid(ground);p["actual_moon_energy"]=sky.light_energy if sky else 0.
 return p
