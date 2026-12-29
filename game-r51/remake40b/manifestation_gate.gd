extends "res://remake40/manifestation_gate.gd"
## Real source presentation opportunity is consumed by actual view, not by
## an unseen attempt. Actual search evidence can keep presentation eligible
## even when a physically closed door has already stopped contact risk.
var retired_through:=0
var highest_sequence:=0
var withdrawing:=false
var recent_search_sequence:=0
func set_recent_search(real_recent:bool,source_sequence:int)->void:
 recent_search_sequence=source_sequence if real_recent and source_sequence>0 else 0
func retire()->void:
 retired_through=maxi(retired_through,highest_sequence)
 if witnessed:spent=true
 episode=0;highest_sequence=0;withdrawing=false
func wants_body(known:bool,phase:String,source_sequence:int,shown:bool)->bool:
 if spent:return false
 var live:bool=known and phase in ["armed","warning_pending","warned"] and source_sequence>0
 if not live and known and phase!="caught" and recent_search_sequence>0:
  live=true;source_sequence=recent_search_sequence
 if withdrawing:
  if not shown:retire()
  return false
 if not live:
  if episode>0:
   withdrawing=true
   if not shown:retire()
  return false
 if episode==0:
  if source_sequence<=retired_through:return false
  episode=source_sequence;highest_sequence=source_sequence
 highest_sequence=maxi(highest_sequence,source_sequence)
 if witnessed and not shown:spent=true;retire();return false
 return true
func observe(shown:bool,actually_observed:bool)->void:
 if episode<=0:return
 if shown:
  shown_once=true
  if actually_observed:witnessed=true
 elif withdrawing or witnessed:retire()
func reset()->void:
 super.reset();retired_through=0;highest_sequence=0;withdrawing=false;recent_search_sequence=0
func proof()->Dictionary:
 var d:=super.proof();d.merge({"retired_unseen_through_sequence":retired_through,"current_near_highest_sequence":highest_sequence,"waiting_for_actual_hidden_withdrawal":withdrawing,"actual_live_recent_search_sequence":recent_search_sequence,"unseen_retired_opportunity_may_be_replaced":true});return d
