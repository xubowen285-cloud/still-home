extends "res://remake12/slice.gd"
## R16 independent candidate: source-proven real out-the-window roof geometry and physical sound masks.
## R12 stays the comparison baseline. No camera lock, no external protected music.
const ACOUSTICS=preload('res://remake16/acoustic_native.gd')
# Actual corrected window aperture center (4.139,1.708,-.2545), exterior along +X.
const WINDOW_RAIN:=Vector3(4.30,1.708,-.2545)
var ceramic_space=ACOUSTICS.new()
var window_space=ACOUSTICS.new()
var rain_window:AudioStreamPlayer3D
var ceramic_space_state:Dictionary={}
var rain_space_state:Dictionary={}
var acoustics_enabled:=true
func _ready()->void:
 room_scene_path='res://remake10/world/room_r18_native_mips.gltf'
 room_save_filename='r18_first_watch.cfg'
 super._ready()
 if active:
  save_path=OS.get_user_data_dir().path_join(room_save_filename)
  print('R18 independent portable save path ',save_path)
  if not apply_native_metric_filter():stop('R18 actual material variant missing')
func restore()->void:
 save_path=OS.get_user_data_dir().path_join(room_save_filename)
 var f:=ConfigFile.new()
 if f.load(save_path)==OK:
  var state:=str(f.get_value('progress','stage','arrival'));stage=state if state in ['arrival','heard','ended'] else 'arrival'
  if stage=='heard':echo_delay=1.35
func make_audio()->void:
 super.make_audio()
 acoustics_enabled=OS.get_environment('SH_R16_DISABLE_SPATIAL_ACOUSTICS')!='1'
 if not acoustics_enabled:return
 if not ceramic_space.install('StillHomeR18CeramicSpace',ceramic):stop('R16 independent ceramic acoustic bus unavailable');return
 # Real authorized R12 rain recording: quiet interior diffuse bed and a separate physically
 # localized window source with offset playback, not a louder identical synced layer.
 rain.volume_db=-27.
 rain_window=AudioStreamPlayer3D.new();rain_window.name='ActualWindowRain';add_child(rain_window);rain_window.position=WINDOW_RAIN
 rain_window.stream=rain.stream;rain_window.volume_db=-17.;rain_window.unit_size=1.7;rain_window.max_distance=15.;rain_window.max_polyphony=1
 if not window_space.install('StillHomeR18WindowSpace',rain_window):stop('R16 independent window acoustic bus unavailable');return
 var duration:=rain_window.stream.get_length() if rain_window.stream else 0.
 rain_window.play(minf(7.31,duration*.37))
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active or not acoustics_enabled or not is_instance_valid(rain_window):return
 var world:=cam.get_world_3d();var ear:=cam.global_position
 # Real physical rays ignore player's own capsule and use actual wall/room collider mask.
 ceramic_space_state=ceramic_space.tick(world,ear,ceramic.global_position,body.get_rid(),1,dt)
 rain_space_state=window_space.tick(world,ear,rain_window.global_position,body.get_rid(),1,dt)
func _exit_tree()->void:
 if is_instance_valid(rain_window):rain_window.stop()
 if is_instance_valid(ceramic):ceramic.stop()
 if is_instance_valid(rain):rain.stop()
 if is_instance_valid(feet):feet.stop()
 ceramic_space.close();window_space.close()

func make_environment()->void:
 super.make_environment()
 if OS.get_environment('SH_R16_LEGACY_LIGHTING')=='1':return
 var fixture_script=preload('res://remake16/physical_fixture_lighting.gd')
 var fixture=fixture_script.new()
 if not fixture.install(self,house):stop('R16 physical fixture geometry/lighting gate failed')

func apply_native_metric_filter()->bool:
 # Only set the renderer filter after native importer generated persistent levels.
 # Do not generate or read back heavy texture images at each startup.
 var selected=["Real captured aged painted walls","Real worn domestic floor ceramics"]
 var cache:Dictionary={};var count:=0
 for n in house.find_children('*','MeshInstance3D',true,false):
  var m:=n as MeshInstance3D
  for s in m.mesh.get_surface_count():
   var old:=m.get_active_material(s) as BaseMaterial3D
   if not old or not old.resource_name in selected:continue
   if m.material_override:return false
   var id:=old.get_instance_id();var material:BaseMaterial3D
   if cache.has(id):material=cache[id]
   else:
    for prop in ['albedo_texture','normal_texture','roughness_texture']:
     var tex:=old.get(prop) as Texture2D
     if not tex or not '/textures_mip_v1/' in tex.resource_path:return false
    material=old.duplicate() as BaseMaterial3D;material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC;cache[id]=material
   m.set_surface_override_material(s,material);count+=1
 return count==3 and cache.size()==2
