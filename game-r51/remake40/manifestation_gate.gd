extends RefCounted
## Presentation eligibility only; source locomotion, sound, contact and player
## retreat never depend on this policy. A genuine near-source episode may be
## missed entirely. Once actually witnessed or ended, no repeat this life.
var episode:=0
var spent:=false
var shown_once:=false
var witnessed:=false
func wants_body(known:bool,phase:String,source_sequence:int,shown:bool)->bool:
 var live:bool=known and phase in ["armed","warning_pending","warned"] and source_sequence>0
 if spent:return false
 if not live:
  if episode>0:spent=true
  return false
 if episode==0:episode=source_sequence
 if source_sequence!=episode:spent=true;return false
 # A shown body can leave only through the separate physical full-envelope
 # hidden gate. This policy requests withdrawal, never executes a hide.
 if witnessed and not shown:spent=true;return false
 return true
func observe(shown:bool,actually_observed:bool)->void:
 if episode<=0:return
 if shown:
  shown_once=true
  if actually_observed:witnessed=true
 elif witnessed:spent=true
func reset()->void:
 episode=0;spent=false;shown_once=false;witnessed=false
func proof()->Dictionary:return {"actual_near_episode":episode,"spent_for_this_life":spent,"was_physically_shown":shown_once,"actual_body_in_player_view":witnessed,"no_visual_dependency_for_danger":true}
