class_name Prop
extends RigidBody3D
## Fiziksel bir eşya: glTF görseli + colliders.json'dan bileşik çarpıştırıcı + katalog fizik verisi.

signal impact(prop: Prop, speed: float, other: Node)
signal lid_detached(lid: Prop)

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
# --- gerçekçilik 2: malzeme sertliği, kırılma eşiği, kapak, yuvarlanma/sürtünme sesi
var lost := false            # masadan düştü olarak sayıldı (zeminde hâlâ fiziksel)
var lost_t := 0.0
var lid_on := false          # tencere kapağı yerinde mi
var _lid_vis: Node3D
var _lid_shape: CollisionShape3D
var _loop: AudioStreamPlayer3D
var _loop_name := ""
var _contact_t := 0.0
var _extra_t := 0.0
var _wobble_t := 0.0
var _round := false
var _radius := 0.03
var _top_spinning := false
# --- 3. sürüm: darbe noktası, yaş, aynı yüzeye ikinci vuruş (devrilme) algısı
var contact_pos := Vector3.INF
var age := 0.0
var rehit := false          # bu darbe zaten temas halindeki yüzeye (devrilme, sekme)
var _last_ang := Vector3.ZERO

## Malzeme sertliği: çarpan yüzey yumuşaksa ses kısılır, cam kırılmaz (peluşa düşen bardak sağlam kalır)
const HARDNESS := {"PLUSH": 0.12, "RUBBER": 0.45, "SQUEAK": 0.4, "PAPER": 0.7, "WOOD": 0.9, "PLASTIC": 0.85, "TIN": 1.0, "MELON": 0.55, "BREAD": 0.3,
	"GLASS": 1.0, "CERAMIC": 1.0, "METAL": 1.0, "STONE": 1.0, "TABLE": 0.95, "FLOOR": 1.0}
## Kırılma hızı (m/s, sert yüzeye): ince çay bardağı en kolay, kalın kavanoz/nazar zor kırılır
const BREAK_SPEED := {"CAY_BARDAGI": 1.7, "CAY_TABAGI": 1.9, "CAM_KAVANOZ": 2.6, "SEKERLIK": 2.2, "NAZAR_BONCUGU": 2.9,
	"KUM_SAATI": 2.5, "KUPA_BARDAK": 2.4, "KUMBARA": 2.1, "KARPUZ": 2.6, "SAKSI": 2.3, "GAZOZ_SISESI": 2.5, "YUMURTA": 1.55}
## Yuvarlanabilen eşyalar (yuvarlanma sesi): id -> [ses, yarıçap]
const ROLLERS := {"KUCUK_TOP": ["roll_glass", 0.012], "BASKET_TOPU": ["roll_rubber", 0.12], "MERDANE": ["roll_wood", 0.03],
	"ARABA_TEKERI": ["roll_rubber", 0.16], "BANT_RULOSU": ["roll_wood", 0.04], "SPREY_BOYA": ["roll_glass", 0.03],
	"TOPAC": ["roll_wood", 0.04], "ZEYTIN_TENEKESI": ["roll_glass", 0.06], "TAHTA_KAMYON": ["roll_wood", 0.026],
	"CAY_BARDAGI": ["roll_glass", 0.03], "CAM_KAVANOZ": ["roll_glass", 0.05], "MOTOR_YAGI": ["roll_wood", 0.05],
	"KONSERVE": ["roll_tin", 0.043], "GAZOZ_SISESI": ["roll_glass", 0.029], "MATRUSKA": ["roll_wood", 0.039]}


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
	if ROLLERS.has(id):
		_round = true
		_radius = ROLLERS[id][1]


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
		"CELIK_TENCERE":
			_lid_vis = vis.find_child("lid", true, false) as Node3D
			lid_on = _lid_vis != null and _lid_shape != null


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
	cr.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	cr.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.38), Color(1, 1, 1, 0.0)])
	_steam.color_ramp = cr
	var q := QuadMesh.new()
	q.size = Vector2(0.045, 0.045)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true   # yoksa doğmamış (ölçek 0, siyah) parçacıklar tam boy leke olarak çizilir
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
		sleeping = false
		angular_velocity = global_basis.y * 48.0
		if _hum:
			_hum.play()


## Darbe sonrası: peluş ezilir, iç parçalar tıkırdar, kapak oynar/düşer, radyo çalar.
## other_mat: çarpılan yüzeyin malzemesi (TABLE, FLOOR ya da eşyanın ses malzemesi)
func on_impact(speed: float, other_mat := "TABLE") -> void:
	if plush and speed > 0.45:
		_squash_v -= clampf(speed, 0.0, 3.0) * 1.6
	var soft: float = HARDNESS.get(other_mat, 1.0)
	var db := clampf(linear_to_db(clampf(speed * soft / 2.5, 0.02, 1.2)), -30.0, 2.0)
	if _extra_t <= 0.0 and speed * soft > 0.32:
		var extra := ""
		match id:
			"SPREY_BOYA": extra = Sfx.pick("spray_rattle")
			"KALEMLIK": extra = Sfx.pick("pencil_rattle")
			"TAKIM_CANTASI": extra = Sfx.pick("tool_rattle")
			"SEKERLIK": extra = Sfx.pick("sugar_rattle")
			"KUM_SAATI": extra = "sand_hiss"
			"ZEKA_KUPU": extra = Sfx.pick("cube_rattle")
			"KUMBARA": extra = Sfx.pick("coins")
			"MASA_SAATI": extra = Sfx.pick("bell_ding")
			"ZIMBA":
				if speed > 0.9:
					extra = "staple_click"
			"SARJLI_MATKAP":
				# sert darbede tetik basılır: motor kısa bir an döner
				if speed > 1.8:
					extra = "drill_whirr"
			"CELIK_TENCERE":
				if lid_on:
					extra = Sfx.pick("lid_rattle")
		if extra != "":
			Sfx.play_at(extra, global_position, db - 2.0, randf_range(0.96, 1.04))
			_extra_t = 0.18
	match id:
		"RESEPSIYON_ZILI":
			# üstüne ne konarsa konsun çalar
			if _ring_t <= 0.0 and speed > 0.3:
				_ring_t = 0.35
				Sfx.play_at("bell_ding_0", global_position, clampf(db + 3.0, -14.0, 1.0), randf_range(0.99, 1.01))
		"NOSTALJIK_RADYO":
			if speed > 0.9 and _radio:
				if _radio.playing and speed > 1.6:
					_radio.stop()
				elif not _radio.playing:
					_radio.play(randf_range(0.0, 8.0))
		"CELIK_TENCERE":
			# sert darbe kapağı yerinden zıplatır
			if lid_on and speed * soft > 2.3:
				detach_lid(Vector3(randf_range(-0.4, 0.4), 1.1, randf_range(-0.4, 0.4)) * minf(speed, 4.0) * 0.35)
		"TENCERE_KAPAGI":
			# kapak kenarı üstüne düştüyse: Euler diski gibi giderek hızlanan tıngırtıyla oturur
			if _wobble_t <= 0.0 and speed > 0.7 and absf(global_basis.y.y) < 0.985 and other_mat != "PLUSH":
				Sfx.play_at("lid_wobble", global_position, clampf(db + 2.0, -18.0, 2.0), randf_range(0.95, 1.05))
				_wobble_t = 3.0


## Kapağı tencereden ayır: görsel ayrı fiziksel gövdeye taşınır (kendi çarpışması ve sesiyle)
func detach_lid(kick := Vector3.ZERO) -> Prop:
	if not lid_on or _lid_vis == null:
		return null
	lid_on = false
	var xf := _lid_vis.global_transform
	var lid := Prop.new()
	lid._setup_lid(_lid_vis)
	get_parent().add_child(lid)
	# kenara gömülmesin: ağız yönünde birkaç mm dışarıda başlar
	lid.global_transform = Transform3D(xf.basis, xf.origin + global_basis.y * 0.004)
	lid.linear_velocity = linear_velocity + kick
	lid.angular_velocity = angular_velocity + Vector3(randf_range(-3, 3), randf_range(-2, 2), randf_range(-3, 3))
	if _lid_shape:
		_lid_shape.queue_free()
		_lid_shape = null
	Sfx.play_at(Sfx.pick("lid_clang"), xf.origin, -8.0, randf_range(1.0, 1.08))
	lid_detached.emit(lid)
	return lid


func _setup_lid(v: Node3D) -> void:
	id = "TENCERE_KAPAGI"
	name = "TencereKapagi"
	mass = 0.34
	sound = "METAL"
	var pm := PhysicsMaterial.new()
	pm.friction = 0.32
	pm.bounce = 0.12
	physics_material_override = pm
	_pm = pm
	_base_friction = pm.friction
	linear_damp = 0.05
	angular_damp = 0.15
	continuous_cd = true
	can_sleep = true
	contact_monitor = true
	max_contacts_reported = 4
	v.get_parent().remove_child(v)
	vis = Node3D.new()
	vis.name = "Visual"
	add_child(vis)
	vis.add_child(v)
	v.transform = Transform3D.IDENTITY
	var aabb := _visual_aabb(vis)
	local_aabb = aabb
	top_extent = aabb.end.y
	half_width = maxf(absf(aabb.position.x), absf(aabb.end.x))
	# ince disk + topuz
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = maxf(aabb.size.x, aabb.size.z) * 0.5
	c.height = 0.012
	cs.shape = c
	cs.position = Vector3(0, aabb.position.y + 0.008, 0)
	add_child(cs)
	var ks := CollisionShape3D.new()
	var k := CylinderShape3D.new()
	k.radius = 0.016
	k.height = 0.02
	ks.shape = k
	ks.position = Vector3(0, aabb.end.y - 0.01, 0)
	add_child(ks)
	body_entered.connect(_on_body_entered)
	_make_blob()


func _integrate_forces(st: PhysicsDirectBodyState3D) -> void:
	if freeze:
		return
	if st.get_contact_count() > 0:
		contact_pos = st.get_contact_local_position(0)
	match id:
		"TAHTA_KAMYON":
			# histerezis: eşik çevresinde sürtünme sürekli değişip titreşim yaratmasın
			var uy := global_basis.y.y
			var upright := uy > (0.7 if _truck_rolling else 0.82)
			if upright != _truck_rolling:
				_truck_rolling = upright
				_set_friction(0.09 if upright else _base_friction)
			if upright and st.get_contact_count() > 0 and st.linear_velocity.length_squared() > 1e-5:
				# tekerlek yanal tutuşu + yuvarlanma direnci (yalnızca gerçekten hareket ederken)
				var axle := global_basis.z.normalized()
				var lat := st.linear_velocity.dot(axle)
				var fwd_axis := global_basis.x.normalized()
				var fwd := st.linear_velocity.dot(fwd_axis)
				st.linear_velocity -= axle * lat * 0.35 + fwd_axis * fwd * 0.6 * st.step
		"TOPAC":
			var up := global_basis.y
			var w := st.angular_velocity
			var spin := w.dot(up)
			# topacın ucu neredeyse bir nokta: dönerken sürtünme torku çok küçüktür
			var spinning := absf(spin) > 9.0
			if spinning != _top_spinning:
				_top_spinning = spinning
				_set_friction(0.012 if spinning else _base_friction)
			if not spinning:
				pass   # yavaşladı: artık sıradan bir cisim, doğal devrilir
			else:
				# jiroskopik kararlılık: yalpalama yavaşça söner, uç sürtünmesi dönüşü azaltır.
				# Üstüne bir şey binerse sürtünme dönüşü hızla durdurur.
				var loaded := false
				var cy := st.transform.origin.y + top_extent * 0.6
				for i in st.get_contact_count():
					# gövdenin üst kısmındaki temas = üstüne bir şey binmiş
					if st.get_contact_local_position(i).y > cy:
						loaded = true
						break
				var perp := w - up * spin
				var spin_loss := 0.08 if not loaded else 4.0
				st.angular_velocity = up * spin * (1.0 - spin_loss * st.step) + perp * (1.0 - 6.0 * st.step)
			if _hum:
				_hum.volume_db = linear_to_db(clampf(absf(spin) / 48.0, 0.001, 1.0)) - 10.0
				_hum.pitch_scale = clampf(absf(spin) / 40.0, 0.4, 1.3)
				if absf(spin) < 4.0 and _hum.playing:
					_hum.stop()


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
	if s.get("tag", "") == "lid":
		_lid_shape = cs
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
	if not freeze:
		age += delta
		_check_rehit()
	_last_vel = linear_velocity
	_last_ang = angular_velocity
	_ring_t = maxf(0.0, _ring_t - delta)
	_extra_t = maxf(0.0, _extra_t - delta)
	if lost:
		lost_t += delta
	_wobble_t = maxf(0.0, _wobble_t - delta)
	if lid_on and not freeze and global_basis.y.y < 0.55:
		# tencere devrildi: kapak ağız yönünde kayıp düşer
		detach_lid(global_basis.y * 0.25)
	_update_loop(delta)
	if not sleeping:
		_update_blob()
	if _wheels.size() > 0 and not freeze and _truck_rolling:
		var vf := linear_velocity.dot(global_basis.x)
		_wheel_angle -= vf * delta / 0.026
		for i in _wheels.size():
			_wheels[i].transform = _wheel_base[i] * Transform3D(Basis(Vector3.BACK, _wheel_angle), Vector3.ZERO)
	if id == "CAY_BARDAGI" and not _spilled and not freeze and global_basis.y.y < 0.45:
		_spill()


## body_entered yalnızca YENİ temasta gelir. Zaten masada duran eşya devrilip yan yüzüyle çarpınca da ses ve titreşim olsun:
## hızdaki ani değişim (yerçekimi dışında) ölçülür.
func _check_rehit() -> void:
	if sleeping or _impact_cooldown > 0.0 or age < 0.1 or get_contact_count() == 0:
		return
	var dv := (linear_velocity - _last_vel).length() + (angular_velocity - _last_ang).length() * local_aabb.size.length() * 0.3
	if dv < 0.45:
		return
	var bodies := get_colliding_bodies()
	if bodies.is_empty():
		return
	_impact_cooldown = 0.12
	rehit = true
	impact.emit(self, minf(dv, 3.0), bodies[0])
	rehit = false


## Yuvarlanma ve kayma sesi: temas varken hız ve dönüşe göre tek bir döngü sesi
func _update_loop(delta: float) -> void:
	if freeze or sleeping:
		if _loop and _loop.playing:
			_loop.stop()
		return
	var touching := get_contact_count() > 0
	_contact_t = _contact_t + delta if touching else 0.0
	var v := linear_velocity.length()
	var want := ""
	var level := 0.0
	if _contact_t > 0.06 and v > 0.06:
		var w := angular_velocity.length()
		if _round and absf(w * _radius - v) < maxf(0.35 * v, 0.04):
			want = ROLLERS[id][0]
			level = clampf(v / 1.2, 0.0, 1.0)
		elif v > 0.12 and not plush:
			want = "scrape_loop"
			level = clampf((v - 0.12) / 0.8, 0.0, 1.0) * HARDNESS.get(sound, 1.0)
	if want == "":
		if _loop and _loop.playing:
			_loop.volume_db = move_toward(_loop.volume_db, -60.0, delta * 200.0)
			if _loop.volume_db <= -59.0:
				_loop.stop()
		return
	if _loop == null:
		_loop = AudioStreamPlayer3D.new()
		_loop.bus = "Sfx"
		_loop.unit_size = 1.0
		add_child(_loop)
	if want != _loop_name:
		_loop_name = want
		var st := Sfx.stream(want)
		_loop.stream = st
		_loop.play(randf() * 1.0)
	elif not _loop.playing:
		_loop.play(randf() * 1.0)
	var mass_k := clampf(pow(mass / 0.5, 0.3), 0.5, 1.4)
	_loop.volume_db = linear_to_db(maxf(level * mass_k, 0.001)) - (8.0 if want == "scrape_loop" else 4.0)
	_loop.pitch_scale = clampf(0.75 + v * 0.5, 0.7, 1.6) * (1.25 if mass < 0.15 else 1.0)


func _process(delta: float) -> void:
	if plush and (absf(_squash) > 0.0005 or absf(_squash_v) > 0.001):
		# yay-sönüm (kritik sönüme yakın): ezilip bir kez geri şişer, salınmaz
		_squash_v += (-_squash * 260.0 - _squash_v * 26.0) * delta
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
	if other is Prop:
		other_vel = (other as Prop)._last_vel      # çarpışmadan ÖNCEKİ hız: duran bardağa düşen tencere de gerçek hızıyla vurur
	elif other is RigidBody3D:
		if other.has_meta("v0"):
			return      # gülle: çarpışmayı Game._ball_hit bildirir
		other_vel = (other as RigidBody3D).linear_velocity
	var speed := (_last_vel - other_vel).length()
	if speed > 0.25:
		_impact_cooldown = 0.08
		impact.emit(self, speed, other)
