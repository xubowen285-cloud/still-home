extends RefCounted
## 西巷。玩家拍几下，被子另一面就回几下。只在当前周目留下灰印。
const AT := Vector3(-41.115,1.425,44.09)
const MARK := 'west_quilt_taps'
const SPACING := [0.,.27,-.27]
var g
var mat:ShaderMaterial
var taps := 0
var returned := 0
var silence := 0.
var age := 0.
var time := 0.
var done := false
var started := false
var visible_marks := Vector3.ZERO

func setup(host,lot:MeshInstance3D):
	g=host
	var cloth=lot.mesh.surface_get_material(0)
	mat=ShaderMaterial.new()
	mat.shader=preload('res://linen.gdshader')
	mat.set_shader_parameter('cloth_color',cloth.albedo_texture)
	mat.set_shader_parameter('detail',cloth.normal_texture)
	lot.set_surface_override_material(0,mat)

func _available()->bool:
	return mat!=null and g.mode=='play' and g.chapter_id==1 and not g.changing and not g.locked and not g.hud.phone and not g.calling and not g.answered and not g.shock.busy and not g.shop_shock.busy and not (g.secret and (g.secret.alert or g.secret.mode!='home'))

func hint()->String:
	if done or started or taps>=3 or not _available():return ''
	var p:Vector3=g.cam.global_position
	if p.x< -40.15 or p.distance_squared_to(AT)>5.8 or not g.faces(AT,.88):return ''
	if not g.physics.stalk_clear(p,AT+Vector3.RIGHT*.23):return ''
	return 'E　拍一拍旧棉被' if taps==0 else 'E　再拍一下'

func use():
	if hint()=='' or (taps>0 and silence<.26):return
	taps+=1
	silence=0.
	mat.set_shader_parameter('palm_z',AT.z)
	g.sound.play('quilt',-2.,AT,1.05-.05*taps)
	if g.secret:g.secret.noise(Vector3(-39.91,0,AT.z),8.,'quilt')

func tick(dt:float):
	if not mat:return
	var d2:float=g.cam.global_position.distance_squared_to(AT)
	if d2<144.:
		time+=dt
		mat.set_shader_parameter('breeze',time)
	if done or taps==0:return
	if not _available() or d2>81.:
		# Leaving never causes the sound to follow the player.
		mat.set_shader_parameter('push',0.)
		done=true
		return
	if not started:
		silence+=dt
		mat.set_shader_parameter('push',-.075*sin(minf(1.,silence/.29)*PI))
		if silence<1.72 or g.hud.sub_left>0.:return
		started=true
		age=.62
	age+=dt
	if age>=.62:
		if returned==taps:
			done=true
			mat.set_shader_parameter('push',0.)
			if g.testing:print('PASS LINEN response=',returned)
			return
		age=0.
		var pos:=AT+Vector3.BACK*float(SPACING[returned])
		mat.set_shader_parameter('palm_z',pos.z)
		g.sound.play('quilt',1.,pos,.72+returned*.06)
		g.sound.play('wood_tick',-5.,pos+Vector3.UP*.52,.78)
		returned+=1
		g.trace[MARK]=returned
	var swell:=smoothstep(.0,.075,age)*(1.-smoothstep(.085,.48,age))
	mat.set_shader_parameter('push',swell*(.108 if g.calm else .186))
	visible_marks[returned-1]=smoothstep(.035,.17,age)
	mat.set_shader_parameter('marks',visible_marks)
