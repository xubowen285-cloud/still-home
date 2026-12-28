extends Node
# Opt in with -- --capture-frames. No compositor or file I/O during ordinary play.
class SizeProbe extends CompositorEffect:
	signal measured(internal_size:Vector2i)
	var previous:=Vector2i.ZERO
	func _init():effect_callback_type=EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	func _render_callback(_type:int,data:RenderData):
		var buffers=data.get_render_scene_buffers() as RenderSceneBuffersRD
		if buffers:
			var actual=buffers.get_internal_size()
			if actual!=previous:
				previous=actual
				measured.emit.call_deferred(actual)
var game
var stream:FileAccess
var last:=0
var frame:=0
var internal:=Vector2i.ZERO
var sample:=0
var memory:=''

func _ready():
	game=get_parent()
	var path='user://frames-%d-%d.csv'%[OS.get_process_id(),int(Time.get_unix_time_from_system()*1000)]
	stream=FileAccess.open(path,FileAccess.WRITE)
	if not stream:
		push_error('Frame trace unavailable');set_process(false);return
	print('TRACE ',ProjectSettings.globalize_path(path))
	var probe=SizeProbe.new()
	probe.measured.connect(_size)
	game.cam.compositor=Compositor.new()
	game.cam.compositor.compositor_effects=[probe] as Array[CompositorEffect]
	stream.store_csv_line(['version','gpu','refresh','vsync','cap','declared_clock','simulated','route','driver_backend'])
	stream.store_csv_line([str(ProjectSettings.get_setting('application/config/version')),RenderingServer.get_video_adapter_name(),str(DisplayServer.screen_get_refresh_rate()),str(DisplayServer.window_get_vsync_mode()),str(Engine.max_fps),'fixed' if '--fixed-step' in OS.get_cmdline_user_args() else ('wall' if '--wall-clock' in OS.get_cmdline_user_args() else 'unknown'),str(game.testing),'short' if '--short' in OS.get_cmdline_user_args() else ('long' if '--long' in OS.get_cmdline_user_args() else 'other'),RenderingServer.get_current_rendering_method()])
	stream.store_line('frame,us,interval_us,chapter,mode,cross,focus,out_w,out_h,inner_w,inner_h,scale,vram_bytes,engine_bytes,audio_buses,active_voices,preset,phase')
func _size(v:Vector2i):internal=v
func _process(_delta):
	var now=Time.get_ticks_usec()
	var out=get_viewport().get_texture().get_size()
	if now>=sample:
		sample=now+1000000
		var voices:=0
		for slot in game.sound.slots:
			if slot.player.playing:voices+=1
		memory='%d,%d,%d,%d'%[RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),OS.get_static_memory_usage(),AudioServer.get_bus_count(),voices]
		stream.flush()
	var state=game.action if game.chapter_id==1 else ''
	if game.part:
		if 'phase' in game.part:state=str(game.part.phase)
		elif 'riding' in game.part:state='car' if game.part.riding else 'road'
	stream.store_line('%d,%d,%d,%d,%s,%d,%d,%d,%d,%d,%d,%.4f,%s,%d,%s'%[frame,now,now-last if last else 0,game.chapter_id,game.mode,int(game.changing),int(get_window().has_focus()),out.x,out.y,internal.x,internal.y,get_viewport().scaling_3d_scale,memory,game.quality,state])
	last=now;frame+=1
func _exit_tree():
	if stream:stream.close()

