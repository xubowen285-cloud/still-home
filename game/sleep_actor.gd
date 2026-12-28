extends "res://grandma.gd"
## The kitchen rig supplies the skin, facial morphs and two-bone limb solver.

var eye := Vector3.ZERO
var speech := -1.0


func _ready() -> void:
	super._ready()
	set_process(false)
	preload("res://wardrobe.gd").fit(actor)
	preload("res://supper_actor.gd").scar(self)


func _meal() -> void:
	pass


func _update(_dt: float) -> void:
	pass


func perform(dt: float, distance: float, sit: float, lean: float, tap: float,
		reach: float, touch: float, clasp: float, retreat: float) -> void:
	time += dt
	var breath := sin(time * 1.47)
	var walk := sin(distance * PI * 8.0)
	var sway := sin(distance * PI * 4.0)
	actor.position = Vector3(0.04 + 0.055 * sway - 0.038 * lean, -0.285 * sit + absf(walk) * 0.018,
		-3.84 + 3.04 * distance + 0.12 * sit + 0.025 * lean)
	actor.rotation.y = -0.045 - retreat * PI
	var bend := 0.10 + sit * 0.23 + lean * 0.40 + breath * 0.009
	var spine := Basis(Vector3.RIGHT, bend * 0.53)
	var chest := Basis(Vector3.RIGHT, bend) * Basis(Vector3.BACK, sway * 0.028)
	_set_rotation("spine", Basis.IDENTITY, spine)
	_set_rotation("chest", spine, chest)
	var neck := Basis(Vector3.RIGHT, bend * 0.58 + 0.17)
	var nod := 0.26 + 0.14 * sit + 0.14 * tap + 0.22 * reach - 0.12 * lean
	var head := Basis(Vector3.UP, -0.10 + 0.09 * reach + 0.026 * sin(time * 0.89))
	head *= Basis(Vector3.RIGHT, nod + 0.013 * breath)
	head *= Basis(Vector3.BACK, 0.04 - 0.16 * lean + 0.025 * sin(time * 0.8))
	_set_rotation("neck", chest, neck)
	_set_rotation("head", neck, head)
	var back := _point("spine") + spine * (_point("chest") - _point("spine"))
	var n := back + chest * (_point("neck") - _point("chest"))
	var skull := n + neck * (_point("head") - _point("neck"))
	eye = actor.to_global(skull + head * (Vector3(0, 1.428, 0.2) - _point("head")))
	for s in [-1.0, 1.0]:
		var side := ".L" if s > 0 else ".R"
		var shoulder := back + chest * (_point("arm" + side) - _point("chest"))
		var wrist := _point("hand" + side) + Vector3(0, absf(walk) * 0.02, -s * walk * 0.072)
		var rest_wrist := Vector3(s * 0.24, 0.646 + 0.003 * breath, -0.405)
		if s > 0:
			rest_wrist += Vector3(0.042, 0.098 - 0.056 * tap, 0.044)
			rest_wrist = rest_wrist.lerp(Vector3(0.106, 0.770 - 0.025 * touch + 0.023 * clasp, -0.387 + 0.014 * clasp), reach)
		wrist = wrist.lerp(actor.to_local(rest_wrist), sit)
		var fore := _solve("arm", "forearm", "hand", side, shoulder, wrist,
			Vector3(s * 0.7, -1, -0.38), chest)
		var palm := Basis(Vector3.BACK, s * sit * 1.35) * Basis(Vector3.RIGHT, -1.48 * sit)
		_set_rotation("hand" + side, fore, palm)
		_fingers(side, s, 0.30 - 0.23 * sit + 0.43 * clasp)
		if s > 0 and reach > 0.01:
			_set_rotation("finger5-1.L", Basis.IDENTITY, Basis(Vector3.FORWARD, 0.50 * clasp + 0.12 * reach))
		var foot := _point("foot" + side)
		foot += Vector3(0, 0.285 * sit + maxf(0, s * sway) * 0.05, 0.25 * sit + s * walk * 0.14)
		var calf := _solve("thigh", "shin", "foot", side, _point("thigh" + side), foot,
			Vector3.BACK, Basis.IDENTITY)
		_set_rotation("foot" + side, calf, Basis.IDENTITY)
	eye_lead = Vector2(-0.028, 0.055 * reach)
	turn = 0.0
	_expression(dt, 1.0)
	if speech >= 0.0:
		speech += dt
		var articulating := smoothstep(0.16, 0.35, speech) * (1.0 - smoothstep(2.43, 2.62, speech))
		face.set_blend_shape_value(1, articulating * (0.19 + 0.59 * absf(sin(10.8 * speech))))
	face.set_blend_shape_value(2, 0.18 * lean + 0.52 * clasp)
