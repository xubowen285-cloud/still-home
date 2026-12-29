extends RefCounted
const INTENT=preload("res://remake47/bedside_hand_intent.gd")
const SESSION=preload("res://remake50/physical_contact_session.gd")
const FIELDS=["schema","outcome","near_sequence","contact_sequence","physical_contact","hero_sha256","visitor_sha256","contact_sound_sha256","hero_triangle","visitor_triangle","hero_contact_mm","visitor_contact_mm","sound_source_mm","source_root_mm","contact_gap_mm","contact_hold_ms"]
func valid(r:Dictionary,intent:Dictionary)->bool:
 if r.is_empty():return true
 if r.size()!=FIELDS.size():return false
 for k in FIELDS:
  if not r.has(k):return false
 if not INTENT.new().valid_intent(intent) or intent.intention!="reach":return false
 if r.schema!=1 or r.outcome!="actual_fingertip_contact" or r.physical_contact!=true:return false
 if not r.near_sequence is int or r.near_sequence!=intent.near_sequence or not r.contact_sequence is int or r.contact_sequence<=r.near_sequence:return false
 if r.hero_sha256!=SESSION.HERO_SHA or r.visitor_sha256!=SESSION.VISITOR_SHA or r.contact_sound_sha256!=SESSION.PALM_SHA:return false
 if not r.hero_triangle is int or r.hero_triangle!=21006 or not r.visitor_triangle is int or r.visitor_triangle!=21552:return false
 for k in ["hero_contact_mm","visitor_contact_mm","sound_source_mm","source_root_mm"]:
  if not r[k] is Vector3i:return false
 if r.source_root_mm!=Vector3i(1300,0,1980):return false
 if Vector3(r.hero_contact_mm).distance_to(Vector3(1779,620,2067))>8. or Vector3(r.visitor_contact_mm).distance_to(Vector3(1778,621,2067))>8.:return false
 if Vector3(r.hero_contact_mm).distance_to(Vector3(r.visitor_contact_mm))>13.:return false
 if Vector3(r.sound_source_mm).distance_to((Vector3(r.hero_contact_mm)+Vector3(r.visitor_contact_mm))*.5)>3.:return false
 return r.contact_gap_mm is int and r.contact_gap_mm>=0 and r.contact_gap_mm<=12 and r.contact_hold_ms is int and r.contact_hold_ms>=150 and r.contact_hold_ms<=6000
