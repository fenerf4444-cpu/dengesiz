extends Node3D
## Model kontrol galerisi: tüm nesneleri ızgarada gösterip ekran görüntüsü alır.
var frame := 0

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.82, 0.78, 0.7)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.9, 0.88, 0.85)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.6
	add_child(sun)
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(4, 4)
	floor.mesh = pm
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.75, 0.72, 0.66)
	floor.material_override = fm
	add_child(floor)
	var ids: Array = Catalog.ids()
	var cols := 6
	for i in ids.size():
		var vis: Node3D = Catalog.scene(ids[i]).instantiate()
		DMaterials.apply_tree(vis)
		vis.position = Vector3((i % cols - (cols - 1) / 2.0) * 0.4, 0, (i / cols) * 0.4 - 1.0)
		add_child(vis)
		var l := Label3D.new()
		l.text = ids[i]
		l.font_size = 18
		l.pixel_size = 0.001
		l.position = vis.position + Vector3(0, -0.0, 0.16)
		l.rotation_degrees.x = -90
		add_child(l)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.3, 1.5)
	cam.look_at_from_position(cam.position, Vector3(0, 0, 0.0))
	cam.fov = 50
	add_child(cam)

func _process(_d: float) -> void:
	frame += 1
	if frame == 8:
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/248349010982/scratchpad/gallery.png")
		get_tree().quit()
