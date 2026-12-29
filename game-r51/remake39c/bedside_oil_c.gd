extends "res://remake39b/bedside_oil.gd"
## The actual R39b frame/ROI proof showed warm empty wall much stronger than
## paper: front surface normals faced away from the old rear-lateral wick.
## This only repositions the same grounded low lamp at the measured earlier
## physical candidate. Nothing else receives an exposure or color boost.
const C_BASE:=Vector3(.95,0.,2.50)
func install(host:Node3D)->bool:
 if not super.install(host):return false
 lamp.global_position=C_BASE+Vector3(0.,.012,0.);blocker.global_position=C_BASE+Vector3(0.,.10,0.)
 base_energy=.28
 report["lamp_base"]=lamp.global_position;report["actual_wick_source"]=source.global_position;report["distance_to_paper_m"]=C_BASE.distance_to(PAPER)
 report["actual_previous_floor"]=FLOOR;report["actual_revised_floor"]=C_BASE;report["actual_lamp_group_mesh_material_reused"]=true;report["local_empty_wall_hotspot_reduction_candidate"]=true
 return true
func validate_floor()->bool:
 if active:return true
 if not is_instance_valid(lamp) or not is_instance_valid(source):return false
 var body:=game.get("body") as CharacterBody3D
 if not body:return false
 var world:=body.get_world_3d().direct_space_state;var ex:Array[RID]=[body.get_rid(),blocker.get_rid()]
 for offset in [Vector3.ZERO,Vector3(.09,0.,0.),Vector3(-.09,0.,0.),Vector3(0.,0.,.09),Vector3(0.,0.,-.09)]:
  var pt:Vector3=C_BASE+offset
  var query:=PhysicsRayQueryParameters3D.create(pt+Vector3(0.,.10,0.),pt-Vector3(0.,.09,0.),1,ex)
  var hit:=world.intersect_ray(query)
  if hit.is_empty() or absf(float(hit.position.y)-C_BASE.y)>.028 or float(hit.normal.y)<.85:return false
 var query:=PhysicsShapeQueryParameters3D.new();var shape:=CylinderShape3D.new();shape.radius=.10;shape.height=.19;query.shape=shape;query.transform=Transform3D(Basis.IDENTITY,C_BASE+Vector3(0.,.115,0.));query.collision_mask=1;query.exclude=ex;query.collide_with_areas=false;query.collide_with_bodies=true
 if not world.intersect_shape(query,1).is_empty() or C_BASE.distance_to(PAPER)<.85:return false
 blocker.collision_layer=1;lamp.show();active=true;set_factor(1.)
 report["actual_five_floor_rays_clear"]=true;report["actual_lamp_body_clear"]=true;report["physical_blocker_enabled"]=true;return true
