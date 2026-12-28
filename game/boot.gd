extends Control

const MAIN := "res://main.tscn"
const MODELS := ["res://assets/homestead.glb", "res://assets/grandma.glb"]
const PAPER := Color("f2e8cf")
const RED := Color("ba4938")

var brush := SystemFont.new()
var serif := SystemFont.new()
var models := {}
var progress := 0.0
var elapsed := 0.0
var fade := 0.0
var failed := false
var loaders := {}


func _ready() -> void:
	brush.font_names = PackedStringArray(["STXingkai", "华文行楷", "KaiTi", "SimSun"])
	serif.font_names = PackedStringArray(["Noto Serif SC", "Songti SC", "SimSun"])
	for path in MODELS:
		# Dummy rendering storage is not safe for parallel texture creation.
		if DisplayServer.get_name() == "headless":
			var scene := _load_model(path)
			if scene == null:
				_fail(path, ERR_FILE_CORRUPT)
				return
			models[path] = scene
			continue
		var thread := Thread.new()
		var error := thread.start(_load_model.bind(path))
		if error != OK:
			_fail(path, error)
			return
		loaders[path] = thread


static func _load_model(path: String) -> PackedScene:
	return ResourceLoader.load(path,"PackedScene") as PackedScene


func _exit_tree() -> void:
	for thread in loaders.values():
		if thread.is_started(): thread.wait_to_finish()


func _process(delta: float) -> void:
	elapsed += delta
	for path in MODELS:
		if models.has(path) or loaders[path].is_alive():continue
		var model := loaders[path].wait_to_finish() as PackedScene
		if model == null:
			_fail(path, ERR_FILE_CORRUPT)
			return
		models[path] = model
	progress = move_toward(progress, float(models.size())/MODELS.size(),delta*3.0)
	queue_redraw()
	if progress < 1.0:
		return
	fade = minf(fade + delta * 3.5, 1.0)
	if fade < 1.0:
		return
	# Threaded results would otherwise lose their last reference as Boot exits.
	# Share the PackedScenes with main.gd and subsequent restarts of this chapter.
	var tree := get_tree()
	tree.set_meta(&"chapter_models", models)
	var error := tree.change_scene_to_file(MAIN)
	if error != OK:
		_fail(MAIN, error)


func _fail(path: String, error: int) -> void:
	push_error("Could not load %s (%s)" % [path, error_string(error)])
	failed = true
	fade = 0.0
	set_process(false)
	queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if failed and event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ENTER, KEY_KP_ENTER:
				get_tree().reload_current_scene.call_deferred()
			KEY_ESCAPE:
				get_tree().quit()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("070b0e"))
	draw_set_transform(size * 0.5)
	# A warm sliver of light from the old gate, with a slowly shifting pool below.
	var light := 0.92 + 0.06 * sin(elapsed * 2.7) + 0.02 * sin(elapsed * 6.9)
	var amber := Color("e8ae6e")
	for i in range(20, 0, -1):
		var width := i * 1.6
		draw_rect(Rect2(-width, -218, width * 2, 109), Color(amber, light * 0.009))
	draw_line(Vector2(0, -218), Vector2(0, -109), Color(amber, light), 2.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-1, -109), Vector2(1, -109),
		Vector2(29, -82), Vector2(15, -82)]), Color(amber, light * 0.28))
	_center("她还在家", brush, 104, 40, PAPER)
	_center("夜话 · 0.2.4 字幕版", serif, 24, 102, Color("cbb699"))
	if failed:
		_center("未能载入游戏　　回车重试　　Esc 退出", serif, 27, 325, PAPER)
	else:
		var end := -156.0 + 312.0 * (progress if progress>0 else 0.06*(1.0-cos(elapsed*2.2)))
		draw_line(Vector2(-156, 288), Vector2(156, 288), Color("38332e"), 2)
		draw_line(Vector2(-156, 288), Vector2(end, 288), RED, 2)
		var point := Vector2(end, 288)
		draw_colored_polygon(PackedVector2Array([point + Vector2.LEFT * 6, point + Vector2.UP * 6,
			point + Vector2.RIGHT * 6, point + Vector2.DOWN * 6]), RED)
		_center("正 在 载 入", serif, 23, 345, Color(PAPER, 0.65 + 0.16 * sin(elapsed * 2.2)))
	draw_set_transform(Vector2.ZERO)
	if fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.007, 0.008, 0.01, fade))


func _center(text: String, font: Font, pixels: int, baseline: float, color: Color) -> void:
	draw_string(font, Vector2(-size.x * 0.5, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, pixels, color)
