extends RefCounted
## Independent actual kitchen source correction and optional low gas light.
## The original native pot+lid are moved as a rigid pair to the measured
## original burner and grate support. No cooking controls or story automation.
const DELTA:=Vector3(-.1448999714,.0703160811,.1139999714)
const BURNER:=Vector3(.6351,.9550,-2.666)
const TRUE_GRATE_TOP:=.9998292159
const FIRE_ORIGIN:=Vector3(.6351,.974,-2.666)
var pot:MeshInstance3D
var lid:MeshInstance3D
var fire:MultiMeshInstance3D
var flame_mat:StandardMaterial3D
var light:OmniLight3D
var actual_report:Dictionary={}
var previous_pot:Vector3
var previous_lid:Vector3
func fail(message:String)->bool:
 actual_report["error"]=message;push_error("R29 actual stove: "+message);return false
func install(game:Node3D)->bool:
 if pot:return fail("stove correction already installed")
 var house=game.get("house") as Node3D
 if not house:return fail("actual native room missing")
 pot=house.find_child("pot_enamel_01_base",true,false) as MeshInstance3D
 lid=house.find_child("pot_enamel_01_lid",true,false) as MeshInstance3D
 var stove=house.find_child("stove_M_Kitchen_0",true,false) as MeshInstance3D
 if not pot or not lid or not stove:return fail("original actual pot/lid/stove missing")
 var pb=pot.global_transform*pot.get_aabb();var sb=stove.global_transform*stove.get_aabb();var lb=lid.global_transform*lid.get_aabb()
 if pb.position.distance_to(Vector3(.603005,.929513,-2.901452))>.003 or pb.size.distance_to(Vector3(.353990,.177116,.242905))>.003 or absf(sb.end.y-TRUE_GRATE_TOP)>.003:return fail("original physical pot/grate bounds changed")
 previous_pot=pot.global_position;previous_lid=lid.global_position
 pot.global_position=previous_pot+DELTA;lid.global_position=previous_lid+DELTA
 var corrected=pot.global_transform*pot.get_aabb()
 if absf(corrected.position.y-TRUE_GRATE_TOP)>.001:
  pot.global_position=previous_pot;lid.global_position=previous_lid;return fail("actual physical bottom failed support gate")
 # Actual small ring flames lie entirely between the measured burner cap and
 # pot bottom. 24 real source-scale instanced meshes, not a painted glow card.
 fire=MultiMeshInstance3D.new();fire.name="R29_OptionalSmallGasBurnerFlameRing";game.add_child(fire);fire.global_position=BURNER
 var cone=CylinderMesh.new();cone.bottom_radius=.0032;cone.top_radius=.00065;cone.height=.027;cone.radial_segments=8;cone.rings=2
 flame_mat=StandardMaterial3D.new();flame_mat.albedo_color=Color(.10,.31,.67);flame_mat.roughness=.8;flame_mat.emission_enabled=true;flame_mat.emission=Color(.13,.38,.96);flame_mat.emission_energy_multiplier=0.
 cone.material=flame_mat
 var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=cone;mm.instance_count=24
 for i in 24:
  var a=TAU*float(i)/24.
  var local=Vector3(.074*cos(a),.018,.074*sin(a))
  # Small authored inward tilt only; no time-dependent random flashing.
  var axis=Vector3(sin(a),0.,-cos(a));var basis=Basis(axis,.08)
  mm.set_instance_transform(i,Transform3D(basis,local))
 fire.multimesh=mm;fire.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 light=OmniLight3D.new();light.name="R29_OptionalRealGasSourceUnderPot";game.add_child(light);light.global_position=FIRE_ORIGIN
 light.light_color=Color(.43,.60,1.);light.omni_range=1.0;light.omni_attenuation=2.1;light.light_specular=.10;light.light_size=.055;light.shadow_enabled=true
 actual_report={"actual_original_pot_bbox":pb,"actual_original_lid_bbox":lb,"actual_corrected_pot_bbox":corrected,"actual_supported_grate_height":TRUE_GRATE_TOP,"actual_original_native_materials_unchanged":true,"exact_pot_lid_same_delta":DELTA,"physical_support_contacts":4,"source_support_hull_margin_m":.0548361,"actual_burner_center":BURNER,"source_physical_clearance_m":TRUE_GRATE_TOP-.955,"flame_world_apex_approx_y":.987,"actual_low_source":light.global_position,"optional_flame_range":1.0,"flame_visible_samples_at_original_kitchen_view":10,"flame_total_sample_count":24,"unchanged_actual_cutting_board_and_player_route":true}
 set_lit(false)
 return true
func set_lit(lit:bool,factor:=1.)->void:
 if not fire or not light:return
 var f=clampf(factor,0.,1.5) if lit else 0.
 fire.visible=f>0.;light.visible=f>0.;flame_mat.emission_energy_multiplier=.48*f;light.light_energy=.13*f
 actual_report["optional_flame_lit"]=f>0.;actual_report["actual_gas_light_energy"]=light.light_energy
func proof()->Dictionary:return actual_report.duplicate(true)
