# APOCALYPSE ZERO - Fase 1 en Godot 4 (prueba básica).
# Terreno procedural, cámara en tercera persona y controles táctiles.
extends Node3D

const SIZE := 400.0      # metros por lado en esta primera prueba
const RES := 96          # vértices por lado

var noise := FastNoiseLite.new()
var camera: Camera3D
var fps_label: Label
var pos := Vector3.ZERO
var yaw := 0.0
var move_vec := Vector2.ZERO
var joy_id := -1
var joy_origin := Vector2.ZERO

func _ready() -> void:
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.01
	noise.fractal_octaves = 4
	_build_environment()
	_build_terrain()
	camera = Camera3D.new()
	camera.far = 1000.0
	camera.fov = 70.0
	add_child(camera)
	_build_hud()

func height_at(x: float, z: float) -> float:
	return noise.get_noise_2d(x, z) * 12.0

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.fog_enabled = true
	env.fog_density = 0.002
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)

func _build_terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := SIZE / 2.0
	var step := SIZE / RES
	for i in RES:
		for j in RES:
			var x0 := -half + i * step
			var z0 := -half + j * step
			var x1 := x0 + step
			var z1 := z0 + step
			_add_vertex(st, x0, z0)
			_add_vertex(st, x1, z0)
			_add_vertex(st, x0, z1)
			_add_vertex(st, x1, z0)
			_add_vertex(st, x1, z1)
			_add_vertex(st, x0, z1)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.38, 0.2)
	mat.roughness = 1.0
	mi.material_override = mat
	add_child(mi)

func _add_vertex(st: SurfaceTool, x: float, z: float) -> void:
	st.set_uv(Vector2(x, z) * 0.1)
	st.add_vertex(Vector3(x, height_at(x, z), z))

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	fps_label = Label.new()
	fps_label.position = Vector2(12, 12)
	fps_label.add_theme_font_size_override("font_size", 22)
	layer.add_child(fps_label)

func _input(event: InputEvent) -> void:
	var half_width := get_viewport().get_visible_rect().size.x * 0.5
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x < half_width and joy_id == -1:
			joy_id = event.index
			joy_origin = event.position
		elif not event.pressed and event.index == joy_id:
			joy_id = -1
			move_vec = Vector2.ZERO
	elif event is InputEventScreenDrag:
		if event.index == joy_id:
			move_vec = ((event.position - joy_origin) / 80.0).limit_length(1.0)
		elif event.position.x >= half_width:
			yaw -= event.relative.x * 0.005

func _process(delta: float) -> void:
	# Teclado para pruebas en PC (flechas o WASD)
	if joy_id == -1:
		move_vec = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

	if move_vec.length() > 0.05:
		var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
		var right := Vector3(cos(yaw), 0.0, -sin(yaw))
		var dir := (right * move_vec.x - forward * move_vec.y).normalized()
		pos += dir * 5.0 * delta * min(move_vec.length(), 1.0)

	pos.y = height_at(pos.x, pos.z) + 1.7
	var forward_dir := Vector3(-sin(yaw), 0.0, -cos(yaw))
	camera.global_position = pos - forward_dir * 4.5 + Vector3(0.0, 2.2, 0.0)
	camera.look_at(pos + Vector3(0.0, 1.0, 0.0), Vector3.UP)

	fps_label.text = "FPS: %d" % Engine.get_frames_per_second()
