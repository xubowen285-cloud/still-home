extends RefCounted
## Only a genuinely performed, intentional E contact may yield a receipt.
## Existing persisted E is noncontact intent; never mutate that old record.
## A future pose adapter must prove the full body/route before arming; this
## leaf rechecks actual source and native fingertip surfaces every tick.
const INTENT=preload("res://remake47/bedside_hand_intent.gd")
const SURFACES=preload("res://remake50/native_skin_contact.gd")
const PALM_SHA:="c7a0a1db42e785102d431b9106e11bc08f8cc8c51dfe2e7fadd2941d0a93d264"
const HERO_SHA:="b07c8c0d556486fe27fde813329c566fde80e07df4b76ad16bf5a6e86b97452a"
const VISITOR_SHA:="ba9a9ec3d038af6a35609675810eaaa2319aec8e4a78369946df782b01f8254b"
const DWELL:=.15
const TIMEOUT:=6.
var native=SURFACES.new()
var phase:="idle"
var game:Node3D
var source_root:Node3D
var hero_root:Node3D
var adapter
var p:Dictionary={}
var v:Dictionary={}
var prior:Dictionary={}
var age:=0.
var dwell:=0.
var live:Dictionary={}
var receipt:Dictionary={}
var reason:=""
func mm(p_:Vector3)->Vector3i:return Vector3i(roundi(p_.x*1000.),roundi(p_.y*1000.),roundi(p_.z*1000.))
func context()->bool:
 if not is_instance_valid(game) or game.qa or not game.active or not game.bedside.active or game.next_flow.message_open or game.threat.failed or game.dawn_installed:return false
 if not game.body.is_on_floor() or not is_instance_valid(source_root) or not source_root.is_visible_in_tree() or not is_instance_valid(hero_root) or not hero_root.is_visible_in_tree():return false
 if game.entity.shape!=source_root or game.r47_hand.actor!=hero_root:return false
 if source_root.global_position.distance_to(game.director.at)>.003:return false
 if not hero_root.is_ancestor_of(p.node) or not source_root.is_ancestor_of(v.node):return false
 if game.r47_intent.status().persisted_decision!=prior:return false
 # A real route adapter must own the actual original source motion and full
 # body joint/obstacle sweep. No contact accepted from a mere root-distance
 # predicate. Adapter exists only in the independent R50 candidate.
 if not is_instance_valid(adapter) or not adapter.has_method("actual_contact_context"):return false
 var body_gate:Variant=adapter.actual_contact_context(game,source_root,hero_root)
 return body_gate is Dictionary and body_gate.get("actual_ground_support",false)==true and body_gate.get("actual_source_path",false)==true and body_gate.get("actual_body_sweep",false)==true and body_gate.get("actual_nonhand_nonpenetration",false)==true
func arm(host:Node3D,player_spec:Dictionary,visitor_spec:Dictionary,route_adapter)->bool:
 if phase!="idle" or not is_instance_valid(host):return false
 game=host;prior=game.r47_intent.status().persisted_decision
 if not INTENT.new().valid_intent(prior) or prior.intention!="reach":return false
 source_root=game.entity.shape;hero_root=game.r47_hand.actor;adapter=route_adapter
 if player_spec.get("source_sha256")!=HERO_SHA or visitor_spec.get("source_sha256")!=VISITOR_SHA:return false
 p=native.bind_mesh(player_spec.node,player_spec.skeleton,player_spec);v=native.bind_mesh(visitor_spec.node,visitor_spec.skeleton,visitor_spec)
 if not p.get("accepted",false) or not v.get("accepted",false) or not context():return false
 phase="armed";age=0.;dwell=0.;reason="";return true
func abort(why:String)->void:
 if phase=="committed":return
 phase="aborted";reason=why;dwell=0.;live.clear()
func tick(dt:float)->bool:
 if phase!="armed":return false
 if not is_finite(dt) or dt<0. or dt>.05 or not context() or not Input.is_physical_key_pressed(KEY_E):abort("lost real E hold / source or full-body context");return false
 age+=dt
 if age>TIMEOUT:abort("physical contact window elapsed");return false
 live=native.verify(p,v)
 if not live.get("accepted",false):dwell=0.;return false
 dwell+=dt
 if dwell<DWELL:return false
 # PALM original audio must actually start now at the witnessed surfaces.
 var seq:int=game.director.actual_step_count
 if seq<int(prior.near_sequence):abort("source chronology lost");return false
 var sound:Dictionary=game.r47_foley.play_contact(seq,live.actual_a,live.actual_b,true)
 if sound.is_empty():return false
 if sound.get("actual_contact_verified",false)!=true or sound.get("actual_original_source_sha256","")!=PALM_SHA or sound.get("actual_original_playing",false)!=true:return false
 if (Vector3(sound.sound_source)-(Vector3(live.actual_a)+Vector3(live.actual_b))*.5).length()>.003:return false
 receipt={"schema":1,"outcome":"actual_fingertip_contact","near_sequence":prior.near_sequence,"contact_sequence":seq,"physical_contact":true,"hero_sha256":HERO_SHA,"visitor_sha256":VISITOR_SHA,"contact_sound_sha256":PALM_SHA,"hero_triangle":live.triangle_a,"visitor_triangle":live.triangle_b,"hero_contact_mm":mm(live.actual_a),"visitor_contact_mm":mm(live.actual_b),"sound_source_mm":mm(sound.sound_source),"source_root_mm":mm(source_root.global_position),"contact_gap_mm":ceili(float(live.gap_m)*1000.),"contact_hold_ms":floori(dwell*1000.)}
 phase="witnessed";return true
func commit(exact_saved:Dictionary)->bool:
 if phase!="witnessed" or exact_saved!=receipt:return false
 phase="committed";return true
func proof()->Dictionary:return {"phase":phase,"reason":reason,"prior_intent":prior.duplicate(true),"current_surface":live.duplicate(true),"contact_receipt":receipt.duplicate(true),"no_replacement_or_identity_inference":true}
