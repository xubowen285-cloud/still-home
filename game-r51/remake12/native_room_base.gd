extends Node3D
## Reusable native-room controller, first configured for R12. Current R7/R10/R11 entries remain unchanged.
const FONT=preload('res://remake6/font/FirstWatch.otf')
const STEP=preload('res://remake6/step_assist.gd')
var room_scene_path:='res://remake10/world/room_r12.gltf'
var room_layout_path:='res://remake12/room-layout.json'
var room_save_filename:='r12_first_watch.cfg'
var room_overlay_path:='res://remake10/world/cabinet_r12.glb'
var expected_quality_overlay_count:=11
var active:=true
var qa:=false
var body:=CharacterBody3D.new()
var head:=Node3D.new()
var cam:=Camera3D.new()
var drive:=Vector2.ZERO
var house:Node3D
var quality_overlay_count:=0
var witness:Node3D
var portrait:=Vector3.ZERO
var bowl_point:=Vector3.ZERO
var bowl_rest:=Vector3.ZERO
var stage:='arrival'
var sound_events:=0
var native_collision_count:=0
var echo_delay:=-1.
var bowl_time:=-1.
var elapsed:=0.
var stride:=0.
var subtitle_time:=0.
var ceramic:=AudioStreamPlayer3D.new()
var rain:=AudioStreamPlayer.new()
var feet:=AudioStreamPlayer.new()
var ui:=CanvasLayer.new()
var subtitle:Label
var prompt:Label
var save_path:=''
func vec(a:Array)->Vector3:return Vector3(float(a[0]),float(a[1]),float(a[2]))
func stop(msg:String)->void:
 active=false;push_error(msg)
 if not qa:get_tree().quit(3)
func _ready()->void:
 var root:=OS.get_environment('SH_PORTABLE_ROOT').replace('\\','/').simplify_path()
 var data:=OS.get_user_data_dir().replace('\\','/').simplify_path()
 if root.is_empty() or not data.begins_with(root+'/userdata/'):
  stop('Portable path missing; launch with the existing portable launcher');return
 save_path=data.path_join(room_save_filename)
 var pack:=load(room_scene_path) as PackedScene
 if not pack:stop('Actual native room missing');return
 var layout:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(room_layout_path))
 portrait=vec(layout.portrait);bowl_point=vec(layout.bowl);house=pack.instantiate();add_child(house)
 witness=house.find_child('R10_Grandma_Bowl',true,false) as Node3D
 if not witness:stop('Actual scanned ceramic mesh missing');return
 bowl_rest=witness.position
 if OS.get_environment('SH_R12_DISABLE_CABINET_OVERLAY')!='1':
  if not ResourceLoader.exists(room_overlay_path):stop('Declared selective cabinet candidate missing');return
  var quality_pack:=load(room_overlay_path) as PackedScene
  if not quality_pack:stop('Declared independent cabinet quality layer failed');return
  var layer:Node3D=quality_pack.instantiate();layer.name='NativeCabinetQualityCandidate';add_child(layer)
  # Overlay is authored in world metres; never inherit donor cabinet scale/rotation.
  layer.global_transform=Transform3D.IDENTITY
  quality_overlay_count=layer.find_children('*','MeshInstance3D',true,false).size()
  if quality_overlay_count!=expected_quality_overlay_count:stop('Unexpected native cabinet module count '+str(quality_overlay_count));return
 for mesh in house.find_children('*','MeshInstance3D',true,false):
  var nm:=str(mesh.name).to_lower()
  if nm.begins_with('base_m_mainparts') or nm.begins_with('bathroom_wall') or nm.begins_with('wallcloset') or nm.begins_with('cabinets_m_kitchen') or nm.begins_with('plank_m_kitchen') or nm.begins_with('table_m_livingroom') or nm.begins_with('stool') or nm.begins_with('door_m_mainparts'):
   mesh.create_trimesh_collision();native_collision_count+=1
 for entry in layout.colliders:
  var b:=StaticBody3D.new();b.name=entry.name;add_child(b);b.position=vec(entry.center)
  var c:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=vec(entry.size);c.shape=sh;b.add_child(c);native_collision_count+=1
 if native_collision_count<6:stop('Insufficient actual furniture/room collision');return
 body.collision_layer=2;body.collision_mask=1;add_child(body);body.position=vec(layout.start);body.floor_snap_length=.20
 var sh:=CapsuleShape3D.new();sh.radius=.21;sh.height=1.68;var shell:=CollisionShape3D.new();shell.shape=sh;shell.position.y=.84;body.add_child(shell);body.add_child(head);head.position.y=1.60;head.add_child(cam);cam.current=true;cam.fov=65.;cam.near=.035;cam.far=90.
 make_environment();make_audio();make_ui()
 if not qa:
  restore();Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 face(portrait if stage=='arrival' else bowl_point)
 if stage=='arrival':say('爸：奶奶昨晚走了。你先回去看看她。',6.5)
 print('Native-room controller loaded ',room_scene_path,' collisions=',native_collision_count,' independent_cabinet_meshes=',quality_overlay_count,' portable=',save_path)
func make_environment()->void:
 var w:=WorldEnvironment.new();var env:=Environment.new();w.environment=env;add_child(w);env.background_mode=Environment.BG_SKY;env.sky=Sky.new();var sky:=PanoramaSkyMaterial.new();sky.panorama=load('res://remake6/environment/real-overcast.hdr') as Texture2D;env.sky.sky_material=sky;env.background_energy_multiplier=.42
 env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY;env.ambient_light_sky_contribution=1.;env.ambient_light_energy=.25;env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 env.tonemap_mode=Environment.TONE_MAPPER_ACES;env.tonemap_exposure=1.;env.tonemap_white=6.;env.ssao_enabled=true;env.ssao_radius=.22;env.ssao_intensity=.75;env.ssil_enabled=false;env.sdfgi_enabled=false
 light(Vector3(.20,2.72,-2.16),Color(1.,.87,.70),1.5,4.2)
 light(Vector3(1.92,2.70,-1.04),Color(1.,.79,.54),1.05,3.8)
 light(Vector3(6.7,3.8,-.23),Color(.61,.76,1.),2.2,8.)
func light(at:Vector3,col:Color,energy:float,range_:float)->void:
 var l:=OmniLight3D.new();add_child(l);l.position=at;l.light_color=col;l.light_energy=energy;l.omni_range=range_;l.shadow_enabled=true;l.light_size=.19
func make_audio()->void:
 ceramic.stream=load('res://remake6/audio/bowl.wav') as AudioStream;ceramic.unit_size=1.;ceramic.max_distance=11.;ceramic.volume_db=-12;add_child(ceramic);ceramic.position=bowl_point
 rain.stream=load('res://remake6/audio/rain-bed.ogg') as AudioStream;rain.volume_db=-14;add_child(rain);rain.play()
 feet.stream=load('res://remake6/audio/step.wav') as AudioStream;feet.volume_db=-15;add_child(feet)
func label(top:float,bottom:float,size:int)->Label:
 var l:=Label.new();l.anchor_left=.1;l.anchor_right=.9;l.anchor_top=top;l.anchor_bottom=bottom;l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.mouse_filter=Control.MOUSE_FILTER_IGNORE;l.add_theme_font_override('font',FONT);l.add_theme_font_size_override('font_size',size);l.add_theme_color_override('font_color',Color('#eee9dc'));l.add_theme_color_override('font_shadow_color',Color(0,0,0,.95));l.add_theme_constant_override('shadow_offset_x',2);l.add_theme_constant_override('shadow_offset_y',2);ui.add_child(l);return l
func make_ui()->void:
 add_child(ui);subtitle=label(.79,.91,26);prompt=label(.68,.76,23);label(.49,.51,14).text='·';label(.02,.065,18).text='W/A/S/D 行走　鼠标观察　E 互动　Esc 释放鼠标　F10 保存退出'
func say(txt:String,duration:float)->void:
 subtitle.text=txt;subtitle_time=duration
func face(to:Vector3)->void:
 var d:=to-cam.global_position;body.rotation.y=atan2(-d.x,-d.z);head.rotation.x=atan2(d.y,Vector2(d.x,d.z).length())
func near(to:Vector3,dist:float)->bool:
 var d:=to-cam.global_position;return d.length()<=dist and (-cam.global_basis.z).dot(d.normalized())>.58
func interact()->void:
 if stage=='arrival' and near(portrait,2.0):
  stage='heard';echo_delay=1.25;say('奶奶，我回来了。',2.4);save()
 elif stage=='heard' and near(bowl_point,1.7):
  stage='ended';echo_delay=.42;say('两只碗。门明明一直锁着。',4.5);save()
func sound_event()->void:
 ceramic.play();sound_events+=1;bowl_time=0.
func save()->bool:
 if qa:return true
 var f:=ConfigFile.new();f.set_value('progress','stage',stage)
 var err:=f.save(save_path)
 if err!=OK:say('保存失败，请确认游戏目录可写。',6.);return false
 return true
func restore()->void:
 var f:=ConfigFile.new()
 if f.load(save_path)==OK:
  var state:=str(f.get_value('progress','stage','arrival'));stage=state if state in ['arrival','heard','ended'] else 'arrival'
  if stage=='heard':echo_delay=1.35
func _unhandled_input(event:InputEvent)->void:
 if qa:return
 if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
  body.rotate_y(-event.relative.x*.0022);head.rotation.x=clampf(head.rotation.x-event.relative.y*.0022,-1.42,1.42)
 if event is InputEventKey and event.pressed and not event.echo:
  match event.physical_keycode:
   KEY_E:interact()
   KEY_ESCAPE:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
   KEY_F10:
    if save():get_tree().quit()
func _physics_process(dt:float)->void:
 if not active:return
 elapsed+=dt
 var v:=drive if qa else Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
 if not qa and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:v=Vector2.ZERO
 var dir:=body.global_basis*Vector3(v.x,0,v.y).normalized();body.velocity.x=move_toward(body.velocity.x,dir.x*2.,dt*10.);body.velocity.z=move_toward(body.velocity.z,dir.z*2.,dt*10.);body.velocity.y=-.35 if body.is_on_floor() else body.velocity.y-9.81*dt
 var before:=body.position;var intended:=Vector3(body.velocity.x,0.,body.velocity.z)*dt;body.move_and_slide()
 var moved:=Vector2(body.position.x-before.x,body.position.z-before.z).length()
 if moved<intended.length()*.40 and STEP.climb(body,intended):moved=Vector2(body.position.x-before.x,body.position.z-before.z).length()
 stride+=moved
 if stride>.63 and body.is_on_floor():stride=0.;feet.pitch_scale=1.+.035*sin(elapsed*11.);feet.play()
 head.position.y=1.60+.008*sin(elapsed*8.)*clampf(moved/dt,0.,1.)
 if echo_delay>=0.:
  echo_delay-=dt
  if echo_delay<=0.:echo_delay=-1.;sound_event()
 if bowl_time>=0.:
  bowl_time+=dt;witness.position=bowl_rest+Vector3(0.,.004*exp(-bowl_time*7.)*absf(sin(bowl_time*25.)),0.);witness.rotation.z=.017*sin(bowl_time*30.)*exp(-bowl_time*6.)
  if bowl_time>1.2:witness.position=bowl_rest;witness.rotation.z=0.;bowl_time=-1.
 if subtitle_time>0.:subtitle_time-=dt
 elif subtitle:subtitle.text=''
 if prompt:prompt.text='E　看看奶奶的遗照' if stage=='arrival' and near(portrait,2.0) else 'E　看看瓷碗' if stage=='heard' and near(bowl_point,1.7) else ''
