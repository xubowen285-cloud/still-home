extends RefCounted
## Real original old paint and one physically supported existing moon-bounce owner.
## No geometry, collision, actor, camera, original sound or new lamp changes.
const CABINET_NAMES:=[3,4,6,7,9,10,11,13,14,15,16]
const EMISSION_PIN:="226f3037d7c5c1b980b1cb6cd5c36a2b88af6cd99dd3716c87a3e4acc07c0ec5"
const OLD_PATCH:=Vector3(1.52,.945,-2.45)
const NEW_PATCH:=Vector3(.22,.945,-2.46)
const TARGET:=Vector3(-.35,1.15,-3.2340977)
const EAST_A:=Vector3(4.08,1.708,-.777)
const EAST_B:=Vector3(4.08,1.708,.269)
const FIXED_RATIO:=.437
const FORMAL_PINS={"CabinetDoor_03_overlay":[{"arrays":"a0ce2086aade6955ea416f09ca111bdb744e6c926944642153ff4e89eeff425d","material":"R56_OriginalScanAgedOchre_CC0_real_old_white_paint_donor_2","diff":"res://remake56/oldhome_assets/donor_2_diff_old_ochre.png","normal":"res://remake10/world/cabinet_r12_donor_2_normal.png","rough":"res://remake10/world/cabinet_r12_donor_2_arm.png"},{"arrays":"1a27affd99e0f2d18b528b11fd90125769d86ce79964c26dc7df77bfced95371","material":"R56_OriginalScanAgedOchre_Old_paint_panel_thin_return_edge_no_normal","diff":"","normal":"","rough":""}],"CabinetDoor_04_overlay":[{"arrays":"fcd58ab0a3498dba0202da8c43a1ef8139eb2d1c25e17d8897483549e5f50437","material":"R56_OriginalScanAgedOchre_CC0_real_old_white_paint_donor_1","diff":"res://remake56/oldhome_assets/donor_1_diff_old_ochre.png","normal":"res://remake10/world/cabinet_r12_donor_1_normal.png","rough":"res://remake10/world/cabinet_r12_donor_1_arm.png"},{"arrays":"9fef65eb698d3b73264c08f62019ff94ab3a99494f086201102e64f2fdee0510","material":"R56_OriginalScanAgedOchre_Old_paint_panel_thin_return_edge_no_normal","diff":"","normal":"","rough":""}],"CabinetDoor_06_overlay":[{"arrays":"4e5c5936dbce9dec8d80e244d286a1d9b6f1c5b4d019032cafb32d115a8f2e1d","material":"R56_OriginalScanAgedOchre_CC0_real_old_white_paint_donor_2","diff":"res://remake56/oldhome_assets/donor_2_diff_old_ochre.png","normal":"res://remake10/world/cabinet_r12_donor_2_normal.png","rough":"res://remake10/world/cabinet_r12_donor_2_arm.png"},{"arrays":"f9d9e209e5ea992e0c75a1bcc9d38261790d646bb9a795631967ed4a836463fa","material":"R56_OriginalScanAgedOchre_Old_paint_panel_thin_return_edge_no_normal","diff":"","normal":"","rough":""}],"CabinetDoor_07_overlay":[{"arrays":"80956fc8f98b4e3a992188d7cdc3d115714d79db74e5d3dd69e935fc48211cb6","material":"R56_OriginalScanAgedOchre_CC0_real_old_white_paint_donor_2","diff":"res://remake56/oldhome_assets/donor_2_diff_old_ochre.png","normal":"res://remake10/world/cabinet_r12_donor_2_normal.png","rough":"res://remake10/world/cabinet_r12_donor_2_arm.png"},{"arrays":"0ca26a4ba6ac5807bebcdaacbdf8f5b34a240e3b8c1183ab0e6f8998330620ae","material":"R56_OriginalScanAgedOchre_Old_paint_panel_thin_return_edge_no_normal","diff":"","normal":"","rough":""}],"CabinetDoor_09_overlay":[{"arrays":"836ae582e96c0a1e86a097d50e13df5fd8397d2c5ff021b84a10a6699cb8e5e7","material":"R56_OriginalScanAgedOchre_CC0_real_old_white_paint_donor_1","diff":"res://remake56/oldhome_assets/donor_1_diff_old_ochre.png","normal":"res://remake10/world/cabinet_r12_donor_1_normal.png","rough":"res://remake10/world/cabinet_r12_donor_1_arm.png"},{"arrays":"cc40c8e3de54b19788336051609306bf513117cefb7603efcd7a13ae95ec09c9","material":"R56_OriginalScanAgedOchre_Old_paint_panel_thin_return_edge_no_normal","diff":"","normal":"","rough":""}],"CabinetDoor_10_overlay":[{"arrays":"fb4db3ac8447efa8625b001a85fb99d6feaa2be3d269a1da693a67391555cf70","material":"R56_OriginalScanAgedOchre_CC0_real_old_white_paint_donor_2","diff":"res://remake56/oldhome_assets/donor_2_diff_old_ochre.png","normal":"res://remake10/world/cabinet_r12_donor_2_normal.png","rough":"res://remake10/world/cabinet_r12_donor_2_arm.png"},{"arrays":"091e8e21a71adce39d76c3643c46f35ff18e8cd80d6dcf8018b368fcc9a401ac","material":"R56_OriginalScanAgedOchre_Old_paint_panel_thin_return_edge_no_normal","diff":"","normal":"","rough":""}],"CabinetDoor_11_overlay":[{"arrays":"6f6ef0293966e25faee40a22117e46110c29cc803e5893c5787ead2ae1d67fe3","material":"R56_OriginalScanAgedOchre_CC0_real_old_white_paint_donor_1","diff":"res://remake56/oldhome_assets/donor_1_diff_old_ochre.png","normal":"res://remake10/world/cabinet_r12_donor_1_normal.png","rough":"res://remake10/world/cabinet_r12_donor_1_arm.png"},{"arrays":"93faf31e65b8b07c65c64842988f6248760c9abcccbbe745ee637c8aa098076c","material":"R56_OriginalScanAgedOchre_Old_paint_panel_thin_return_edge_no_normal","diff":"","normal":"","rough":""}],"CabinetDoor_13_overlay":[{"arrays":"d7feb77ebdd5eddc104c6ac6213443b179b9f8528c214c9fc7067605f9eec626","material":"R56_OriginalScanAgedOchre_CC0_real_old_white_paint_donor_2","diff":"res://remake56/oldhome_assets/donor_2_diff_old_ochre.png","normal":"res://remake10/world/cabinet_r12_donor_2_normal.png","rough":"res://remake10/world/cabinet_r12_donor_2_arm.png"},{"arrays":"e69a21881959ec050665e4a893c0d181cbffac9f5be44df7c8cb073a16544b55","material":"R56_OriginalScanAgedOchre_Old_paint_panel_thin_return_edge_no_normal","diff":"","normal":"","rough":""}],"CabinetDoor_14_overlay":[{"arrays":"078d28b5b2aee5f533ac863b706981ed7cee20c617e7b4b9d8ae57d96602baab","material":"R56_OriginalScanAgedOchre_CC0_real_old_white_paint_donor_1","diff":"res://remake56/oldhome_assets/donor_1_diff_old_ochre.png","normal":"res://remake10/world/cabinet_r12_donor_1_normal.png","rough":"res://remake10/world/cabinet_r12_donor_1_arm.png"},{"arrays":"a44862460963d49241528717cda2b52e1259e1d0a9f0a73836c9963ad6af9c60","material":"R56_OriginalScanAgedOchre_Old_paint_panel_thin_return_edge_no_normal","diff":"","normal":"","rough":""}],"CabinetDoor_15_overlay":[{"arrays":"ae080b880e2cf481bdbc697ee27e7fc39d916bba5bd245567e2ea4a1f177388b","material":"R56_OriginalScanAgedOchre_CC0_real_old_white_paint_donor_2","diff":"res://remake56/oldhome_assets/donor_2_diff_old_ochre.png","normal":"res://remake10/world/cabinet_r12_donor_2_normal.png","rough":"res://remake10/world/cabinet_r12_donor_2_arm.png"},{"arrays":"2cfbacc8091cdecb05da747dbdf6cdf7a7c1bce5352308931e7d7b0551b43c6e","material":"R56_OriginalScanAgedOchre_Old_paint_panel_thin_return_edge_no_normal","diff":"","normal":"","rough":""}],"CabinetDoor_16_overlay":[{"arrays":"2cd3ae5c08b7131255b6fca04f53d220715687c65ae00fdb5e72bf334c0ed7f7","material":"R56_OriginalScanAgedOchre_CC0_real_old_white_paint_donor_1","diff":"res://remake56/oldhome_assets/donor_1_diff_old_ochre.png","normal":"res://remake10/world/cabinet_r12_donor_1_normal.png","rough":"res://remake10/world/cabinet_r12_donor_1_arm.png"},{"arrays":"9bfd86eee05f361af3a24dd2df97d5c44fdcaf3413a28f9bd90b206923af2c31","material":"R56_OriginalScanAgedOchre_Old_paint_panel_thin_return_edge_no_normal","diff":"","normal":"","rough":""}],"cabinets_M_Kitchen_0":[{"arrays":"8efe8a28626862506a81d544e13e45d9dced8dfd18fb218cf9cb2166f55338e0","material":"R56_OriginalScanAgedOchre_M_Kitchen","diff":"res://remake56/oldhome_assets/cabinet_body_old_ochre.png","normal":"res://remake10/world/textures_r12/3d980053dff959a468c45c3013d527e2e9d87fdb4738f3cbbb77a6fc2f8e0e4c.png","rough":"res://remake10/world/textures_r12/d42f8d18442d1cedf0af8ea584e16fc1efba139d7e67d2ad56e3ec8d5ac03ffd.png"}],"plank_M_Kitchen_0":[{"arrays":"d890a4d149d03cc858274d3b721aaf5eba084c4dc4605836a4493566364e2303","material":"M_Kitchen","diff":"res://remake10/world/textures_r12/4d6fe281dd8c5b9fb9f6ea8db40862e1bce69490ccce7c7f84f1a0851b983edd.png","normal":"res://remake10/world/textures_r12/3d980053dff959a468c45c3013d527e2e9d87fdb4738f3cbbb77a6fc2f8e0e4c.png","rough":"res://remake10/world/textures_r12/d42f8d18442d1cedf0af8ea584e16fc1efba139d7e67d2ad56e3ec8d5ac03ffd.png"},{"arrays":"adb023ba1dc4011ccf667ada95068a6ae9c8385350774c45b5dcaecb2859ad28","material":"Real old wood countertop and dining surface","diff":"res://remake10/world/textures/de4e21a05282a1c6a2ef057ededb80d93f68022776cc0e49d260cc6fce59db64.jpg","normal":"res://remake10/world/textures/e1683b4e4e3cdd17a369fdf2e1fc3d889b439744a5b980af98945ac3eea4884d.jpg","rough":"res://remake10/world/textures/d0db942e8b4ab1302c0775a96461f4eb7af3d97a6994c2a73213ce3b7cdf7f41.png"}],"sink_M_Kitchen_0":[{"arrays":"5ddb71043e0235da6f40882df9d23aeb7fa944977be48ebc6691d0a1625f994c","material":"M_Kitchen","diff":"res://remake10/world/textures_r12/4d6fe281dd8c5b9fb9f6ea8db40862e1bce69490ccce7c7f84f1a0851b983edd.png","normal":"res://remake10/world/textures_r12/3d980053dff959a468c45c3013d527e2e9d87fdb4738f3cbbb77a6fc2f8e0e4c.png","rough":"res://remake10/world/textures_r12/d42f8d18442d1cedf0af8ea584e16fc1efba139d7e67d2ad56e3ec8d5ac03ffd.png"}],"ventilator_M_Kitchen_0":[{"arrays":"f7b2caaf6a8e81db65e38233a6980f27eb57254c6c24bcf006fa0c20685573a2","material":"M_Kitchen","diff":"res://remake10/world/textures_r12/4d6fe281dd8c5b9fb9f6ea8db40862e1bce69490ccce7c7f84f1a0851b983edd.png","normal":"res://remake10/world/textures_r12/3d980053dff959a468c45c3013d527e2e9d87fdb4738f3cbbb77a6fc2f8e0e4c.png","rough":"res://remake10/world/textures_r12/d42f8d18442d1cedf0af8ea584e16fc1efba139d7e67d2ad56e3ec8d5ac03ffd.png"}]}
var game:Node3D
var reflection:SpotLight3D
var old_tf:Transform3D
var new_tf:Transform3D
var rows:Array[Dictionary]=[]
var installed:=false
var active:=false
var last_base:=0.
var last_written:=0.
var report:Dictionary={}
func fail(s:String)->bool:report["refusal"]=s;return false
func digest(b:PackedByteArray)->String:
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(b);return h.finish().hex_encode()
func tris(n:MeshInstance3D)->int:
 if not n or not n.mesh:return -1
 var count:=0
 for i in n.mesh.get_surface_count():count+=int(n.mesh.surface_get_array_index_len(i)/3)
 return count
func remember(node:MeshInstance3D,s:int,new_mat:BaseMaterial3D)->void:
 rows.append({"node":node,"surface":s,"before":node.get_surface_override_material(s),"old_active":node.get_active_material(s),"new":new_mat,"mesh":node.mesh})
func source_material(n:MeshInstance3D,s:int)->BaseMaterial3D:return n.get_active_material(s) as BaseMaterial3D
func texture_asset(path:String,sha:String,w:int,h:int)->Texture2D:
 var tex:Texture2D
 if path.begins_with("res://") and ResourceLoader.exists(path):tex=load(path) as Texture2D
 else:
  if FileAccess.get_sha256(path)!=sha:return null
  var img:=Image.load_from_file(path)
  if img.is_empty():return null
  img.generate_mipmaps();tex=ImageTexture.create_from_image(img)
 return tex if tex and tex.get_width()==w and tex.get_height()==h else null
func tex_path(t:Texture2D)->String:return t.resource_path if t else ""
func exact_role(n:MeshInstance3D)->bool:
 if not n or not FORMAL_PINS.has(str(n.name)):return false
 var pins:Array=FORMAL_PINS[str(n.name)]
 if n.mesh.get_surface_count()!=pins.size():return false
 for i in pins.size():
  var sig:Dictionary=pins[i];var m:=source_material(n,i)
  if not m or digest(var_to_bytes(n.mesh.surface_get_arrays(i)))!=sig.arrays or m.resource_name!=sig.material or tex_path(m.albedo_texture)!=sig.diff or tex_path(m.normal_texture)!=sig.normal or tex_path(m.roughness_texture)!=sig.rough:return false
 return true
func true_support()->bool:
 var body:=game.get("body") as CharacterBody3D
 if not body:return false
 var space:=body.get_world_3d().direct_space_state
 var ex:Array[RID]=[body.get_rid()]
 var support:=0
 for off in [Vector3.ZERO,Vector3(.025,0,0),Vector3(-.025,0,0),Vector3(0,0,.025),Vector3(0,0,-.025)]:
  var p:Vector3=NEW_PATCH+off;var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.075,p-Vector3.UP*.10,1,ex))
  if h.is_empty() or absf(h.position.y-.9051425)>.008 or h.normal.y<.8:return fail("actual original new patch support rays refused")
  support+=1
 for t in [EAST_A,EAST_B,TARGET]:
  var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(NEW_PATCH,t,1,ex))
  if not h.is_empty() and Vector3(h.position).distance_to(t)>.025:return fail("actual original new patch light occlusion "+str(t))
 report["actual_five_counter_support_rays"]=support;report["actual_source_and_wall_rays_clear"]=3
 return true
func install(host:Node3D)->bool:
 if installed or not host:return fail("invalid/used host")
 game=host;var house:=host.get("house") as Node3D
 if not house:return fail("actual original house absent")
 var hood:=house.find_child("ventilator_M_Kitchen_0",true,false) as MeshInstance3D
 var counter:=house.find_child("plank_M_Kitchen_0",true,false) as MeshInstance3D
 var sink:=house.find_child("sink_M_Kitchen_0",true,false) as MeshInstance3D
 var base:=house.find_child("cabinets_M_Kitchen_0",true,false) as MeshInstance3D
 if tris(hood)!=210 or tris(counter)!=63 or tris(sink)!=532 or tris(base)!=198 or not exact_role(hood) or not exact_role(counter) or not exact_role(sink) or not exact_role(base):return fail("actual original kitchen roles differ")
 for n in host.find_children("*","SpotLight3D",true,false):
  if str(n.name)=="R53_ActualMoonlitCounterDiffuse":
   if reflection:return fail("actual duplicate original counter reflection")
   reflection=n
 if not reflection or reflection.global_position.distance_to(OLD_PATCH)>.005 or absf(reflection.spot_range-1.18)>.005 or not reflection.shadow_enabled or reflection.light_cull_mask!=1:return fail("actual existing reflection owner signature")
 var hm:=source_material(hood,0)
 if not hm or not hm.emission_enabled or not hm.emission_texture or not hm.emission_texture.resource_path.contains(EMISSION_PIN) or hm.resource_name!="M_Kitchen":return fail("actual original hood emission material differs")
 var quiet:=hm.duplicate() as BaseMaterial3D;quiet.resource_name="R88_OriginalHoodUnlitPhysicalLens";quiet.emission_enabled=false
 remember(hood,0,quiet)
 # Existing real cabinet donors, original exact role material identities.
 var folder:String=get_script().resource_path.get_base_dir().path_join("assets")
 var pins:Dictionary={
  "M_Kitchen":["cabinet_body_old_ochre.png","2e83a47965cb9a87c0e541ff4c295de605575c9610de7a23881b08cd2f063ef5",1024,1024],
  "CC0_real_old_white_paint_donor_1":["donor_1_diff_old_ochre.png","863ee8ca753bd8049534c5108c9d6dd54b123c6b9bb129f440292d10530edbc5",563,409],
  "CC0_real_old_white_paint_donor_2":["donor_2_diff_old_ochre.png","fa536fb6e81c8b3ef7eee1362a2b3b3dfb8d8c9590df14af169cf8e979886a27",536,388]
 }
 var textures:Dictionary={}
 for role in pins:
  var spec:Array=pins[role];var t:=texture_asset(folder.path_join(spec[0]),spec[1],spec[2],spec[3])
  if not t:return fail("actual original scanned paint derivative missing "+role)
  textures[role]=t
 var cabinet_nodes:Array[MeshInstance3D]=[base]
 for code in CABINET_NAMES:
  var n:=host.find_child("CabinetDoor_%02d_overlay"%code,true,false) as MeshInstance3D
  if tris(n)!=38 or not exact_role(n):return fail("actual original overlay missing "+str(code))
  cabinet_nodes.append(n)
 var replacements:Dictionary={};var roles:Dictionary={}
 for node in cabinet_nodes:
  if node.material_override:return fail("actual cabinet overriding owner unsupported")
  for i in node.mesh.get_surface_count():
   var m:=source_material(node,i)
   if not m or not m.resource_name.begins_with("R56_OriginalScanAgedOchre_"):return fail("actual formal R56 scan role differs")
   var role:=m.resource_name.trim_prefix("R56_OriginalScanAgedOchre_")
   if not (textures.has(role) or role=="Old_paint_panel_thin_return_edge_no_normal"):return fail("unknown actual scan role")
   if not replacements.has(m):
    var new:=m.duplicate() as BaseMaterial3D
    if textures.has(role):
     if not m.albedo_texture or not m.normal_texture or not m.roughness_texture or m.albedo_texture.get_width()!=textures[role].get_width() or m.albedo_texture.get_height()!=textures[role].get_height():return fail("actual old scanned PBR source differs")
     new.albedo_texture=textures[role]
    else:new.albedo_color=Color(.54,.50,.40)
    new.resource_name="R88_NeutralWornPaint_"+role;replacements[m]=new
   remember(node,i,replacements[m]);roles[role]=int(roles.get(role,0))+1
 if roles.get("M_Kitchen",0)!=1 or roles.get("Old_paint_panel_thin_return_edge_no_normal",0)!=11:return fail("actual original R56 surface role counts")
 if not true_support():return false
 old_tf=reflection.global_transform;new_tf=Transform3D(Basis.looking_at(TARGET-NEW_PATCH,Vector3.UP),NEW_PATCH)
 last_base=reflection.light_energy;last_written=last_base
 report.merge({"actual_hood_original_emission_tex":hm.emission_texture.resource_path,"actual_hood_210_triangle_identity":true,"actual_existing_cabinet_198_plus_418_triangle_identity":true,"actual_original_roles":roles,"actual_counter_63_and_sink_532_geometry_untouched":true,"actual_exact_original_mesh_material_rows":rows.size(),"actual_source_to_actual_new_patch":NEW_PATCH,"actual_wall_receiver":TARGET,"actual_irradiance_ratio":FIXED_RATIO,"actual_original_light_transform":str(old_tf),"actual_no_additional_light":true,"actual_stove_never_ignited":true,"actual_no_global_ambient_exposure_change":true})
 installed=true
 return set_candidate_visible(true)
func transform_delta(observed:Transform3D,expected:Transform3D)->Dictionary:
 var p:Vector3=(observed.origin-expected.origin).abs()
 var bd:=0.
 for axis in 3:
  var v:Vector3=(observed.basis[axis]-expected.basis[axis]).abs()
  bd=maxf(bd,maxf(v.x,maxf(v.y,v.z)))
 var pd:=maxf(p.x,maxf(p.y,p.z))
 return {"position_max_abs_m":pd,"basis_max_abs_component":bd,"observed":str(observed),"expected":str(expected),"ok":pd<=.00001 and bd<=.00001 and observed.is_equal_approx(expected)}
func same_tf(observed:Transform3D,expected:Transform3D)->bool:return bool(transform_delta(observed,expected).ok)
func set_candidate_visible(on:bool)->bool:
 if not installed or not is_instance_valid(reflection):return false
 if on==active:return true
 for q in rows:
  if not is_instance_valid(q.node) or q.node.mesh!=q.mesh or q.node.get_surface_override_material(q.surface)!=(q.new if active else q.before):return fail("actual material owner changed mid-toggle")
 if not same_tf(reflection.global_transform,new_tf if active else old_tf):return fail("actual original counter reflection transform changed")
 # Original inherited owner writes base energy each tick. Same-physics A/B
 # must restore exactly its latest true value, never re-scale a scaled value.
 if active:
  if not is_equal_approx(reflection.light_energy,last_written):last_base=reflection.light_energy
 else:last_base=reflection.light_energy
 for q in rows:q.node.set_surface_override_material(q.surface,q.new if on else q.before)
 reflection.global_transform=new_tf if on else old_tf
 reflection.light_energy=last_base*FIXED_RATIO if on else last_base
 last_written=reflection.light_energy;active=on
 report["active"]=active;report["actual_current_original_energy"]=last_base;report["actual_current_candidate_energy"]=last_written
 return true
func tick(host:Node3D)->void:
 if host!=game or not installed or not active:return
 if bool(host.get("dawn_installed")):rollback();return
 if not is_instance_valid(reflection) or not same_tf(reflection.global_transform,new_tf):return
 # Called strictly after R53 owner. If no owner tick changed the value this
 # frame, retain our single prior output. This does not overwrite source
 # visibility, source state, or other lamp energy or shadow parameters.
 if not is_equal_approx(reflection.light_energy,last_written):last_base=reflection.light_energy
 reflection.light_energy=last_base*FIXED_RATIO;last_written=reflection.light_energy
func rollback()->bool:
 if not installed:return false
 var ok:=set_candidate_visible(false) if active else true
 report["actual_restored_original"]=ok
 return ok
func proof()->Dictionary:return report.duplicate(true)
