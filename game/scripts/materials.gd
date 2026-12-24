class_name DMaterials
## Imported glTF materials get tuned here by name prefix (glass, liquids, clearcoat, cutouts).

static var _glass: ShaderMaterial
static var _cache := {}
static var _fur_n: Texture2D
static var _fur_a: Texture2D

const CLEARCOAT := ["porcelain", "enamel_red", "enamel_white", "mug_print", "saucer_top", "clock_face", "clock_shell",
	"rocket_white", "duck_yellow", "duck_beak", "top_red", "top_yel", "top_blue", "radio_shell", "truck_cab",
	"pig_pink", "pig_dark", "pig_eye", "matruska"]


## Fırçalanmış metal (tencere, teneke): dönüş yönünde uzayan parlama
const BRUSHED := ["steel", "steel_dark", "tin"]
## Vernikli/laminasyonlu yüzeyler: ince parlak üst katman
const VARNISH := {"wood_walnut": 0.35, "wood_beech": 0.2, "book_cover": 0.3, "book_spine": 0.25, "cargo_wood": 0.2}


static func glass() -> ShaderMaterial:
	if _glass == null:
		_glass = ShaderMaterial.new()
		_glass.shader = load("res://shaders/glass.gdshader")
		_glass.render_priority = 2
	return _glass


static func tune(m: Material) -> Material:
	if m == null or not (m is BaseMaterial3D):
		return m
	var key := m.resource_name
	if _cache.has(key):
		return _cache[key]
	var out: Material = m
	var sm := m as StandardMaterial3D
	if key.begins_with("GLASS_clear"):
		out = glass()
	elif key.begins_with("GLASS_bottle"):
		sm = sm.duplicate()
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.albedo_color = Color(0.1, 0.42, 0.24, 0.55)
		sm.roughness = 0.03
		sm.metallic_specular = 0.9
		sm.rim_enabled = true
		sm.rim = 0.5
		sm.render_priority = 2
		out = sm
	elif key.begins_with("GLASS_"):
		sm = sm.duplicate()
		sm.roughness = 0.04
		sm.metallic_specular = 0.8
		sm.clearcoat_enabled = true
		sm.clearcoat = 1.0
		sm.clearcoat_roughness = 0.02
		out = sm
	elif key.begins_with("TEA_"):
		sm = sm.duplicate()
		sm.albedo_color = Color(0.45, 0.09, 0.02)
		sm.roughness = 0.02
		sm.emission_enabled = true
		sm.emission = Color(0.2, 0.03, 0.0)
		out = sm
	elif key.begins_with("TAPE_"):
		sm = sm.duplicate()
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.albedo_color.a = 0.82
		sm.roughness = 0.15
		out = sm
	elif key.begins_with("CUTOUT_"):
		sm = sm.duplicate()
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		sm.alpha_scissor_threshold = 0.5
		sm.cull_mode = BaseMaterial3D.CULL_DISABLED
		out = sm
	elif key.begins_with("PLUSH_") and RenderingServer.get_current_rendering_method() == "gl_compatibility":
		# Web: tüy/parlama katmanları bazı telefonlarda kumaşı bembeyaz yapıyor; sade, mat ve canlı renk
		sm = sm.duplicate()
		sm.roughness = 0.9
		sm.metallic_specular = 0.2
		out = sm
	elif key.begins_with("PLUSH_"):
		# minky kumaş: tüy dokusu (üç düzlemli, UV'siz), mat, kenarlarda ışığı yakalayan "sheen" (rim)
		if _fur_n == null:
			_fur_n = load("res://assets/textures/plush_normal.png")
			_fur_a = load("res://assets/textures/plush_albedo.png")
		sm = sm.duplicate()
		sm.roughness = 0.86
		sm.metallic_specular = 0.25
		sm.normal_enabled = true
		sm.normal_texture = _fur_n
		sm.normal_scale = 0.9
		sm.detail_enabled = true
		sm.detail_albedo = _fur_a
		sm.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		sm.uv1_triplanar = true
		sm.uv1_scale = Vector3(22, 22, 22)
		sm.uv2_triplanar = true
		sm.uv2_scale = Vector3(22, 22, 22)
		sm.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
		sm.rim_enabled = true
		sm.rim = 0.4
		sm.rim_tint = 0.85
		sm.backlight_enabled = true
		sm.backlight = Color(0.12, 0.08, 0.06)
		out = sm
	elif key in BRUSHED:
		sm = sm.duplicate()
		sm.anisotropy_enabled = true
		sm.anisotropy = 0.55
		sm.roughness = maxf(sm.roughness, 0.26)
		out = sm
	elif VARNISH.has(key):
		sm = sm.duplicate()
		sm.clearcoat_enabled = true
		sm.clearcoat = VARNISH[key]
		sm.clearcoat_roughness = 0.22
		out = sm
	elif key == "rubber":
		# kauçuk: mat ama kenarlarda hafif ipeksi parlama
		sm = sm.duplicate()
		sm.roughness = 0.82
		sm.rim_enabled = true
		sm.rim = 0.18
		sm.rim_tint = 0.3
		out = sm
	elif key in CLEARCOAT:
		sm = sm.duplicate()
		sm.clearcoat_enabled = true
		sm.clearcoat = 0.8
		sm.clearcoat_roughness = 0.08
		out = sm
	if out is StandardMaterial3D:
		# Blender'da pişirilmiş ortam gölgesi (AO) köşe renklerinde: girintiler, birleşim yerleri koyulaşır
		if out == m:
			out = sm.duplicate()
		(out as StandardMaterial3D).vertex_color_use_as_albedo = true
	if out is BaseMaterial3D:
		(out as BaseMaterial3D).texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = out
	return out


static func apply_tree(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			var t := tune(m)
			if t != m:
				mi.set_surface_override_material(i, t)
			if t is ShaderMaterial:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for c in n.get_children():
		apply_tree(c)
