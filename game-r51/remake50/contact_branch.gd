extends RefCounted
## Optional second held-E action after the existing genuine noncontact reach.
## One real source, no forced camera, no world-space teleport, no identity claim.
const TRANS=preload("res://remake50/transition_runtime.gd")
const SESSION=preload("res://remake50/physical_contact_session.gd")
const RECEIPT=preload("res://remake50/contact_receipt.gd")
const DURATION:=1.2
var pose=TRANS.new()
var session=SESSION.new()
var game:Node3D
var phase:="idle"
var lower:=0.
var attempted:=false
var saved:=false
var age:=0.
var retry:=0.
var hand_progress:=1.
var original_stance:=Vector3.ZERO
var last_reason:=""
func active()->bool:return phase!="idle" and phase!="finished"
func begin(g:Node3D)->bool:
 if attempted or not is_instance_valid(g) or not g.r50_contact_record.is_empty() or g.qa:return false
 attempted=true;game=g
 var intent:Dictionary=g.r47_intent.status().persisted_decision
 if intent.get("intention")!="reach" or not g.r47_hand.active or not g.r47_hand.ready:return false
 if not pose.pose.data():return false
 var expected:Vector3=pose.pose.v(pose.pose.source.player_body)
 var p:Vector3=g.body.global_position
 if Vector2(p.x-expected.x,p.z-expected.z).length()>.004 or absf(p.y-expected.y)>.005:return false
 if g.entity.is_shown() and not g.entity.can_hide_unseen(g.director.at):return false
 if not g.director.contact_route.begin(g,g.director,int(intent.near_sequence)):return false
 if g.entity.is_shown() and not g.entity.suspend_hidden(g.director.at,"deliberate actual E contact approach, hidden at original root"):
  g.director.contact_route.cancel("actual visible actor could not safely suspend");phase="return";return false
 if not pose.prepare(g.r47_hand.actor,g.entity.shape,g.body,[g.r39_entity_body.get_rid()]):
  g.director.contact_route.cancel("actual original rig or ground sample failed");last_reason=pose.proof().get("reason","");phase="return";return false
 original_stance=p;phase="approach";age=0.;lower=0.;hand_progress=1.
 g.record("r50_voluntary_continue_reach_actual_source_route",{"route":g.director.contact_route.proof(),"existing_noncontact_intent_retained":true,"no_contact_claim":true})
 return true
func visible_update()->void:
 # Reuse exactly one original visible model and one collider. During the
 # hidden approach its transform tracks real source, and it manifests only
 # at an actually reached unobserved anchor.
 if not active():return
 var entity=game.entity
 if phase in ["approach","return"] and not entity.is_shown():
  entity.shape.global_position=game.director.at
  game.r39_entity_body.collision_layer=0
 else:
  var shown:bool=entity.is_shown()
  game.r39_entity_body.global_position=entity.shape.global_position+Vector3(0,.75,0)
  game.r39_entity_body.collision_layer=4 if shown else 0
func actual_contact_context(g:Node3D,source:Node3D,hero:Node3D)->Dictionary:
 if g!=game or phase!="contact" or source!=g.entity.shape or hero!=g.r47_hand.actor or not g.director.contact_route.arrived(g,g.director):return {}
 var w:Dictionary=pose.proof()
 var d:Dictionary=pose.pose.source
 var expected:Vector3=pose.pose.v(d.player_body)
 if not w.get("pass",false) or absf(float(w.get("progress",0.))-1.)>.00001:return {}
 if Vector2(g.body.global_position.x-expected.x,g.body.global_position.z-expected.z).length()>.004 or absf(g.body.global_position.y-expected.y)>.005:return {}
 # Only the signed exact final pair is eligible: sampled whole original
 # hands/clothes have no source penetration and >19mm non-target margin.
 if float(d.non_target_minimum_vertex_gap_m)<.019 or int(d.non_target_below_2p5mm)!=0 or int(d.actual_hand_crossing_pairs)!=0:return {}
 if absf(float(w.actual_bone_root_correction_m))>.002:return {}
 if not g.r47_hand.active or not g.r47_hand.pose_safe or g.r47_hand.current_hand.distance_to(Vector3(1.925232,.640916,2.126026))>.006:return {}
 return {"actual_ground_support":w.actual_ground_support,"actual_source_path":true,"actual_body_sweep":w.actual_body_sweep,"actual_nonhand_nonpenetration":true,"scope":"native exact signed final pose and original verified non-target source margins; continuous GPU visual not claimed"}
func player_holding()->bool:
 return game.active and not game.threat.failed and game.bedside.active and not game.next_flow.message_open and game.body.is_on_floor() and game.body.global_position.distance_to(original_stance)<=.006 and Input.is_physical_key_pressed(KEY_E)
func abort(why:String)->void:
 last_reason=why
 if phase=="approach":phase="return";game.director.contact_route.cancel(why)
 elif phase in ["lower","contact"]:phase="raise"
func move_own_hand(dt:float)->void:
 if hand_progress<=0.:return
 if not game.r47_hand.active:return
 hand_progress=maxf(0.,hand_progress-dt/1.45)
 if game.bedside.active and game.body.global_position.distance_to(original_stance)<=.015:
  game.r47_hand.apply_pose("reach",hand_progress)
 if hand_progress<=.00001 or not game.bedside.active:game.r47_hand.end()
func tick(dt:float)->void:
 if not active() or not is_finite(dt) or dt<=0. or dt>.05:return
 age+=dt;retry=maxf(0.,retry-dt)
 if phase in ["approach","lower","contact"] and (not player_holding() or age>8.):abort("voluntary release, actual posture changed or actual window elapsed")
 match phase:
  "approach":
   game.prompt.text="保持伸手　|　松开 E 收手"
   if game.director.contact_route.phase=="returning" or game.director.contact_route.phase=="returned":phase="return"
   elif game.director.contact_route.arrived(game,game.director) and not game.director.is_observed(game,game.director.at):
    var entity=game.entity
    entity.shape.global_position=game.director.at
    if pose.update(0.,game.director.at):
     entity.shape.show();phase="lower";lower=0.
     game.record("r50_original_source_arrives_behind_actual_player",{"actual_source":game.director.contact_route.proof(),"no_camera_lock":true,"actual_ground_pose":pose.proof()})
    else:abort("actual grounding/room refused lower pose")
  "lower":
   game.prompt.text="继续按住 E　|　松开 E 收手"
   var next:=minf(1.,lower+dt/DURATION)
   if not pose.update(next,game.director.at):abort("actual old-room body sweep stopped")
   else:
    lower=next
    if lower>=.999999:
     phase="contact"
     if not session.arm(game,pose.pose.registered.hero_spec,pose.pose.registered.visitor_spec,self):abort("actual source/finger context refused")
  "contact":
   game.prompt.text="继续按住 E　|　松开 E 收手"
   if session.phase=="armed":session.tick(dt)
   if session.phase=="aborted":abort(session.reason)
   elif session.phase=="witnessed" and retry<=0.:
    var actual:Dictionary=session.receipt
    if RECEIPT.new().valid(actual,game.r47_intent.status().persisted_decision):
     game.r50_contact_record=actual.duplicate(true)
     if game.save() and session.commit(game.r50_contact_record):
      game.sound_events+=1;saved=true
      game.record("r50_actual_fingertip_contact_durable",{"actual_skin_contact":session.proof(),"actual_portable_sha":FileAccess.get_sha256(game.r47_final_path()),"no_replacement_or_identity_claim":true})
      phase="raise";last_reason="real fingertip contact completed"
     else:game.r50_contact_record={};retry=.35
    else:abort("actual contact durable record failed strict validation")
  "raise":
   # If the player moves, keep the last safe physical pose and allow egress.
   # Only reverse when the actual signed standing sweep still fits.
   var next:=maxf(0.,lower-dt/DURATION)
   if pose.update(next,game.director.at,false):lower=next
   move_own_hand(dt)
   if lower<=.000001:
    if not game.director.is_observed(game,game.director.at) and game.entity.suspend_hidden(game.director.at,"actual low pose reversed at same source"):
     game.director.contact_route.cancel(last_reason);phase="return"
  "return":
   move_own_hand(dt)
   if game.director.contact_route.phase=="returned":
    game.r47_hand.end();phase="finished"
    game.record("r50_actual_source_returns_to_old_graph",{"actual_route":game.director.contact_route.proof(),"contact_persisted":saved,"no_unearned_alternate_ending":true})
 visible_update()
