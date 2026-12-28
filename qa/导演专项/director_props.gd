extends SceneTree
const Bridge:=preload('res://horror_director/home_bridge.gd')
var fail:=0
var checks:=0
func check(ok:bool,label:String):
 checks+=1
 if not ok:
  fail+=1
  print('FAIL ',label)
func _initialize():call_deferred('run')
func run():
 var g=load('res://main.tscn').instantiate()
 root.add_child(g)
 g.testing=true
 g.book=load('res://night_book.gd').new()
 g.book.open(true)
 var b=g.get_node('HorrorDirector')
 var seat=b.chair
 var shape=b.chair_body
 var base:Transform3D=seat.transform
 var solid:Transform3D=shape.transform
 for bad in [{},{'bamboo_deg':13},{'bamboo_deg':'16'},{'bamboo_deg':NAN}]:
  Bridge.restore_props(g.house,g.physics,bad)
  check(seat.transform==base and shape.transform==solid,'legacy or invalid')
 for deg in [12,16]:
  var a=deg_to_rad(deg)
  b._update_chair(a)
  b.core.world.chair=a
  var model:Transform3D=seat.transform
  var collider:Transform3D=shape.transform
  var state={}
  b.retain_props(state)
  Bridge.restore_props(g.house,g.physics,state)
  check(seat.transform==model and shape.transform==collider,'live house')
  seat.remove_meta(Bridge.CHAIR_RESTORED)
  seat.transform=base
  shape.transform=solid
  Bridge.restore_props(g.house,g.physics,JSON.parse_string(JSON.stringify(state)))
  check(seat.transform.is_equal_approx(model) and shape.transform.is_equal_approx(collider),'new house from JSON '+str(deg))
  seat.position.x+=.12
  shape.position.x+=.12
  var moved=seat.transform
  Bridge.restore_props(g.house,g.physics,state)
  check(seat.transform==moved and shape.position.x>collider.origin.x+.11,'later story motion')
  seat.remove_meta(Bridge.CHAIR_RESTORED)
  seat.transform=base
  shape.transform=solid
 g.begin()
 b._update_chair(deg_to_rad(16.0))
 b.core.world.chair=deg_to_rad(16.0)
 var final_pose=seat.transform
 var final_box=shape.transform
 g.next_chapter()
 await create_timer(1.45).timeout
 check(g.chapter_id==2 and not g.save_error and g.trace.get('bamboo_deg')==16,'main transition')
 var disk=load('res://night_book.gd').new()
 disk.open(true)
 check(disk.entry.get('state',{}).get('bamboo_deg')==16,'chapter 2 disk')
 check(seat.transform==final_pose and shape.transform==final_box,'transition preserved')
 # Simulate a fresh asset instance using its pristine transform and metadata.
 seat.remove_meta(Bridge.CHAIR_RESTORED)
 seat.transform=base
 shape.transform=solid
 g.start_from(2,disk.entry.state)
 check(seat.transform.is_equal_approx(final_pose) and shape.transform.is_equal_approx(final_box),'chapter 2 load')
 print('chair degrees 12 and 16, chapter 2 disk, preserved later story edits. checks=',checks,' failures=',fail)
 g.queue_free()
 await process_frame
 await process_frame
 quit(1 if fail else 0)

