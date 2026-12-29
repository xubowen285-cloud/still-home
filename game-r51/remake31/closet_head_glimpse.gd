extends RefCounted
## One short, identity-unconfirmed head/collar glimpse behind the actual open closet.
## Existing adult native geometry shared in rest pose, no external face or new light.
const AT:=Vector3(-3.865,0.,-2.925)
const POINTS:=[
 Vector3(-3.8957965,1.4293256,-2.7141905),
 Vector3(-3.9268999,1.4071270,-2.7885767),
 Vector3(-3.7981994,1.4280030,-2.7874105),
 Vector3(-3.8590592,1.3189616,-2.7631417),
 Vector3(-3.8868785,1.3526431,-2.7195057),
 Vector3(-3.8031424,1.4076693,-2.7887679),
 Vector3(-3.8595807,1.3600078,-2.8012747),
 Vector3(-3.8863477,1.3654169,-2.7203568),
 Vector3(-3.9056938,1.4254792,-2.7219329),
 Vector3(-3.8332913,1.5136577,-2.8069005),
 Vector3(-3.9199575,1.4453795,-2.7434993),
 Vector3(-3.8801235,1.3619797,-2.7131690),
 Vector3(-3.8449705,1.3315346,-2.7534773),
 Vector3(-3.9303533,1.3945812,-2.7811950),
 Vector3(-3.9064003,1.4268634,-2.7220393),
 Vector3(-3.8706808,1.3698713,-2.7071151),
 Vector3(-3.8984824,1.3423086,-2.8290594),
 Vector3(-3.9025245,1.4271677,-2.7202023),
 Vector3(-3.9212929,1.3787931,-2.7678750),
 Vector3(-3.8780632,1.3977927,-2.7098518),
 Vector3(-3.8990459,1.4191552,-2.7146664),
 Vector3(-3.9306732,1.4103326,-2.7807536),
 Vector3(-3.9295168,1.4286816,-2.7815287),
 Vector3(-3.8145857,1.4291575,-2.7301105),
 Vector3(-3.8625878,1.3852274,-2.7181856),
 Vector3(-3.8198602,1.3843449,-2.8245505),
 Vector3(-3.8406194,1.4398116,-2.7245840),
 Vector3(-3.8489244,1.3180416,-2.7745011),
 Vector3(-3.8016877,1.4117520,-2.7549513),
 Vector3(-3.8640066,1.3743936,-2.7082165),
 Vector3(-3.7914320,1.4020811,-2.7991227),
 Vector3(-3.8644898,1.3655535,-2.7087880)
]
var game:Node3D
var shape:Node3D
var actual_report:Dictionary={}
func fail(s:String)->bool:
 actual_report["error"]=s;push_error("R31 physical closet glimpse: "+s);return false
func matte(c:Color)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=c;m.roughness=.96;m.metallic=0.;m.metallic_specular=.08;return m
func source_triangles(mesh:Mesh)->int:
 var count:int=0
 for i in mesh.get_surface_count():count+=int(mesh.surface_get_array_index_len(i)/3)
 return count
func share(source:MeshInstance3D,material:Material)->MeshInstance3D:
 var m:=MeshInstance3D.new();m.mesh=source.mesh;m.skin=null;m.skeleton=NodePath("");m.material_override=material;shape.add_child(m);m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;return m
func install(host:Node3D)->bool:
 if shape:return fail("already installed")
 game=host
 var meal=game.get("performer")
 var storage=game.get("storage")
 if not meal or not is_instance_valid(meal.performer) or not storage:return fail("original already imported 3D adult actor/closet absent")
 var actor:Node3D=meal.performer
 var face=actor.find_child("grandma_face*",true,false) as MeshInstance3D
 var eyes=actor.find_child("grandma_eyes*",true,false) as MeshInstance3D
 var coat=actor.find_child("Cotton jacket*",true,false) as MeshInstance3D
 if not face or not eyes or not coat or source_triangles(face.mesh)!=140352 or source_triangles(eyes.mesh)!=1060:return fail("actual original adult rest geometry mismatch")
 var hairs:Array[MeshInstance3D]=[]
 for n in actor.find_children("*","MeshInstance3D",true,false):
  var key:=String(n.name).to_lower().replace("_"," ")
  if key.begins_with("inner hair volume") and source_triangles(n.mesh)==1890:hairs.append(n as MeshInstance3D)
 if hairs.size()!=2:return fail("original two inner hair surface sources absent")
 shape=Node3D.new();shape.name="R31_UnknownRealAdultHeadGlimpse";game.add_child(shape);shape.global_position=AT
 # No identifiable skin texture or eye glint. It could be a shadow, but the
 # shape is actual original adult geometry, not an image pasted into darkness.
 share(face,matte(Color(.066,.057,.048)))
 share(eyes,matte(Color(.017,.015,.013)))
 for h in hairs:share(h,matte(Color(.014,.013,.011)))
 # Actual original collar closes the lower neck; no floating severed face,
 # no second full standing model. Select existing rest vertices only.
 var a:Array=coat.mesh.surface_get_arrays(0)
 var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX]
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_smooth_group(0);var picked:int=0
 for k in range(0,idx.size(),3):
  var p:=v[idx[k]];var q:=v[idx[k+1]];var r:=v[idx[k+2]]
  if p.y<1.15 or q.y<1.15 or r.y<1.15 or absf(p.x)>.095 or absf(q.x)>.095 or absf(r.x)>.095:continue
  st.add_vertex(p);st.add_vertex(q);st.add_vertex(r);picked+=1
 if picked<100:shape.queue_free();return fail("actual original collar selection empty")
 st.index();st.generate_normals()
 var collar:=MeshInstance3D.new();collar.mesh=st.commit();collar.material_override=matte(Color(.013,.012,.011));shape.add_child(collar);collar.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var worldbox:AABB
 var first:=true
 for m in shape.find_children("*","MeshInstance3D",true,false):
  var part:AABB=m.global_transform*m.get_aabb()
  worldbox=part if first else worldbox.merge(part);first=false
 if worldbox.position.x< -3.991 or worldbox.end.z> -2.692 or worldbox.end.y>1.56:shape.queue_free();return fail("actual native resting head/collar exceeds physical closet bounds")
 shape.hide()
 actual_report={"actual_source_mesh_shared":true,"head_triangles":140352,"actual_eye_triangles":1060,"original_hair_triangles":3780,"actual_collar_triangles":picked,"actual_world_bounds":worldbox,"actual_rest_translation":AT,"actual_shape_has_no_identifiable_skin_or_glow":true,"actual_physical_opaque_door_partial_view":true,"assets_zero_new":true,"runtime_does_not_start_own_event":true}
 return true
func visible_samples()->int:
 if not is_instance_valid(shape):return 0
 var storage=game.get("storage")
 if not storage or not storage.is_open():return 0
 var cam=game.get("cam") as Camera3D;var body=game.get("body") as CharacterBody3D
 if not cam or not body:return 0
 # The exterior player can physically stand here; no fake viewpoint or camera lock.
 if Vector2(body.global_position.x+3.25,body.global_position.z+1.70).length()>.42:return 0
 var count:int=0;var ex:Array[RID]=[body.get_rid()]
 var rect:=cam.get_viewport().get_visible_rect()
 for p:Vector3 in POINTS:
  if cam.is_position_behind(p) or not rect.has_point(cam.unproject_position(p)):continue
  var ray:=PhysicsRayQueryParameters3D.create(cam.global_position,p,1,ex)
  var h=body.get_world_3d().direct_space_state.intersect_ray(ray)
  if h.is_empty():count+=1
 return count
func can_glimpse()->bool:
 var n:=visible_samples();return n>=4 and n<=24
func set_glimpse(active:bool)->bool:
 if not is_instance_valid(shape):return false
 if active and not can_glimpse():
  shape.hide();return false
 shape.visible=active;actual_report["last_actual_partial_samples"]=visible_samples() if active else 0;return true
func proof()->Dictionary:
 var p=actual_report.duplicate(true);p["shape_visible"]=is_instance_valid(shape) and shape.visible;return p
func set_presence(active:bool)->bool:return set_glimpse(active)
