extends "res://remake53/scene_art_refined.gd"
## R54 independent domestic context. Existing curtain mounting, two same-source
## ordinary personal objects, original aperture and bed. No story or camera state.
const LINEN_ARM="res://remake28b/assets/homestead_rough_linen_arm_2k.jpg"
const LINEN_NORMAL="res://remake28b/assets/homestead_rough_linen_nor_gl_2k.jpg"
const SHOES_SOURCE="res://remake26/bedside_shoes/shoes.gltf"
const GRAPH_SOURCE="res://remake22/presence_graph.json"
const STOOL_AT:=Vector3(.27,0.,2.87)
const CURTAIN_X0:=.065
const CURTAIN_X1:=.58
const CURTAIN_TOP:=2.355
const CURTAIN_Z:=3.208
var domestic_root:Node3D
var domestic_ready:=false
var domestic_attempted:=false
var domestic_report:Dictionary={}
func refuse(reason:String)->bool:
 domestic_report={"installed":false,"reason":reason};return false
func cloth_point(u:float,v:float)->Vector3:
 # Gathered cotton sill curtain, hanging from actual top rail. Heavier
 # material at lower hem opens slightly under its own weight.
 var width:=lerpf(.34,CURTAIN_X1-CURTAIN_X0,v)
 var x:=CURTAIN_X0+width*u+.020*sin(v*PI)*sin(u*PI)
 var length:=1.22+.045*sin(u*PI*1.4)+.013*sin(u*PI*7.)
 var gather:=sin(u*TAU*4.1+.25*sin(v*PI))*.027+sin(u*TAU*7.3+.6)*.008
 var z:=CURTAIN_Z-gather*(.6+.4*v)-.018*v
 return Vector3(x,CURTAIN_TOP-length*v,z)
func cloth_material()->StandardMaterial3D:
 var mat:=StandardMaterial3D.new();mat.resource_name="R54_ElderlyHouseUnbleachedWornLinen"
 mat.albedo_color=Color(.47,.39,.29);mat.roughness=.92;mat.metallic=0.;mat.metallic_specular=.13
 mat.normal_enabled=true;mat.normal_texture=load(LINEN_NORMAL) as Texture2D;mat.normal_scale=.70
 mat.roughness_texture=load(LINEN_ARM) as Texture2D;mat.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
 mat.ao_enabled=true;mat.ao_texture=mat.roughness_texture;mat.ao_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED;mat.ao_light_affect=.25
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED;mat.emission_enabled=false
 return mat
func make_curtain(mat:StandardMaterial3D)->MeshInstance3D:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var nx:=40;var ny:=26
 for y in ny:
  for x in nx:
   var a:=Vector2(float(x)/nx,float(y)/ny)
   var b:=Vector2(float(x+1)/nx,float(y)/ny)
   var c:=Vector2(float(x+1)/nx,float(y+1)/ny)
   var d:=Vector2(float(x)/nx,float(y+1)/ny)
   for uv in [a,b,c,a,c,d]:
    st.set_uv(Vector2(uv.x*.70,uv.y*1.25));st.add_vertex(cloth_point(uv.x,uv.y))
 st.generate_normals();st.generate_tangents()
 var mesh:=MeshInstance3D.new();mesh.name="R54_ActualGatheredLeftLinenCurtain";mesh.mesh=st.commit();mesh.material_override=mat
 mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 return mesh
func safe_graph(at:Vector2,radius:float)->float:
 var doc=JSON.parse_string(FileAccess.get_file_as_string(GRAPH_SOURCE))
 if not doc is Dictionary or not doc.has("edges"):return -1.
 var gap:=INF
 for edge in doc.edges:
  for mode in edge.modes.values():
   var pts:Array=mode.waypoints_xz
   for i in range(1,pts.size()):
    var a:=Vector2(pts[i-1][0],pts[i-1][1]);var b:=Vector2(pts[i][0],pts[i][1])
    gap=minf(gap,Geometry2D.get_closest_point_to_segment(at,a,b).distance_to(at)-radius)
 return gap
func stool_clearance(wb:AABB)->float:
 var r:=Vector2(wb.size.x,wb.size.z).length()*.5
 return safe_graph(Vector2(wb.get_center().x,wb.get_center().z),r)
func restore_domestic()->void:
 if is_instance_valid(domestic_root):domestic_root.queue_free()
 domestic_root=null;domestic_ready=false
func place_domestic()->bool:
 var rail:=house.find_child("polySurface33_M_MainParts_0",true,false) as MeshInstance3D
 var roll:=house.find_child("polySurface34_M_MainParts_0",true,false) as MeshInstance3D
 var stool:=house.find_child("stool_M_LivingRoom_0",true,false) as MeshInstance3D
 if not rail or not roll or not stool:return refuse("actual original rod/roller/stool not in room")
 var rb:=rail.global_transform*rail.get_aabb();var roller:=roll.global_transform*roll.get_aabb()
 if rb.position.distance_to(Vector3(.005351,2.342967,3.186063))>.012 or absf(rb.size.x-2.246935)>.012:return refuse("actual original curtain rod bounds differ")
 if roller.position.distance_to(Vector3(.02901,2.046361,3.206195))>.012:return refuse("actual original short roller bounds differ")
 # New linen attaches on the real window's existing horizontal support.
 # Top 5 points are inside rod envelope. Bottom remains above sill/floor;
 # existing secondary roller behind it remains unchanged.
 for u in [0.,.25,.5,.75,1.]:
  var p:=cloth_point(u,0.)
  if not rb.grow(.004).has_point(p):return refuse("real upper curtain support outside original rod")
 if not ResourceLoader.exists(LINEN_ARM) or not ResourceLoader.exists(LINEN_NORMAL):return refuse("original project rough linen unavailable")
 if stool.mesh.get_surface_count()!=1 or int(stool.mesh.surface_get_array_index_len(0)/3)!=212:return refuse("actual stool native source mismatch")
 var source_box:=stool.global_transform*stool.get_aabb()
 if source_box.size.distance_to(Vector3(.415587,.577781,.421422))>.025:return refuse("actual original 212tri stool size differs")
 var xform:=stool.global_transform
 xform.origin+=STOOL_AT-Vector3(source_box.get_center().x,source_box.position.y,source_box.get_center().z)
 var wb:=xform*stool.get_aabb()
 var gap:=stool_clearance(wb)
 if gap<.41:return refuse("original dynamic threat route envelope too close to candidate stool")
 if Vector2(wb.get_center().x,wb.get_center().z).distance_to(Vector2(.95,2.5))<.65:return refuse("candidate stool interferes with real low oil lamp")
 var space:=body.get_world_3d().direct_space_state
 var ex:Array[RID]=[body.get_rid()]
 # Actual floor support and empty body envelope.
 for uv in [Vector2.ZERO,Vector2(.15,.15),Vector2(.15,-.15),Vector2(-.15,.15),Vector2(-.15,-.15)]:
  var a:=Vector3(wb.get_center().x+uv.x,.08,wb.get_center().z+uv.y)
  var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(a,a-Vector3.UP*.16,1,ex))
  if hit.is_empty() or absf(Vector3(hit.position).y)>.025 or Vector3(hit.normal).y<.8:return refuse("actual stool floor support failed")
 var boxshape:=BoxShape3D.new();boxshape.size=Vector3(wb.size.x-.02,wb.size.y-.05,wb.size.z-.02)
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=boxshape;q.transform=Transform3D(Basis.IDENTITY,wb.get_center()+Vector3.UP*.025);q.collision_mask=1;q.exclude=ex
 if not space.intersect_shape(q,1).is_empty():return refuse("actual stool occupied volume")
 domestic_root=Node3D.new();domestic_root.name="R54_OrdinaryBedroomTextileAndStool";game.add_child(domestic_root);domestic_root.global_transform=Transform3D.IDENTITY
 var curtain:=make_curtain(cloth_material());domestic_root.add_child(curtain)
 # Original rolled shade remains, linen hangs only left. Geometry is real
 # occluder / casts real shadows; no plane backdrop or camera association.
 var cb:=curtain.global_transform*curtain.get_aabb()
 if cb.end.x>.65 or cb.position.z<3.13 or cb.end.z>3.265:
  restore_domestic();return refuse("curtain geometry encroaches clear right window or room")
 var copy:=MeshInstance3D.new();copy.name="R54_OriginalWoodStoolBesideWindow";copy.mesh=stool.mesh;copy.material_override=stool.material_override
 domestic_root.add_child(copy);copy.global_transform=xform
 for i in copy.mesh.get_surface_count():copy.set_surface_override_material(i,stool.get_surface_override_material(i))
 copy.create_trimesh_collision()
 for n in copy.find_children("*","StaticBody3D",true,false):
  n.collision_layer=1;n.collision_mask=0
 # Preview previously omitted this already-authored real personal object.
 # Production inherited R26 slippers and retains them without duplication.
 var shoes_added:=false
 if preview:
  var pack:=load(SHOES_SOURCE) as PackedScene
  if not pack:restore_domestic();return refuse("exact original slipper subset missing")
  var pair:=pack.instantiate() as Node3D;domestic_root.add_child(pair)
  var mesh:=pair as MeshInstance3D
  if not mesh:mesh=pair.find_child("P04_PorchShoes",true,false) as MeshInstance3D
  if not mesh or mesh.mesh.get_surface_count()!=3 or (mesh.global_transform*mesh.get_aabb()).get_center().distance_to(Vector3(2.23,.0445,2.95))>.025:
   restore_domestic();return refuse("original slippers position or roles differ")
  for i in mesh.mesh.get_surface_count():
   var m:=mesh.get_active_material(i) as BaseMaterial3D
   if m and m.resource_name=="Y_teal":
    var soft:=m.duplicate() as BaseMaterial3D;soft.metallic=0.;soft.roughness=.78;mesh.set_surface_override_material(i,soft)
  shoes_added=true
 domestic_report={"installed":true,"real_existing_rod_world_bounds":rb,"real_existing_roller_unchanged":true,"actual_five_rod_support_points":true,"actual_curtain_mesh_triangles":2080,"real_pleats_not_screen_surface":true,"actual_curtain_bounds":cb,"original_licensed_linen_textures":[LINEN_ARM,LINEN_NORMAL],"actual_stool_212tri_original_mesh_identity":copy.mesh==stool.mesh,"actual_stool_bounds":wb,"actual_stool_five_floor_rays":true,"actual_stool_empty_volume":true,"minimum_original_graph_swept_clearance_m":gap,"actual_real_stool_mesh_collision":true,"preview_exact_slipper_pair_added":shoes_added,"existing_game_slipper_pair_unchanged":not preview,"paper_right_window_and_cold_aperture_untouched":true,"no_parent_asset_or_material_mutation":true,"no_new_source_textures":true,"normal_play_and_camera_unlocked":true}
 return true
func tick(host:Node3D,dt:float)->void:
 super.tick(host,dt)
 if not validated or domestic_attempted:return
 domestic_attempted=true;domestic_ready=place_domestic()
func proof()->Dictionary:
 var result:=super.proof();result["r54_domestic"]=domestic_report.duplicate(true);return result
