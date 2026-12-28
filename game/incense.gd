extends Node3D
## The three sticks belong to homestead.glb. Leave the burner and ash in place.

const SMOKE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float age;
uniform float seed;
varying float density;

void vertex() {
	float h = UV.y;
	// A pulse reaches the tip of this 43 cm ribbon about 2.7 seconds later.
	float t = age - h * 2.7;
	float phase = t * 2.3 + seed;
	float curl = sin(phase + 5.0 * h + 1.3 * sin(phase * 1.7 - 9.0 * h));
	float eddy = sin(phase * 2.1 - 7.0 * h + 0.7 * curl);
	// Carry the plume into the draught beside the photograph.
	vec3 drift = vec3(
		0.33 * h * smoothstep(0.0, 0.48, h) + h * (0.052 * curl + 0.027 * eddy),
		h * 0.43,
		h * (0.052 * sin(phase - h * 8.0) + 0.019 * eddy)
	);
	float half_width = 0.004 + (0.035 + 0.014 * eddy + 0.012 * curl) * h;
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	VERTEX = drift + right * (UV.x * 2.0 - 1.0) * half_width;
	density = smoothstep(0.0, 0.25, t) * (0.81 + 0.19 * sin(phase * 3.4 + 2.7 * eddy));
}

void fragment() {
	float h = UV.y;
	float x = UV.x * 2.0 - 1.0;
	float veil = exp(-5.4 * x * x) * (1.0 - smoothstep(0.12, 1.0, h));
	ALBEDO = vec3(0.36, 0.358, 0.353);
	ALPHA = 0.13 * density * veil * smoothstep(0.0, 0.045, h);
}
"""

var _sticks: Array[MeshInstance3D] = []
var _rest: Array[Transform3D] = []
var _plumes: Array[ShaderMaterial] = []
var _age := 0.0
var _offered := false


func build(house: Node3D) -> void:
	set_process(false)
	var shader := Shader.new()
	shader.code = SMOKE
	var strip := _ribbon()
	for side in range(-1, 2):
		var stick := house.find_child("H_Incense_stick_%d" % side, true, false) as MeshInstance3D
		if not stick:
			push_warning("Missing incense stick %d in homestead" % side)
			continue
		_sticks.append(stick)
		_rest.append(stick.transform)
		stick.hide()
		# The source mesh has a separate glowing ember below the grey ash.
		for slot in stick.mesh.get_surface_count():
			var source := stick.get_active_material(slot) as StandardMaterial3D
			if source and source.emission_enabled:
				var ember := source.duplicate() as StandardMaterial3D
				ember.emission = Color("f56530")
				ember.emission_energy_multiplier = 1.1
				stick.set_surface_override_material(slot, ember)
		var smoke := MeshInstance3D.new()
		smoke.name = "Smoke"
		smoke.mesh = strip
		# Centre of the ash cap relative to this stick, independent of the burner pivot.
		smoke.position = Vector3(side * 0.024 + 0.003, 0.327 + side * 0.019, 0)
		smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		smoke.custom_aabb = AABB(Vector3(-0.16, -0.01, -0.18), Vector3(0.68, 0.46, 0.36))
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("seed", side * 2.08)
		smoke.material_override = mat
		_plumes.append(mat)
		stick.add_child(smoke)


func offer() -> void:
	if _offered:
		return
	_offered = true
	_process(0.0)
	for stick in _sticks:
		stick.show()
	set_process(true)


func _process(delta: float) -> void:
	var placing := _age < 1.1
	_age += delta
	for i in _sticks.size():
		_plumes[i].set_shader_parameter("age", maxf(0.0, _age - 0.58))
		if not placing:
			continue
		var t := _age - 0.025 * i
		var lift := smoothstep(0.0, 0.55, t)
		var reach := smoothstep(0.0, 0.78, t)
		var settle := smoothstep(0.65, 1.04, t)
		var stick := _sticks[i]
		stick.transparency = 1.0 - smoothstep(0.0, 0.23, t)
		stick.transform = _rest[i]
		stick.position += Vector3(0.14 * (1.0 - reach), 0.09 * (lift - settle), 0.245 * (1.0 - reach))
		stick.rotate_x(-0.41 * (1.0 - reach))
		stick.rotate_z(0.16 * (1.0 - reach))


func _ribbon() -> ArrayMesh:
	# Share a small, continuous strip. The shader bends it without per-frame mesh uploads.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for row in 49:
		for edge in 2:
			var uv := Vector2(edge, row / 48.0)
			surface.set_uv(uv)
			surface.add_vertex(Vector3(uv.x - 0.5, uv.y, 0))
	return surface.commit()
