extends "res://remake50/contact_branch.gd"
## R61 optional opt-in bedside adjustment before original strict signed R50.
## Nothing about contact, source route, hand receipt, sound, or ending is changed.
const ALIGN_PATH:="res://remake61/position_alignment.gd"
const EXPECTED_WRIST:=Vector3(1.925232,.640916,2.126026)
const PILLOW:=Vector3(3.37735,.45614,3.01571)
const REACH_DELTA:=Vector3(.005,.06,-.295)
const MAX_FROM_ORIGINAL:=.10
var alignment
var original_lock:Dictionary={}
var original_report:Dictionary={}
var original_anchor:=Vector3.ZERO
var signed_body:=Vector3.ZERO
var alignment_evidence:Dictionary={}
var align_retract_age:=0.
var actual_session_adapter_released:=false
func alignment_proof()->Dictionary:
 return alignment_evidence.duplicate(true)
func user_holds_alignment()->bool:
 if not is_instance_valid(game) or not game.active or game.qa or game.threat.failed or not game.bedside.active or game.next_flow.message_open or not game.body.is_on_floor():return false
 if not Input.is_physical_key_pressed(KEY_E):return false
 for key in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_Q,KEY_TAB,KEY_ESCAPE,KEY_F10]:
  if Input.is_physical_key_pressed(key):return false
 return true
func yaw_at(p:Vector3)->float:return atan2(PILLOW.x-p.x,PILLOW.z-p.z)
func source_direction_ok(p:Vector3,yaw:float)->bool:
 var d:Vector3=game.director.at-p
 var q:=Vector2(d.x,d.z)
 var r:=Basis(Vector3.UP,yaw)*REACH_DELTA
 var a:=Vector2(r.x,r.z)
 return q.length()>=.85 and q.length()<=1.85 and a.length()>=.10 and a.normalized().dot(q.normalized())>=.5
func actual_witness_for_alignment()->bool:
 # The original receipt is read-only. Re-evaluate every original still_valid
 # physical predicate (except its former player 45mm position lock), keeping
 # original source instance/seq, route/door, hidden and acoustic gate identical.
 var w=game.r47_witness
 var d=game.director
 var rest=game.rest_attempt
 var b:CharacterBody3D=game.body
 var p:=b.global_position
 if original_lock.is_empty() or original_report.is_empty() or w.locked!=original_lock or w.report!=original_report:return false
 if not game.active or not game.memory_discovered or not game.next_flow.message_acknowledged or game.next_flow.message_open or not game.bedside.active or not b.is_on_floor():return false
 if Vector2(p.x-original_anchor.x,p.z-original_anchor.z).length()>MAX_FROM_ORIGINAL+.0001 or not game.r47_hand.physical_context():return false
 if not is_instance_valid(d.source) or d.source.get_instance_id()!=int(original_lock.actual_source_id) or d.actual_step_count!=int(original_lock.sequence) or rest.near_sequence!=int(original_lock.sequence) or str(rest.phase)!="hold":return false
 var at:Vector3=d.at
 if not at.is_finite() or at.distance_to(original_lock.floor_source)>.025 or d.source.global_position.distance_to(at+Vector3(0.,.085,0.))>.05:return false
 if w.actual_mode(game)!=original_lock.mode or w.route_error(at,original_lock.points)>.055 or Vector2(p.x-at.x,p.z-at.z).length()>1.85:return false
 if game.r47_hand.locked_source.distance_to(at)>.025 or game.r47_hand.current_source.distance_to(at)>.025:return false
 return w.real_clear_ground(b,at) and w.actually_hidden(game.cam,b,at) and w.acoustics.blockage(game.cam.get_world_3d(),game.cam.global_position,d.source.global_position,b.get_rid(),1)<=.4000001
func candidate_pose_safe(p:Vector3)->bool:
 if not actual_witness_for_alignment():return false
 if not p.is_finite() or Vector2(p.x-original_anchor.x,p.z-original_anchor.z).length()>MAX_FROM_ORIGINAL+.0001:return false
 var desired:=yaw_at(p)
 var h=game.r47_hand
 var actual_yaw:float=h.torso_yaw
 if absf(angle_difference(actual_yaw,desired))>.09:return false
 return source_direction_ok(p,desired) and h.safe_world(p,actual_yaw,game.director.at) and h.safe_world(p,desired,game.director.at) and h.safe_world(p,lerp_angle(actual_yaw,desired,.5),game.director.at)
func sync_actual_hand()->bool:
 # Only the actual floor-supported body's demonstrated new pose may become
 # the current listening anchor; the original event lock is never edited.
 var h=game.r47_hand
 var b:CharacterBody3D=game.body
 var p:=b.global_position
 if not h.active or not b.is_on_floor() or not is_instance_valid(h.actor) or not h.physical_context():return false
 var desired:=yaw_at(p)
 var yaw:=rotate_toward(float(h.torso_yaw),desired,.035)
 if not h.safe_world(p,float(h.torso_yaw),h.locked_source) or not h.safe_world(p,yaw,h.locked_source) or not h.safe_world(p,lerp_angle(float(h.torso_yaw),yaw,.5),h.locked_source):return false
 if h.locked_source.distance_to(game.director.at)>.025:return false
 h.actor.global_transform=Transform3D(Basis(Vector3.UP,yaw),p-Vector3.UP*.52)
 h.anchor=p;h.torso_yaw=yaw;h.current_source=game.director.at
 h.pose_safe=h.apply_pose("reach",1.)
 h.ready=h.pose_safe and h.start_hand.distance_to(h.current_hand)>.10
 h.progress=1.;h.gesture="reach"
 if not h.pose_safe or not h.ready:return false
 game.bedside.actual_anchor=p
 return true
func cancel_alignment(why:String)->bool:
 last_reason=why;attempted=true
 if alignment and alignment.phase=="align":alignment.cancel(why)
 alignment_evidence={"actual_alignment":alignment.proof() if alignment else {},"actual_reason":why,"actual_original_witness_lock":original_lock.duplicate(true),"original_noncontact_intent_retained":true,"physical_contact":false}
 game.r47_retracting=false
 if game.bedside.active and game.body.is_on_floor() and game.r47_hand.active and alignment and alignment.floor_supported(game.body.global_position) and sync_actual_hand():
  phase="align_retract";align_retract_age=0.
 else:
  game.r47_hand.end();phase="finished"
 game.record("r61_actual_alignment_canceled_keeps_noncontact_only",alignment_evidence)
 release_runtime_bindings()
 return true
func begin(g:Node3D)->bool:
 if attempted or not is_instance_valid(g) or not g.r50_contact_record.is_empty() or g.qa:return false
 game=g
 var intent:Dictionary=g.r47_intent.status().persisted_decision
 if intent.get("intention")!="reach" or not g.r47_hand.active or not g.r47_hand.ready:return false
 if not pose.pose.data():return false
 signed_body=pose.pose.v(pose.pose.source.player_body)
 var p:Vector3=g.body.global_position
 original_lock=g.r47_witness.locked.duplicate(true)
 original_report=g.r47_witness.report.duplicate(true)
 original_anchor=g.bedside.actual_anchor
 if original_lock.is_empty() or original_report.is_empty() or not g.r47_witness.still_valid(g) or not user_holds_alignment():return cancel_alignment("original genuine near witness or held E lost")
 if Vector2(p.x-signed_body.x,p.z-signed_body.z).length()>MAX_FROM_ORIGINAL or absf(p.y-signed_body.y)>.005:return cancel_alignment("signed physical bedside anchor outside actual correction range")
 if not ResourceLoader.exists(ALIGN_PATH):return cancel_alignment("native adjustment helper unavailable")
 var s:=load(ALIGN_PATH) as Script
 if not s:return cancel_alignment("native adjustment helper unavailable")
 alignment=s.new()
 if not alignment.begin(g.body,signed_body,user_holds_alignment,candidate_pose_safe):return cancel_alignment(str(alignment.reason))
 phase="align"
 alignment_evidence={"actual_initial_body":p,"actual_signed_body":signed_body,"actual_original_witness_lock":original_lock.duplicate(true),"actual_original_witness_report":original_report.duplicate(true),"original_noncontact_intent_retained":true}
 g.record("r61_actual_held_E_allows_small_physical_alignment",alignment_evidence)
 return true
func visible_update()->void:
 if phase in ["align","align_retract"]:return
 super.visible_update()
func tick(dt:float)->void:
 if phase=="align_retract":
  align_retract_age+=maxf(0.,dt)
  if not game.r47_hand.active or align_retract_age>1.6 or not game.r47_hand.tick(dt,"",game.director.at) or game.r47_hand.progress<=.000001:
   game.r47_hand.end();phase="finished"
  return
 if phase!="align":
  var before_phase:=phase
  super.tick(dt)
  # Original R50 session.arm receives self. Its strong adapter variant and
  # this branch's strong session reference form a real RefCounted cycle.
  # Once the original contact phase has ended, no original context callback
  # can be used again. Preserve prior, live and receipt, release only handles.
  if before_phase=="contact" and phase!="contact":
   var had_adapter:bool=is_instance_valid(session.adapter)
   release_session_adapter()
   if had_adapter:game.record("r61_actual_contact_session_adapter_released",{"actual_session_phase":session.phase,"actual_adapter_cleared":session.adapter==null,"actual_readback_receipt":session.proof().get("contact_receipt",{}),"old_contact_flow_unchanged":true})
  if phase=="finished":release_runtime_bindings()
  return
 if not is_finite(dt) or dt<=0. or dt>.05 or not actual_witness_for_alignment() or not user_holds_alignment():
  cancel_alignment("actual retained witness or continued voluntary hold lost");return
 game.prompt.text="靠稳床边　|　松开 E 收手"
 if not alignment.step(dt):
  cancel_alignment(str(alignment.reason));return
 if not alignment.floor_supported(game.body.global_position) or not sync_actual_hand():
  cancel_alignment("actual body support/whole arm pose failed");return
 if alignment.phase!="arrived":return
 var p:Vector3=game.body.global_position
 var h=game.r47_hand
 var wrist_error:float=h.current_hand.distance_to(EXPECTED_WRIST)
 if not actual_witness_for_alignment() or Vector2(p.x-signed_body.x,p.z-signed_body.z).length()>.004 or absf(p.y-signed_body.y)>.005 or wrist_error>.006:
  cancel_alignment("original strict signed 4mm body / 6mm wrist contact pre-gates refused");return
 alignment_evidence.merge({"actual_alignment":alignment.proof(),"actual_signed_body":signed_body,"actual_body_error_m":Vector2(p.x-signed_body.x,p.z-signed_body.z).length(),"actual_wrist_error_m":wrist_error,"actual_original_witness_unchanged":game.r47_witness.locked==original_lock and game.r47_witness.report==original_report,"actual_current_bed_anchor":game.bedside.actual_anchor,"actual_current_hand_anchor":h.anchor,"physical_contact":false},true)
 game.record("r61_actual_alignment_arrived_original_strict_contact_preconditions",alignment_evidence)
 # From this point onward original source route, 61-step animation, actual
 # skin contact, native palm sound and receipt are exclusively the old R50.
 # The superclass attempts exactly once; no bypass or state injection.
 phase="idle"
 if not super.begin(game):
  if phase=="idle":cancel_alignment("original strict contact entry refused after native alignment")
 else:
  release_alignment_helper()
func release_alignment_helper()->void:
 if alignment:
  alignment.release_runtime_bindings()
  alignment=null
func release_session_adapter()->void:
 # Keep the exact original receipt and last computed surface proof. Only
 # references required by the now completed/aborted live verification end.
 if session:
  session.adapter=null
  session.game=null
  session.source_root=null
  session.hero_root=null
  session.p.clear()
  session.v.clear()
  actual_session_adapter_released=session.adapter==null
func release_runtime_bindings()->void:
 release_alignment_helper()
 release_session_adapter()

