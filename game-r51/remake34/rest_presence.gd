extends "res://remake22/presence_director.gd"
## During the father's warning only, use existing verified floor graph and
## real occlusion/sweep constraints to plan approach, pause, withdrawal.
## Ordinary R31g/R33 uncertainty remains unmodified outside this choice.
var attempt
func distance_to_player(game:Node3D,p:Vector3)->float:
 var player:=game.get("body") as CharacterBody3D
 return Vector2(p.x-player.global_position.x,p.z-player.global_position.z).length()
func special_phase()->String:
 return str(attempt.phase) if attempt else "idle"
func advance(game:Node3D,dt:float)->void:
 if special_phase() in ["hold","release"]:return
 super.advance(game,dt)
func route_cost(game:Node3D,start:String,mode:String,goal_near:bool)->int:
 # Tiny verified graph: path topology, not just Euclidean greed. The route
 # may initially move away (bathroom cul-de-sac) to eventually reach bed.
 var frontier:Array[String]=[start];var seen:Dictionary={start:0}
 while not frontier.is_empty():
  var name:String=frontier.pop_front();var hops:int=seen[name]
  var distance:=distance_to_player(game,v(anchors[name]["xz"]))
  if (goal_near and distance<=1.60) or (not goal_near and distance>=3.65):return hops
  for row in edges:
   if not row["modes"].has(mode):continue
   var other:=""
   if str(row["from"])==name:other=str(row["to"])
   elif bool(row.get("bidirectional",false)) and str(row["to"])==name:other=str(row["from"])
   if other.is_empty() or other=="bedside_shadow" or seen.has(other):continue
   seen[other]=hops+1;frontier.append(other)
 return 1000
func choose_edge(game:Node3D)->bool:
 var phase:=special_phase()
 if phase in ["idle","passed"]:return super.choose_edge(game)
 if phase in ["hold","release"]:return false
 if not target.is_empty() or is_observed(game,at):return false
 var mode:=stable_mode(game)
 if mode=="moving":return false
 var here:=distance_to_player(game,at)
 var winner:=""
 var best_score:=-INF
 var best_points:Array[Vector3]=[]
 var best_required:=""
 # Already very close: make an actual footstep while passing just behind the
 # player, never magic-position the source or synthesize a new sound.
 var away:=phase=="retreat" or here<=1.5
 var initial_cost:=route_cost(game,current,mode,not away)
 for row in edges:
  var other:="";var reverse:=false
  if str(row["from"])==current:other=str(row["to"])
  elif bool(row.get("bidirectional",false)) and str(row["to"])==current:other=str(row["from"]);reverse=true
  if other.is_empty() or other=="bedside_shadow" or not anchors.has(other) or not row["modes"].has(mode):continue
  var pts:Array[Vector3]=[]
  for pos in row["modes"][mode]["waypoints_xz"]:pts.append(v(pos))
  if reverse:pts.reverse()
  if pts[0].distance_to(at)>.06 or not all_hidden(game,pts):continue
  var dest:=distance_to_player(game,pts[-1])
  if dest<.95:continue
  var cost:=route_cost(game,other,mode,not away)
  # Choose a verified edge reducing real hop distance. In case already at
  # near anchor, allow a measured local pass to produce a fresh real step.
  if cost>=initial_cost and not (phase=="approach" and here<=1.5):continue
  var score:=-float(cost)*10.+clampf((dest-here if away else here-dest),-3.,3.)
  if other==previous_anchor:score-=.05
  if score>best_score:
   winner=other;best_score=score;best_points=pts;best_required="" if row["modes"].size()==3 else mode
 if winner.is_empty():return false
 path=best_points;cursor=1;target=winner;mode_required=best_required;holding=false;step_dist=0.;step_number=0
 game.call("record","r34_actual_hidden_rest_path",{"phase":phase,"from":current,"to":target,"mode":mode,"all_initial_samples_unobserved":true,"start_distance":here,"end_distance":distance_to_player(game,path[-1])})
 return true
