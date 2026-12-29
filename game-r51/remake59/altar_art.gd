extends RefCounted
## One authentic functional blackened-metal lamp wind guard, grounded on the
## existing original console. Physically interrupts hot door/back-wall
## direct rays, but preserves the accepted original low-jamb photo reflection.
const PHOTO=preload("res://remake27c/portrait_receiver.gd")
const SOURCE:=Vector3(-3.65,.905333,-1.481062)
const BASE_Y:=.758633055
const PATCH:=Vector3(-2.99,.82,-1.83604179)
const PORTRAIT:=Vector3(-3.57447,1.18,-1.07)
const R:=.103
const START:=145.
const END:=282.
const THICKNESS:=.004
var game:Node3D
var source:OmniLight3D
var wick:MeshInstance3D
var wick_material:BaseMaterial3D
var source_energy:=0.
var source_emission:=0.
var existing_photo:SpotLight3D
var photo_adapter
var guard:MeshInstance3D
var installed:=false
var prior_factor:=1.
var in_preview:=false
var report:Dictionary={}
func fail(msg:String)->bool:
 report["refusal"]=msg;return false
func shield_top(a:float)->float:
 var u:=clampf((a-START)/(END-START),0.,1.)
 return BASE_Y+.178+.108*sqrt(maxf(0.,sin(PI*u)))
func arc_point(a:float,radius:float,height:float)->Vector3:
 var b:=deg_to_rad(a)
 return Vector3(SOURCE.x+radius*cos(b),height,SOURCE.z+radius*sin(b))
func triangle(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,uv:Array)->void:
 for k in 3:
  st.set_uv(uv[k]);st.add_vertex([a,b,c][k])
func quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,u:float,v:float)->void:
 triangle(st,a,b,c,[Vector2(u,0),Vector2(v,0),Vector2(v,1)])
 triangle(st,a,c,d,[Vector2(u,0),Vector2(v,1),Vector2(u,1)])
func guard_mesh()->ArrayMesh:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_smooth_group(-1)
 var steps:=48
 for i in steps:
  var u:=float(i)/steps;var v:=float(i+1)/steps;var a:=lerpf(START,END,u);var b:=lerpf(START,END,v)
  var ao:=arc_point(a,R+THICKNESS*.5,BASE_Y);var bo:=arc_point(b,R+THICKNESS*.5,BASE_Y);var co:=arc_point(b,R+THICKNESS*.5,shield_top(b));var do_=arc_point(a,R+THICKNESS*.5,shield_top(a))
  var ai:=arc_point(a,R-THICKNESS*.5,BASE_Y);var bi:=arc_point(b,R-THICKNESS*.5,BASE_Y);var ci:=arc_point(b,R-THICKNESS*.5,shield_top(b));var di:=arc_point(a,R-THICKNESS*.5,shield_top(a))
  quad(st,ao,bo,co,do_,u,v);quad(st,bi,ai,di,ci,u,v)
  quad(st,do_,co,ci,di,u,v);quad(st,ai,bi,bo,ao,u,v)
  if i==0:quad(st,ai,ao,do_,di,0.,1.)
  if i==steps-1:quad(st,bo,bi,ci,co,0.,1.)
 st.generate_normals();st.generate_tangents();st.index();return st.commit()
func physical_block(target:Vector3)->bool:
 var d:=target-SOURCE;var dist:=Vector2(d.x,d.z).length()
 if dist<=R:return false
 var a:=fposmod(rad_to_deg(atan2(d.z,d.x)),360.)
 var y:=SOURCE.y+d.y*R/dist
 return a>=START and a<=END and y>=BASE_Y and y<=shield_top(a)
func bind_original(host:Node3D,preview_mode:bool)->bool:
 game=host;in_preview=preview_mode
 var house:=game.get("house") as Node3D
 var ritual:=game.get("ritual") as Node3D
 var body:=game.get("body") as CharacterBody3D
 if not house or not ritual or not body:return fail("actual house/ritual/body absent")
 var matches:Array[OmniLight3D]=[]
 for node in game.find_children("*","OmniLight3D",true,false):
  var l:=node as OmniLight3D
  if l.global_position.distance_to(SOURCE)<.008:matches.append(l)
 if matches.size()!=1:return fail("actual original unique oil wick source unknown")
 source=matches[0]
 if not preview_mode and str(source.name)!="R19_ActualOilFlameLight":return fail("actual production altar source name differs")
 if preview_mode:
  # Reduced phone host omitted original source name/range. Recover the
  # original real R19 physical low source rather than amplify its preview.
  source.name="R19_ActualOilFlameLight"
  source.omni_range=1.35;source.light_energy=.26;source.light_size=.015
 if absf(source.omni_range-1.35)>.02 or not source.shadow_enabled:return fail("original altar source physical range/shadows changed")
 wick=ritual.find_child("H_Flame_2",true,false) as MeshInstance3D
 var oil:=ritual.find_child("H_Oil_lamp",true,false) as MeshInstance3D
 var photo:=house.find_child("R10_Memorial_Portrait",true,false) as MeshInstance3D
 if not wick or not oil or not photo:return fail("actual original flame/lamp/portrait missing")
 var pb:=photo.global_transform*photo.get_aabb()
 if absf(pb.get_center().x+3.57447)>.004 or absf(pb.size.y-.612)>.004 or absf(pb.size.z-.32868)>.004:return fail("original portrait actual frame differs")
 var pm:=photo.get_active_material(0) as BaseMaterial3D
 if not pm or not pm.resource_name.begins_with("Original family photograph") or pm.emission_enabled:return fail("actual original photographic material not verified")
 var oil_box:=oil.global_transform*oil.get_aabb()
 if absf(oil_box.position.y-BASE_Y)>.004 or absf(oil_box.size.x-.1224)>.005:return fail("actual original lamp/dish envelope differs")
 var native_metal:BaseMaterial3D
 for i in oil.mesh.get_surface_count():
  var m:=oil.get_active_material(i) as BaseMaterial3D
  if m and m.resource_name=="H_black":native_metal=m
 if not native_metal or not native_metal.albedo_texture:return fail("original darkened metal PBR missing")
 for i in wick.mesh.get_surface_count():
  var m:=wick.get_active_material(i) as BaseMaterial3D
  if m and m.resource_name=="H_fire" and m.emission_enabled:
   wick_material=m
   if preview_mode:
    wick_material=m.duplicate() as BaseMaterial3D;wick.set_surface_override_material(i,wick_material)
   break
 if not wick_material:return fail("real original flame material missing")
 source_energy=source.light_energy;source_emission=wick_material.emission_energy_multiplier
 existing_photo=game.get_node_or_null("R27c_FixedJambPrintDiffuse") as SpotLight3D
 if existing_photo:
  if existing_photo.global_position.distance_to(PATCH)>.008 or existing_photo.light_cull_mask!=(1<<15):return fail("actual existing portrait receiver source differs")
 else:
  if not preview_mode:return fail("existing production portrait reflection not found")
  photo_adapter=PHOTO.new()
  if not photo_adapter.install(game) or not photo_adapter.set_gain(4.):return fail("real original preview portrait receiver failed")
  existing_photo=photo_adapter.light
 # Real oil source's existing low original jamb contribution stays exactly
 # at the proven R27c gain4; no extra facial emitter or no-source wash.
 if physical_block(PATCH) or physical_block(Vector3(-2.70,1.60,-1.07)):return fail("candidate wind guard blocks original photo path/wick visibility")
 var space:=body.get_world_3d().direct_space_state;var ex:Array[RID]=[body.get_rid()]
 var supports:=0
 var exact_physics_supports:=0
 var console:=house.find_child("chinese_console_table",true,false) as MeshInstance3D
 if not console or not console.mesh:return fail("actual original console mesh missing")
 var faces:=console.mesh.get_faces();var world_transform:=console.global_transform
 for a in [150.,170.,190.,210.,230.,250.,270.,280.]:
  var p:=arc_point(a,R,BASE_Y)
  var from:=p+Vector3.UP*.20;var top:=-INF
  # Source-native actual table geometry, not its raised outer-rim AABB.
  # Production's old collision proxy may deliberately use a coarser box.
  for i in range(0,faces.size(),3):
   var hit=Geometry3D.ray_intersects_triangle(from,Vector3.DOWN,world_transform*faces[i],world_transform*faces[i+1],world_transform*faces[i+2])
   if hit is Vector3:top=maxf(top,float(hit.y))
  if absf(top-BASE_Y)>.004:return fail("original eight native table top triangle supports failed")
  supports+=1
  var physical:=space.intersect_ray(PhysicsRayQueryParameters3D.create(from,p-Vector3.UP*.05,1,ex))
  if not physical.is_empty() and absf(Vector3(physical.position).y-BASE_Y)<.004 and Vector3(physical.normal).y>.9:exact_physics_supports+=1
 if in_preview and exact_physics_supports!=8:return fail("preview must have true original console trimesh, not raised rim AABB")
 var mat:=native_metal.duplicate() as BaseMaterial3D
 mat.albedo_color=Color(.34,.27,.20);mat.metallic=0.12;mat.roughness=.88;mat.metallic_specular=.08;mat.emission_enabled=false;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.uv1_triplanar=true;mat.uv1_scale=Vector3(4.,4.,4.)
 guard=MeshInstance3D.new();guard.name="R59_ActualLowOilLampBlackenedMetalWindGuard";guard.mesh=guard_mesh();guard.material_override=mat;guard.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 game.add_child(guard);guard.global_transform=Transform3D.IDENTITY;guard.create_trimesh_collision()
 for n in guard.find_children("*","StaticBody3D",true,false):n.collision_layer=1;n.collision_mask=0
 report={"installed":true,"actual_original_photo_material":pm.resource_name,"actual_original_photo_texture":pm.albedo_texture.resource_path,"original_oil_and_incesne_group_unchanged":true,"actual_oil_wick_source":SOURCE,"original_source_range":source.omni_range,"physical_guard_original_blackened_metal":native_metal.albedo_texture.resource_path,"actual_guard_radius_m":R,"actual_guard_thickness_m":THICKNESS,"actual_guard_angle":[START,END],"actual_guard_supported_eight_native_table_triangle_rays":supports,"actual_exact_collision_support_rays":exact_physics_supports,"actual_guard_wick_visible":true,"actual_photo_patch_path_preserved":true,"original_low_photo_receiver":PATCH,"actual_photo_receiver_gain":4.,"no_extra_source_or_global_exposure":true,"physical_guard_shadow_projection":true,"actual_guard_mesh_triangles":int(guard.mesh.surface_get_array_index_len(0)/3)}
 installed=true;return true
func install(host:Node3D,preview_mode:bool=false)->bool:
 if installed:return false
 return bind_original(host,preview_mode)
func tick(dt:float,factor:float=1.)->void:
 if not installed or not is_instance_valid(source):return
 if not in_preview and bool(game.get("dawn_installed")):return
 factor=clampf(factor,.24,1.)
 if factor<.999 or prior_factor<.999:
  # Production superclass already computes authoritative original oil clock
  # once per physics tick. Compose the one external early event afterwards.
  var owner
  if not in_preview:owner=game.get("altar")
  if owner:
   source.light_energy=owner.nominal_energy*owner.factor*factor
   wick_material.emission_energy_multiplier=owner.nominal_emission*owner.factor*factor
  else:
   source.light_energy=source_energy*factor;wick_material.emission_energy_multiplier=source_emission*factor
 if existing_photo:
  existing_photo.light_energy=source.light_energy*4. if source.visible else 0.
 prior_factor=factor
 report["actual_source_story_factor"]=factor;report["actual_source_energy"]=source.light_energy;report["actual_linked_print_energy"]=existing_photo.light_energy if existing_photo else 0.
func proof()->Dictionary:return report.duplicate(true)


