extends SceneTree
var g
var camera: Camera3D
var hits := 0
var says := 0
func _init() -> void:
 call_deferred("run")
func run() -> void:
 root.mode = Window.MODE_WINDOWED
 root.size = Vector2i(1024,768)
 root.position = Vector2i(-4000,-4000)
 root.content_scale_size = root.size
 var env := WorldEnvironment.new()
 env.environment=Environment.new()
 env.environment.background_mode = Environment.BG_COLOR
 env.environment.background_color = Color('#544e47')
 env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.environment.ambient_light_color=Color(1,1,1)
 env.environment.ambient_light_energy = 0.53
 root.add_child(env)
 camera = Camera3D.new()
 root.add_child(camera)
 camera.fov = 48
 var lamp := OmniLight3D.new()
 root.add_child(lamp)
 lamp.position = Vector3(-2.21,2.06,2.62)
 lamp.light_energy = 2.3
 lamp.omni_range = 4
 lamp.light_color = Color('ffe6c2')
 lamp.shadow_enabled = true
 var world := Node3D.new()
 if '--world' in OS.get_cmdline_user_args():
  world.free()
  lamp.free()
  env.free()
  root.add_child(load('res://lighting.gd').new())
  world = load('res://assets/homestead.glb').instantiate()
 root.add_child(world)
 g = load('res://grandma.gd').new()
 root.add_child(g)
 g.bind_kitchen(world)
 g.set_process(false)
 g.chop.connect(func(): hits += 1)
 g.speak.connect(func(): says += 1; g.set_speaking(true))
 camera.position = Vector3(-2.235,1.71,2.98)
 camera.look_at(Vector3(-3.111,1.237,1.97))
 print('Loaded: ',g.face.get_blend_shape_count(),' blade: ',g.knife)
 var before = []
 var maximum = {}
 var valid: bool = g.face.get_blend_shape_count()==3 and (not ('--world' in OS.get_cmdline_user_args()) or g.knife!=null)
 var foot_extrema := [INF,-INF]
 var max_lip := 0.0
 var max_blink := 0.0
 print('Face bounds: ',g.face.get_aabb(),' Head joint: ',g._point('head'),' eyes: ',g.iris)
 for i in 440:
  if i in [72,76,181,318]:g.greet()
  if i == 365:g.set_speaking(false)
  if i == 394:g.blink_due=0.0
  g._update(1.0/60.0)
  max_lip = maxf(max_lip,g.face.get_blend_shape_value(1))
  max_blink = maxf(max_blink,g.face.get_blend_shape_value(0))
  for ankle in ['foot.L','foot.R']:
   var h = g.actor.to_global(g.sk.get_bone_global_pose(g.joints[ankle]).origin).y-g._point(ankle).y-0.08
   foot_extrema[0]=minf(foot_extrema[0],h)
   foot_extrema[1]=maxf(foot_extrema[1],h)
  for j in g.sk.get_bone_count():
   var q = g.sk.get_bone_pose_rotation(j)
   if i == 0:before.append(q)
   var n = g.sk.get_bone_name(j)
   var diff = rad_to_deg(q.angle_to(before[j]))
   if not q.is_finite() or diff > 15.0:valid=false
   if diff > maximum.get(n,Vector2.ZERO).x:maximum[n]=Vector2(diff,i)
   before[j]=q
  if i in [60,145,181,264,295,306,332,350,376,398,429] and DisplayServer.get_name() != 'headless':
   if i == 60:
    camera.position = Vector3(-2.32,1.44,2.025)
    camera.look_at(Vector3(-3.04,1.064,1.68))
    camera.fov = 43
   elif i == 145:
    camera.position = Vector3(-2.235,1.71,2.98)
    camera.look_at(Vector3(-3.111,1.237,1.97))
    camera.fov = 48
   if i==295:
    camera.position = Vector3(-2.64,1.616,2.65)
    camera.look_at(Vector3(-2.99,1.471,2.31))
    camera.fov = 39
   await process_frame
   await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png(ProjectSettings.globalize_path('res://../tools/cast/check%d.png' % i))
 for n in maximum:
  if maximum[n].x > 6.0:print(n,' <max angle, frame> ',maximum[n])
 print('min/max sole clearance approx. mm: ',foot_extrema[0]*1000, ' / ',foot_extrema[1]*1000,' jaw: ',max_lip, ' blink: ',max_blink)
 print('chops=',hits,' says=',says)
 quit(0 if valid and max_lip > 0.8 and max_blink > 0.95 and hits == 2 and says == 1 else 1)



