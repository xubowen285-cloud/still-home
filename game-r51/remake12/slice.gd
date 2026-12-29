extends "res://remake12/native_room_base.gd"
## R12 causal native candidate: the second bowl moves on its own only when the player
## can actually see it. The E button does not cause the supernatural sound.
## Independent from the R10 default and saved state; keep current native R10 geometry
## as a baseline until the new quality-controlled asset chunk is verified.
var second:MeshInstance3D
var second_point:=Vector3.ZERO
var second_rest:=Vector3.ZERO
var second_rest_rotation:=Vector3.ZERO
var looking_time:=0.
var supernatural_time:=-1.
var second_seen:=false
var second_started:=false
func _ready()->void:
 super._ready()
 if not active:return
 save_path=OS.get_user_data_dir().path_join('r12_first_watch.cfg')
 print('R12 portable save path ',save_path)
 second=house.find_child('R10_Second_Bowl',true,false) as MeshInstance3D
 if not second:
  stop('R12 requires actual second ceramic scanned mesh');return
 var bounds:AABB=second.global_transform*second.get_aabb()
 second_point=bounds.get_center()
 second_rest=second.global_position;second_rest_rotation=second.global_rotation
 if stage=='arrival':
  # Player has their own key; father's last departure establishes the home's solitude.
  say('爸：我刚走，门锁好了。奶奶的照片在进门左边，替我陪她一会儿。',8.)
 elif stage=='heard':echo_delay=1.35
 elif stage=='ended':second_seen=true
func restore()->void:
 save_path=OS.get_user_data_dir().path_join('r12_first_watch.cfg')
 var f:=ConfigFile.new()
 if f.load(save_path)==OK:
  var state:=str(f.get_value('progress','stage','arrival'));stage=state if state in ['arrival','heard','ended'] else 'arrival'
  if stage=='heard':echo_delay=1.35
func interact()->void:
 if stage=='arrival' and near(portrait,2.0):
  stage='heard';echo_delay=1.25;say('奶奶，我回来了。',2.4);save()
 elif stage=='heard' and second_seen and near(second_point,1.85):
  stage='ended';say('这只碗，她每次都会给我留着。',4.5);save()
func sound_event()->void:
 # Greeting's first reply originates from the table but is not caused by touching either bowl.
 ceramic.position=bowl_point;ceramic.play();sound_events+=1;bowl_time=0.
func real_clear_look_point()->bool:
 if not near(second_point,2.1) or cam.is_position_behind(second_point):return false
 var view_size:=cam.get_viewport().get_visible_rect().size
 if view_size.x<2 or view_size.y<2:return false
 var uv:=cam.unproject_position(second_point)/view_size
 if uv.x<.12 or uv.x>.88 or uv.y<.12 or uv.y>.88:return false
 var exceptions:Array[RID]=[body.get_rid()]
 var queries:=PhysicsRayQueryParameters3D.create(cam.global_position,second_point,1,exceptions)
 var hit:=body.get_world_3d().direct_space_state.intersect_ray(queries)
 # The collision table top is below the bowl, so the ray to its raised ceramic should be clear.
 return hit.is_empty()
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active or second==null:return
 # No arbitrary timer after greeting: the player needs to reach the table and truly look
 # at the existing ceramic from inside the room; seeing it is the causal event trigger.
 if stage=='heard' and sound_events>=1 and not second_started:
  looking_time=looking_time+dt if real_clear_look_point() else 0.
  if looking_time>=.32:
   second_started=true;supernatural_time=0.
   ceramic.position=second_point;ceramic.play();sound_events+=1
 if supernatural_time>=0.:
  supernatural_time+=dt
  var t:=minf(supernatural_time/.72,1.)
  # A small autonomous slide on the actual horizontal tabletop, no levitation or camera lock.
  var shift:=Vector3(-.058*t*t*(3.-2.*t),.0007*sin(t*PI),0.)
  second.global_position=second_rest+shift;second.global_rotation=second_rest_rotation+Vector3(0,.04*t,0)
  if t>=1.:
   supernatural_time=-1.;second_seen=true;second_point=(second.global_transform*second.get_aabb()).get_center()
 if prompt:
  prompt.text='E　看看奶奶的遗照' if stage=='arrival' and near(portrait,2.0) else 'E　看看这只碗' if stage=='heard' and second_seen and near(second_point,1.85) else ''
