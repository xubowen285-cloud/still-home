extends "res://remake16/acoustic_native.gd"
## Same original five-ray acoustic kernel; exclude this sound's own thin
## paper-prop gameplay capsule, not any scenery or other actors.
var prop_rid:=RID()
func blockage(world:World3D,listener:Vector3,position:Vector3,exclude:RID,mask:int)->float:
 if not world or listener.distance_squared_to(position)<.0001:return 0.
 var side:Vector3=(position-listener).cross(Vector3.UP).normalized()
 if side.length_squared()<.1:side=Vector3.RIGHT
 var exceptions:Array[RID]=[]
 if exclude.is_valid():exceptions.append(exclude)
 if prop_rid.is_valid():exceptions.append(prop_rid)
 var offsets:Array[Vector3]=[Vector3.ZERO,side*SIDE_RADIUS,-side*SIDE_RADIUS,Vector3.UP*VERTICAL_RADIUS,Vector3.DOWN*VERTICAL_RADIUS]
 var blocked:=0
 for offset in offsets:
  var ray:=PhysicsRayQueryParameters3D.create(listener,position+offset,mask,exceptions)
  ray.collide_with_areas=false;ray.collide_with_bodies=true
  if not world.direct_space_state.intersect_ray(ray).is_empty():blocked+=1
 return float(blocked)/float(offsets.size())