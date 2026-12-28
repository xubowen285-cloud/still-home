extends SceneTree
# X10. Leave by the game's own pause menu while the interaction is active.
# Bind every new Home before _ready, including the game's reload_current_scene.
const Guard=preload('res://../tools/qa/stress_guard.gd')
const Main=preload('res://main.tscn')
const Home=preload('res://main.gd')
const LabelNames=['','gate','supper bowl','incense','glass door','bedside peek','car door']
var cache=[]
var g
var checks:=0
var errors:=[]
var path:String
var loads:=0
var bus_count:=0
func check(ok:bool,what:String):
 checks+=1
 if not ok:
  errors.append(what)
  print('FAIL ',what)
func key(code:int):
 var e=InputEventKey.new();e.keycode=code;e.pressed=true;g._input(e)
 e.pressed=false;g._input(e)
func frames(n:int):
 for i in n:await process_frame
func select_label(label:String):
 var i=g.hud.items().find(label)
 check(i>=0,'menu label '+label)
 if i<0:return
 g.hud.sel=i;key(KEY_ENTER)
func entered(node):
 if node.get_script()!=Home:return
 loads+=1
 node.book.path=path
 node.ready.connect(func():node.testing=true,CONNECT_ONE_SHOT)
func _initialize():
 if not Guard.isolate():quit(17);return
 path=ProjectSettings.globalize_path(Guard.FOLDER+'reload_%d_%d.cfg'%[OS.get_process_id(),Time.get_ticks_usec()])
 root.child_entered_tree.connect(entered)
 run.call_deferred()
func start(ch:int):
 check(g.mode=='title' and not paused and g.testing and g.book.path==path,'isolated title')
 if ch==1:
  select_label('推门回家');key(KEY_E)
 else:
  select_label('继续　·　'+g.TITLES[ch])
 await frames(26)
 check(g.mode=='play' and g.chapter_id==ch,'resumed '+str(ch))
 if ch>1:check(g.trace.get('source')==ch,'saved marker '+str(ch))
func act(ch:int):
 match ch:
  1:
   check(not g.gate_open and not g.opening,'gate fresh')
   g.place(Vector3(0,.04,9.49),g.GATE)
  2,3:
   check(g.part.step==0 and g.part.busy<=0,'supper fresh')
   g.place(g.part.spot(),g.part.target())
  4:
   check(not g.part.open and g.part.found.is_empty(),'cabinet fresh')
   g.place(Vector3(24.3,.01,-.66),g.part.POINTS.glass)
  5:check(g.part.phase=='phone' and not g.part.peeking,'sleep fresh')
  6:
   check(not g.part.riding and not g.part.busy,'ride fresh')
   g.place(Vector3(.25,.02,8.67),g.part.DOOR)
 await frames(7);key(KEY_E);await frames(3)
 match ch:
  1:check(g.opening and not g.gate_open,'door moving')
  2,3:check(g.part.busy>0,'meal or vigil busy')
  4:check(g.part.open,'cabinet opening')
  5:
   var e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=true;g._input(e);await frames(2)
   check(g.part.phase!='phone' and g.part.peeking,'sleep peek')
  6:check(g.part.busy and not g.part.riding,'boarding')
func run():
 # Keep the same source assets resident, but instantiate a clean scene on each reload.
 for mesh in ['homestead','grandma','hero']:cache.append(load('res://assets/'+mesh+'.glb'))
 g=Main.instantiate();root.add_child(g);current_scene=g;await frames(5)
 bus_count=AudioServer.bus_count
 for ch in range(1,7):
  if ch>1:
   check(g.book.checkpoint(ch,{'source':ch,'suspicion':0,'prayed':true}),'write starting checkpoint')
  var original=FileAccess.get_sha256(path) if ch>1 else ''
  await start(ch)
  for cycle in 5:
   await act(ch)
   var old=g.get_instance_id()
   key(KEY_ESCAPE);await frames(2)
   check(g.mode=='pause' and paused,'paused in interaction')
   select_label('回到标题')
   for tick in 150:
    await process_frame
    if is_instance_valid(current_scene) and current_scene.get_instance_id()!=old:break
   g=current_scene
   if not is_instance_valid(g) or g.get_instance_id()==old:
    print('FAIL unrecovered scene');quit(3);return
   await frames(4)
   check(AudioServer.bus_count==bus_count,'audio bus count '+str(AudioServer.bus_count))
   check(FileAccess.get_sha256(path)==original if ch>1 else not FileAccess.file_exists(path),'checkpoint preserved')
   print('X10 ',ch,' ',LabelNames[ch],' cycle=',cycle+1,' loads=',loads,' audio_buses=',AudioServer.bus_count,' errors=',errors.size())
   if cycle<4:await start(ch)
  # The fifth restore also enters gameplay and performs the same action.
  await start(ch);await act(ch)
  if ch<6:
   key(KEY_ESCAPE);var old=g.get_instance_id();select_label('回到标题')
   for tick in 150:
    await process_frame
    if is_instance_valid(current_scene) and current_scene.get_instance_id()!=old:break
   g=current_scene;await frames(5)
 check(loads==36,'fresh Home count')
 check(not DirAccess.dir_exists_absolute(OS.get_user_data_dir()),'preference sandbox remains absent')
 print('RELOAD checks=',checks,' errors=',errors,' transitions=30 + 5 fixture resets, profile=',path.get_file())
 g.queue_free();await frames(3);quit(0 if errors.is_empty() else 1)
