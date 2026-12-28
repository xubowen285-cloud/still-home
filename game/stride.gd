extends RefCounted

const RUN_SECONDS := 7.0
const RECOVERY_DELAY := 1.5
const RECOVERY_SECONDS := 10.0
const RESUME_AT := 25.0
const FADE_SECONDS := 0.8
const EPSILON := 0.000001

var sprint: bool = false
var stamina: float = 100.0
var tired: bool = false
var _speed_cap := 4.5
var _delay := 0.0
var _fade := 0.0

func reset() -> void:
	sprint = false
	stamina = 100.0
	tired = false
	_delay = 0.0
	_fade = 0.0

func speed(axis: Vector2, run: bool, crouch: bool, outside: bool, calling: bool) -> float:
	sprint = run and not crouch and not tired and axis.length_squared() > 0.0025
	var pace := 2.2 if outside else 1.8
	if crouch:
		pace = 0.9
	elif sprint:
		pace = 4.5
	_speed_cap = pace * 0.78 if calling else pace
	return _speed_cap

# Call after move_and_slide with horizontal travel. Ignore contact jitter at walls.
func commit(distance: float, dt: float) -> void:
	if dt <= 0.0:
		return
	sprint = sprint and distance > 0.01 * dt
	if sprint:
		stamina = maxf(0.0, stamina - minf(dt, distance / _speed_cap) * 100.0 / RUN_SECONDS)
		if stamina < EPSILON:
			stamina = 0.0
			tired = true
			sprint = false
		_delay = RECOVERY_DELAY
		_fade = FADE_SECONDS
		return

	# Carry any fraction of this tick left after the delay into recovery.
	var remaining := maxf(0.0, dt - _delay)
	_delay = maxf(0.0, _delay - dt)
	if stamina < 100.0:
		var used := minf(remaining, (100.0 - stamina) * RECOVERY_SECONDS / 100.0)
		stamina += used * 100.0 / RECOVERY_SECONDS
		if stamina >= RESUME_AT - EPSILON:
			stamina = maxf(stamina, RESUME_AT)
			tired = false
		if stamina < 100.0 - EPSILON:
			return
		stamina = 100.0
		remaining -= used
	_fade = maxf(0.0, _fade - remaining)

func paint(h) -> void:
	if _fade < EPSILON:
		return
	var alpha := smoothstep(0.0, FADE_SECONDS, _fade)
	var bar := Rect2(86.0, h.size.y - 100.0, 224.0, 6.0)
	h.draw_rect(bar.grow(2.0), Color(0.015, 0.018, 0.018, 0.8 * alpha))
	h.draw_rect(bar, Color(h.MUTED, 0.36 * alpha))
	if stamina > 0.0:
		var fill := Rect2(bar.position, Vector2(bar.size.x * stamina / 100.0, bar.size.y))
		h.draw_rect(fill, Color(Color("ef8765") if tired else h.PAPER, alpha))
	if tired:
		var mark := bar.position + Vector2(bar.size.x * RESUME_AT / 100.0, -2.0)
		h.draw_rect(Rect2(mark, Vector2(2, 10)), Color(h.PAPER, alpha))
