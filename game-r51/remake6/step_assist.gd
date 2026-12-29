extends RefCounted
## Collision-tested small step climb for real player capsule; no teleport through walls.
## Godot PhysicsBody3D.test_move checks all three sweeps without moving the body.
static func climb(body:CharacterBody3D, horizontal:Vector3, max_step:float=.13)->bool:
 if horizontal.length()<.004 or not body.is_on_floor():return false
 var start:=body.global_transform
 var up:=Vector3(0,max_step+.012,0)
 if body.test_move(start,up):return false
 var elevated:=start; elevated.origin+=up
 # A footstep-length advance can clear a beveled minor sill, but every centimeter is collision tested.
 var forward:=horizontal.normalized()*maxf(horizontal.length(),.18)
 if body.test_move(elevated,forward):return false
 elevated.origin+=forward
 var down:=Vector3(0,-(max_step+.20),0)
 var landing:=KinematicCollision3D.new()
 if not body.test_move(elevated,down,landing,.001,false,3):return false
 if landing.get_normal().y<.65:return false
 var rise:=elevated.origin.y+landing.get_travel().y-start.origin.y
 if rise<.004 or rise>max_step+.008:return false
 # Only commit validated raised position and actual downward collision. No solid geometry is removed.
 body.global_transform=elevated
 body.move_and_collide(down,false,.001,false,3)
 body.velocity.y=0.
 return true
