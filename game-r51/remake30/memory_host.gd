extends RefCounted
## Original 1988 3D film on an actual CRT surface. Never takes player camera.
## Reuses original child's meshes, original grandmother and authored seek.
const ORIGINAL_FILM=preload("res://remake30/tape_film.gd")
const CLOCK=preload("res://remake30/tape_playhead.gd")
var mat:Dictionary={}
var game:Node3D
var screen:MeshInstance3D
var old_material:Material
var film
var clock=CLOCK.new()
var front_normal:=Vector3.FORWARD
var crt_adapter
var active:=false
var actual_report:Dictionary={}
func texture(name:String)->Texture2D:
 var path:="res://remake28/meal_actor/assets/grandma_calico.png" if name=="grandma_calico.png" else "res://remake30/memory_assets/"+name
 return load(path) as Texture2D if ResourceLoader.exists(path) else null
func _material(id:String,hex:String,tex:String="",scale_uv:=1.,shine:=0.)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=Color(hex);m.roughness=.87-shine*.59;m.metallic=shine
 if not tex.is_empty():
  m.albedo_texture=texture(tex);m.uv1_triplanar=true;m.uv1_scale=Vector3.ONE*scale_uv
 mat[id]=m;return m
func _put(parent:Node3D,pos:Vector3,mesh:Mesh,key:String)->MeshInstance3D:
 var n:=MeshInstance3D.new();n.mesh=mesh;n.material_override=mat[key];parent.add_child(n);n.position=pos;return n
func _box(parent:Node3D,pos:Vector3,size:Vector3,key:String)->MeshInstance3D:
 if key=="photo":
  var pic:=QuadMesh.new();pic.size=Vector2(size.x,size.y);return _put(parent,pos,pic,key)
 var b:=BoxMesh.new();b.size=size;return _put(parent,pos,b,key)
func _ring(parent:Node3D,pos:Vector3,r:float,width:float,key:String)->MeshInstance3D:
 var m:=TorusMesh.new();m.inner_radius=r-width*.5;m.outer_radius=r+width*.5;m.rings=32;m.ring_segments=10;return _put(parent,pos,m,key)
func setup_materials()->bool:
 for name in ["homestead_linen.jpg","homestead_limewall.jpg","homestead_cement.jpg","homestead_wood.jpg","homestead_fine_grained_wood_col_2k.jpg","grandma_calico.png"]:
  if not texture(name):return false
 _material("wall","c7c4b4","homestead_limewall.jpg",.5);_material("stain","617276","homestead_limewall.jpg",.66)
 _material("floor","e3e1d7","homestead_cement.jpg",.68);_material("wood","baa181","homestead_wood.jpg",1.15)
 _material("edge","92694a","homestead_fine_grained_wood_col_2k.jpg",1.78);_material("pine","e6caa1","homestead_fine_grained_wood_col_2k.jpg",2.12)
 _material("red","c03120");_material("silver","dad8c9","",1.,.82);_material("brass","c28e4f","",1.,.67)
 var photo:=_material("photo","e8cca6")
 var house=game.get("house") as Node3D
 var current:MeshInstance3D=house.find_child("R10_Memorial_Portrait",true,false) as MeshInstance3D if house else null
 var p:BaseMaterial3D=current.get_active_material(0) as BaseMaterial3D if current else null
 if not p or not p.albedo_texture:return false
 # Match the actual family print already present in the playable house.
 photo.albedo_texture=p.albedo_texture
 return true
func start(host:Node3D,actual_screen:MeshInstance3D,normal:Vector3,actual_crt)->bool:
 if active or not actual_screen or not host or normal.length()<.9 or not actual_crt or not actual_crt.loaded:return false
 game=host;screen=actual_screen;front_normal=normal.normalized();crt_adapter=actual_crt
 for n in ["hero_hero_detail.png","hero_short01_diffuse.png","child_face.res","child_shirt.res","child_hand.res","child_quilt.res"]:
  if not ResourceLoader.exists("res://remake30/memory_assets/"+n):return false
 if not setup_materials():return false
 film=ORIGINAL_FILM.new()
 game.add_child(film)
 # Original script creates all actual props, rig, child and CRT shader here;
 # no actual player camera interaction and no external video/music download.
 if not film.setup(self):
  film.queue_free();film=null;return false
 old_material=screen.material_override
 if not crt_adapter.set_screen(film.crt):
  film.queue_free();film=null;return false
 var c:Vector3=(screen.global_transform*screen.get_aabb()).get_center()
 clock.insert();active=true
 actual_report={"original_3d_tape":true,"actual_screen":str(screen.name),"actual_screen_center":str(c),"actual_screen_glow":str(crt_adapter.glow.global_position),"no_forced_camera":true,"film_size":str(film.size),"actual_original_actor_source":"R28 verified original GLB","actual_original_child_source":"original project mesh resources","render_policy":"official Godot4.5 UPDATE_ONCE only actual visible 25fps request; hidden time still advances","real_gpu_acceptance_pending":true}
 return true
func actual_view_metrics()->Dictionary:
 var miss={"render_visible":false,"meaningful":false,"visible_probes":0,"projected_width":0.,"projected_height":0.}
 if not active or not screen or not screen.is_visible_in_tree():return miss
 var cam:Camera3D=game.get("cam") as Camera3D;var body:CharacterBody3D=game.get("body") as CharacterBody3D
 if not cam or not body:return miss
 var a:=screen.get_aabb();var center:=a.get_center();var world_center:=screen.to_global(center)
 if (cam.global_position-world_center).dot(front_normal)<.05 or cam.global_position.distance_to(world_center)>6.:return miss
 var major:Array[int]=[0,1,2];major.sort_custom(func(x,y):return a.size[x]>a.size[y])
 var points:Array[Vector3]=[center]
 for axis in [major[0],major[1]]:
  for dir in [-1.,1.]:
   var q:=center;q[axis]+=a.size[axis]*.32*dir;points.append(q)
 var size:=cam.get_viewport().get_visible_rect().size
 if size.x<2. or size.y<2.:return miss
 var exclusion:Array[RID]=[body.get_rid()]
 var visible_count:=0;var center_visible:=false
 for i in points.size():
  var w:=screen.to_global(points[i])
  if cam.is_position_behind(w):continue
  var uv:=cam.unproject_position(w)
  if not Rect2(Vector2.ZERO,size).grow(8.).has_point(uv):continue
  var ray:=PhysicsRayQueryParameters3D.create(cam.global_position,w,1,exclusion)
  var hit:=body.get_world_3d().direct_space_state.intersect_ray(ray)
  if hit.is_empty() or Vector3(hit["position"]).distance_to(w)<.055:
   visible_count+=1
   if i==0:center_visible=true
 var lo:=Vector2(INF,INF);var hi:=Vector2(-INF,-INF);var corners_ok:=true
 for sx in [-.5,.5]:
  for sy in [-.5,.5]:
   var local:=center;local[major[0]]+=a.size[major[0]]*sx;local[major[1]]+=a.size[major[1]]*sy
   var w:=screen.to_global(local)
   if cam.is_position_behind(w):corners_ok=false;continue
   var xy:=cam.unproject_position(w);lo=lo.min(xy);hi=hi.max(xy)
 var span:=hi-lo if corners_ok else Vector2.ZERO
 # Render even a glimpse, but do not certify a player saw the narrative
 # gesture if the real screen is merely a tiny/partially obstructed image.
 var meaningful:=center_visible and visible_count>=3 and span.x>=.16*size.x and span.y>=.15*size.y
 return {"render_visible":visible_count>0,"meaningful":meaningful,"visible_probes":visible_count,"center_visible":center_visible,"projected_width":span.x,"projected_height":span.y,"viewport_size":str(size)}
func actual_visible()->bool:return bool(actual_view_metrics()["render_visible"])
func toggle()->void:
 if active:clock.toggle()
func rewind(going:bool)->void:
 if active:clock.rewind(going)
func tick(dt:float)->void:
 if not active:return
 var metrics:=actual_view_metrics()
 var visible:bool=bool(metrics["render_visible"])
 var q:Dictionary=clock.advance(dt,visible,bool(metrics["meaningful"]))
 # Physics/time and the actual weak CRT glow continue even off-camera.
 var lum:=1.+.085*sin(float(q["tape_time"])*27.)+(.11 if clock.reversing else 0.)
 crt_adapter.set_glow(.006+.062*lum*(1.-smoothstep(19.17,19.38,clock.seconds)))
 if bool(q["request"]):
  film.seek(float(q["tape_time"]),clock.reversing)
  film.crt.set_shader_parameter("luminance",lum)
  film.render_target_update_mode=SubViewport.UPDATE_ONCE
 elif not visible:film.render_target_update_mode=SubViewport.UPDATE_DISABLED
func proof()->Dictionary:
 var p:=actual_report.duplicate(true);p.merge(clock.evidence(),true);p["actual_screen_view"]=actual_view_metrics() if active else {};return p
func close()->void:
 if screen:screen.material_override=old_material
 if is_instance_valid(film):film.queue_free()
 if crt_adapter:crt_adapter.set_glow(0.)
 active=false
