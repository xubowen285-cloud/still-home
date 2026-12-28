extends SceneTree

class Brush:
	const PAPER := Color("f2e8cf")
	const MUTED := Color("b9b4aa")
	var size := Vector2(1920, 1080)
	var rects: Array[Rect2] = []
	var colors: Array[Color] = []
	func draw_rect(rect: Rect2, color: Color):
		rects.append(rect)
		colors.append(color)

var failed := 0
var stride

func check(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)

func hud() -> Brush:
	var brush := Brush.new()
	stride.paint(brush)
	return brush

func curve(hz: int) -> void:
	stride.reset()
	var dt := 1.0 / hz
	var travel := 0.0
	for i in range(1, hz * 37 / 2 + 1):
		var run := i <= 7 * hz
		var pace: float = stride.speed(Vector2.UP, run, false, false, false)
		stride.commit(pace * dt, dt)
		if run:
			travel += pace * dt
		var time := i * dt
		var expected := 100.0 * (1.0 - time / 7.0) if run else maxf(0.0, time - 8.5) * 10.0
		if absf(stride.stamina - expected) > 0.00001 or stride.tired != (i >= hz * 7 and i < hz * 11):
			check(false, "curve mismatch at %d Hz, %.6f s, value %.8f" % [hz, time, stride.stamina])
			return
		if hz == 60 and (i % hz == 0 or i == hz * 17 / 2 or i == hz * 37 / 2):
			print("t=%5.2f stamina=%7.3f tired=%s sprint=%s" % [time, stride.stamina, stride.tired, stride.sprint])
		if i == hz * 7:
			var exhausted := hud()
			check(exhausted.rects[-1].position.x == 142.0, "25% mark")
		if i == hz * 11:
			check(hud().rects[-1].size.x == 56.0, "25% bar")
	check(is_equal_approx(travel, 31.5), "sprint distance")
	check(hud().colors[-1].a == 1.0, "full bar visible")
	stride.commit(0.0, 0.4)
	check(is_equal_approx(hud().colors[-1].a, 0.5), "half fade")
	stride.commit(0.0, 0.0)
	check(is_equal_approx(hud().colors[-1].a, 0.5), "pause freezes fade")
	stride.commit(0.0, 0.4)
	check(hud().rects.is_empty(), "fade finished")
	print("curve %d Hz, %.3f m" % [hz, travel])

func controls() -> void:
	stride.reset()
	check(hud().rects.is_empty(), "hidden on reset")
	for outside in [false, true]:
		for call in [false, true]:
			for crouch in [false, true]:
				for run in [false, true]:
					var expected := 0.9 if crouch else 4.5 if run else 2.2 if outside else 1.8
					var pace: float = stride.speed(Vector2.ONE.normalized(), run, crouch, outside, call)
					check(is_equal_approx(pace, expected * (0.78 if call else 1.0)), "pace matrix")
					stride.commit(pace * 0.01, 0.01)
					check(stride.sprint == (run and not crouch), "sprint matrix")
	stride.reset()
	stride.speed(Vector2.ZERO, true, false, false, false)
	stride.commit(0.3, 1.0)
	check(not stride.sprint and stride.stamina == 100.0, "idle with inertia")
	stride.speed(Vector2.RIGHT, true, false, false, false)
	stride.commit(15.75, 3.5)
	for i in 60:
		stride.commit(0.0, 0.0)
		hud()
	check(stride.stamina == 50.0, "pause")
	stride.speed(Vector2.RIGHT, true, false, false, false)
	stride.commit(0.0, 1.75)
	check(not stride.sprint and stride.stamina == 52.5, "blocked, delay crossing")
	stride.speed(Vector2.RIGHT, true, false, false, false)
	stride.commit(31.5, 7.0)
	for i in 240:
		check(stride.speed(Vector2.RIGHT, true, false, false, false) == 1.8, "held Shift recovery")
		stride.commit(1.8 / 60.0, 1.0 / 60.0)
	check(stride.speed(Vector2.RIGHT, true, false, false, false) == 4.5, "held Shift resumes")
	stride.reset()
	check(not stride.sprint and not stride.tired and stride.stamina == 100.0 and hud().rects.is_empty(), "reset")

func solid(parent: CollisionObject3D, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	parent.add_child(shape)
	root.add_child(parent)

func wall() -> void:
	stride.reset()
	var body := CharacterBody3D.new()
	body.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	solid(body, Vector3(0.4, 1.6, 0.4))
	var stop := StaticBody3D.new()
	stop.position.x = 2.7
	solid(stop, Vector3(1, 4, 4))
	await physics_frame
	var dt := 1.0 / 60.0
	var minimum := 100.0
	var blocked := 0
	for i in 600:
		await physics_frame
		var pace: float = stride.speed(Vector2.RIGHT, true, false, false, false)
		body.velocity.x = move_toward(body.velocity.x, pace, dt * 7.0)
		var prev := body.position
		body.move_and_slide()
		var moved := body.position.distance_to(prev)
		var before: float = stride.stamina
		stride.commit(moved, dt)
		minimum = minf(minimum, stride.stamina)
		if moved == 0.0:
			blocked += 1
			check(stride.stamina >= before and not stride.sprint, "wall contact")
	check(absf(body.position.x - 2.0) < 0.001 and blocked > 510 and minimum < 100.0 and stride.stamina == 100.0, "wall run")
	print("wall x=%.6f blocked=%d/600 min=%.3f final=%.3f" % [body.position.x, blocked, minimum, stride.stamina])
	body.velocity = Vector3.ZERO
	for i in 420:
		await physics_frame
		var pace: float = stride.speed(Vector2.DOWN, true, false, false, false)
		body.velocity.z = move_toward(body.velocity.z, pace, dt * 7.0)
		var prev := body.position
		body.move_and_slide()
		stride.commit(body.position.distance_to(prev), dt)
		check(stride.tired == (i == 419), "sprint from rest")
	print("from rest 60 Hz, a=7 m/s^2, 7 s, %.4f m, stamina=%.3f" % [body.position.z, stride.stamina])
	check(absf(body.position.z - 30.091) < 0.01 and stride.stamina == 0.0, "distance from rest")
	body.queue_free()
	stop.queue_free()

func _initialize() -> void:
	call_deferred("run_checks")

func run_checks() -> void:
	var path := ProjectSettings.globalize_path("res://").path_join("../../../game/stride.gd").simplify_path()
	var module := load(path)
	if not module or not module.can_instantiate():
		quit(1)
		return
	stride = module.new()
	print("Godot ", Engine.get_version_info().string, " | ", DisplayServer.get_name(), " | ", OS.get_user_data_dir())
	controls()
	for hz in [30, 60, 120, 144]:
		curve(hz)
	await wall()
	print("PASS stride 0.2.3" if not failed else "FAILED %d" % failed)
	quit(1 if failed else 0)
