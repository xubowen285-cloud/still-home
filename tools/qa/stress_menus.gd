extends SceneTree
# Real Home scene. Input is dispatched at its normal event handler. Fixture
# positioning is explicit and the same-day records use real ConfigFile writes.
const Guard=preload('res://../tools/qa/stress_guard.gd')
const Book=preload('res://night_book.gd')
const Main=preload('res://main.tscn')
var g
var checks:=0
var errors:=[]
var path:String
func check(ok:bool,what:String):
 checks+=1
 if not ok:
  errors.append(what)
  if errors.size()<12:print('FAIL ',what)
func key(code:int):
 var e=InputEventKey.new();e.keycode=code;e.pressed=true;g._input(e)
 e.pressed=false;g._input(e)
func frames(n:int):
 for i in n:await process_frame
func disk():
 var b=Book.new();b.path=path;b.open(false);return b
func select_label(label:String):
 var i=g.hud.items().find(label)
 check(i>=0,'menu label '+label)
 if i<0:return
 g.hud.sel=i;key(KEY_ENTER)
func _initialize():
 if not Guard.isolate():quit(17);return
 path=ProjectSettings.globalize_path(Guard.FOLDER+'menus_%d_%d.cfg'%[OS.get_process_id(),Time.get_ticks_usec()])
 run.call_deferred()
func run():
 var a=Book.new();a.open(true)
 var b=Book.new();b.open(true)
 check(a.path==b.path and a.path.begins_with('user://night-check-') and a.path!=Book.new().path,'isolated test path')
 g=Main.instantiate();g.book.path=path;root.add_child(g);current_scene=g;g.testing=true
 await frames(36)
 check(g.mode=='title' and g.book.path==path and not FileAccess.file_exists(path),'empty QA profile')
 select_label('推门回家');key(KEY_E);await frames(5)
 var director=g.get_node('HorrorDirector')
 g.place(Vector3(0,.04,9.49),g.GATE);await frames(7);key(KEY_E);await frames(3)
 check(g.opening,'gate in motion')
 for i in 50:
  key(KEY_ESCAPE)
  var t=g.elapsed;var now=director.core.now;var pos=g.body.position;var angle=g.leaf_l.rotation.y;var s=g.sound.elapsed
  await frames(2)
  check(paused and g.mode=='pause' and t==g.elapsed and now==director.core.now and pos==g.body.position and angle==g.leaf_l.rotation.y and s==g.sound.elapsed,'pause '+str(i))
  key(KEY_ESCAPE);await frames(2)
  check(not paused and g.mode=='play' and t<g.elapsed and now<director.core.now and s<g.sound.elapsed,'resume '+str(i))
 check(g.gate_open and director.frame.door_counts.gate==1,'single gate open')
 print('X07 50 pause/resume pairs, gate event count ',director.frame.door_counts.gate,' errors ',errors.size())
 g.place(Vector3(2.15,.02,2.55),g.MEMORIES.well[0]);await frames(9)
 for i in 50:
  check(g.action=='well','well selected '+str(i));key(KEY_E);await frames(1)
  check(g.hud.sub==g.MEMORIES.well[2] and g.visited.has('well') and not g.locked,'well response '+str(i))
 check(director.frame.interactions.get('well',0)==1,'first discovery remains once')
 var prior=g.body.position;g.test_motion=Vector2(0.,1.);await frames(10);g.test_motion=Vector2.ZERO
 check(g.body.position.distance_to(prior)>.10,'can walk after repeated input')
 print('X04 50 well actions, first discovery ',director.frame.interactions.get('well',0),' errors ',errors.size())
 key(KEY_ESCAPE);key(KEY_DOWN);key(KEY_ENTER);await frames(2)
 check(g.mode=='settings' and paused,'settings from pause')
 for index in [0,1,2,5,6,7,8]:
  g.hud.sel=index
  for k in 32:key(KEY_LEFT)
  var lo=g.value_text(index)
  check(lo=={1:'60%',2:'0.3'}.get(index,'0%'),'lower '+str(index)+' '+lo)
  if index>=5:
   var bus=g.MIX_KEYS[index-5]
   check(g.sound.levels[bus]==0. and AudioServer.is_bus_mute(AudioServer.get_bus_index(g.sound.buses[bus])),'mute '+bus)
  for k in 32:key(KEY_RIGHT)
  var hi=g.value_text(index)
  check(hi=={1:'180%',2:'2.5'}.get(index,'100%'),'upper '+str(index)+' '+hi)
  if index>=5:
   var bus=g.MIX_KEYS[index-5]
   check(g.sound.levels[bus]==1. and not AudioServer.is_bus_mute(AudioServer.get_bus_index(g.sound.buses[bus])),'unmute '+bus)
  print('SETTING ',g.hud.items()[index],' ',lo,' .. ',hi)
 for index in [3,9]:
  g.hud.sel=index
  for i in 50:
   var old=g.value_text(index);key(KEY_RIGHT)
   check(g.value_text(index)!=old and g.light.calm==g.calm,'toggle '+str(index))
 g.hud.sel=g.hud.items().find('画面质量')
 check(g.hud.sel==10,'quality menu')
 if g.hud.sel==10:
  for i in 30:
   var old=g.quality
   var direction=1 if i<15 else -1
   key(KEY_RIGHT if direction==1 else KEY_LEFT)
   var expected=posmod(old+direction,3)
   check(g.quality==expected and g.value_text(10)==['低','中','高'][expected],'quality '+str(i))
   check(root.positional_shadow_atlas_size==(2048 if expected==0 else 4096) and root.msaa_3d==(Viewport.MSAA_2X if expected==2 else Viewport.MSAA_DISABLED),'viewport '+str(i))
  print('X21 quality switched 30 times, high/medium/low, errors ',errors.size())
 key(KEY_ESCAPE);key(KEY_ESCAPE);await frames(3)
 check(g.mode=='play' and not paused and not DirAccess.dir_exists_absolute(OS.get_user_data_dir()),'no preference write')
 print('settings 448 adjustments + 100 toggles, errors ',errors.size())
 var active={};var extra={}
 for i in 50:
  var w=disk();w.standalone=i%2==1
  var ch=3+i%4
  var payload={'index':i,'window_angle':.06,'visited':{'hall':true,'well':true},'suspicion':i%3}
  check(w.checkpoint(ch,payload),'save '+str(i))
  if w.standalone:extra=payload.duplicate(true)
  else:active=payload.duplicate(true)
  payload.visited.clear()
  var z=disk()
  check(z.entry.get('state',{})==active and z.extra.get('state',{})==extra and not FileAccess.file_exists(path+'.tmp') and not z.readonly,'read and slot isolation '+str(i))
 print('X09 X13 50 disk roundtrips, main ',active.index,' supper ',extra.index,' errors ',errors.size())
 var writer=disk()
 for i in 20:
  check(writer.checkpoint(5,{'index':i,'suspicion':i%3,'prayed':i%2==0}) and writer.finish(i%2==0),'record '+str(i))
 check(writer.checkpoint(3,active),'renew main')
 var initial=disk();var digest=FileAccess.get_sha256(path)
 check(initial.history.size()==20,'same-day data')
 for item in initial.history:
  check(item.replaced==(item.state.index%2==0) and not item.state.has('replaced'),'original outcome isolated')
 for j in 20:
  var i=(j*7)%20
  g.book=disk();g.set_mode('title');select_label('重玩装睡')
  check(g.mode=='history' and g.hud.sel==0 and g.history_page==0,'history menu default')
  for page in int(i/5):
   g.hud.sel=5;key(KEY_ENTER)
  var item=g.history_choices()[i%5]
  check(item.ends_with('第 %d 轮'%(20-i)) and item.begins_with(initial.history[0].date),'round and date '+str(i))
  g.hud.sel=i%5;key(KEY_ENTER);await frames(3)
  check(g.chapter_id==5 and g.part.phase=='phone' and g.book.replay and g.trace.index==19-i and not g.trace.has('replaced'),'replay record '+str(i))
  key(KEY_E);await frames(3)
  check(g.part.phase!='phone' and g.book.checkpoint(6,{'index':-1}) and g.book.finish(true),'replay control and finish '+str(i))
  check(FileAccess.get_sha256(path)==digest,'original bytes unchanged '+str(i))
  print('REPLAY ',item,' state=',g.trace.index)
 var ending=disk()
 check(ending.history==initial.history and ending.entry==initial.entry and ending.extra==initial.extra,'history and both slots preserved')
 check(not DirAccess.dir_exists_absolute(OS.get_user_data_dir()),'empty sandbox remains absent')
 print('X11 X14 X15 X18 replay 20, same-day, checksum ',digest, ' file ',path.get_file())
 print('MENU checks=',checks,' errors=',errors)
 # Fixed-fps headless loops can run 3 empty frames in less than one audio
 # callback. Let the audio thread drain the scene after its nodes are freed.
 g.queue_free();await frames(3)
 OS.delay_msec(120)
 await frames(3)
 quit(0 if errors.is_empty() else 1)
