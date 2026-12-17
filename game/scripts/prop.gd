class_name Prop
extends RigidBody3D
## Fiziksel bir eşya: glTF görseli + colliders.json'dan bileşik çarpıştırıcı + katalog fizik verisi.

signal impact(prop: Prop, speed: float, other: Node)

var id := ""
var sound := "WOOD"
var shatters := false
var hollow := false
var top_extent := 0.0   # model yüksekliği (taban 0'da)
var half_width := 0.0
var local_aabb := AABB()
var blob: Node3D   # Decal (Forward+/Mobile) ya da düz yarı saydam kare (WebGL2)
static var _blob_tex: Texture2D
var _last_vel := Vector3.ZERO
var _impact_cooldown := 0.0
# --- gerçek dünya işlevleri
var plush := false
var vis: Node3D
var _squash := 0.0          # peluş ezilme yayı (konum, hız)
var _squash_v := 0.0
var _wheels: Array[Node3D] = []
var _wheel_base: Array[Transform3D] = []
var _wheel_angle := 0.0
var _truck_rolling := true
var _pm: PhysicsMaterial
var _base_friction := 0.5
var _spilled := false
var _ring_t := 0.0
var _radio: AudioStreamPlayer3D
var _hum: AudioStreamPlayer3D
var _steam: CPUParticles3D
static var _puff_tex: GradientTexture2D


static func create(prop_id: String) -> Prop:
	var p := Prop.new()
	p.setup(prop_id)
	return p


func setup(prop_id: String) -> void:
	id = prop_id
	name = prop_id
	var d: Array = Catalog.DATA[prop_id]
	mass = d[2]
	sound = d[5]
	shatters = d[6]
	hollow = d[7]
	var pm := PhysicsMaterial.new()
	pm.friction = d[3]
	pm.bounce = d[4]
	pm.rough = false
	physics_material_override = pm
	_pm = pm
	_base_friction = pm.friction
	linear_damp = 0.05
	angular_damp = 0.25 if mass < 1.0 else 0.4
	plush = Catalog.is_plush(prop_id)
	if plush:
		# dolgu elyafı enerjiyi yutar: savrulmaz, yuvarlanmaz, olduğu yere "oturur"
		linear_damp = 0.35
		angular_damp = 1.6
	continuous_cd = mass < 0.15
	can_sleep = true
	contact_monitor = true
	max_contacts_reported = 4
	vis = Catalog.scene(prop_id).instantiate()
	vis.name = "Visual"
	add_child(vis)
	DMaterials.apply_tree(vis)
	var aabb := _visual_aabb(vis)
	local_aabb = aabb
	top_extent = aabb.end.y
	half_width = maxf(absf(aabb.position.x), absf(aabb.end.x))
	for s in Catalog.colliders.get(prop_id, []):
		_add_shape(s)
	body_entered.connect(_on_body_entered)
	_make_blob()
	_setup_function()


# ------------------------------------------------------------------ gerçek dünya işlevleri
func _setup_function() -> void:
	match id:
		"TAHTA_KAMYON":
			# tekerlekler ayrı düğüm: döner; kamyon tekerlek yönünde kolay yuvarlanır, yana kaymaz
			for n in vis.find_children("wheel_*", "", true, false):
				_wheels.append(n as Node3D)
				_wheel_base.append((n as Node3D).transform)
			_set_friction(0.07)
		"TOPAC":
			angular_damp = 0.02
			_hum = _make_player("spin_hum", -60.0)
		"NOSTALJIK_RADYO":
			_radio = _make_player("music_loop", -8.0)
			_radio.bus = "Radio"
		"CAYDANLIK":
			_make_steam(Vector3(0.121, 0.08, 0.0))


func _make_player(snd: String, db: float) -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new()
	a.stream = Sfx.stream(snd)
	a.volume_db = db
	a.unit_size = 1.0
	a.bus = "Sfx"
	add_child(a)
	return a


func _set_friction(f: float) -> void:
	_pm.friction = f
	physics_material_override = null
	physics_material_override = _pm


func _make_steam(at: Vector3) -> void:
	if _puff_tex == null:
		_puff_tex = GradientTexture2D.new()
		_puff_tex.fill = GradientTexture2D.FILL_RADIAL
		_puff_tex.fill_from = Vector2(0.5, 0.5)
		_puff_tex.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.55))
		g.set_color(1, Color(1, 1, 1, 0.0))
		_puff_tex.gradient = g
	_steam = CPUParticles3D.new()
	_steam.position = at
	_steam.amount = 26
	_steam.lifetime = 1.7
	_steam.local_coords = false
	_steam.direction = Vector3(0.55, 1, 0)
	_steam.spread = 14.0
	_steam.initial_velocity_min = 0.05
	_steam.initial_velocity_max = 0.1
	_steam.gravity = Vector3(0.01, 0.045, 0)
	_steam.damping_min = 0.02
	_steam.damping_max = 0.05
	_steam.scale_amount_min = 0.6
	_steam.scale_amount_max = 1.0
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.25))
	sc.add_point(Vector2(1, 1.6))
	_steam.scale_amount_curve = sc
	var cr := Gradient.new()
	cr.set_color(0, Color(1, 1, 1, 0.0))
	cr.add_point(0.15, Color(1, 1, 1, 0.38))
	cr.set_color(cr.get_point_count() - 1, Color(1, 1, 1, 0.0))
	_steam.color_ramp = cr
	var q := QuadMesh.new()
	q.size = Vector2(0.045, 0.045)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _puff_tex
	m.albedo_color = Color(0.96, 0.95, 0.93)
	q.material = m
	_steam.mesh = q
	_steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vis.add_child(_steam)


## Bırakıldığı an: topaç dik bırakılırsa kendi ekseninde hızla döner
func on_released() -> void:
	if id == "TOPAC" and global_basis.y.y > 0.95:
		angular_velocity = global_basis.y * 48.0
		if _hum:
			_hum.play()


## Darbe sonrası: peluş ezilir, radyo çalmaya başlar/durur, masa saati çalar
func on_impact(speed: float) -> void:
	if plush:
		_squash_v -= clampf(speed, 0.0, 3.0) * 2.2
	match id:
		"NOSTALJIK_RADYO":
			if speed > 0.9 and _radio:
				if _radio.playing and speed > 1.6:
					_radio.stop()
				elif not _radio.playing:
					_radio.play(randf_range(0.0, 8.0))
		"MASA_SAATI":
			if speed > 0.6 and _ring_t <= 0.0:
				Sfx.play_at("bell_ring", global_position, clampf(linear_to_db(speed / 2.0), -14.0, 0.0), randf_range(0.97, 1.03))
				_ring_t = 1.3


func _integrate_forces(st: PhysicsDirectBodyState3D) -> void:
	if freeze:
		return
	match id:
		"TAHTA_KAMYON":
			var upright := global_basis.y.y > 0.75
			if upright != _truck_rolling:
				_truck_rolling = upright
				_set_friction(0.07 if upright else _base_friction)
			if upright and st.get_contact_count() > 0:
				# tekerlek yanal tutuşu: aks yönündeki kaymayı söndür
				var axle := global_basis.z.normalized()
				var lat := st.linear_velocity.dot(axle)
				st.linear_velocity -= axle * lat * 0.35
		"TOPAC":
			var up := global_basis.y
			var w := st.angular_velocity
			var spin := w.dot(up)
			var f := clampf((absf(spin) - 7.0) / 18.0, 0.0, 1.0)
			if f > 0.0:
				# jiroskopik denge: dönerken dik durur, yalpalama söner; uç sürtünmesi dönüşü yavaşlatır
				var perp := w - up * spin
				var fix := up.cross(Vector3.UP) * 9.0 * f
				st.angular_velocity = up * spin * (1.0 - 0.12 * st.step) + perp * (1.0 - 0.25 * f) + fix * st.step * 10.0
			if _hum:
				_hum.volume_db = linear_to_db(clampf(absf(spin) / 48.0, 0.001, 1.0)) - 10.0
				_hum.pitch_scale = clampf(absf(spin) / 40.0, 0.4, 1.3)
				if absf(spin) < 4.0 and _hum.playing:
					_hum.stop()
		"MASA_SAATI":
			if _ring_t > 0.0:
				# çalarken titreşir ve masada "yürür"
				st.apply_central_force(Vector3(randf_range(-1, 1), randf_range(0.0, 1.2), randf_range(-1, 1)) * 1.6)
				st.apply_torque(Vector3(0, randf_range(-1, 1) * 0.004, 0))


func _make_blob() -> void:
	# yumuşak temas gölgesi (mobil renderer'da SSAO yerine): alttaki yüzeye düşen dekal
	if _blob_tex == null:
		_blob_tex = load("res://assets/textures/blob_shadow.png")
	var w := maxf(local_aabb.size.x, local_aabb.size.z) * 1.35 + 0.02
	if Room.is_compat():
		# WebGL2'de dekal yok: nesnenin en alt noktasına yatay, yumuşak kenarlı gölge karesi
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(w, w)
		mi.mesh = pm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = _blob_tex
		m.albedo_color = Color(0, 0, 0, 0.55)
		m.render_priority = -1
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		blob = mi
	else:
		var d := Decal.new()
		d.texture_albedo = _blob_tex
		d.modulate = Color(0.0, 0.0, 0.0, 0.62)
		d.size = Vector3(w, 0.07, w)
		d.upper_fade = 0.6
		d.lower_fade = 0.5
		blob = d
	blob.top_level = true
	add_child(blob)


func _update_blob() -> void:
	if blob == null:
		return
	var t := global_transform
	var lo := INF
	var c := Vector3.ZERO
	for i in 8:
		var p := t * local_aabb.get_endpoint(i)
		lo = minf(lo, p.y)
		c += p
	c /= 8.0
	blob.global_position = Vector3(c.x, lo + (0.0012 if blob is MeshInstance3D else 0.012), c.z)
	blob.rotation = Vector3(0, t.basis.get_euler().y, 0)
	blob.visible = not freeze


func _add_shape(s: Dictionary) -> void:
	var cs := CollisionShape3D.new()
	var pos: Array = s["pos"]
	cs.position = Vector3(pos[0], pos[1], pos[2])
	match s["type"]:
		"box":
			var b := BoxShape3D.new()
			var sz: Array = s["size"]
			b.size = Vector3(sz[0], sz[1], sz[2])
			cs.shape = b
			if s.has("rot_y"):
				cs.rotation.y = deg_to_rad(s["rot_y"])
		"cylinder":
			var c := CylinderShape3D.new()
			c.radius = s["radius"]
			c.height = s["height"]
			cs.shape = c
			match s.get("axis", "y"):
				"x":
					cs.rotation.z = PI / 2
				"z":
					cs.rotation.x = PI / 2
		"sphere":
			var sp := SphereShape3D.new()
			sp.radius = s["radius"]
			cs.shape = sp
	add_child(cs)


static func _visual_aabb(n: Node) -> AABB:
	var out := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var a: AABB = m.transform * m.get_aabb()
		var p := m.get_parent()
		while p and p != n:
			if p is Node3D:
				a = (p as Node3D).transform * a
			p = p.get_parent()
		if first:
			out = a
			first = false
		else:
			out = out.merge(a)
	return out


func set_held(held: bool) -> void:
	freeze = held
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	collision_layer = 0 if held else 1
	collision_mask = 0 if held else 1
	if blob:
		blob.visible = not held


func world_top() -> float:
	return global_position.y + top_extent


func _physics_process(delta: float) -> void:
	_impact_cooldown = maxf(0.0, _impact_cooldown - delta)
	_last_vel = linear_velocity
	_ring_t = maxf(0.0, _ring_t - delta)
	if not sleeping:
		_update_blob()
	if _wheels.size() > 0 and not freeze and _truck_rolling:
		var vf := linear_velocity.dot(global_basis.x)
		_wheel_angle -= vf * delta / 0.026
		for i in _wheels.size():
			_wheels[i].transform = _wheel_base[i] * Transform3D(Basis(Vector3.BACK, _wheel_angle), Vector3.ZERO)
	if id == "CAY_BARDAGI" and not _spilled and not freeze and global_basis.y.y < 0.45:
		_spill()


func _process(delta: float) -> void:
	if plush and (absf(_squash) > 0.0005 or absf(_squash_v) > 0.001):
		# yay-sönüm: ezilip geri şişme
		_squash_v += (-_squash * 260.0 - _squash_v * 13.0) * delta
		_squash = clampf(_squash + _squash_v * delta, -0.28, 0.2)
		vis.scale = Vector3(1.0 - _squash * 0.55, 1.0 + _squash, 1.0 - _squash * 0.55)


func _spill() -> void:
	# devrilen bardaktaki çay dökülür: sıvı yüzeyi kaybolur, damlalar ve gölcük oluşur
	_spilled = true
	for mi in vis.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i)
			if mat and mat.resource_name.begins_with("TEA_"):
				var empty := StandardMaterial3D.new()
				empty.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				empty.albedo_color = Color(0, 0, 0, 0)
				m.set_surface_override_material(i, empty)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var mouth := global_transform * Vector3(0, 0.08, 0)
	var pour := global_basis.y
	pour.y = minf(pour.y, 0.0)
	Shards._tea_splash(get_parent(), mouth, rng, pour.normalized() if pour.length() > 0.1 else Vector3(1, 0, 0))
	Sfx.play_at("slide_glass", mouth, -10.0, 0.6)


func _on_body_entered(other: Node) -> void:
	if _impact_cooldown > 0.0:
		return
	var other_vel := Vector3.ZERO
	if other is RigidBody3D:
		other_vel = (other as RigidBody3D).linear_velocity
	var speed := (_last_vel - other_vel).length()
	if speed > 0.25:
		_impact_cooldown = 0.08
		impact.emit(self, speed, other)
