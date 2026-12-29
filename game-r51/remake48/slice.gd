extends "res://remake47/slice.gd"
## Author's final question happens in a parked, physically supported 3D
## passenger seat. Never drive or infer that a bedside gesture was a touch.
const R48_FLOW=preload("res://remake48/cabin_story_flow.gd")
const R48_TX=preload("res://remake48/cabin_checkpoint_transaction.gd")
const R48_GEOMETRY=preload("res://remake48/cabin_geometry.gd")
const R48_CLOTH=preload("res://remake48/cabin_cloth_foley.gd")
const R48_ACTORS_PATH:="res://remake48/parked_cabin_actors.gd"
const R48_OFFER_LINE:="爸：早上买了包子。"
const R48_HAND_LINE:="爸：手上还有油，袖子别沾上了。"
const R48_FILE:="r48_first_night.cfg"
var r48_story=R48_FLOW.new()
var r48_cabin=R48_GEOMETRY.new()
var r48_actors
var r48_cloth=R48_CLOTH.new()
var r48_cloth_ready:=false
var r48_install_attempted:=false
var r48_ready:=false
var r48_pending:=0
var r48_restore_refusal:=""
var r48_old_father:Dictionary={}
var r48_last_phase:="outside"
var r48_trace:Dictionary={}
var r48_handle_ready:=false
var r48_handle_poll:=0.
var r48_offer_started:=false
var r48_offer_attempted:=false
var r48_offer_failed:=false
var r48_invite_remaining:=0.
func r47_final_path()->String:
 var safe:String=r47_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var dir:=DirAccess.open(safe.path_join("userdata"))
 if not dir or dir.is_link(R48_FILE) or dir.dir_exists(R48_FILE):return ""
 return safe.path_join("userdata").path_join(R48_FILE)
func restore()->void:
 super.restore()
 var path:=r47_final_path();var cfg:=ConfigFile.new()
 if path.is_empty() or cfg.load(path)!=OK:return
 var row:Variant=cfg.get_value("r47","r48_cabin",{})
 if row is Dictionary and row.is_empty():return
 var actual_dawn:bool=dawn.phase!="night" and rest_attempt.survived and memory_discovered and next_flow.message_acknowledged
 # Default outside row is also valid in pre-dawn checkpoints. Only invite or
 # later content requires the verified inherited morning/story.
 if not row is Dictionary or not r48_story.restore(row,actual_dawn or not bool(row.get("invited",false))):
  r48_restore_refusal="invalid or unsupported cabin record";return
 if r48_story.invited:
  if r48_story.answer_acknowledged!=(dawn.phase=="closed"):
   r48_restore_refusal="cabin answer conflicts with inherited closure";r48_story=R48_FLOW.new();r47_tx.cabin_story=r48_story;return
  if not r48_story.answer_acknowledged:
   dawn.phase="contact";dawn.conversation_age=DAY_FLOW.INVITE_DWELL
func save()->bool:
 if qa:return true
 if not super.save():return false
 if threat.failed:return true
 var cfg:=ConfigFile.new()
 return cfg.load(r47_final_path())==OK and cfg.get_value("r47","r48_cabin",{})==r48_story.snapshot()
func label(top:float,bottom:float,size:int)->Label:
 var l:=super.label(top,bottom,size);var ft:=load("res://remake48/font/FirstNightR48.otf") as Font
 if ft:l.add_theme_font_override("font",ft)
 return l
func _ready()->void:
 r47_tx=R48_TX.new();r47_tx.cabin_story=r48_story
 super._ready()
func r48_install()->void:
 if r48_install_attempted:return
 r48_install_attempted=true
 if not ResourceLoader.exists(R48_ACTORS_PATH) or not r48_cabin.install(self,day_world):
  record("r48_actual_cabin_unavailable_old_dawn_route_retained",{"geometry":r48_cabin.proof(),"fallback_is_not_r48_conversation":true})
  if r48_story.invited:stop("R48 saved cabin content unavailable; existing save untouched")
  return
 var script:=load(R48_ACTORS_PATH) as Script
 if not script:
  if r48_story.invited:stop("R48 saved cabin actor script unavailable; existing save untouched")
  return
 r48_actors=script.new()
 if not r48_actors.install(r48_cabin.cabin,r48_cabin.bao):
  record("r48_actual_actor_unavailable_old_dawn_route_retained",{"geometry":r48_cabin.proof(),"actors":r48_actors.proof(),"fallback_is_not_r48_conversation":true})
  if r48_story.invited:stop("R48 saved cabin actor unavailable; existing save untouched")
  return
 r48_cloth_ready=r48_cloth.install(r48_cabin.cabin)
 r48_ready=true
 record("r48_original_geometry_and_actor_resources_ready",{"geometry":r48_cabin.proof(),"actors":r48_actors.proof(),"same_world_parked_only":true,"original_cloth_ready":r48_cloth_ready,"restore_refusal":r48_restore_refusal})
func request_dawn_contact()->bool:
 if not r48_ready:return super.request_dawn_contact()
 if not day_enabled or not day_world.father_contact():return false
 if not r48_story.invited and dawn.contact(true):
  if not r48_story.invite(true):return false
  r48_invite_remaining=DAY_FLOW.INVITE_DWELL
  record("r48_author_father_invitation_at_actual_original_car",{"geometry":day_world.proof(),"author_text":INVITE,"no_identity_resolution":true})
 return true
func r48_readable(p:Vector3,center:float=.60)->bool:
 if not r48_cabin.is_seated() or not p.is_finite():return false
 var to:=p-cam.global_position;var d:=to.length()
 if d<=.18 or d>1.55 or -cam.global_basis.z.dot(to/d)<center or not cam.is_position_in_frustum(p):return false
 var hit:=body.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position,p,body.collision_mask,[body.get_rid()]))
 return hit.is_empty() or Vector3(hit.get("position",Vector3.INF)).distance_to(p)<.035
func r48_hide_standing_father()->void:
 var person:=day_world.father as Node3D;var collider:=day_world.father_collision as StaticBody3D
 r48_old_father={"visible":person.visible,"layer":collider.collision_layer,"mask":collider.collision_mask}
 person.hide();collider.collision_layer=0;collider.collision_mask=0
func r48_restore_standing_father()->void:
 if r48_old_father.is_empty():return
 day_world.father.visible=bool(r48_old_father.visible)
 day_world.father_collision.collision_layer=int(r48_old_father.layer);day_world.father_collision.collision_mask=int(r48_old_father.mask);r48_old_father.clear()
func r48_board()->bool:
 if not r48_ready or not r48_story.invited or r48_story.seated:return false
 if not r48_cabin.can_enter():return false
 if not r48_cabin.enter():return false
 if not r48_story.board(true,true,true):r48_cabin.exit();return false
 r48_hide_standing_father();r48_pending=0;r48_offer_started=false;r48_offer_attempted=false;r48_offer_failed=false;r48_invite_remaining=0.
 feet.stop();subtitle.text="";subtitle_time=0.
 record("r48_voluntary_passenger_board_parked_same_car",{"geometry":r48_cabin.proof(),"state":r48_story.status(),"explicit_seated_cut_not_continuous_door_animation":true})
 save();return true
func r48_leave()->bool:
 if not r48_story.seated or not r48_cabin.can_exit():return false
 if not r48_cabin.exit():return false
 r48_story.exit(true);r48_cloth.cancel();r48_restore_standing_father();r48_actors.stop_offer();r48_offer_started=false;r48_offer_attempted=false;r48_offer_failed=false
 r48_pending=0;subtitle.text="";subtitle_time=0.
 if dawn.phase!="closed":dawn.phase="contact";dawn.conversation_age=DAY_FLOW.INVITE_DWELL
 record("r48_voluntary_safe_exit_actual_ground_and_car_restored",{"geometry":r48_cabin.proof(),"state":r48_story.status()});save();return true
func interact()->void:
 if r48_cabin.is_seated() or r48_ready and day_enabled and r48_story.invited:
  r48_pending=KEY_E;return
 super.interact()
func _unhandled_input(event:InputEvent)->void:
 if r48_cabin.is_seated() and not qa:
  if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
   body.rotate_y(-event.relative.x*.0022);head.rotation.x=clampf(head.rotation.x-event.relative.y*.0022,-1.42,1.42);return
  if event is InputEventKey and event.pressed and not event.echo:
   match event.physical_keycode:
    KEY_E,KEY_Q,KEY_F:r48_pending=event.physical_keycode
    KEY_ESCAPE:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
    KEY_F10:
     if save():get_tree().quit()
  return
 super._unhandled_input(event)
func r48_tick_seated(dt:float)->void:
 if not r48_cabin.tick_seated():stop("R48 actual seat/body invariants lost");return
 var father_visible:bool=r48_readable(r48_actors.father_target())
 var actual_bun_visible:bool=r48_readable(r48_actors.offer_target())
 if r48_story.phase=="seated" and not r48_offer_attempted and father_visible:
  r48_offer_attempted=true;r48_offer_started=r48_actors.begin_offer()
  if not r48_offer_started:record("r48_actual_offer_refused_player_can_exit",{"actor":r48_actors.proof(),"no_fake_held_object":true})
  elif r48_cloth_ready:
   var start:Vector3=r48_actors.proof().get("actual_father_wrist_local",Vector3.INF)
   if start.is_finite():r48_cloth.begin(r48_cabin.cabin.to_global(start))
 var actual_actor_tick:bool=r48_actors.tick(dt)
 var witness:Dictionary=r48_actors.proof()
 var wrist:Vector3=witness.get("actual_father_wrist_local",Vector3.INF)
 if r48_cloth_ready and wrist.is_finite() and r48_cloth.tick(r48_cabin.cabin.to_global(wrist),actual_actor_tick and bool(witness.get("actual_spatial_support",false))):
  sound_events+=1;record("r48_original_actual_father_cloth_at_moving_wrist",r48_cloth.proof())
 if r48_offer_started and not actual_actor_tick and r48_story.phase in ["seated","offered"] and not r48_offer_failed:
  r48_offer_failed=true;r48_cloth.cancel();record("r48_actual_offer_motion_refused_before_choice",{"actor":witness,"physical_exit_remains":true})
 if not r48_offer_failed and r48_story.phase=="seated" and r48_story.show_offer(bool(witness.get("actual_held",false)),actual_bun_visible):
  record("r48_father_actual_bun_offer_readable",{"actual_actor":witness,"state":r48_story.status(),"text":R48_OFFER_LINE,"no_forced_transfer":true})
 if r48_story.phase=="taking" and r48_story.complete_take(bool(witness.get("actual_player_grip",false)),bool(witness.get("transfer_verified",false))):
  record("r48_actual_player_received_bun",{"actual_actor":witness,"state":r48_story.status(),"not_eaten":true});save()
 var action:=r48_pending;r48_pending=0
 if action==KEY_F:
  if r48_leave():return
 elif action==KEY_E:
  if r48_story.phase=="offered" and not r48_offer_failed and actual_bun_visible and r48_actors.request_take():
   r48_story.request_take(true)
  elif r48_story.phase=="answer" and r48_story.finish(father_visible):
   dawn.phase="closed";dawn.conversation_age=DAY_FLOW.ANSWER_DWELL
   record("r48_actual_original_unresolved_father_answer_acknowledged",{"actor":witness,"state":r48_story.status(),"author_text":ANSWER,"no_identity_resolution":true});save()
 elif action==KEY_Q and not r48_offer_failed and r48_story.ask(father_visible):
  # Father withdraws the still-held food along the exact verified path.
  var actual_reverse:bool=false
  if r48_story.offer_outcome=="not_taken" and bool(witness.get("actual_held",false)):
   actual_reverse=r48_actors.withdraw_offer()
   if actual_reverse and r48_cloth_ready and wrist.is_finite():r48_cloth.begin(r48_cabin.cabin.to_global(wrist))
  record("r48_actual_player_chooses_original_question",{"actor":witness,"state":r48_story.status(),"author_text":QUESTION,"actual_reverse_with_held_bun_started":actual_reverse});save()
 r48_story.tick(dt,father_visible)
 if r48_story.phase!=r48_last_phase:
  if r48_story.phase=="answer":record("r48_actual_original_father_ambiguous_answer",{"actor":witness,"state":r48_story.status(),"author_text":ANSWER});save()
  r48_last_phase=r48_story.phase
 subtitle.text=R48_OFFER_LINE if r48_story.phase=="offered" else R48_HAND_LINE if r48_story.phase=="received" else QUESTION if r48_story.phase=="question" else ANSWER if r48_story.phase=="answer" else ""
 subtitle_time=.26 if not subtitle.text.is_empty() else 0.
 var p:="F　下车"
 if r48_story.phase=="seated" and not r48_offer_attempted:p="看向爸爸　|　"+p
 elif r48_story.phase=="offered" and not r48_offer_failed:
  p=("E　接过　|　" if bool(witness.get("take_available",false)) and actual_bun_visible else "")+("Q　追问　|　" if father_visible else "")+p
 elif r48_story.phase=="received" and father_visible:p="Q　追问　|　"+p
 elif r48_story.phase=="answer" and father_visible and r48_story.age>=R48_FLOW.ANSWER_READ:p="E　结束谈话　|　"+p
 prompt.text=p
 r48_trace={"state":r48_story.status(),"geometry":r48_cabin.proof(),"actual_actor":witness,"father_readable":father_visible,"bun_readable":actual_bun_visible,"actual_cloth":r48_cloth.proof(),"same_parked_world":true}
func _physics_process(dt:float)->void:
 if r48_cabin.is_seated():r48_tick_seated(dt);return
 super._physics_process(dt)
 if not active or not day_enabled:return
 if not r48_install_attempted:r48_install()
 if not r48_ready or not r48_story.invited:return
 if r48_invite_remaining>0.:
  r48_invite_remaining=maxf(0.,r48_invite_remaining-dt);subtitle.text=INVITE;subtitle_time=.26
 if r48_pending==KEY_E:
  r48_pending=0
  if r48_board():return
  if day_world.can_open():day_world.request_open()
 r48_handle_poll-=dt
 if r48_handle_poll<=0.:
  r48_handle_poll=.18;r48_handle_ready=r48_cabin.can_enter()
 if r48_handle_ready:prompt.text="E　上车"
 elif not day_world.can_open() and dawn.phase!="closed":prompt.text="去车门处。"
