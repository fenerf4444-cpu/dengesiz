class_name Fx
## Darbe tepkileri: toz halkası, kıvılcım, kırıntı/tüy. Küçük bir havuzdan tek seferlik parçacıklar (telefonda ucuz).

const POOL := 8
static var _pool: Array = []
static var _next := 0
static var _tex: GradientTexture2D
static var _soft: StandardMaterial3D
static var _spark: StandardMaterial3D
static var _crumb: StandardMaterial3D


static func _materials() -> void:
	if _soft:
		return
	_tex = GradientTexture2D.new()
	_tex.width = 64
	_tex.height = 64
	_tex.fill = GradientTexture2D.FILL_RADIAL
	_tex.fill_from = Vector2(0.5, 0.5)
	_tex.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.6))
	g.set_color(1, Color(1, 1, 1, 0.0))
	_tex.gradient = g
	_soft = StandardMaterial3D.new()
	_soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_soft.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_soft.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_soft.billboard_keep_scale = true   # doğmamış parçacık (ölçek 0) görünmesin
	_soft.vertex_color_use_as_albedo = true
	_soft.albedo_texture = _tex
	_spark = _soft.duplicate()
	_spark.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_crumb = StandardMaterial3D.new()
	_crumb.vertex_color_use_as_albedo = true
	_crumb.vertex_color_is_srgb = true
	_crumb.roughness = 0.95


static func _emitter(parent: Node3D) -> CPUParticles3D:
	_materials()
	if _pool.size() < POOL:
		_pool.append(null)
		_next = _pool.size() - 1
	else:
		_next = (_next + 1) % POOL
	if not is_instance_valid(_pool[_next]):
		var p := CPUParticles3D.new()
		p.one_shot = true
		p.emitting = false
		p.explosiveness = 1.0
		p.local_coords = false
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(p)
		_pool[_next] = p
	return _pool[_next]


static func _fade(p: CPUParticles3D, a := 1.0) -> void:
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, a))
	gr.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = gr


## Zemine yatay yayılan toz halkası; radius = eşyanın taban yarıçapı, k = 0..1 darbe gücü
static func dust(parent: Node3D, pos: Vector3, radius: float, k: float, color: Color) -> void:
	var p := _emitter(parent)
	p.mesh = _quad(_soft, 0.042)
	p.amount = int(lerpf(12.0, 40.0, k))
	p.lifetime = lerpf(0.45, 0.9, k)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_height = 0.004
	p.emission_ring_radius = maxf(radius * 0.9, 0.01)
	p.emission_ring_inner_radius = maxf(radius * 0.6, 0.005)
	p.direction = Vector3(0, 0.1, 0)
	p.spread = 85.0
	p.flatness = 0.9
	p.gravity = Vector3(0, 0.01, 0)
	p.initial_velocity_min = 0.08 + 0.12 * k
	p.initial_velocity_max = 0.2 + 0.35 * k
	p.damping_min = 0.5
	p.damping_max = 0.9
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3 + k * 1.2
	p.color = Color(color, 0.14 + 0.14 * k)
	_fade(p)
	p.global_position = pos + Vector3(0, 0.004, 0)
	p.restart()


## Metal-metal / metal-taş sert vuruş: birkaç kısa ömürlü kıvılcım
static func sparks(parent: Node3D, pos: Vector3, k: float) -> void:
	var p := _emitter(parent)
	p.mesh = _quad(_spark, 0.005)
	p.amount = int(lerpf(5.0, 16.0, k))
	p.lifetime = 0.28
	_point(p, pos)
	p.gravity = Vector3(0, -6.0, 0)
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.8
	p.damping_min = 0.0
	p.damping_max = 0.5
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	p.color = Color(1.0, 0.72, 0.32, 1.0)
	_fade(p)
	p.restart()


## Kırıntı (taş, ekmek, toprak) ya da havada süzülen tüy (peluş)
static func bits(parent: Node3D, pos: Vector3, k: float, color: Color, fluff := false) -> void:
	var p := _emitter(parent)
	if fluff:
		p.mesh = _quad(_soft, 0.007)
	else:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.0032, 0.0024, 0.0028)
		bm.material = _crumb
		p.mesh = bm
	p.amount = int(lerpf(4.0, 18.0, k))
	p.lifetime = 1.4 if fluff else 0.6
	_point(p, pos)
	p.gravity = Vector3(0, -0.12 if fluff else -8.0, 0)
	p.initial_velocity_min = 0.1 if fluff else 0.3
	p.initial_velocity_max = 0.3 if fluff else 0.9
	p.damping_min = 0.4 if fluff else 0.0
	p.damping_max = 0.8 if fluff else 0.2
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	p.color = Color(color, 0.8 if fluff else 1.0)
	_fade(p)
	p.restart()


static func _point(p: CPUParticles3D, pos: Vector3) -> void:
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.008
	p.direction = Vector3.UP
	p.spread = 75.0
	p.flatness = 0.0
	p.global_position = pos


static func _quad(m: Material, s: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(s, s)
	q.material = m
	return q
