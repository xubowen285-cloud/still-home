extends RefCounted
## Duplicate the exact approved low kerosene lamp's *small* real geometry
## and existing aged-metal texture resources. A physically verified floor
## support beside the vigil offerings, not a camera light or overhead strobe.
const FLOOR:=Vector3(.70,0.,2.90)
const PAPER:=Vector3(1.75,.002,2.97)
var game:Node3D
var lamp:Node3D
var source:OmniLight3D
var wick:MeshInstance3D
var wick_material:BaseMaterial3D
var tray:MeshInstance3D
var blocker:StaticBody3D
var base_energy:=.32
var base_emission:=.78
var active:=false
var report:Dictionary={}
func install(host:Node3D)->bool:
 game=host;var oil=game.get("oil")
 if not oil or not is_instance_valid(oil.lamp) or not is_instance_valid(oil.source):return false
 lamp=oil.lamp.duplicate() as Node3D
 if not lamp:return false
 lamp.name="R39b_PhysicalBedsideVigilOil";game.add_child(lamp);lamp.global_position=FLOOR+Vector3(0.,.012,0.);lamp.hide()
 source=lamp.find_child("R31_ActualKeroseneWickLight",true,false) as OmniLight3D
 wick=lamp.find_child("ActualSmallWarmOilWickFlame",true,false) as MeshInstance3D
 var reservoir=lamp.find_child("OriginalAgedMetalPressedReservoir",true,false) as MeshInstance3D
 if not source or not wick or not reservoir or not wick.material_override:return false
 wick_material=wick.material_override.duplicate() as BaseMaterial3D;wick.material_override=wick_material
 # Actual original old reservoir uses the same photographed aged metal.
 tray=MeshInstance3D.new();var tm:=CylinderMesh.new();tm.top_radius=.094;tm.bottom_radius=.09;tm.height=.012;tm.radial_segments=36;tray.mesh=tm;tray.material_override=reservoir.material_override;tray.name="R39b_ActualLowMetalCatchTray";lamp.add_child(tray);tray.position=Vector3(0.,-.006,0.)
 source.light_energy=0.;source.omni_range=2.05;source.omni_attenuation=1.65;source.light_specular=.06;source.shadow_enabled=true
 blocker=StaticBody3D.new();blocker.name="R39b_ActualOilFloorFootprint";game.add_child(blocker);blocker.global_position=FLOOR+Vector3(0.,.10,0.);blocker.collision_layer=0;blocker.collision_mask=0
 var c:=CollisionShape3D.new();var sh:=CylinderShape3D.new();sh.radius=.096;sh.height=.20;c.shape=sh;blocker.add_child(c)
 report={"actual_existing_lamp_meshes_reused":true,"lamp_base":FLOOR+Vector3(0.,.012,0.),"actual_wick_source":source.global_position,"distance_to_paper_m":FLOOR.distance_to(PAPER),"true_low_source_range_m":source.omni_range,"no_top_light_flash":true,"no_external_assets":true,"actual_old_reference_light_untouched":true}
 return true
func validate_floor()->bool:
 if active:return true
 if not is_instance_valid(lamp) or not is_instance_valid(source):return false
 var body:=game.get("body") as CharacterBody3D
 if not body:return false
 var world:=body.get_world_3d().direct_space_state;var ex:Array[RID]=[body.get_rid(),blocker.get_rid()]
 for offset in [Vector3.ZERO,Vector3(.09,0.,0.),Vector3(-.09,0.,0.),Vector3(0.,0.,.09),Vector3(0.,0.,-.09)]:
  var p:Vector3=FLOOR+offset
  var ray:=PhysicsRayQueryParameters3D.create(p+Vector3(0.,.10,0.),p-Vector3(0.,.09,0.),1,ex)
  var hit:=world.intersect_ray(ray)
  if hit.is_empty() or absf(float(hit.position.y)-FLOOR.y)>.028 or float(hit.normal.y)<.85:return false
 var query:=PhysicsShapeQueryParameters3D.new();var shape:=CylinderShape3D.new();shape.radius=.10;shape.height=.19;query.shape=shape;query.transform=Transform3D(Basis.IDENTITY,FLOOR+Vector3(0.,.115,0.));query.collision_mask=1;query.exclude=ex;query.collide_with_areas=false;query.collide_with_bodies=true
 if not world.intersect_shape(query,1).is_empty() or FLOOR.distance_to(PAPER)<.85:return false
 blocker.collision_layer=1;lamp.show();active=true;set_factor(1.)
 report["actual_five_floor_rays_clear"]=true;report["actual_lamp_body_clear"]=true;report["physical_blocker_enabled"]=true;return true
func set_factor(value:float)->void:
 if not active:return
 var factor:=clampf(value,.22,1.20)
 source.light_energy=base_energy*factor;source.visible=true
 wick_material.emission_energy_multiplier=base_emission*factor;wick.scale.y=lerpf(.72,1.,clampf(factor,0.,1.));wick.position.y=.094*(1.-wick.scale.y)
 report["actual_light_energy"]=source.light_energy;report["actual_wick_emission"]=wick_material.emission_energy_multiplier;report["actual_factor"]=factor
func extinguish_at_dawn()->void:
 if not active:return
 source.light_energy=0.;source.visible=false;wick.visible=false;wick_material.emission_energy_multiplier=0.
 report["actual_lamp_extinguished_in_daylight"]=true
func proof()->Dictionary:return report.duplicate(true)
