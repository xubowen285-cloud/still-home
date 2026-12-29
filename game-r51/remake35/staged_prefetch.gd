extends RefCounted
## Reusable bounded one-outstanding native handoff. Exact packed scenes,
## meshes and shaders are loaded before a future scene beat, not synchronously
## on its interaction frame. Strong refs preserve actual imported resources.
var paths:PackedStringArray=[]
var refs:Array[Resource]=[]
var index:=0
var inflight:=false
var ready:=false
var error:=""
var clocks:Array[Dictionary]=[]
var request_us:=0
func configure(source_paths:PackedStringArray)->bool:
 if not paths.is_empty() or source_paths.is_empty():return false
 var seen:Dictionary={}
 for p in source_paths:
  if not p.begins_with("res://") or seen.has(p) or not ResourceLoader.exists(p):return false
  seen[p]=true
 paths=source_paths.duplicate();return true
func poll()->bool:
 if ready or not error.is_empty():return ready
 if index>=paths.size():ready=true;return true
 var p:=paths[index]
 if not inflight:
  request_us=Time.get_ticks_usec()
  var e:=ResourceLoader.load_threaded_request(p,"",false)
  if e!=OK:error="request failed: "+p;return false
  inflight=true;return false
 var status:=ResourceLoader.load_threaded_get_status(p)
 if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return false
 if status!=ResourceLoader.THREAD_LOAD_LOADED:error="actual load failed: "+p;return false
 var before:=Time.get_ticks_usec()
 var r:=ResourceLoader.load_threaded_get(p)
 if not r:error="actual resource missing: "+p;return false
 refs.append(r);clocks.append({"path":p,"ready_ms":float(before-request_us)*.001,"get_us":Time.get_ticks_usec()-before,"actual_type":r.get_class()})
 index+=1;inflight=false;return false
func proof()->Dictionary:
 return {"ready":ready,"completed":index,"total":paths.size(),"error":error,"maximum_simultaneous_requests":1,"actual_resources":clocks.duplicate(true)}
