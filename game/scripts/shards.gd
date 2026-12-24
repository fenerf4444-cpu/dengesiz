class_name Shards
## Kırılma: her eşya kendi malzemesine göre dağılır. Cam ince ve keskin, seramik kalın, karpuz sulu parçalar,
## kumbara para saçar, yumurta akar, saksıdan toprak dökülür. Aynı anda yaşayan parça sayısı sınırlıdır.

const MAX_ALIVE := 170
static var _alive := 0
static var _mats := {}

## id -> [parça sayısı, en küçük, en büyük, kalınlık, renkler, sıvı rengi (a=0: yok)]
const RECIPES := {
	"KARPUZ": [22, 0.014, 0.036, 0.016, [Color("#dc2f34"), Color("#e4484a"), Color("#e4484a"), Color("#2c5a2c")], Color(0.85, 0.12, 0.12, 0.8)],
	"YUMURTA": [14, 0.005, 0.012, 0.0012, [Color("#e6bd96"), Color("#f4efe4")], Color(0.98, 0.66, 0.08, 0.95)],
	"KUMBARA": [20, 0.012, 0.03, 0.005, [Color("#ef8fa3"), Color("#f7c9d2")], Color(0, 0, 0, 0)],
	"SAKSI": [18, 0.012, 0.03, 0.006, [Color("#b8623a"), Color("#a4532f"), Color("#4c8a4a")], Color(0, 0, 0, 0)],
	"GAZOZ_SISESI": [26, 0.008, 0.026, 0.0028, [Color(0.12, 0.5, 0.28, 0.6)], Color(0.92, 0.97, 0.9, 0.5)],
	"CAY_BARDAGI": [28, 0.008, 0.024, 0.002, [Color(0.86, 0.95, 0.93, 0.38)], Color(0.55, 0.13, 0.03, 0.85)],
	"NAZAR_BONCUGU": [14, 0.007, 0.018, 0.006, [Color("#1d3fb8"), Color("#1d3fb8"), Color("#f4f4f4"), Color("#6cc4ee")], Color(0, 0, 0, 0)],
	"KUPA_BARDAK": [18, 0.012, 0.028, 0.004, [Color("#f6f3ec")], Color(0, 0, 0, 0)],
	"CAY_TABAGI": [16, 0.012, 0.028, 0.003, [Color("#f6f3ec"), Color("#f6f3ec"), Color("#c43a30")], Color(0, 0, 0, 0)],
}
const GLASS_DEFAULT := [30, 0.008, 0.028, 0.0025, [Color(0.86, 0.95, 0.93, 0.38)], Color(0, 0, 0, 0)]


static func _mat(c: Color, wet := false) -> StandardMaterial3D:
	var key := "%s%s" % [c.to_html(), wet]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.03 if (c.a < 1.0 or wet) else 0.25
		m.metallic_specular = 0.9 if c.a < 1.0 else 0.5
		if c.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.rim_enabled = true
			m.rim = 0.6
		_mats[key] = m
	return _mats[key]


static func _shard_mesh(rng: RandomNumberGenerator, size: float, thick: float) -> ArrayMesh:
	var n := rng.randi_range(3, 5)
	var pts: Array[Vector2] = []
	for i in n:
		var a := float(i) / n * TAU + rng.randf_range(-0.4, 0.4)
		var r := size * rng.randf_range(0.45, 1.0)
		pts.append(Vector2(cos(a), sin(a)) * r * Vector2(1.0, rng.randf_range(0.35, 1.0)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := thick * 0.5
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		# üst & alt yüz
		st.add_vertex(Vector3(0, h, 0)); st.add_vertex(Vector3(b.x, h, b.y)); st.add_vertex(Vector3(a.x, h, a.y))
		st.add_vertex(Vector3(0, -h, 0)); st.add_vertex(Vector3(a.x, -h, a.y)); st.add_vertex(Vector3(b.x, -h, b.y))
		# kenar
		st.add_vertex(Vector3(a.x, h, a.y)); st.add_vertex(Vector3(b.x, h, b.y)); st.add_vertex(Vector3(b.x, -h, b.y))
		st.add_vertex(Vector3(a.x, h, a.y)); st.add_vertex(Vector3(b.x, -h, b.y)); st.add_vertex(Vector3(a.x, -h, a.y))
	st.generate_normals()
	return st.commit()


static func _body(parent: Node3D, mesh: Mesh, mat: Material, shape: Shape3D, mass: float, life: float) -> RigidBody3D:
	var rb := RigidBody3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	rb.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	rb.add_child(cs)
	rb.mass = mass
	var pm := PhysicsMaterial.new()
	pm.friction = 0.5
	pm.bounce = 0.25
	rb.physics_material_override = pm
	_alive += 1
	rb.tree_exited.connect(func(): _alive -= 1)
	parent.add_child(rb)
	_expire(rb, life)
	return rb


static func spawn(parent: Node3D, id: String, pos: Vector3, vel: Vector3, rng: RandomNumberGenerator) -> void:
	var data: Array = Catalog.DATA[id]
	var rc: Array = RECIPES.get(id, GLASS_DEFAULT)
	var room := clampf(1.0 - float(_alive) / MAX_ALIVE, 0.25, 1.0)
	var count := int(rc[0] * room)
	# parçalar eşyanın gerçek kutusu içinden doğar, dışa ve darbenin yönüne saçılır
	var box := AABB(Vector3(-0.03, 0, -0.03), Vector3(0.06, 0.08, 0.06))
	var vis: Node3D = Catalog.scene(id).instantiate()
	box = Prop._visual_aabb(vis)
	vis.free()
	var c := box.get_center()
	for i in count:
		var size := rng.randf_range(rc[1], rc[2])
		var bs := BoxShape3D.new()
		bs.size = Vector3(size * 1.2, maxf(rc[3], 0.003), size)
		var cols: Array = rc[4]
		var rb := _body(parent, _shard_mesh(rng, size, rc[3]), _mat(cols[i % cols.size()], id == "KARPUZ"), bs,
			maxf(float(data[2]) / rc[0] * 0.6, 0.004), 5.0 + rng.randf() * 3.0)
		rb.continuous_cd = true
		var off := Vector3(rng.randf_range(-0.4, 0.4) * box.size.x, rng.randf_range(-0.4, 0.4) * box.size.y, rng.randf_range(-0.4, 0.4) * box.size.z)
		var dir := (off.normalized() + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0.2, 0.9), rng.randf_range(-0.5, 0.5))).normalized()
		rb.global_position = pos + c + off + Vector3(0, 0.01, 0)
		rb.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
		rb.linear_velocity = vel * 0.35 + dir * rng.randf_range(0.5, 1.7) * (0.7 if id == "KARPUZ" else 1.0)
		rb.angular_velocity = Vector3(rng.randf_range(-20, 20), rng.randf_range(-20, 20), rng.randf_range(-20, 20))
	var liquid: Color = rc[5]
	if liquid.a > 0.0:
		_splash(parent, pos + c, rng, liquid, Vector3.ZERO, int((14 if id == "YUMURTA" else 30) * room))
	match id:
		"KUMBARA":
			_coins(parent, pos + c, rng, int(16 * room))
		"SAKSI":
			Fx.bits(parent, pos + c, 1.0, Color("#33221a"))
		"KUM_SAATI":
			Fx.bits(parent, pos + c, 1.0, Color("#e2b866"))


static func _coins(parent: Node3D, pos: Vector3, rng: RandomNumberGenerator, n: int) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0105
	cm.bottom_radius = 0.0105
	cm.height = 0.0022
	cm.radial_segments = 20
	var gold := _mat(Color("#e3b23c"))
	gold.metallic = 1.0
	gold.roughness = 0.28
	var sh := CylinderShape3D.new()
	sh.radius = 0.0105
	sh.height = 0.003
	for i in n:
		var rb := _body(parent, cm, gold, sh, 0.007, 7.0)
		rb.global_position = pos + Vector3(rng.randf_range(-0.02, 0.02), rng.randf_range(-0.015, 0.02), rng.randf_range(-0.02, 0.02))
		rb.rotation = Vector3(rng.randf() * TAU, 0, rng.randf() * TAU)
		rb.linear_velocity = Vector3(rng.randf_range(-0.9, 0.9), rng.randf_range(0.5, 1.8), rng.randf_range(-0.9, 0.9))
		rb.angular_velocity = Vector3(rng.randf_range(-25, 25), rng.randf_range(-10, 10), rng.randf_range(-25, 25))


## Devrilen çay bardağından akış (Prop._spill)
static func _tea_splash(parent: Node3D, pos: Vector3, rng: RandomNumberGenerator, pour := Vector3.ZERO) -> void:
	_splash(parent, pos, rng, Color(0.55, 0.13, 0.03, 0.85), pour, 24)


## pour != 0: ağızdan dışarı yavaş akış; 0: kırılmada her yöne sıçrama
static func _splash(parent: Node3D, pos: Vector3, rng: RandomNumberGenerator, color: Color, pour: Vector3, n: int) -> void:
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 10
	sm.rings = 5
	var pouring := pour != Vector3.ZERO
	_puddle(parent, pos + (pour * 0.06 if pouring else Vector3.ZERO), color, 1.4 if pouring else 0.6)
	var mat := _mat(color, true)
	for i in n:
		var r := rng.randf_range(0.003, 0.008)
		var ss := SphereShape3D.new()
		ss.radius = r
		var rb := _body(parent, sm, mat, ss, 0.002, 1.2 + rng.randf() * 0.8)
		var mi := rb.get_child(0) as MeshInstance3D
		mi.scale = Vector3.ONE * r
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if pouring:
			var k := float(i) / n
			rb.global_position = pos + pour * (0.004 + k * 0.05) + Vector3(rng.randf_range(-0.008, 0.008), rng.randf_range(0.0, 0.01), rng.randf_range(-0.008, 0.008))
			rb.linear_velocity = pour * rng.randf_range(0.15, 0.55) + Vector3(rng.randf_range(-0.08, 0.08), 0.0, rng.randf_range(-0.08, 0.08))
		else:
			var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.6, 1.6), rng.randf_range(-1, 1)).normalized()
			rb.global_position = pos + dir * 0.02
			rb.linear_velocity = dir * rng.randf_range(0.6, 2.0)


## Alttaki yüzeye yayılan birikinti (her çizim modunda çalışır)
static func _puddle(parent: Node3D, pos: Vector3, color: Color, spread_t: float) -> void:
	var space := parent.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(pos + Vector3(0, 0.05, 0), pos + Vector3(0, -1.6, 0))
	var hit := space.intersect_ray(q)
	if hit.is_empty() or hit["normal"].y < 0.9 or hit["collider"] is RigidBody3D:
		return
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = load("res://assets/textures/blob_shadow.png")
	m.albedo_color = Color(color, minf(color.a + 0.05, 1.0))
	m.roughness = 0.05
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3(0.02, 1, 0.02)
	parent.add_child(mi)
	mi.global_position = hit["position"] + Vector3(0, 0.0015, 0)
	mi.rotation.y = randf() * TAU
	var tw := mi.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mi, "scale", Vector3(0.18, 1, 0.14), spread_t)
	tw.tween_interval(7.0)
	tw.tween_property(m, "albedo_color:a", 0.0, 1.5)
	tw.tween_callback(mi.queue_free)


static func _expire(n: Node, t: float) -> void:
	# nesne yöntemine bağlanır: nesne önce silinirse bağlantı kendiliğinden kopar (hata yok)
	n.get_tree().create_timer(t).timeout.connect(n.queue_free)
