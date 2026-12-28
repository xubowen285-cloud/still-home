extends SceneTree
var g
var d
var tag='baseline'
func _initialize():call_deferred('run')
func wait(n):
	for i in n:await process_frame
func snap(label):
	await wait(7)
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	var path=ProjectSettings.globalize_path('res://../qa/天亮/'+tag+'_'+label)
	img.save_jpg(path+'.jpg',.97)
	img.resize(896,504,Image.INTERPOLATE_LANCZOS);img.save_jpg(path+'_s.jpg',.94)
	print('SNAP ',label)
func run():
	tag=OS.get_cmdline_user_args()[0]
	g=load('res://main.tscn').instantiate();root.add_child(g)
	g.testing=true;g.book.readonly=true;g.set_process(false);g.set_physics_process(false)
	g.light.brightness=1.;g.quality=2;g.apply_quality();g.hud.hide()
	g.start_from(6,{'suspicion':0,'replaced':not tag.ends_with('-a')});d=g.part
	g.place(Vector3(.25,.02,8.67),d.DOOR);await snap('door')
	g.place(Vector3(-.47,.02,7.56),d.DOOR);await snap('outer')
	d._ride();d.motor.stop()
	for view in [['road',2.,.22,-.086],['drive',2.,1.39,-.22],['dash',56.,.34,-.47],['right',58.,-1.29,-.16],['glass',82.,-.11,.0],['pickup',142.5,.88,-.615],['hand',143.9,.94,-.57],['cuff',145.7,.87,-.48],['roll',147.8,.85,-.51],['father',171.9,1.33,-.19],['quiet',172.,.32,-.06]]:
		d.t=view[1];d.yaw=view[2];d.tilt=view[3];d._view();await snap(view[0])
	g.sound.stop_all();g.queue_free();await wait(6);quit()
