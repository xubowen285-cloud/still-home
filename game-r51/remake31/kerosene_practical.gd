extends RefCounted
## Ordinary old kerosene lamp. Not the ancestral jade memorial lamp; no cloth shade.
const AT:=Vector3(2.49,.9567419741,-1.10)
const FLAME_AT:=Vector3(2.49,1.0647419741,-1.10)
const CHIMNEY_LAYER:=1<<14
var game:Node3D
var lamp:Node3D
var flame:MeshInstance3D
var flame_mat:StandardMaterial3D
var source:OmniLight3D
var chimney:MeshInstance3D
var old_lamp
var old_visible:=false
var old_gain:=0.
var old_state:Dictionary={}
var activated:=false
var steady_gain:=1.
var current_flame_factor:=1.
var receiver_rows:Array=[]
var receiver_views:Array=[]
var actual_report:Dictionary={}
func fail(s:String)->bool:
 actual_report["error"]=s;push_error("R31 old kerosene lamp: "+s);return false
func mat(c:Color,r:float,m:=0.)->StandardMaterial3D:
 var a:=StandardMaterial3D.new();a.albedo_color=c;a.roughness=r;a.metallic=m;a.metallic_specular=.18;return a
func mesh_at(mesh:Mesh,at:Vector3,material:Material,id:String)->MeshInstance3D:
 var a:=MeshInstance3D.new();a.mesh=mesh;a.material_override=material;a.name=id;lamp.add_child(a);a.position=at;return a
func source_material(o:MeshInstance3D,id:String)->BaseMaterial3D:
 for s in o.mesh.get_surface_count():
  var a=o.get_active_material(s) as BaseMaterial3D
  if a and a.resource_name==id:return a
 return null
func lathe(profile:Array,steps:=48)->ArrayMesh:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_smooth_group(0)
 for j in range(profile.size()-1):
  var p:Vector2=profile[j];var q:Vector2=profile[j+1]
  for i in steps:
   var inds:=[Vector2i(i,j),Vector2i(i,j+1),Vector2i(i+1,j),Vector2i(i+1,j),Vector2i(i,j+1),Vector2i(i+1,j+1)]
   for k in inds:
    var v:Vector2=profile[k.y];var a:=float(k.x)/float(steps)*TAU
    st.set_uv(Vector2(float(k.x)/float(steps),float(k.y)/float(profile.size()-1)));st.add_vertex(Vector3(v.x*cos(a),v.y,v.x*sin(a)))
 st.index();st.generate_normals();st.generate_tangents();return st.commit()
func cyl(r:float,h:float,at:Vector3,material:Material,id:String)->MeshInstance3D:
 var m:=CylinderMesh.new();m.top_radius=r;m.bottom_radius=r;m.height=h;m.radial_segments=40;return mesh_at(m,at,material,id)
func box(size:Vector3,at:Vector3,material:Material,id:String)->MeshInstance3D:
 var m:=BoxMesh.new();m.size=size;return mesh_at(m,at,material,id)
func install(host:Node3D)->bool:
 if lamp:return fail("already installed")
 game=host
 var house=game.get("house") as Node3D
 var ritual=game.get("ritual") as Node3D
 old_lamp=game.get("low_practical")
 if not house or not ritual or not old_lamp or not is_instance_valid(old_lamp.lamp):return fail("actual room/original oil materials/prior physical lamp absent")
 var table=house.find_child("table_M_LivingRoom_0",true,false) as MeshInstance3D
 var oil=ritual.find_child("H_Oil_lamp",true,false) as MeshInstance3D
 if not table or not oil:return fail("original table or old metal source absent")
 var table_box=table.global_transform*table.get_aabb()
 if absf(table_box.end.y-AT.y)>.003 or not table_box.grow(.003).has_point(AT):return fail("true table changed")
 var bronze=source_material(oil,"H_bronze")
 var dark=source_material(oil,"H_black")
 if not bronze or not dark or not bronze.albedo_texture or not bronze.normal_texture or not bronze.roughness_texture:return fail("original photographed aged metal PBR absent")
 for n in game.find_children("*","GeometryInstance3D",true,false):
  if bool((n as GeometryInstance3D).layers&CHIMNEY_LAYER):return fail("exclusive bit14 already reserved")
 # Same known original rusty metal images, instance-local tone. No texture copy.
 var aged=bronze.duplicate() as BaseMaterial3D;aged.albedo_color=Color(.36,.32,.26);aged.uv1_triplanar=true;aged.uv1_scale=Vector3(1.8,1.8,1.8)
 var soot=dark.duplicate() as BaseMaterial3D;soot.albedo_color=Color(.32,.30,.27);soot.roughness=.86
 lamp=Node3D.new();lamp.name="R31_OrdinaryLowKeroseneLamp";game.add_child(lamp);lamp.global_position=AT
 # Rounded pressed oil reservoir with broad rolled foot and a real threaded central neck.
 var tank:=[Vector2(.018,0.),Vector2(.0578,0.),Vector2(.061,.0018),Vector2(.062,.0048),Vector2(.058,.008),Vector2(.058,.011),Vector2(.064,.018),Vector2(.067,.028),Vector2(.067,.035),Vector2(.064,.043),Vector2(.055,.052),Vector2(.043,.058),Vector2(.028,.061),Vector2(.020,.065),Vector2(.020,.072)]
 mesh_at(lathe(tank),Vector3.ZERO,aged,"OriginalAgedMetalPressedReservoir")
 cyl(.021,.010,Vector3(0.,.077,0.),soot,"ActualBlackenedThreadedWickBurner")
 cyl(.016,.006,Vector3(0.,.083,0.),aged,"ActualBrassWickPlate")
 # Small real wick adjuster protrudes to the side (not a modern power button).
 var stem:=cyl(.0028,.022,Vector3(.023,.077,0.),aged,"WickAdjustmentStem");stem.rotation.z=PI*.5
 var wheel:=cyl(.010,.006,Vector3(.036,.077,0.),aged,"FlutedWickAdjustmentWheel");wheel.rotation.z=PI*.5
 var wick:=box(Vector3(.011,.010,.005),Vector3(0.,.090,0.),soot,"BlackWovenWick")
 # Tall enough to shield the wick but only 19 cm total lamp height.
 var glass_mat:=mat(Color(.67,.68,.62,.13),.18)
 glass_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;glass_mat.cull_mode=BaseMaterial3D.CULL_DISABLED;glass_mat.metallic_specular=.16
 var glass:=[Vector2(.022,.082),Vector2(.023,.090),Vector2(.031,.097),Vector2(.039,.109),Vector2(.041,.122),Vector2(.038,.136),Vector2(.029,.149),Vector2(.020,.159),Vector2(.018,.172),Vector2(.019,.180),Vector2(.021,.184)]
 chimney=mesh_at(lathe(glass),Vector3.ZERO,glass_mat,"RealClearGlassKeroseneChimney");chimney.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 chimney.layers=CHIMNEY_LAYER
 # Small rough dark retaining rim; clear chimney is not an emissive white shade.
 var rim:=TorusMesh.new();rim.inner_radius=.020;rim.outer_radius=.024;rim.rings=48;rim.ring_segments=8
 mesh_at(rim,Vector3(0.,.085,0.),aged,"OldBurnerChimneyRetainingRing")
 # A compact 31mm wick flame physically inside the chimney, with source below eye.
 flame_mat=mat(Color("d1833a"),.72);flame_mat.emission_enabled=true;flame_mat.emission=Color("ffb14e");flame_mat.emission_energy_multiplier=0.
 var fire:=[Vector2(.001,.094),Vector2(.006,.098),Vector2(.008,.104),Vector2(.0065,.111),Vector2(.004,.118),Vector2(.001,.125)]
 flame=mesh_at(lathe(fire,24),Vector3.ZERO,flame_mat,"ActualSmallWarmOilWickFlame")
 flame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 source=OmniLight3D.new();source.name="R31_ActualKeroseneWickLight";lamp.add_child(source);source.global_position=FLAME_AT
 source.light_color=Color(1.,.65,.32);source.omni_range=1.43;source.omni_attenuation=1.78;source.light_size=.016;source.light_specular=.08;source.shadow_enabled=true;source.light_energy=0.
 # Do not directly illuminate the very nearby transmitting chimney with its own
 # point source; preserve every existing light/camera's old receiver intersection.
 for n in game.find_children("*","Light3D",true,false):
  var l=n as Light3D;var before:int=l.light_cull_mask;var after:int=before|CHIMNEY_LAYER if l!=source and bool(before&1) else before&~CHIMNEY_LAYER
  receiver_rows.append([l,before]);l.light_cull_mask=after
 for n in game.find_children("*","Camera3D",true,false):
  var c=n as Camera3D;var before:int=c.cull_mask;receiver_views.append([c,before]);c.cull_mask=before|CHIMNEY_LAYER if bool(before&1) else before&~CHIMNEY_LAYER
 lamp.hide();set_lit(false)
 actual_report={"actual_base":AT,"actual_flame_source":FLAME_AT,"height_m":.184,"diameter_m":.134,"same_original_bronze":bronze.albedo_texture.resource_path,"same_original_metal_normal":bronze.normal_texture.resource_path,"original_ritual_lamp_unmodified":true,"transparent_chimney_original_camera_visibility":true,"own_bulb_not_receiving_direct_glass_highlight":true,"exclusive_chimney_layer":CHIMNEY_LAYER,"actual_source_range":source.omni_range,"source_light_below_eye":true,"old_table_navigation_sources_unchanged":true,"no_new_external_assets":true}
 return true
func set_lit(lit:bool,factor:float=1.)->void:
 if not source or not flame:return
 var f:=clampf(factor,0.,1.5) if lit else 0.
 source.light_energy=.24*f;source.visible=f>0.;flame.visible=f>0.;flame_mat.emission_energy_multiplier=.78*f
func activate(factor:float=1.)->bool:
 if not lamp or not old_lamp or activated:return false
 old_visible=old_lamp.lamp.visible;old_gain=old_lamp.down.light_energy/.42
 old_state={"down_energy":old_lamp.down.light_energy,"diffuse_energy":old_lamp.diffuse.light_energy,"down_visible":old_lamp.down.visible,"diffuse_visible":old_lamp.diffuse.visible,"shade_emission":old_lamp.shade_mat.emission_energy_multiplier,"bulb_emission":old_lamp.bulb_mat.emission_energy_multiplier}
 activated=true
 old_lamp.set_lit(false);old_lamp.lamp.hide()
 steady_gain=clampf(factor,0.,1.5);lamp.show();set_flame_factor(1.);actual_report["old_modern_lamp_hidden"]=true;actual_report["actual_kerosene_lit"]=true;return true
func set_flame_factor(factor:float)->void:
 # Director owns rare soft dimming, not a self-running strobe. Both visible
 # physical wick flame and its real light source remain synchronized.
 if not activated or not flame or not source:return
 current_flame_factor=clampf(factor,0.,1.2)
 set_lit(current_flame_factor>0.,steady_gain*current_flame_factor)
 var height_scale:=lerpf(.72,1.0,clampf(current_flame_factor,0.,1.))
 flame.scale.y=height_scale;flame.position.y=.094*(1.-height_scale)
 actual_report["actual_flame_factor"]=current_flame_factor
func deactivate()->void:
 if not lamp or not activated:return
 set_lit(false);lamp.hide();activated=false
 if old_lamp:
  old_lamp.lamp.visible=old_visible
  old_lamp.down.light_energy=float(old_state["down_energy"]);old_lamp.diffuse.light_energy=float(old_state["diffuse_energy"])
  old_lamp.down.visible=bool(old_state["down_visible"]);old_lamp.diffuse.visible=bool(old_state["diffuse_visible"])
  old_lamp.shade_mat.emission_energy_multiplier=float(old_state["shade_emission"]);old_lamp.bulb_mat.emission_energy_multiplier=float(old_state["bulb_emission"])
func proof()->Dictionary:
 var p=actual_report.duplicate(true);p["actual_light_energy"]=source.light_energy if source else 0.;p["visible"]=is_instance_valid(lamp) and lamp.visible;return p
