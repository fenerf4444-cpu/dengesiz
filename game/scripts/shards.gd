class_name Shards
## Kırılma: cam/porselen parçaları (fiziksel küçük gövdeler) + çay sıçraması.

static var _porcelain: StandardMaterial3D
static var _tea: StandardMaterial3D
static var _shard_glass: StandardMaterial3D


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


static func spawn(parent: Node3D, id: String, pos: Vector3, vel: Vector3, rng: RandomNumberGenerator) -> void:
	var data: Array = Catalog.DATA[id]
	var is_glass: bool = data[5] == "GLASS"
	var count := 30 if is_glass else 18
	var mat: Material
	if is_glass:
		if _shard_glass == null:
			_shard_glass = StandardMaterial3D.new()
			_shard_glass.albedo_color = Color(0.86, 0.95, 0.93, 0.38)
			_shard_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_shard_glass.roughness = 0.02
			_shard_glass.metallic_specular = 1.0
			_shard_glass.rim_enabled = true
			_shard_glass.rim = 0.6
			_shard_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat = _shard_glass
	else:
		if _porcelain == null:
			_porcelain = StandardMaterial3D.new()
			_porcelain.albedo_color = Color(0.96, 0.95, 0.92)
			_porcelain.roughness = 0.15
			_porcelain.clearcoat_enabled = true
		mat = _porcelain
	var total_mass: float = data[2]
	for i in count:
		var rb := RigidBody3D.new()
		var size := rng.randf_range(0.008, 0.026) if is_glass else rng.randf_range(0.012, 0.026)
		var mi := MeshInstance3D.new()
		mi.mesh = _shard_mesh(rng, size, 0.002 if is_glass else 0.004)
		mi.material_override = mat
		rb.add_child(mi)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(size * 1.2, 0.003, size)
		cs.shape = bs
		rb.add_child(cs)
		rb.mass = maxf(total_mass / count, 0.004)
		var pm := PhysicsMaterial.new()
		pm.friction = 0.5
		pm.bounce = 0.25
		rb.physics_material_override = pm
		rb.continuous_cd = true
		parent.add_child(rb)
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.2, 1.0), rng.randf_range(-1, 1)).normalized()
		rb.global_position = pos + dir * 0.03 + Vector3(0, 0.03, 0)
		rb.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
		rb.linear_velocity = vel * 0.25 + dir * rng.randf_range(0.6, 1.8)
		rb.angular_velocity = Vector3(rng.randf_range(-20, 20), rng.randf_range(-20, 20), rng.randf_range(-20, 20))
		_expire(rb, 6.0 + rng.randf() * 3.0)
	if id == "CAY_BARDAGI":
		_tea_splash(parent, pos, rng)


## pour != 0: devrilen bardaktan akış (ağızdan dışarı, yavaş); 0: kırılmada her yöne sıçrama
static func _tea_splash(parent: Node3D, pos: Vector3, rng: RandomNumberGenerator, pour := Vector3.ZERO) -> void:
	if _tea == null:
		_tea = StandardMaterial3D.new()
		_tea.albedo_color = Color(0.55, 0.13, 0.03, 0.85)
		_tea.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_tea.roughness = 0.02
		_tea.metallic_specular = 0.9
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 12
	sm.rings = 6
	var pouring := pour != Vector3.ZERO
	_tea_puddle(parent, pos + (pour * 0.06 if pouring else Vector3.ZERO), 0.12 if pouring else 0.06)
	for i in (30 if pouring else 44):
		var rb := RigidBody3D.new()
		var r := rng.randf_range(0.003, 0.009)
		var mi := MeshInstance3D.new()
		mi.mesh = sm
		mi.scale = Vector3.ONE * r
		mi.material_override = _tea
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rb.add_child(mi)
		var cs := CollisionShape3D.new()
		var ss := SphereShape3D.new()
		ss.radius = r
		cs.shape = ss
		rb.add_child(cs)
		rb.mass = 0.002
		parent.add_child(rb)
		if pouring:
			var k := float(i) / 30.0
			rb.global_position = pos + pour * (0.004 + k * 0.05) + Vector3(rng.randf_range(-0.008, 0.008), rng.randf_range(0.0, 0.01), rng.randf_range(-0.008, 0.008))
			rb.linear_velocity = pour * rng.randf_range(0.15, 0.55) + Vector3(rng.randf_range(-0.08, 0.08), 0.0, rng.randf_range(-0.08, 0.08))
		else:
			var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.6, 1.6), rng.randf_range(-1, 1)).normalized()
			rb.global_position = pos + Vector3(0, 0.05, 0) + dir * 0.02
			rb.linear_velocity = dir * rng.randf_range(0.8, 2.2)
		_expire(rb, 1.6 + rng.randf())


static func _tea_puddle(parent: Node3D, pos: Vector3, depth := 0.06) -> void:
	var d := Decal.new()
	d.texture_albedo = load("res://assets/textures/blob_shadow.png")
	d.modulate = Color(0.42, 0.1, 0.02, 0.9)
	d.size = Vector3(0.02, depth, 0.02)
	d.top_level = true
	parent.add_child(d)
	d.global_position = Vector3(pos.x, pos.y, pos.z)
	var tw := d.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(d, "size", Vector3(0.2, depth, 0.16), 0.6 if depth < 0.1 else 1.4)


static func _expire(n: Node, t: float) -> void:
	# nesne yöntemine bağlanır: nesne önce silinirse bağlantı kendiliğinden kopar (hata yok)
	n.get_tree().create_timer(t).timeout.connect(n.queue_free)
