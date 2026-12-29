extends RefCounted
## One independent spatial Foley source. World-space physics samples five nearby source points.
## The gain/filter merely approximate transmission; this is not a full acoustic wave solver.
const OPEN_CUTOFF:=14000.
const BLOCKED_CUTOFF:=1650.
const LOSS_DB:=9.
const ATTACK_SECONDS:=.11
const RELEASE_SECONDS:=.25
const SIDE_RADIUS:=.18
const VERTICAL_RADIUS:=.12
var bus_name:=""
var source_player:AudioStreamPlayer3D
var old_bus:StringName
var low:AudioEffectLowPassFilter
var smoothed:=0.
var mounted:=false
func install(name:String,p:AudioStreamPlayer3D)->bool:
 if mounted or name.is_empty() or name=="Master" or not is_instance_valid(p) or AudioServer.get_bus_index(name)>=0:return false
 source_player=p;old_bus=p.bus;bus_name=name
 var idx:=AudioServer.bus_count;AudioServer.add_bus();AudioServer.set_bus_name(idx,bus_name);AudioServer.set_bus_send(idx,"Master")
 low=AudioEffectLowPassFilter.new();low.cutoff_hz=OPEN_CUTOFF;AudioServer.add_bus_effect(idx,low)
 # Modest room tail from the earlier independently tested acoustic prototype, not horror stingers.
 var rev:=AudioEffectReverb.new();rev.room_size=.27;rev.damping=.67;rev.wet=.10;rev.dry=1.;AudioServer.add_bus_effect(idx,rev)
 AudioServer.set_bus_volume_db(idx,0.);p.bus=bus_name;smoothed=0.;mounted=true;return true
func blockage(world:World3D,listener:Vector3,position:Vector3,exclude:RID,mask:int)->float:
 if not world or listener.distance_squared_to(position)<.0001:return 0.
 var side:Vector3=(position-listener).cross(Vector3.UP).normalized()
 if side.length_squared()<.1:side=Vector3.RIGHT
 var exceptions:Array[RID]=[]
 if exclude.is_valid():exceptions.append(exclude)
 var offsets:Array[Vector3]=[Vector3.ZERO,side*SIDE_RADIUS,-side*SIDE_RADIUS,Vector3.UP*VERTICAL_RADIUS,Vector3.DOWN*VERTICAL_RADIUS]
 var blocked:=0
 for offset in offsets:
  var ray:=PhysicsRayQueryParameters3D.create(listener,position+offset,mask,exceptions)
  ray.collide_with_areas=false;ray.collide_with_bodies=true
  if not world.direct_space_state.intersect_ray(ray).is_empty():blocked+=1
 return float(blocked)/float(offsets.size())
func tick(world:World3D,listener:Vector3,position:Vector3,exclude:RID,mask:int,dt:float)->Dictionary:
 var fraction:=blockage(world,listener,position,exclude,mask)
 var tau:=ATTACK_SECONDS if fraction>smoothed else RELEASE_SECONDS
 smoothed=lerpf(smoothed,fraction,1.-exp(-maxf(dt,0.)/tau))
 var cutoff_hz:=exp(lerpf(log(OPEN_CUTOFF),log(BLOCKED_CUTOFF),smoothed))
 var attenuation:=-LOSS_DB*smoothed
 if mounted:
  var idx:=AudioServer.get_bus_index(bus_name)
  if idx>=1:
   low.cutoff_hz=cutoff_hz;AudioServer.set_bus_volume_db(idx,attenuation)
 return {"blocked_fraction":fraction,"smoothed":smoothed,"cutoff_hz":cutoff_hz,"attenuation_db":attenuation}
func close()->void:
 if not mounted:return
 if is_instance_valid(source_player):source_player.bus=old_bus
 var idx:=AudioServer.get_bus_index(bus_name)
 if idx>=1:AudioServer.remove_bus(idx)
 source_player=null;low=null;bus_name="";mounted=false
