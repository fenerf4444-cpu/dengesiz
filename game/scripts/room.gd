class_name Room
extends Node3D
## Oda ortamı: duvar, masa (komodin), dekor, ışıklar, gökyüzü/yansıma. Masa üst yüzeyi y=0.

const TEX := "res://assets/textures/"

var env_id := "MUTFAK"
var table_style := "CEVIZ_MASA"
var table_half := Vector2(0.31, 0.23)   # üst tabla yarı genişlik/derinlik
var table_body: StaticBody3D
var floor_body: StaticBody3D
var world_env: WorldEnvironment

const ENVS := {
	"MUTFAK": {"name": "Mutfak", "wall_low": "wall_tiles", "wall_high": "wall_plaster", "tint": Color(0.80, 0.71, 0.60), "key": Color(1.0, 0.90, 0.76)},
	"COCUK_ODASI": {"name": "Çocuk Odası", "wall_low": "wall_plaster", "wall_high": "wall_plaster", "tint": Color(0.86, 0.93, 1.0), "key": Color(1.0, 0.95, 0.88)},
	"TAMIRHANE": {"name": "Tamirhane", "wall_low": "wall_plaster", "wall_high": "wall_plaster", "tint": Color(0.82, 0.86, 0.84), "key": Color(1.0, 0.88, 0.72)},
	"OFIS": {"name": "Ofis", "wall_low": "wall_plaster", "wall_high": "wall_plaster", "tint": Color(0.95, 0.96, 0.98), "key": Color(0.98, 0.96, 0.92)},
	"KIRAATHANE": {"name": "Kıraathane", "wall_low": "wall_tiles", "wall_high": "wall_plaster", "tint": Color(0.92, 1.0, 0.92), "key": Color(1.0, 0.86, 0.66)},
}

const TABLES := {
	"CEVIZ_MASA": {"name": "Sıcak Ceviz", "tex": "wood_walnut", "friction": 0.62, "rough": 0.42},
	"MERMER_TEZGAH": {"name": "İtalyan Mermer", "tex": "marble", "friction": 0.34, "rough": 0.12},
	"CELIK_TEZGAH": {"name": "Paslanmaz Çelik", "tex": "steel", "friction": 0.44, "rough": 0.25},
	"CUHA_ORTU": {"name": "Kahve Çuhası", "tex": "felt_green", "friction": 0.78, "rough": 0.95},
	"DOGAL_TRAVERTEN": {"name": "Doğal Traverten", "tex": "travertine", "friction": 0.72, "rough": 0.7},
}


func build(p_env := "MUTFAK", p_table := "CEVIZ_MASA") -> void:
	env_id = p_env
	table_style = p_table
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_environment()
	_lights()
	_wall()
	_table()
	_decor()
	_probe()
	_sunbeam()


static func is_compat() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


# ------------------------------------------------------------------ helpers
static func tex(name: String) -> Texture2D:
	var p := TEX + name + ".png"
	return load(p) if ResourceLoader.exists(p) else null


static func std_mat(albedo: String, rough := 0.6, normal := "", uv_scale := Vector3.ONE, tint := Color.WHITE, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if albedo != "":
		m.albedo_texture = tex(albedo)
	m.albedo_color = tint
	m.roughness = rough
	m.metallic = metal
	if normal != "" and tex(normal):
		m.normal_enabled = true
		m.normal_texture = tex(normal)
		m.normal_scale = 0.6
	m.uv1_scale = uv_scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _box(size: Vector3, pos: Vector3, m: Material, parent: Node = self, cast := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _quad(size: Vector2, pos: Vector3, m: Material, rot_z := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.position = pos
	mi.rotation.z = rot_z
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _paper_mat(name: String, rough := 0.85, alpha := false) -> StandardMaterial3D:
	var m := std_mat(name, rough)
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


# ------------------------------------------------------------------ parts
func _environment() -> void:
	world_env = WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.93, 0.88, 0.80)
	sm.sky_horizon_color = Color(0.96, 0.92, 0.85)
	sm.ground_bottom_color = Color(0.36, 0.27, 0.20)
	sm.ground_horizon_color = Color(0.80, 0.72, 0.62)
	sm.sun_angle_max = 40.0
	sky.sky_material = sm
	e.sky = sky
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.86, 0.80, 0.70)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.26
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 0.86
	e.tonemap_white = 6.0
	e.glow_enabled = true
	e.glow_intensity = 0.42
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.2
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	e.adjustment_contrast = 1.12
	e.fog_enabled = false
	if is_compat():
		# WebGL2 (tarayıcı) sürümü: ışıklar daha parlak çıkıyor, pozlamayı ve ortam ışığını düşür
		e.tonemap_exposure = 0.74
		e.ambient_light_energy = 0.24
		e.adjustment_contrast = 1.1
		e.adjustment_saturation = 1.1
	world_env.environment = e
	# hafif alan derinliği: arka duvar ve uzak dekor çok az yumuşar, kule keskin kalır (makro fotoğraf hissi)
	var ca := CameraAttributesPractical.new()
	ca.dof_blur_far_enabled = true
	ca.dof_blur_far_distance = 1.9
	ca.dof_blur_far_transition = 1.4
	ca.dof_blur_amount = 0.05
	if not is_compat():
		world_env.camera_attributes = ca
	add_child(world_env)


func _lights() -> void:
	var cfg: Dictionary = ENVS[env_id]
	var key := DirectionalLight3D.new()
	key.name = "Key"
	key.light_color = cfg["key"]
	key.light_energy = 1.25
	key.rotation_degrees = Vector3(-38, -32, 0)
	key.shadow_enabled = true
	key.shadow_bias = 0.02
	key.shadow_normal_bias = 0.6
	key.light_angular_distance = 0.6
	key.shadow_blur = 1.0
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 3.0
	key.shadow_opacity = 0.92
	add_child(key)
	# sarkıt lamba (üstten sıcak spot havuzu)
	var spot := SpotLight3D.new()
	spot.name = "Pendant"
	spot.position = Vector3(0.05, 2.4, 0.25)
	spot.rotation_degrees = Vector3(-90, 0, 0)
	spot.spot_range = 4.0
	spot.spot_angle = 30.0
	spot.spot_attenuation = 0.6
	spot.light_energy = 1.1
	spot.light_color = Color(1.0, 0.85, 0.65)
	spot.shadow_enabled = false
	add_child(spot)
	# serin dolgu ışığı
	var fill := OmniLight3D.new()
	fill.name = "Fill"
	fill.position = Vector3(0.9, 0.9, 1.3)
	fill.omni_range = 4.0
	fill.light_energy = 0.28
	fill.light_color = Color(0.80, 0.88, 1.0)
	add_child(fill)
	# arka kenar ışığı (rim)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-0.6, 1.6, -0.25)
	rim.omni_range = 2.2
	rim.light_energy = 0.35
	rim.light_color = Color(1.0, 0.9, 0.78)
	add_child(rim)
	# pencereden giren alçak güneş: duvara pencere çerçevesi + saksı bitkisi gölgeli ışık lekesi düşer,
	# kule de bu lekeye kendi gölgesini bırakır
	var sun := SpotLight3D.new()
	sun.name = "WindowSun"
	sun.position = Vector3(-1.35, 1.55, 1.35)
	sun.look_at_from_position(sun.position, Vector3(0.32, 0.78, -0.46))
	sun.spot_range = 5.0
	sun.spot_angle = 11.0
	sun.spot_angle_attenuation = 0.4
	sun.spot_attenuation = 0.0
	sun.light_energy = 3.6
	sun.light_color = Color(1.0, 0.84, 0.62)
	sun.light_projector = tex("window_cookie")
	if is_compat():
		# WebGL2'de ışık maskesi yok: spot yerine duvara pencere ışığı lekesi (toplamsal katman) koy
		sun.visible = false
		var patch := MeshInstance3D.new()
		var pq := QuadMesh.new()
		pq.size = Vector2(1.05, 1.05)
		patch.mesh = pq
		var pm := StandardMaterial3D.new()
		pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		pm.albedo_texture = tex("window_cookie")
		pm.albedo_color = Color(0.42, 0.33, 0.2)
		patch.material_override = pm
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		patch.position = Vector3(0.36, 0.86, -0.455)
		patch.rotation_degrees = Vector3(0, 0, -8)
		add_child(patch)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.shadow_blur = 1.5
	sun.light_specular = 0.3
	add_child(sun)


func _wall() -> void:
	var cfg: Dictionary = ENVS[env_id]
	var z := -0.46
	var plaster := std_mat(cfg["wall_high"] + "_albedo", 0.92, cfg["wall_high"] + "_normal", Vector3(3, 3, 1), cfg["tint"])
	_box(Vector3(4.0, 3.2, 0.05), Vector3(0, 1.7, z - 0.025), plaster, self, false)
	if cfg["wall_low"] == "wall_tiles":
		var tiles := std_mat("wall_tiles_albedo", 0.2, "wall_tiles_normal", Vector3(6.7, 2.35, 1), cfg["tint"].lerp(Color.WHITE, 0.4))
		tiles.roughness_texture = tex("wall_tiles_rough")
		tiles.normal_scale = 1.0
		_box(Vector3(4.0, 1.4, 0.03), Vector3(0, -0.1, z - 0.005), tiles, self, false)
		# ahşap ayırıcı çıta
		var rail := std_mat("wood_pine_albedo", 0.5, "wood_pine_normal", Vector3(3, 0.3, 1))
		_box(Vector3(4.0, 0.035, 0.03), Vector3(0, 0.615, z + 0.01), rail)
	# zemin
	var floor := std_mat("wood_pine_albedo", 0.55, "wood_pine_normal", Vector3(4, 4, 1), Color(0.75, 0.66, 0.58))
	_box(Vector3(4, 0.05, 3), Vector3(0, -0.8, 0.8), floor, self, false)


func _table() -> void:
	var t: Dictionary = TABLES[table_style]
	# hareket ettirilebilir gövde: Stres modunda masa sallanınca üstündeki eşyalar sürtünmeyle gerçekten taşınır
	var ab := AnimatableBody3D.new()
	ab.sync_to_physics = true
	table_body = ab
	table_body.name = "Table"
	var pm := PhysicsMaterial.new()
	pm.friction = t["friction"]
	pm.bounce = 0.05
	table_body.physics_material_override = pm
	add_child(table_body)
	var top_mat := std_mat(t["tex"] + "_albedo", t["rough"], t["tex"] + "_normal", Vector3(1, 1, 1))
	if t["tex"] == "steel":
		top_mat.metallic = 1.0
	top_mat.clearcoat_enabled = table_style in ["CEVIZ_MASA", "MERMER_TEZGAH"]
	top_mat.clearcoat = 0.5
	top_mat.clearcoat_roughness = 0.25
	var tw := table_half.x * 2.0
	var td := table_half.y * 2.0
	var top := _box(Vector3(tw, 0.04, td), Vector3(0, -0.02, 0), top_mat, table_body)
	(top.mesh as BoxMesh).size = Vector3(tw, 0.04, td)
	# gövde (dolap)
	var body_mat := std_mat("wood_walnut_albedo", 0.5, "wood_walnut_normal", Vector3(1, 1.5, 1), Color(0.92, 0.86, 0.80))
	if table_style == "CELIK_TEZGAH":
		body_mat = std_mat("steel_albedo", 0.3, "steel_normal", Vector3(1, 1, 1), Color.WHITE, 1.0)
	_box(Vector3(tw - 0.04, 0.78, td - 0.05), Vector3(0, -0.43, -0.01), body_mat, table_body)
	# çekmece çizgileri + kulplar
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.08, 0.06)
	dark.roughness = 0.8
	for y in [-0.13, -0.40]:
		_box(Vector3(tw - 0.06, 0.006, 0.004), Vector3(0, y, td / 2 - 0.033), dark, table_body, false)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.78, 0.6, 0.3)
	brass.metallic = 1.0
	brass.roughness = 0.3
	for y in [-0.07, -0.27]:
		_box(Vector3(0.09, 0.012, 0.02), Vector3(0, y, td / 2 - 0.02), brass, table_body)
	# masa kenar profili (alt çıta)
	_box(Vector3(tw + 0.004, 0.012, td + 0.004), Vector3(0, -0.046, 0), body_mat, table_body)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(tw, 0.04, td)
	col.shape = bs
	col.position = Vector3(0, -0.02, 0)
	table_body.add_child(col)
	var col2 := CollisionShape3D.new()
	var bs2 := BoxShape3D.new()
	bs2.size = Vector3(tw - 0.04, 0.78, td - 0.05)
	col2.shape = bs2
	col2.position = Vector3(0, -0.43, -0.01)
	table_body.add_child(col2)
	# zemin çarpıştırıcısı
	var fl := StaticBody3D.new()
	var fcs := CollisionShape3D.new()
	var wb := WorldBoundaryShape3D.new()
	fcs.shape = wb
	fl.position.y = -0.775
	fl.name = "Floor"
	var fpm := PhysicsMaterial.new()
	fpm.friction = 0.6
	fpm.bounce = 0.12
	fl.physics_material_override = fpm
	fl.add_child(fcs)
	add_child(fl)
	floor_body = fl
	# dolap üstü çıkartmalar
	var st := _paper_mat("sticker_logo", 0.6, true)
	var q := _quad(Vector2(0.12, 0.09), Vector3(-0.2, -0.2, td / 2 - 0.023), st, deg_to_rad(4))
	var st2 := _paper_mat("sticker_kirilir", 0.6, true)
	_quad(Vector2(0.075, 0.075), Vector3(0.2, -0.33, td / 2 - 0.023), st2, deg_to_rad(-6))


func _decor() -> void:
	var z := -0.455
	var items := []
	match env_id:
		"MUTFAK", "KIRAATHANE":
			items = [["poster_konser", Vector2(0.30, 0.40), Vector3(-0.40, 0.95, z), 2.0],
				["poster_cay", Vector2(0.26, 0.35), Vector3(0.43, 1.05, z), -3.0],
				["calendar", Vector2(0.15, 0.21), Vector3(0.44, 0.72, z), 1.0],
				["plate", Vector2(0.24, 0.052), Vector3(-0.42, 1.34, z), -2.0],
				["pennant", Vector2(0.30, 0.11), Vector3(0.40, 1.42, z), -8.0],
				["tally", Vector2(0.12, 0.12), Vector3(-0.47, 0.67, z), 0.0]]
		_:
			items = [["poster_konser", Vector2(0.30, 0.40), Vector3(-0.40, 0.95, z), 2.0],
				["calendar", Vector2(0.15, 0.21), Vector3(0.44, 0.72, z), 1.0],
				["pennant", Vector2(0.30, 0.11), Vector3(0.40, 1.42, z), -8.0]]
	for it in items:
		var alpha: bool = it[0] in ["pennant", "tally"]
		var m := _paper_mat(it[0], 0.8, alpha)
		var q := _quad(it[1], it[2], m, deg_to_rad(it[3]))
		if not alpha:
			# kağıt kalınlığı + duvardan hafif ayrılma gölgesi
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			q.position.z += 0.004
	# duvarda bant parçaları (posterler için)
	var tape := StandardMaterial3D.new()
	tape.albedo_color = Color(0.95, 0.92, 0.8, 0.75)
	tape.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tape.roughness = 0.5
	for p in [Vector3(-0.53, 1.14, z + 0.006), Vector3(-0.27, 1.15, z + 0.006), Vector3(0.32, 1.22, z + 0.006), Vector3(0.55, 1.21, z + 0.006)]:
		_quad(Vector2(0.06, 0.018), p, tape, deg_to_rad(randf_range(-25, 25)))
	# duvar ipi (videodaki gibi ince çizgi) + asılı nazar boncuğu
	var cord := StandardMaterial3D.new()
	cord.albedo_color = Color(0.35, 0.3, 0.26)
	_box(Vector3(1.6, 0.003, 0.003), Vector3(0, 1.62, z + 0.01), cord)
	var nz: Node3D = Catalog.scene("NAZAR_BONCUGU").instantiate()
	DMaterials.apply_tree(nz)
	nz.rotation_degrees = Vector3(90, 0, 0)
	nz.position = Vector3(0.14, 1.5, z + 0.03)
	add_child(nz)
	_box(Vector3(0.002, 0.12, 0.002), Vector3(0.14, 1.56, z + 0.015), cord)


## Pencereden süzülen güneş huzmeleri + havada asılı toz zerreleri (her iki çizim modunda çalışır)
func _sunbeam() -> void:
	if "--nobeam" in OS.get_cmdline_user_args():
		return
	var from := Vector3(-1.35, 1.55, 1.35)
	var to := Vector3(0.32, 0.78, -0.46)
	var sh: Shader = load("res://shaders/sunbeam.gdshader")
	var beams := [[Vector3(0, 0, 0), 0.05, 0.16, 0.22], [Vector3(0.05, 0.06, -0.04), 0.02, 0.06, 0.32], [Vector3(-0.06, -0.05, 0.03), 0.015, 0.05, 0.3],
		[Vector3(0.02, 0.12, 0.02), 0.012, 0.04, 0.34]]
	for b in beams:
		var off: Vector3 = b[0]
		var a := from + off * 0.3
		var c := to + off * 2.5
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = b[1]
		cm.bottom_radius = b[2]
		cm.height = a.distance_to(c)
		cm.radial_segments = 24
		cm.rings = 1
		cm.cap_top = false
		cm.cap_bottom = false
		mi.mesh = cm
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("strength", b[3] * (0.8 if is_compat() else 1.0))
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		# silindirin +Y ekseni pencereden duvara: UV.y=0 duvar, 1 pencere -> silindiri ters çevir
		var dir := (a - c).normalized()
		mi.global_basis = Basis(Quaternion(Vector3.UP, dir))
		mi.global_position = (a + c) * 0.5
	# toz zerreleri: huzme boyunca yavaşça süzülen parlak tanecikler
	var dust := CPUParticles3D.new()
	dust.amount = 90
	dust.lifetime = 9.0
	dust.preprocess = 9.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(0.45, 0.3, 0.3)
	dust.position = from.lerp(to, 0.72)
	dust.gravity = Vector3(0, -0.002, 0)
	dust.initial_velocity_min = 0.003
	dust.initial_velocity_max = 0.012
	dust.spread = 180.0
	dust.direction = Vector3(1, 0, 0)
	var cr := Gradient.new()
	cr.set_color(0, Color(1, 0.9, 0.7, 0.0))
	cr.add_point(0.3, Color(1, 0.9, 0.7, 0.9))
	cr.add_point(0.7, Color(1, 0.9, 0.7, 0.9))
	cr.set_color(cr.get_point_count() - 1, Color(1, 0.9, 0.7, 0.0))
	dust.color_ramp = cr
	dust.scale_amount_min = 0.5
	dust.scale_amount_max = 1.2
	var q := QuadMesh.new()
	q.size = Vector2(0.005, 0.005)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dm.vertex_color_use_as_albedo = true
	dm.albedo_color = Color(1.0, 0.85, 0.6)
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var gg := Gradient.new()
	gg.set_color(0, Color.WHITE)
	gg.set_color(1, Color(1, 1, 1, 0))
	gt.gradient = gg
	dm.albedo_texture = gt
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = dm
	dust.mesh = q
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)


func _probe() -> void:
	var rp := ReflectionProbe.new()
	rp.size = Vector3(3.0, 3.0, 2.2)
	rp.position = Vector3(0, 0.8, 0.3)
	rp.box_projection = true
	rp.interior = true
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	rp.intensity = 1.0
	rp.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	add_child(rp)
