extends Node
## Ses motoru: malzemeye göre darbe sesleri (hız -> ses şiddeti & parlaklık, kütle -> perde),
## 3D konumlu çalma havuzu, odaya göre yankı veriyolu, kırılma ve müzik.

const POOL := 20
var _players: Array[AudioStreamPlayer3D] = []
var _next := 0
var _streams := {}
const LAYERS := ["music_base", "music_groove", "music_melody", "music_tension"]
var _layers: Array[AudioStreamPlayer] = []
var _gain := [1.0, 0.0, 0.0, 0.0]
var _joy := 0.0             # başarı anı: ezgi katmanı bir süre öne çıkar
var _ui: AudioStreamPlayer
var _variants := {}
var _last := {}
var _recent := {}           # aynı gövdeden art arda tetiklenmeyi sınırla
var table_kind := "CEVIZ_MASA"


func _ready() -> void:
	_setup_buses()
	for i in POOL:
		var p := AudioStreamPlayer3D.new()
		p.bus = "Sfx"
		p.unit_size = 1.2
		p.max_db = 3.0
		p.attenuation_filter_cutoff_hz = 12000
		add_child(p)
		_players.append(p)
	for n in LAYERS:
		var m := AudioStreamPlayer.new()
		m.bus = "Music"
		add_child(m)
		_layers.append(m)
	_ui = AudioStreamPlayer.new()
	_ui.bus = "Sfx"
	add_child(_ui)


func _setup_buses() -> void:
	if AudioServer.get_bus_index("Sfx") != -1:
		return
	AudioServer.add_bus()
	var sfx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(sfx, "Sfx")
	AudioServer.set_bus_send(sfx, "Master")
	var rev := AudioEffectReverb.new()
	rev.room_size = 0.35
	rev.damping = 0.6
	rev.wet = 0.12
	rev.dry = 1.0
	rev.spread = 0.8
	AudioServer.add_bus_effect(sfx, rev)
	AudioServer.add_bus()
	var mus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(mus, "Music")
	AudioServer.set_bus_send(mus, "Master")
	AudioServer.set_bus_volume_db(mus, -13.0)
	# eski radyo hoparlörü: dar bant + hafif distorsiyon
	AudioServer.add_bus()
	var rad := AudioServer.bus_count - 1
	AudioServer.set_bus_name(rad, "Radio")
	AudioServer.set_bus_send(rad, "Sfx")
	var bp := AudioEffectBandPassFilter.new()
	bp.cutoff_hz = 1500
	bp.resonance = 0.6
	AudioServer.add_bus_effect(rad, bp)
	var dist := AudioEffectDistortion.new()
	dist.mode = AudioEffectDistortion.MODE_OVERDRIVE
	dist.drive = 0.35
	dist.post_gain = -4.0
	AudioServer.add_bus_effect(rad, dist)
	var limiter := AudioEffectHardLimiter.new()
	AudioServer.add_bus_effect(0, limiter)


## Odaya göre yankı: Tamirhane en yankılı, Ofis en kuru.
func set_room(env_id: String) -> void:
	var idx := AudioServer.get_bus_index("Sfx")
	var rev := AudioServer.get_bus_effect(idx, 0) as AudioEffectReverb
	var p: Array = {"MUTFAK": [0.38, 0.55, 0.14], "COCUK_ODASI": [0.3, 0.75, 0.10], "TAMIRHANE": [0.7, 0.3, 0.24],
		"OFIS": [0.2, 0.8, 0.06], "KIRAATHANE": [0.55, 0.5, 0.18]}.get(env_id, [0.35, 0.6, 0.12])
	rev.room_size = p[0]
	rev.damping = p[1]
	rev.wet = p[2]


func stream(name: String) -> AudioStream:
	if not _streams.has(name):
		var path := "res://assets/sounds/%s.wav" % name
		_streams[name] = load(path) if ResourceLoader.exists(path) else null
		var w := _streams[name] as AudioStreamWAV
		if w and (name.begins_with("music_") or name in ["spin_hum", "scrape_loop"] or name.begins_with("roll_")):
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_end = w.data.size() / (4 if w.stereo else 2)
	return _streams[name]


func play_at(name: String, pos: Vector3, db: float, pitch := 1.0) -> void:
	_play(name, pos, db, pitch)


func _play(name: String, pos: Vector3, db: float, pitch: float) -> void:
	var s := stream(name)
	if s == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % POOL
	p.stream = s
	p.global_position = pos
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()


## name_0, name_1... çeşitlerinden birini seçer; aynı kayıt üst üste çalmaz (makineli tüfek etkisi olmaz)
func pick(base: String) -> String:
	if not _variants.has(base):
		var n := 0
		while ResourceLoader.exists("res://assets/sounds/%s_%d.wav" % [base, n]):
			n += 1
		_variants[base] = n
	var count: int = _variants[base]
	if count <= 0:
		return base
	var i := randi() % count
	if count > 1 and _last.get(base, -1) == i:
		i = (i + 1) % count
	_last[base] = i
	return "%s_%d" % [base, i]


func play_var(base: String, pos: Vector3, db: float, pitch := 1.0) -> void:
	_play(pick(base), pos, db, pitch * randf_range(0.96, 1.04))


## Darbe: hız (m/s), kütle (kg), malzeme, çarpılan yüzey (TABLE, FLOOR ya da diğer eşyanın malzemesi).
## Hafif ve sert kayıt katmanları hıza göre karışır; altına masanın/zeminin gövde sesi eklenir.
func impact(material: String, speed: float, mass: float, pos: Vector3, key: int, surface := "TABLE") -> void:
	var now := Time.get_ticks_msec()
	if _recent.get(key, 0) > now - 70:
		return
	if _recent.size() > 200:
		_recent.clear()
	_recent[key] = now
	var soft: float = Prop.HARDNESS.get(surface, 1.0)
	var eff := speed * lerpf(0.35, 1.0, soft)
	var db := clampf(linear_to_db(clampf(eff / 2.6, 0.03, 1.5)), -34.0, 3.5)
	if surface == "PLUSH":
		db -= 9.0   # peluşa düşen her şey boğuk
	# ağır nesne daha pes, hafif nesne daha tiz (boyut ~ kütle^(1/3))
	var pitch := clampf(pow(0.4 / maxf(mass, 0.02), 0.09) * randf_range(0.96, 1.04), 0.7, 1.4)
	if material == "SQUEAK":
		_play("squeak", pos, db, pitch)
	elif material == "BALL":
		_play(pick("ball_bounce"), pos, db, randf_range(0.95, 1.05))
	elif material in ["GLASS", "CERAMIC"] and surface in ["GLASS", "CERAMIC"] and speed < 1.5:
		_play(pick("glass_tink"), pos, db, pitch)
	else:
		var m := material.to_lower()
		var h := smoothstep(0.7, 1.7, eff)      # 0 = yalnız hafif katman, 1 = yalnız sert katman
		if h < 0.95:
			_play(pick("hit_%s_soft" % m), pos, db + linear_to_db(sqrt(1.0 - h)), pitch)
		if h > 0.05:
			_play(pick("hit_%s_hard" % m), pos, db + linear_to_db(sqrt(h)), pitch)
	if material == "PLUSH" and speed < 1.5:
		return
	if surface == "TABLE" and speed > 0.5:
		_play(pick("table_%s" % table_kind.to_lower()), pos, db - 6.0 + clampf(mass, 0.0, 3.0) * 2.5, randf_range(0.94, 1.04) * clampf(pow(1.0 / maxf(mass, 0.1), 0.05), 0.85, 1.15))
	elif surface == "FLOOR" and speed > 0.4:
		# zemin: ağır eşya daha tok ve gür
		_play(pick("floor_thud"), pos, db - 3.0 + clampf(mass, 0.0, 3.0) * 2.5, randf_range(0.92, 1.05) * clampf(pow(0.5 / maxf(mass, 0.05), 0.08), 0.8, 1.25))


func shatter(id: String, pos: Vector3) -> void:
	var kind: String = {"KARPUZ": "melon", "YUMURTA": "egg"}.get(id, "glass" if Catalog.DATA[id][5] == "GLASS" else "ceramic")
	_play(pick("shatter_" + kind), pos, 3.0, randf_range(0.93, 1.07))
	if id == "KUMBARA":
		_play(pick("coins"), pos, 0.0, randf_range(0.97, 1.03))


func music(on: bool) -> void:
	if not on:
		for m in _layers:
			m.stop()
		return
	if _layers[0].playing:
		return
	# dört katman aynı anda başlar, aynı uzunlukta döner: hep uyumlu kalır
	for i in LAYERS.size():
		_layers[i].stream = stream(LAYERS[i])
		_layers[i].volume_db = linear_to_db(maxf(_gain[i], 0.0001))
		if _layers[i].stream:
			_layers[i].play()


func cheer(amount := 1.0) -> void:
	_joy = maxf(_joy, amount)


## Müzik oyunun gidişine göre karışır. progress: kulenin boyu / dalga (0..1), tension: tehlike (0..1)
func mood(progress: float, tension: float, delta: float) -> void:
	_joy = maxf(0.0, _joy - delta * 0.25)
	var want := [
		lerpf(1.0, 0.45, tension),
		smoothstep(0.08, 0.4, progress) * lerpf(1.0, 0.5, tension),
		maxf(smoothstep(0.45, 0.9, progress) * 0.8, minf(_joy, 1.0)) * (1.0 - tension),
		smoothstep(0.12, 0.75, tension),
	]
	for i in _layers.size():
		var rate := 3.0 if want[i] > _gain[i] else 1.2    # gerilim hızlı gelir, yavaş çözülür
		_gain[i] = lerpf(_gain[i], want[i], 1.0 - exp(-delta * rate))
		var db := linear_to_db(maxf(_gain[i], 0.0001))
		if absf(_layers[i].volume_db - db) > 0.2:
			_layers[i].volume_db = db


## Menü dokunuşu: tahta tık
func ui_tap() -> void:
	_ui.stream = stream(pick("hit_wood_soft"))
	_ui.volume_db = -12.0
	_ui.pitch_scale = randf_range(1.5, 1.65)
	_ui.play()
