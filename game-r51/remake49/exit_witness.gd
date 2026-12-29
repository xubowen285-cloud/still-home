extends RefCounted
## Verify post-exit world and player geometry, not dialogue or a QA flag.
const MOD=preload("res://remake48/cabin_geometry.gd")
func inspect(cabin)->Dictionary:
 if not cabin.installed or cabin.is_seated() or not is_instance_valid(cabin.body):return {}
 var b:CharacterBody3D=cabin.body
 var p:=b.global_position
 var actual:Variant=cabin.proof().get("actual_exit_returned")
 if not actual is Vector3 or actual.distance_to(p)>.001:return {}
 if not cabin.car.visible or (cabin.car_collision.collision_layer&1)==0 or cabin.cabin.visible:return {}
 if (b.collision_mask&1)==0 or (b.collision_mask&MOD.C)!=0:return {}
 var cap:=cabin.shell.shape as CapsuleShape3D
 if not cap or absf(cap.radius-.21)>.001 or absf(cap.height-1.68)>.006:return {}
 var physics:=b.get_world_3d().direct_space_state
 var hit:=physics.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.05,p-Vector3.UP*.12,1,[b.get_rid()]))
 if hit.is_empty() or absf(Vector3(hit.position).y-p.y)>.025 or Vector3(hit.normal).y<.8:return {}
 var q:PhysicsShapeQueryParameters3D=cabin.query(cap,cabin.shell.global_position+Vector3.UP*.02,1,.006)
 if not physics.intersect_shape(q,8).is_empty():return {}
 var bound:AABB=cabin.car.global_transform*cabin.car.get_aabb()
 if bound.grow(cap.radius+.018).has_point(p+Vector3.UP*.7):return {}
 return {"actual_grounded_exit":true,"position":p,"ground_position":hit.position,"ground_normal":hit.normal,"capsule_height":cap.height,"car_visible":true}
