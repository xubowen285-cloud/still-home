extends "res://remake22/slice.gd"
## R25: actual cohesive night art and physical unknown-space events.
## Reuses original real walking source. The rejected R24 attempt to route a
## walking source across a visible hall and its unreadable sole decal clue are
## NOT active. The R24 positive/negative evidence remains independently playable.
const R25_SAVE:="r25_first_watch.cfg"
const R23_LIGHT=preload("res://remake23/bedroom_lighting.gd")
const R23_GLASS=preload("res://remake23/window_panes_probe.gd")
const NIGHT_ART=preload("res://remake25/night_art_lighting.gd")
const EXTERIOR=preload("res://remake25/south_exterior.gd")
const KITCHEN_TRACE=preload("res://remake25/kitchen_trace_light.gd")
const THRESHOLD_RESIDUE=preload("res://remake25/threshold_residue.gd")
var room_light=R23_LIGHT.new()
var room_glass=R23_GLASS.new()
var night_art=NIGHT_ART.new()
var exterior=EXTERIOR.new()
var kitchen_trace=KITCHEN_TRACE.new()
var threshold=THRESHOLD_RESIDUE.new()
var r25_trace_state:Dictionary={}
func portable_r25_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join(R25_SAVE)
func _ready()->void:
 super._ready()
 if not active:return
 save_path=portable_r25_path()
 if save_path.is_empty():stop("R25 requires portable game directory");return
 if not room_light.apply(self) or not room_glass.apply(self):stop("R25 real R23 native optics unavailable");return
 var floor_bounce:=get_node_or_null("R23_SouthWindowFloorBounce") as SpotLight3D
 if not floor_bounce:stop("R25 actual bedroom reflected light missing");return
 floor_bounce.spot_range=3.6
 if not night_art.apply(self):stop("R25 unified real night light unavailable");return
 if not exterior.apply(self):stop("R25 actual window exterior resource unavailable");return
 if not kitchen_trace.apply(self):stop("R25 real readable kitchen fixture unavailable");return
 # The old always-on white reticle falls exactly over the silhouette's head
 # in the bed view and resembles a fake bright eye. Contextual real E/F/L
 # prompts remain; never use a center HUD dot to decorate the unknown figure.
 var reticles:=0
 for n in ui.find_children("*","Label",true,false):
  var l:=n as Label
  if l and l.text=="·":l.hide();reticles+=1
 record("r25_actual_scene_installed",{"art":night_art.actual_report,"exterior":exterior.actual_report,"kitchen":kitchen_trace.actual_report,"reticle_hidden_count":reticles,"original_story_and_real_door_unchanged":true,"unknown_threshold_distinct_from_walking_source":true,"unreadable_R24_floor_clue_retired_from_active_scene":true})
 print("R25 game root save ",save_path)
func restore()->void:
 var path:=portable_r25_path()
 if path.is_empty():return
 var f:=ConfigFile.new()
 if f.load(path)==OK:
  var s:=str(f.get_value("progress","stage","r19_memorial"))
  if s in ["r19_memorial","r19_phone","r20_recheck_incense","r20_end"]:
   restored=true;stage=s
   restored_lights_out=bool(f.get_value("r22","lights_out",false))
   restored_form_seen=bool(f.get_value("r22","form_seen",false))
   restored_form_changed=bool(f.get_value("r22","form_changed",false))
func save()->bool:
 if qa:return true
 var path:=portable_r25_path()
 if path.is_empty():say("保存失败，请确认游戏目录可写。",6.);return false
 var stable:=stage
 if stable in ["r19_invitation","r20_confirm_kitchen","r20_before_call_table","r20_table_seen"]:stable="r19_memorial"
 elif stable=="r19_call":stable="r19_phone"
 var f:=ConfigFile.new();f.set_value("progress","stage",stable)
 f.set_value("r22","lights_out",lights_out);f.set_value("r22","form_seen",form_seen);f.set_value("r22","form_changed",form_changed)
 if f.save(path)!=OK:say("保存失败，请确认游戏目录可写。",6.);return false
 return true
func request_door(mode:String)->bool:
 if active and threshold.maybe_resist(self,mode):return false
 return super.request_door(mode)
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active:return
 threshold.observe(self,dt)
 r25_trace_state={"actual_presence":director.trace.duplicate(true),"actual_threshold":threshold.trace.duplicate(true),"unreadable_floor_clue_disabled":true}
