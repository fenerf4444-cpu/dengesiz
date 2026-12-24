class_name Game
extends Node3D
## Oyun döngüsü: nişan, bırakma, kule yüksekliği, süre, kamera takibi, kırılma.

signal height_changed(h: float, best: float)
signal time_changed(t: float)
signal next_changed(id: String)
signal held_changed(id: String)
signal support_changed(q: int)
signal game_over(result: Dictionary)
signal lives_changed(n: int)
signal turn_changed(player: int)
signal goal_changed(text: String, done: bool)
signal stress_alert(text: String, active: bool)
signal shattered(id: String, pos: Vector3)
signal perfect(streak: int, bonus: String)
signal toast(title: String, sub: String, tone: int)
signal cinematic(on: bool)
signal smash_changed(broken: int, toppled: int, wave: int)

enum Support { CENTER_SOLID, RISKY_OFFSET, EDGE_DANGER }
enum State { MENU, PLAYING, RESULT }

const POOLS := {
	"MUTFAK": ["KITAP", "ZEYTIN_TENEKESI", "CAY_BARDAGI", "CAY_TABAGI", "CELIK_TENCERE", "CAYDANLIK", "CAM_KAVANOZ", "SEKERLIK",
		"CEZVE", "MERDANE", "TERLIK", "NOSTALJIK_RADYO", "OYUNCAK_ORDEK", "TAHTA_KAMYON", "HARF_KUPU", "KUPA_BARDAK", "BASKET_TOPU",
		"TOPAC", "MASA_SAATI", "SEMAVER", "KUMBARA", "KARPUZ", "TAVA", "MATRUSKA", "ZEKA_KUPU", "TUGLA", "SAKSI", "GAZOZ_SISESI",
		"KONSERVE", "YUMURTA", "RESEPSIYON_ZILI", "EKMEK", "PELUS_AYICIK", "PELUS_VAN_KEDISI", "PELUS_SIMIT", "PELUS_LOKUM",
		"PELUS_KAPLUMBAGA", "PELUS_PENGUEN", "PELUS_KELOGLAN", "PELUS_MANTAR", "PELUS_TAVSAN", "PELUS_KUZU", "PELUS_AHTAPOT",
		"PELUS_DINOZOR", "PELUS_YUNUS"],
}
## Masa üstü (0.62 x 0.46 m): nişan her köşeye gidebilir, kenardan biraz taşabilir.
const TABLE_HALF := Vector2(0.33, 0.245)

var state := State.MENU
var mode := "ZAMAN_YARISI"
var room: Room
var cam: Camera3D
var props: Array[Prop] = []
var held: Prop
var next_id := ""
var aim := Vector2.ZERO          # x,z on table
var rotate_step := 0
var held_basis := Basis.IDENTITY   # hedef yönelim (90° adımlarla, Tetris mantığı)
var landing_y := 0.0
var _ghost: Node3D
var _ghost_mat: StandardMaterial3D
var time_left := 60.0
var best := 0.0
# --- modlar
const MODES := ["ZAMAN_YARISI", "SONSUZ", "DUELLO", "GOREV", "STRES", "KIR_GEC"]
const MODE_INFO := {
	"ZAMAN_YARISI": "60 saniyede kuleyi olabildiğince yükselt.",
	"SONSUZ": "Süre yok, 3 canın var. Masadan düşen ya da kırılan her eşya bir can götürür.",
	"DUELLO": "Aynı telefonda sırayla oynayın. Her sıra 12 saniye; kuleden eşya düşüren kaybeder.",
	"GOREV": "Sırayla açılan 7 görev: peluş kulesi, dört köşe, kırılmadan cam dizme ve daha fazlası.",
	"STRES": "90 saniye. Masa sallanır, pencereden cereyan eser, yıkım güllesi gelir. Süre bitince kulenin boyu sayılır.",
	"KIR_GEC": "Stres at! Süre yok, kural yok. Ekrana dokun, gülleyi fırlat, kuleyi yerle bir et.",
}
const MISSIONS := [
	{"id": "ilk_adim", "title": "İlk Adım", "desc": "60 saniyede 0.40 m yüksekliğe ulaş.", "type": "height", "target": 0.40, "time": 60.0},
	{"id": "pelus_kulesi", "title": "Peluş Kulesi", "desc": "Sadece peluşlarla 0.40 m'lik bir kule yap.", "type": "height", "target": 0.40, "time": 75.0, "pool": "PELUS"},
	{"id": "dort_kose", "title": "Dört Köşe", "desc": "Masanın dört köşesine de birer eşya yerleştir.", "type": "corners", "target": 4, "time": 45.0},
	{"id": "hic_dusurme", "title": "Hiç Düşürme", "desc": "Tek bir eşya bile düşürmeden 0.60 m'ye ulaş.", "type": "height", "target": 0.60, "time": 90.0, "no_fall": true},
	{"id": "kirilmadan", "title": "Kırılmadan", "desc": "6 cam ve porselen eşyayı hiçbirini kırmadan masaya diz.", "type": "fragile", "target": 6, "time": 75.0, "pool": "FRAGILE", "no_break": true},
	{"id": "agir_sanayi", "title": "Ağır Sanayi", "desc": "Tamirhane eşyalarıyla 0.70 m'lik kule kur.", "type": "height", "target": 0.70, "time": 90.0, "pool": "TAMIRHANE"},
	{"id": "usta_isi", "title": "Usta İşi", "desc": "90 saniyede 1.00 m'yi geç.", "type": "height", "target": 1.0, "time": 90.0},
]
const DUEL_TURN := 12.0
var lives := 3
var broken_count := 0
var mission_index := -1
var mission: Dictionary = {}
var duel_player := 0
var last_dropper := -1
var turn_left := DUEL_TURN
var _pool_override: Array = []
var _goal_hold := 0.0
var _goal_text := ""
var _ending := false
var peak_height := 0.0
# --- Stres modu: her 12 saniyede bir olay (1.8 sn önceden uyarı), her turda biraz daha sert
const STRESS_EVENTS := ["SHAKE", "WIND", "BALL"]
const STRESS_NAMES := {"SHAKE": "MASA SALLANIYOR", "WIND": "CEREYAN", "BALL": "YIKIM GÜLLESİ"}
var _st_next := 10.0
var _st_index := 0
var _st_event := ""
var _st_t := 0.0
var _st_warned := false
var _table_base := Vector3.ZERO
var _shake_offset := Vector3.ZERO
var _ball: RigidBody3D
var _chain: MeshInstance3D
var _pivot := Vector3.ZERO
var _wind_fx: CPUParticles3D
var tower_height := 0.0
var placed_count := 0
var fallen_count := 0
var swap_cooldown := 0.0
var fine_aim := false
var cam_target_y := 0.45
var cam_dist := 1.55
var _rng := RandomNumberGenerator.new()
var _aim_line: MeshInstance3D
var _aim_ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _fx: Node3D
var demo_mode := false
var cam_offset_y := 0.0
var auto_spawn_disabled := false
var tension := 0.0
var extras: Array[Prop] = []     # tencere kapağı gibi ayrılan parçalar (can götürmez)
var streak := 0                  # art arda kusursuz yerleştirme
var best_streak := 0
var _haptic_t := 0
var _haptic_amp := 0.0
# --- 3. sürüm: darbe tepkisi, gerilim, Kır Geç
var trauma := 0.0                # kamera sarsıntısı (0..1), karesi kadar sallar
var _kick := 0.0                 # ağır darbede kameranın kısa inişi
var _shake_t := 0.0
var perfect_total := 0
var wobble := 0.0                # kulenin sallanması (yeni bırakılan eşya sayılmaz)
var _wob_peak := 0.0
var _wob_t := 0.0
var _heart_t := 0.0
var _creak_t := 0.0
var _tick_last := 99
var _slow_t := 0.0
var _sway := Vector2.ZERO
var _sway_v := Vector2.ZERO
var _aim_prev := Vector2.ZERO
var smash_wave := 0
var _smash_home := {}
var _smash_done := false
var _throw_cd := 0.0
var _throw_side := 1.0
# --- sinematik yakın çekim (Kır Geç'in en iyi vuruşları)
const CINE_TIME := 2.6
var _cine_t := 0.0
var _cine_cd := 0.0
var _cine_blend := 0.0
var _cine_focus := Vector3.ZERO
var _cine_side := 1.0
var _chain_n := 0
var _chain_t := 0.0
const PLUSH_CHANCE := 0.09
var _last_plush := false
const SMASH_LEGS := ["CAY_BARDAGI", "KUPA_BARDAK", "CAM_KAVANOZ", "GAZOZ_SISESI", "KUMBARA", "KUM_SAATI", "SAKSI", "KONSERVE", "YUMURTA"]
const SMASH_TOPS := ["KARPUZ", "KUMBARA", "SEKERLIK", "CELIK_TENCERE", "SAKSI", "KARPUZ", "SEMAVER"]


func _ready() -> void:
	_rng.seed = 1994
	room = Room.new()
	room.name = "Room"
	add_child(room)
	room.build("MUTFAK", "CEVIZ_MASA")
	_fx = Node3D.new()
	_fx.name = "FX"
	add_child(_fx)
	cam = Camera3D.new()
	cam.name = "Camera"
	cam.fov = 33.0
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.near = 0.05
	cam.far = 20.0
	add_child(cam)
	_make_aim_helpers()
	_update_camera(1.0)


# ------------------------------------------------------------------ flow
func start(p_mode := "ZAMAN_YARISI", p_mission := -1) -> void:
	mode = p_mode
	mission_index = p_mission if mode == "GOREV" else -1
	mission = MISSIONS[mission_index] if mission_index >= 0 else {}
	clear_props()
	state = State.PLAYING
	_ending = false
	time_left = float(mission.get("time", 60.0))
	aim = Vector2.ZERO
	placed_count = 0
	fallen_count = 0
	broken_count = 0
	tower_height = 0.0
	peak_height = 0.0
	streak = 0
	best_streak = 0
	perfect_total = 0
	_reset_feel()
	lives = 3
	duel_player = 0
	last_dropper = -1
	turn_left = DUEL_TURN
	_goal_hold = 0.0
	_goal_text = ""
	_stress_reset()
	if mode == "STRES":
		time_left = 90.0
	best = Save.best(_best_key()) if not demo_mode else best
	_pool_override = _pool_for(String(mission.get("pool", "")))
	height_changed.emit(0.0, best)
	if mode == "SONSUZ":
		lives_changed.emit(lives)
	if mode == "DUELLO":
		turn_changed.emit(duel_player)
	next_id = _pick()
	if mode == "KIR_GEC":
		_aim_line.visible = false
		_aim_ring.visible = false
		smash_wave = 0
		_smash_next()
		return
	_spawn_held()


## Mekân ve masa değiştir (menüden)
func set_place(env: String, table: String) -> void:
	clear_props()
	room.build(env, table)
	_table_base = Vector3.ZERO
	Sfx.table_kind = table
	Sfx.set_room(env)


func _best_key() -> String:
	return "GOREV_" + String(mission["id"]) if mode == "GOREV" else mode


func _pool_for(key: String) -> Array:
	match key:
		"PELUS":
			return Catalog.ids_in(Catalog.Cat.PELUS)
		"TAMIRHANE":
			return Catalog.ids_in(Catalog.Cat.TAMIRHANE)
		"FRAGILE":
			return Catalog.ids().filter(func(k): return Catalog.DATA[k][6])
	return []


func clear_props() -> void:
	_reset_feel()
	for p in props:
		if is_instance_valid(p):
			p.queue_free()
	props.clear()
	for e in extras:
		if is_instance_valid(e):
			e.queue_free()
	extras.clear()
	if held:
		held.queue_free()
		held = null
	for c in _fx.get_children():
		c.queue_free()
	if _ghost:
		_ghost.queue_free()
		_ghost = null


func _pick() -> String:
	if not _pool_override.is_empty():
		return _pool_override[_rng.randi() % _pool_override.size()]
	var pool: Array = POOLS.get(room.env_id, Catalog.ids())
	# peluş ara sıra gelir (%9) ve üst üste gelmez; gerisi ev eşyası
	var want_plush := _rng.randf() < PLUSH_CHANCE and not _last_plush
	var list := pool.filter(func(i): return Catalog.is_plush(i) == want_plush)
	if list.is_empty():
		list = pool
	var id: String = list[_rng.randi() % list.size()]
	_last_plush = Catalog.is_plush(id)
	return id


func _spawn_held(id := "") -> void:
	if id == "":
		id = next_id
		next_id = _pick()
	held = Prop.create(id)
	held.set_held(true)
	add_child(held)
	rotate_step = 0
	held_basis = Basis.IDENTITY
	held.basis = held_basis
	_make_ghost(id)
	_place_held()
	held_changed.emit(id)
	next_changed.emit(next_id)


func _reset_feel() -> void:
	trauma = 0.0
	_kick = 0.0
	wobble = 0.0
	_wob_peak = 0.0
	_tick_last = 99
	_slow_t = 0.0
	Engine.time_scale = 1.0
	_end_cine()
	_cine_blend = 0.0
	_cine_cd = 0.0


func is_cinematic() -> bool:
	return _cine_t > 0.0


func _start_cine(focus: Vector3, title: String) -> void:
	if demo_mode or _cine_t > 0.0 or _cine_cd > 0.0 or state != State.PLAYING:
		return
	_cine_t = CINE_TIME
	_cine_cd = 7.0
	_cine_focus = focus
	_cine_side = -signf(focus.x) if absf(focus.x) > 0.03 else (1.0 if _rng.randf() < 0.5 else -1.0)
	_slow_t = 0.0
	Engine.physics_ticks_per_second = 300     # ağır çekimde de akıcı kalsın
	Sfx.play_at("whoosh_0", cam.global_position + Vector3(0, -0.1, -0.3), -4.0, 0.55)
	Sfx.cheer()
	cinematic.emit(true)
	toast.emit(title, "", 3)


func _end_cine() -> void:
	if _cine_t <= 0.0 and Engine.physics_ticks_per_second == 120:
		return
	_cine_t = 0.0
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 120
	cinematic.emit(false)


func swap_held() -> void:
	if held == null or swap_cooldown > 0.0:
		return
	var old := held.id
	held.queue_free()
	held = null
	var id := next_id
	next_id = old
	_spawn_held(id)
	next_id = old
	next_changed.emit(next_id)
	swap_cooldown = 5.0


func rotate_held() -> void:
	rotate_axis("Y")


## Tetris gibi 90° döndürme: Y = kendi etrafında çevir, X = öne yatır (dik/yatay), Z = yana yatır.
func rotate_axis(axis: String) -> void:
	if held == null:
		return
	var ax: Vector3 = {"Y": Vector3.UP, "X": Vector3.RIGHT, "Z": Vector3.BACK}[axis]
	held_basis = (Basis(ax, -PI / 2) * held_basis).orthonormalized()
	# kayan nokta hatalarını temizle: eksenleri tam 0/±1 yap
	for i in 3:
		var v := held_basis[i]
		held_basis[i] = Vector3(roundf(v.x), roundf(v.y), roundf(v.z))
	rotate_step += 1


func set_aim(p: Vector2) -> void:
	aim = Vector2(clampf(p.x, -TABLE_HALF.x, TABLE_HALF.x), clampf(p.y, -TABLE_HALF.y, TABLE_HALF.y))


func move_aim(delta_px: Vector2) -> void:
	var k := 0.0011 * (0.45 if fine_aim else 1.0)
	set_aim(aim + Vector2(delta_px.x, delta_px.y) * k)


func drop() -> void:
	if held == null or state != State.PLAYING or _ending:
		return
	var p := held
	held = null
	# zemin kalitesi bırakmadan ÖNCE ölçülür (eşyanın kendi çarpıştırıcısı henüz kapalı)
	var sy := surface_y_at(aim.x, aim.y, 0.0)
	var q := _support_quality(aim.x, aim.y, sy)
	p.quaternion = Quaternion(held_basis)
	_place_at(p, held_basis)
	p.vis.rotation = Vector3.ZERO
	p.set_held(false)
	Sfx.play_var("whoosh", p.global_position, -20.0, clampf(pow(0.5 / maxf(p.mass, 0.05), 0.12), 0.8, 1.3))
	p.linear_velocity = Vector3(0, -0.2, 0)
	p.on_released()
	if _ghost:
		_ghost.queue_free()
		_ghost = null
	_hook(p)
	props.append(p)
	placed_count += 1
	_judge_drop(p, sy, q)
	if mode == "DUELLO" and not demo_mode:
		last_dropper = duel_player
		# kule otursun, sonra sıra diğer oyuncuya geçer
		get_tree().create_timer(1.1).timeout.connect(func():
			if state == State.PLAYING and held == null and not _ending:
				duel_player = 1 - duel_player
				turn_left = DUEL_TURN
				turn_changed.emit(duel_player)
				_spawn_held())
		return
	if not demo_mode and not auto_spawn_disabled:
		get_tree().create_timer(0.55).timeout.connect(func():
			if state == State.PLAYING and held == null and not _ending:
				_spawn_held())


# ------------------------------------------------------------------ per frame
func _physics_process(delta: float) -> void:
	swap_cooldown = maxf(0.0, swap_cooldown - delta)
	if state == State.PLAYING and not demo_mode and not _ending:
		match mode:
			"ZAMAN_YARISI", "GOREV", "STRES":
				time_left -= delta
				time_changed.emit(maxf(time_left, 0.0))
				if mode == "STRES":
					_stress_tick(delta)
				if time_left <= 0.0:
					_finish(mode != "GOREV")
			"DUELLO":
				if held:
					turn_left -= delta
					time_changed.emit(maxf(turn_left, 0.0))
					if turn_left <= 0.0:
						drop()   # süre bitti: eşya olduğu yere bırakılır
	_throw_cd = maxf(0.0, _throw_cd - delta)
	for b in get_tree().get_nodes_in_group("gulle"):
		b.set_meta("v0", (b as RigidBody3D).linear_velocity)
	_measure()
	if state == State.PLAYING and not _ending:
		_feel(delta)
		if mode == "KIR_GEC":
			_smash_tick(delta)
	if state == State.PLAYING and mode == "GOREV" and not demo_mode and not _ending:
		_check_mission(delta)
	if held:
		_place_held()
		_sway_held(delta)


func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.05)
	_cine_cd = maxf(0.0, _cine_cd - real)
	if _cine_t > 0.0:
		_cine_t -= real
		var el := CINE_TIME - _cine_t
		# vuruş anı çok ağır, yıkılış yarı hızda, sonunda normale döner
		Engine.time_scale = 0.16 if el < 1.1 else (0.42 if _cine_t > 0.45 else lerpf(1.0, 0.42, clampf(_cine_t / 0.45, 0.0, 1.0)))
		if _cine_t <= 0.0:
			_end_cine()
	_cine_blend = move_toward(_cine_blend, 1.0 if _cine_t > 0.5 else 0.0, real * (3.2 if _cine_t > 0.5 else 2.2))
	if _cine_t <= 0.0 and _slow_t > 0.0:
		_slow_t -= real
		Engine.time_scale = 0.32 if _slow_t > 0.18 else lerpf(1.0, 0.32, clampf(_slow_t / 0.18, 0.0, 1.0))
		if _slow_t <= 0.0:
			Engine.time_scale = 1.0
	_shake_t += real
	trauma = maxf(0.0, trauma - real * 1.6)
	_kick = lerpf(_kick, 0.0, clampf(real * 9.0, 0.0, 1.0))
	_update_camera(clampf(delta * 2.5, 0.0, 1.0))


## Eldeki eşya sarkaç gibi salınır: nişan hızlanınca geride kalır, durunca bir iki kez sallanıp durulur
func _sway_held(delta: float) -> void:
	var v := (aim - _aim_prev) / maxf(delta, 0.001)
	_aim_prev = aim
	var want := (v * 0.35).limit_length(0.3)
	_sway_v += ((want - _sway) * 160.0 - _sway_v * 11.0) * delta
	_sway += _sway_v * delta
	var tilt := held.global_basis.inverse() * Vector3(_sway.y, 0, -_sway.x) * -1.0
	held.vis.rotation = tilt if tilt.length() > 0.002 else Vector3.ZERO


## Gerilim: kule sallanınca kalp atışı ve gıcırtı, kurtarınca ödül; çöküşte ağır çekim; son saniyelerde tik tak
func _feel(delta: float) -> void:
	var w := 0.0
	var falling := 0
	for p: Prop in props:
		if not is_instance_valid(p) or p.lost or p.age < 0.9:
			continue
		if p.global_position.y > 0.05:
			w = maxf(w, p.angular_velocity.length() * 0.35 + p.linear_velocity.length() * 0.9)
		if p.linear_velocity.y < -0.7:
			falling += 1
	wobble = lerpf(wobble, clampf(w, 0.0, 1.0), 1.0 - exp(-delta * 7.0))
	if falling >= 3 and tower_height > 0.35 and _slow_t <= -6.0 and mode != "KIR_GEC":
		_slow_t = 0.75
		trauma = minf(trauma + 0.3, 1.0)
	elif _slow_t > -10.0 and _slow_t <= 0.0:
		_slow_t -= delta
	if mode == "KIR_GEC" or demo_mode:
		return
	# az kalsın yıkılıyordu -> kurtuldu
	if falling > 0:
		_wob_peak = 0.0
	_wob_peak = maxf(_wob_peak, wobble)
	_wob_t = _wob_t + delta if wobble < 0.06 else 0.0
	if _wob_t > 0.6:
		if _wob_peak > 0.4 and tower_height > 0.35:
			var bonus := ""
			if mode in ["ZAMAN_YARISI", "STRES", "GOREV"]:
				time_left += 2.0
				bonus = "+2 sn"
			toast.emit("UCUZ ATLATTIN!", bonus, 2)
			Sfx.cheer()
			_haptic(18, 0.4)
		_wob_peak = 0.0
	var last_secs := mode in ["ZAMAN_YARISI", "STRES", "GOREV"] and time_left < 5.0
	var stress := maxf(clampf(wobble * 1.8, 0.0, 1.0) if tower_height > 0.3 else 0.0, 0.7 if last_secs else 0.0)
	_heart_t -= delta
	if stress > 0.25 and _heart_t <= 0.0:
		_heart_t = lerpf(1.0, 0.55, stress)
		Sfx.play_at("heartbeat", cam.global_position + Vector3(0, -0.1, -0.3), lerpf(-14.0, -4.0, stress))
		_haptic(12, 0.25 * stress)
	_creak_t -= delta
	if wobble > 0.3 and tower_height > 0.45 and _creak_t <= 0.0:
		_creak_t = 5.0
		Sfx.play_var("creak", Vector3(0, tower_height * 0.4, 0), -16.0)
	if mode in ["ZAMAN_YARISI", "STRES", "GOREV"]:
		var sec := ceili(time_left)
		if sec <= 10 and sec > 0 and sec != _tick_last:
			Sfx.play_at("tick_%d" % (sec % 2), cam.global_position + Vector3(0, 0, -0.3), -8.0 if sec <= 3 else -14.0)
		_tick_last = sec


func surface_y_at(x: float, z: float, radius := 0.05) -> float:
	var space := get_world_3d().direct_space_state
	var best_y := 0.0
	for off in [Vector2.ZERO, Vector2(radius, 0), Vector2(-radius, 0), Vector2(0, radius), Vector2(0, -radius)]:
		var q := PhysicsRayQueryParameters3D.create(Vector3(x + off.x, 6.0, z + off.y), Vector3(x + off.x, -0.5, z + off.y))
		q.collision_mask = 1
		var hit := space.intersect_ray(q)
		if hit:
			best_y = maxf(best_y, hit.position.y)
	return best_y


## Döndürülmüş nesnenin kutusu: en alt nokta ve yatay ayak izi (gövde merkezine göre)
func _rotated_box(p: Prop, b: Basis) -> AABB:
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for i in 8:
		var v := b * p.local_aabb.get_endpoint(i)
		lo = lo.min(v)
		hi = hi.max(v)
	return AABB(lo, hi - lo)


## Ayak izinin altındaki en yüksek yüzey (merkez + köşeler + kenar ortaları)
func surface_under(x: float, z: float, box: AABB) -> float:
	var space := get_world_3d().direct_space_state
	var best_y := 0.0
	var x0 := box.position.x * 0.85
	var x1 := box.end.x * 0.85
	var z0 := box.position.z * 0.85
	var z1 := box.end.z * 0.85
	for ox in [x0, (x0 + x1) * 0.5, x1]:
		for oz in [z0, (z0 + z1) * 0.5, z1]:
			var q := PhysicsRayQueryParameters3D.create(Vector3(x + ox, 6.0, z + oz), Vector3(x + ox, -0.5, z + oz))
			q.collision_mask = 1
			var hit := space.intersect_ray(q)
			if hit:
				best_y = maxf(best_y, hit.position.y)
	return best_y


func _place_at(p: Prop, b: Basis) -> void:
	var box := _rotated_box(p, b)
	var top := surface_under(aim.x, aim.y, box)
	landing_y = top - box.position.y
	var hover := landing_y + 0.06 + clampf(box.size.y * 0.15, 0.01, 0.04)
	p.global_position = Vector3(aim.x, hover, aim.y)


func _place_held() -> void:
	# yumuşak 90° dönüş animasyonu
	held.quaternion = held.quaternion.slerp(Quaternion(held_basis), 0.28).normalized()
	_place_at(held, held_basis)
	var hover := held.global_position.y
	if _ghost:
		_ghost.global_transform = Transform3D(held_basis, Vector3(aim.x, landing_y, aim.y))
		_ghost.visible = true
	var sy := surface_y_at(aim.x, aim.y, 0.0)
	# nişan çizgisi ve halka
	var len := maxf(hover - sy, 0.01)
	_aim_line.visible = true
	_aim_line.scale = Vector3(1, len, 1)
	_aim_line.global_position = Vector3(aim.x, sy + len * 0.5, aim.y)
	_aim_ring.visible = true
	_aim_ring.global_position = Vector3(aim.x, sy + 0.002, aim.y)
	var q := _support_quality(aim.x, aim.y, sy)
	_ring_mat.albedo_color = [Color(0.15, 0.78, 0.6, 0.85), Color(1.0, 0.75, 0.2, 0.85), Color(1.0, 0.32, 0.3, 0.9)][q]
	if _ghost_mat:
		var gc: Color = [Color(0.3, 0.95, 0.75), Color(1.0, 0.82, 0.3), Color(1.0, 0.38, 0.35)][q]
		_ghost_mat.albedo_color = Color(gc, 0.2)
		_ghost_mat.emission = gc * 0.35
	support_changed.emit(q)


func _support_quality(x: float, z: float, sy: float) -> int:
	var d := 0.0
	for r in [0.03, 0.06]:
		for a in 8:
			var ang := a * TAU / 8.0
			var y := surface_y_at(x + cos(ang) * r, z + sin(ang) * r, 0.0)
			d = maxf(d, absf(y - sy))
	if d < 0.01:
		return Support.CENTER_SOLID
	if d < 0.05:
		return Support.RISKY_OFFSET
	return Support.EDGE_DANGER


func _measure() -> void:
	for e in extras.duplicate():
		if not is_instance_valid(e):
			extras.erase(e)
			continue
		if e.global_position.y < -0.25:
			e.lost = true
		if e.lost and ((e.lost_t > 2.5 and e.linear_velocity.length() < 0.05) or e.lost_t > 8.0 or e.global_position.y < -3.0):
			extras.erase(e)
			e.queue_free()
	var h := 0.0
	for p: Prop in props.duplicate():
		if not is_instance_valid(p):
			props.erase(p)
			continue
		var y := p.global_position.y
		if not p.lost and y < -0.25:
			# masadan düştü: sayılır ama zemine kadar düşmeye devam eder (yerde ses çıkarır, cam kırılır)
			p.lost = true
			fallen_count += 1
			if mode == "KIR_GEC":
				smash_changed.emit(broken_count, fallen_count, smash_wave)
			streak = 0
			_on_lost(false)
		if p.lost:
			if (p.lost_t > 1.6 and p.linear_velocity.length() < 0.05) or p.lost_t > 7.0 or y < -3.0:
				props.erase(p)
				p.queue_free()
			continue
		if p.linear_velocity.length() < 0.35 and y > -0.05:
			h = maxf(h, _prop_top(p))
	var wob := 0.0
	for p: Prop in props:
		if is_instance_valid(p) and p.global_position.y > -0.05:
			wob = maxf(wob, p.angular_velocity.length() * 0.15 + p.linear_velocity.length() * 0.3)
	tension = lerpf(tension, clampf(wob, 0.0, 1.0), 0.05)
	if absf(h - tower_height) > 0.001:
		tower_height = h
		peak_height = maxf(peak_height, h)
		if h > best and not demo_mode:
			best = h
		height_changed.emit(tower_height, best)


func _prop_top(p: Prop) -> float:
	var top := -INF
	for mi in p.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var a: AABB = m.global_transform * m.get_aabb()
		top = maxf(top, a.end.y)
	return top


func _update_camera(t: float) -> void:
	var target_top := maxf(tower_height, 0.25)
	var want_y := 0.16 + target_top * 0.55
	cam_target_y = lerpf(cam_target_y, want_y, t)
	var want_d := 1.12 + target_top * 0.85
	var smash := mode == "KIR_GEC" and state == State.PLAYING
	if smash:
		want_d = want_d * 1.22 + 0.12        # geniş açı: atışın yayı ve bütün kule görünür
		want_y -= 0.05
	cam_dist = lerpf(cam_dist, want_d, t)
	var look := Vector3(0, cam_target_y - 0.04 + cam_offset_y, 0)
	var pos := look + Vector3(0, 0.22 + target_top * 0.12 + (0.16 if smash else 0.0), cam_dist)
	if state == State.MENU:
		pos.x += sin(_shake_t * 0.23) * 0.07      # menüde kamera ağır ağır salınır
	# sarsıntı: ağır ve sert darbe kamerayı da oynatır (karesiyle: küçük darbeler sakin kalır)
	var sh := trauma * trauma * 0.016
	var tr := Vector3(sin(_shake_t * 71.0) + sin(_shake_t * 113.0) * 0.5, sin(_shake_t * 89.0 + 1.3) + sin(_shake_t * 131.0) * 0.5, 0) * sh
	tr.y -= _kick * 0.012
	var eye := pos + _shake_offset * 0.6 + tr
	var at := look + _shake_offset * 0.3 + tr * 0.4
	var fov := 33.0
	if _cine_blend > 0.001:
		# yakın çekim: vuruş noktasının yanından, yavaşça dönerek ve yıkılışı izleyerek
		var k := smoothstep(0.0, 1.0, _cine_blend)
		var el := clampf((CINE_TIME - _cine_t) / CINE_TIME, 0.0, 1.0)
		var ang := _cine_side * lerpf(0.85, 0.35, el)
		var focus := _cine_focus + Vector3(0, lerpf(0.02, -0.04, el), 0)
		var close := focus + Vector3(sin(ang), 0.2 + el * 0.16, cos(ang)) * lerpf(0.95, 1.2, el)
		eye = eye.lerp(close + tr, k)
		at = at.lerp(focus + tr * 0.4, k)
		fov = lerpf(33.0, 37.0, k)
	cam.fov = fov
	cam.look_at_from_position(eye, at)
	cam.rotate_object_local(Vector3.BACK, sin(_shake_t * 57.0) * sh * 0.9)
	var ca := room.world_env.camera_attributes as CameraAttributesPractical if room.world_env.camera_attributes else null
	if ca:
		ca.dof_blur_far_distance = pos.distance_to(look) + 0.45


func _make_ghost(id: String) -> void:
	if _ghost:
		_ghost.queue_free()
	if _ghost_mat == null:
		_ghost_mat = StandardMaterial3D.new()
		_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ghost_mat.emission_enabled = true
		_ghost_mat.no_depth_test = false
		_ghost_mat.cull_mode = BaseMaterial3D.CULL_BACK
	_ghost = Catalog.scene(id).instantiate()
	for mi in _ghost.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.material_override = _ghost_mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.visible = false
	add_child(_ghost)


## Masadan düşen (broke=false) veya kırılan (true) her eşya: moda göre sonuç
func _on_lost(broke: bool) -> void:
	if state != State.PLAYING or demo_mode or _ending:
		return
	match mode:
		"SONSUZ":
			lives -= 1
			lives_changed.emit(lives)
			if lives <= 0:
				_finish_later(true, 1.4)
		"DUELLO":
			_finish_later(true, 1.6)
		"GOREV":
			if (broke and mission.get("no_break", false)) or mission.get("no_fall", false):
				_finish_later(false, 1.2)


func _finish_later(ok: bool, t: float) -> void:
	_ending = true
	if held:
		held.visible = false
	if _ghost:
		_ghost.visible = false
	get_tree().create_timer(t).timeout.connect(func(): _finish(ok))


func _check_mission(delta: float) -> void:
	var target: float = float(mission["target"])
	var cur := 0.0
	var text := ""
	match String(mission["type"]):
		"height":
			cur = tower_height
			text = "%s  %.2f / %.2f m" % [mission["title"], cur, target]
		"corners":
			var seen := {}
			for p: Prop in props:
				if is_instance_valid(p) and p.global_position.y > -0.05 and p.linear_velocity.length() < 0.2:
					var q := p.global_position
					if absf(q.x) > 0.17 and absf(q.z) > 0.1:
						seen[Vector2i(int(signf(q.x)), int(signf(q.z)))] = true
			cur = seen.size()
			text = "%s  %d / %d köşe" % [mission["title"], cur, target]
		"fragile":
			for p: Prop in props:
				if is_instance_valid(p) and p.shatters and p.global_position.y > -0.05 and p.linear_velocity.length() < 0.2:
					cur += 1.0
			text = "%s  %d / %d eşya" % [mission["title"], cur, target]
	var ok := cur >= target - 0.0001
	if text != _goal_text:
		_goal_text = text
		goal_changed.emit(text, ok)
	# hedef 1 saniye boyunca tutmalı (sallanıp yıkılmadan)
	_goal_hold = _goal_hold + delta if ok else 0.0
	if _goal_hold >= 1.0:
		_finish(true)


func _finish(ok := true) -> void:
	if state != State.PLAYING:
		return
	state = State.RESULT
	if _ghost:
		_ghost.queue_free()
		_ghost = null
	if held:
		held.queue_free()
		held = null
	_aim_line.visible = false
	_aim_ring.visible = false
	_stress_reset()
	_end_cine()
	Engine.time_scale = 1.0
	_slow_t = 0.0
	var new_record := false
	var top_h := tower_height if mode in ["ZAMAN_YARISI", "STRES"] else peak_height
	if mode == "KIR_GEC":
		top_h = float(broken_count)
	if not demo_mode and mode != "DUELLO" and (ok or mode != "GOREV") and top_h > Save.best(_best_key()) + 0.001:
		Save.set_best(_best_key(), top_h)
		new_record = true
	if mode == "GOREV" and ok and not demo_mode:
		Save.set_mission_done(String(mission["id"]))
	var r := {"mode": mode, "height": top_h, "best": maxf(best, top_h), "placed": placed_count,
		"fallen": fallen_count, "broken": broken_count, "ok": ok, "record": new_record}
	match mode:
		"ZAMAN_YARISI":
			r["headline"] = "%.2f m" % tower_height
			r["info"] = "60 saniyede %d eşya bıraktın, %d tanesi düştü, %d tanesi kırıldı. %s" % [placed_count, fallen_count, broken_count,
				"Yeni rekor!" if new_record else "Rekor: %.2f m" % r["best"]]
		"STRES":
			r["headline"] = "%.2f m" % top_h
			r["info"] = "%d sarsıntı, cereyan ve gülleye rağmen kule %.2f m kaldı. %d eşya düştü, %d tanesi kırıldı. %s" % [_st_index, top_h,
				fallen_count, broken_count, "Yeni rekor!" if new_record else "Rekor: %.2f m" % r["best"]]
		"SONSUZ":
			r["headline"] = "%.2f m" % top_h
			r["info"] = "Canların bitti. %d eşya bıraktın, kule en fazla %.2f m oldu. %s" % [placed_count, top_h,
				"Yeni rekor!" if new_record else "Rekor: %.2f m" % r["best"]]
		"DUELLO":
			var winner := 1 - last_dropper if last_dropper >= 0 else 0
			r["headline"] = "%d. Oyuncu Kazandı!" % (winner + 1)
			r["winner"] = winner
			r["info"] = "%d. oyuncunun bıraktığı eşyadan sonra kuleden eşya düştü. Toplam %d eşya, kule en fazla %.2f m." % [last_dropper + 1, placed_count, top_h]
		"GOREV":
			r["headline"] = "BAŞARDIN!" if ok else "OLMADI!"
			r["info"] = "%s: %s %s" % [mission["title"], mission["desc"],
				("Sıradaki görev açıldı." if mission_index + 1 < MISSIONS.size() else "Tüm görevleri bitirdin!") if ok else "Tekrar dene."]
			r["mission"] = mission_index
		"KIR_GEC":
			r["headline"] = "%d kırık!" % broken_count
			r["info"] = "%d dalga, %d kırılan ve %d devrilen eşya. %s" % [smash_wave, broken_count, fallen_count,
				"Yeni rekor! Oh, rahatladın mı?" if new_record else "Rekor: %d. Oh, rahatladın mı?" % int(r["best"])]
	r["badge"] = _badge(r)
	if best_streak >= 2 and r.has("info"):
		r["info"] = String(r["info"]) + " En uzun kusursuz seri: %d." % best_streak
	if not demo_mode:
		var gain := int(top_h * 90.0) + placed_count * 2 + perfect_total * 6 if mode != "KIR_GEC" else mini(broken_count, 60)
		if new_record:
			gain += 25
		if Save.daily_add({"place": placed_count, "perfect": perfect_total, "break": broken_count if mode == "KIR_GEC" else 0,
				"height": peak_height if mode != "KIR_GEC" else 0.0, "games": 1}):
			gain += Save.DAILY_XP
			r["daily"] = true
		r["xp"] = gain
		r["unlocked"] = Save.add_xp(gain)
	game_over.emit(r)


func _badge(r: Dictionary) -> String:
	match mode:
		"DUELLO":
			return "Düello"
		"GOREV":
			return "Görev %d/%d" % [mission_index + 1, MISSIONS.size()]
		"KIR_GEC":
			return "Kasırga" if broken_count >= 60 else ("Yıkımcı" if broken_count >= 25 else "Sakin")
	var h: float = r["height"]
	if h >= 3.0: return "Denge Ustası"
	if h >= 2.2: return "Baş Dengeci"
	if h >= 1.5: return "Usta"
	if h >= 0.8: return "Kalfa"
	return "Çırak"


# ------------------------------------------------------------------ Stres modu
func _stress_reset() -> void:
	_st_next = 10.0
	_st_index = 0
	_st_event = ""
	_st_warned = false
	_shake_offset = Vector3.ZERO
	if room and room.table_body:
		room.table_body.position = _table_base
	if is_instance_valid(_ball):
		_ball.queue_free()
	if is_instance_valid(_chain):
		_chain.queue_free()
	if is_instance_valid(_wind_fx):
		_wind_fx.queue_free()
	stress_alert.emit("", false)


func _stress_tick(delta: float) -> void:
	var elapsed := 90.0 - time_left
	if _st_event == "":
		var kind: String = STRESS_EVENTS[_st_index % STRESS_EVENTS.size()]
		if not _st_warned and elapsed >= _st_next - 1.8:
			_st_warned = true
			Sfx.play_at("alarm", cam.global_position + Vector3(0, 0, -0.3), -10.0)
		if _st_warned and elapsed < _st_next:
			stress_alert.emit("%s  %d" % [STRESS_NAMES[kind], ceili(_st_next - elapsed)], true)
		if elapsed >= _st_next:
			_st_event = kind
			_st_t = 0.0
			stress_alert.emit(STRESS_NAMES[kind] + "!", true)
			_stress_begin(kind)
		return
	_st_t += delta
	var level := 1.0 + 0.35 * float(_st_index / STRESS_EVENTS.size())
	var done := false
	match _st_event:
		"SHAKE":
			var dur := 2.6
			var e := sin(PI * clampf(_st_t / dur, 0.0, 1.0))
			var a := 0.0035 * level * e
			_shake_offset = Vector3(sin(_st_t * TAU * 7.3) * a, sin(_st_t * TAU * 11.1) * a * 0.35, sin(_st_t * TAU * 5.2 + 1.0) * a * 0.7)
			room.table_body.position = _table_base + _shake_offset
			done = _st_t >= dur
		"WIND":
			var dur := 2.4
			var e := sin(PI * clampf(_st_t / dur, 0.0, 1.0))
			var v := 5.5 * level * e * (0.85 + 0.15 * sin(_st_t * 9.0))   # rüzgâr hızı m/s, hamle hamle
			var dir := Vector3(1.0, 0.0, -0.25).normalized()
			for p: Prop in props:
				if is_instance_valid(p) and p.global_position.y > -0.05:
					# sürükleme kuvveti: F = ½·ρ·Cd·A·v² (alan, rüzgâra dönük kesit); yükseldikçe rüzgâr güçlenir
					var area := maxf(p.local_aabb.size.y * maxf(p.local_aabb.size.z, p.local_aabb.size.x * 0.6), 0.001)
					var f := 0.5 * 1.2 * 1.05 * area * v * v * (0.7 + clampf(p.global_position.y, 0.0, 1.5) * 0.6)
					p.apply_central_force(dir * f)
					p.sleeping = false
			done = _st_t >= dur
		"BALL":
			if is_instance_valid(_ball):
				_chain.global_position = (_pivot + _ball.global_position) * 0.5
				var d := _ball.global_position - _pivot
				_chain.scale = Vector3(1, d.length(), 1)
				_chain.global_basis = Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1, d.length(), 1))
			done = _st_t >= 3.4
	if done:
		_stress_end()


func _stress_begin(kind: String) -> void:
	match kind:
		"SHAKE":
			_table_base = room.table_body.position
			Sfx.play_at("rumble", Vector3(0, 0.0, 0), 0.0)
		"WIND":
			Sfx.play_at("wind", Vector3(-0.6, 0.4, 0.3), 0.0)
			_wind_fx = CPUParticles3D.new()
			_wind_fx.amount = 40
			_wind_fx.lifetime = 1.0
			_wind_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			_wind_fx.emission_box_extents = Vector3(0.05, 0.4, 0.3)
			_wind_fx.direction = Vector3(1, 0.05, -0.25)
			_wind_fx.spread = 6.0
			_wind_fx.gravity = Vector3.ZERO
			_wind_fx.initial_velocity_min = 1.2
			_wind_fx.initial_velocity_max = 2.0
			var q := QuadMesh.new()
			q.size = Vector2(0.06, 0.0025)
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(1, 1, 1, 0.35)
			m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			q.material = m
			_wind_fx.mesh = q
			add_child(_wind_fx)
			_wind_fx.global_position = Vector3(-0.55, maxf(tower_height, 0.2) * 0.6 + 0.1, 0.05)
		"BALL":
			_spawn_ball()


func _spawn_ball() -> void:
	# sarkaç: menteşe kulenin üstünde, gülle kulenin üst dörtte birine çarpacak şekilde alçalır
	var L := 0.85
	var hit_y := maxf(tower_height * 0.75, 0.12)
	# kulenin en yüksek eşyasını hedef al (oyuncu kuleyi köşeye de kurmuş olabilir)
	var target := Vector3.ZERO
	var best_top := -1.0
	for p: Prop in props:
		if is_instance_valid(p) and p.global_position.y > -0.05:
			var t := _prop_top(p)
			if t > best_top:
				best_top = t
				target = p.global_position
	_pivot = Vector3(target.x, hit_y + L, target.z)
	var ang := deg_to_rad(32.0 + 4.0 * float(_st_index / STRESS_EVENTS.size()))
	var start := _pivot + Vector3(-sin(ang) * L, -cos(ang) * L, 0)
	_ball = _iron_ball(0.055, 2.2)
	add_child(_ball)
	_ball.global_position = start
	# zincir: menteşeye bağlı, uzunluğu sabit (PinJoint + mesafe korunur)
	var anchor := StaticBody3D.new()
	add_child(anchor)
	anchor.global_position = _pivot
	anchor.collision_layer = 0
	anchor.collision_mask = 0
	var joint := Generic6DOFJoint3D.new()
	add_child(joint)
	joint.global_position = _pivot
	joint.node_a = joint.get_path_to(anchor)
	joint.node_b = joint.get_path_to(_ball)
	for ax in ["x", "y", "z"]:
		joint.set("linear_limit_%s/enabled" % ax, true)
		joint.set("angular_limit_%s/enabled" % ax, false)
	_ball.tree_exiting.connect(func():
		anchor.queue_free()
		joint.queue_free())
	_chain = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.003
	cm.bottom_radius = 0.003
	cm.height = 1.0
	cm.radial_segments = 6
	_chain.mesh = cm
	var chm := StandardMaterial3D.new()
	chm.albedo_color = Color(0.3, 0.29, 0.27)
	chm.metallic = 0.9
	chm.roughness = 0.45
	_chain.material_override = chm
	add_child(_chain)
	Sfx.play_at("chain_swing", start, -2.0)


func _stress_end() -> void:
	match _st_event:
		"SHAKE":
			room.table_body.position = _table_base
			_shake_offset = Vector3.ZERO
		"WIND":
			if is_instance_valid(_wind_fx):
				_wind_fx.emitting = false
				var fx := _wind_fx
				get_tree().create_timer(1.2).timeout.connect(fx.queue_free)
		"BALL":
			if is_instance_valid(_ball):
				_ball.queue_free()
			if is_instance_valid(_chain):
				_chain.queue_free()
	_st_event = ""
	_st_warned = false
	_st_index += 1
	_st_next += 12.0
	stress_alert.emit("", false)


# ------------------------------------------------------------------ aim helpers
func _make_aim_helpers() -> void:
	_aim_line = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0009
	cm.bottom_radius = 0.0009
	cm.height = 1.0
	cm.radial_segments = 6
	_aim_line.mesh = cm
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.albedo_color = Color(0.25, 0.2, 0.17, 0.55)
	lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_aim_line.material_override = lm
	_aim_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_aim_line)
	_aim_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.012
	tm.outer_radius = 0.016
	tm.rings = 32
	tm.ring_segments = 6
	_aim_ring.mesh = tm
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.albedo_color = Color(0.15, 0.78, 0.6, 0.85)
	_aim_ring.material_override = _ring_mat
	_aim_ring.scale = Vector3(1, 0.15, 1)
	_aim_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_aim_ring)
	_aim_line.visible = false
	_aim_ring.visible = false


# ------------------------------------------------------------------ impacts & shatter
func _on_impact(p: Prop, speed: float, other: Node) -> void:
	if not is_instance_valid(p):
		return
	var omat := _surface_mat(other)
	var soft: float = Prop.HARDNESS.get(omat, 1.0)
	if p.shatters and not p.rehit:
		# kırılma: eşyanın kendi dayanımı ve çarptığı yüzeyin sertliği; ağır bir cisim üstüne düşerse daha kolay
		var need: float = Prop.BREAK_SPEED.get(p.id, 2.1) / maxf(soft, 0.05)
		if other is RigidBody3D and (other as RigidBody3D).mass > p.mass * 6.0:
			need *= 0.8
		if speed > need:
			shatter(p)
			return
	var mat := "BALL" if p.id == "BASKET_TOPU" else p.sound
	Sfx.impact(mat, speed, p.mass, p.global_position, p.get_instance_id(), omat)
	p.on_impact(speed, omat)
	_react(p, speed, omat, soft)


## Darbeye fiziksel tepki. Her şey çarpma enerjisinden (½·m·v²) ve iki malzemeden türer:
## toz/kıvılcım/kırıntı, kamera sarsıntısı, masadan komşu eşyalara geçen titreşim, telefon titreşimi.
func _react(p: Prop, speed: float, omat: String, soft: float) -> void:
	var own: float = Prop.HARDNESS.get(p.sound, 1.0)
	var hard := minf(soft, own)
	var energy := 0.5 * p.mass * speed * speed
	var k := clampf(sqrt(energy) * 0.62, 0.0, 1.0)       # 2.6 J -> 1.0
	var on_floor := p.global_position.y < -0.3
	var at := p.contact_pos if p.contact_pos != Vector3.INF and p.contact_pos.distance_to(p.global_position) < 0.6 else p.global_position
	if speed > 0.6 and k > 0.08:
		if omat == "TABLE" or omat == "FLOOR" or omat == "STONE":
			var foot := Vector3(p.global_position.x, at.y, p.global_position.z)
			Fx.dust(_fx, foot, p.half_width, k, Color(0.93, 0.87, 0.78))
		if p.sound == "PLUSH" and speed > 1.0:
			Fx.bits(_fx, at, 0.4, Color(1, 0.98, 0.95), true)
		elif p.sound in ["STONE", "BREAD"] and speed > 0.9:
			Fx.bits(_fx, at, k, Color("#a5553a") if p.id == "TUGLA" else (Color("#c98f4c") if p.sound == "BREAD" else Color("#8d8a82")))
		elif p.sound in ["METAL", "TIN"] and omat in ["METAL", "TIN", "STONE", "FLOOR"] and speed > 1.9:
			Fx.sparks(_fx, at, k)
	var shake := k * hard * (0.35 if on_floor else 0.62)
	trauma = clampf(maxf(trauma, shake), 0.0, 1.0)
	_kick = maxf(_kick, k * hard * (0.3 if on_floor else 1.0))
	if not on_floor and energy > 0.7 and not p.rehit:
		_table_ring(p, k * hard)
	# telefon titreşimi: sert malzeme kısa ve keskin, yumuşak malzeme uzun ve hafif
	if k > 0.06:
		_haptic(int(lerpf(34.0, 9.0, hard) + 26.0 * k), clampf((0.18 + 0.82 * k) * lerpf(0.45, 1.0, hard) * (0.6 if on_floor else 1.0), 0.08, 1.0))


## Ağır eşya masaya vurunca masa titrer: yakındaki hafif eşyalar minicik zıplar, bardaklar tıngırdar
func _table_ring(src: Prop, k: float) -> void:
	var rung := 0
	for q: Prop in props:
		if q == src or not is_instance_valid(q) or q.lost or q.freeze or q.age < 0.5 or q.mass > 0.7:
			continue
		var d := q.global_position.distance_to(src.global_position)
		var a := k * clampf(1.0 - d / 0.6, 0.0, 1.0)
		if a < 0.12:
			continue
		q.sleeping = false
		q.linear_velocity += Vector3(0, a * 0.09, 0)
		if rung < 2 and q.sound in ["GLASS", "CERAMIC"]:
			rung += 1
			Sfx.play_var("glass_tink", q.global_position, lerpf(-24.0, -12.0, a), 1.1)


func _surface_mat(other: Node) -> String:
	if other == room.table_body:
		return "TABLE"
	if other == room.floor_body:
		return "FLOOR"
	if other is Prop:
		return (other as Prop).sound
	if other and other.has_meta("mat"):
		return String(other.get_meta("mat"))
	return "WOOD"


func shatter(p: Prop) -> void:
	var pos := p.global_position
	var vel := p.linear_velocity
	var id := p.id
	props.erase(p)
	p.queue_free()
	Shards.spawn(_fx, id, pos, vel, _rng)
	Sfx.shatter(id, pos)
	shattered.emit(id, pos)
	broken_count += 1
	Fx.dust(_fx, pos, p.half_width, 0.7, Color(1, 1, 1))
	trauma = clampf(trauma + 0.34, 0.0, 0.85)
	_kick = maxf(_kick, 0.5)
	_shatter_haptic()
	if mode == "KIR_GEC":
		_chain_n = _chain_n + 1 if _chain_t > 0.0 else 1
		_chain_t = 0.9
		smash_changed.emit(broken_count, fallen_count, smash_wave)
		if _chain_n >= 3:
			Sfx.cheer()
			toast.emit("ZİNCİR ×%d" % _chain_n, "", mini(_chain_n - 3, 3))
			if _chain_n == 4:
				_start_cine(pos, "MUHTEŞEM!")
			Sfx.play_at("perfect_%d" % mini(_chain_n - 3, 7), cam.global_position + Vector3(0, -0.2, -0.4), -9.0)
	if streak > 0:
		streak = 0
	# masadan düşüp yerde kırılan eşya zaten "düştü" sayıldı: ikinci kez can götürmez
	if not p.lost:
		_on_lost(true)


# ------------------------------------------------------------------ demo/tower helpers (screenshots, menu)
func place_static(id: String, pos: Vector3, rot_deg := Vector3.ZERO) -> Prop:
	var p := Prop.create(id)
	add_child(p)
	p.global_position = pos
	p.rotation_degrees = rot_deg
	_hook(p)
	props.append(p)
	return p


func _hook(p: Prop) -> void:
	p.impact.connect(_on_impact)
	p.lid_detached.connect(func(lid: Prop):
		lid.impact.connect(_on_impact)
		extras.append(lid)
		_haptic(18, 0.4))


## Kusursuz yerleştirme: başka bir eşyanın tam ortasına bırakıldı ve 1 sn sonra hâlâ yerinde, sakin.
## Seri ödül verir (Zaman/Stres: +süre, Sonsuz: her 4 seride +1 can).
func _judge_drop(p: Prop, sy: float, q: int) -> void:
	var on_prop := sy > 0.012
	var at := Vector2(aim.x, aim.y)
	var wr: WeakRef = weakref(p)
	get_tree().create_timer(1.0).timeout.connect(func():
		var pr: Prop = wr.get_ref() as Prop
		if pr == null or state != State.PLAYING or _ending or demo_mode:
			return
		var still := Vector2(pr.global_position.x, pr.global_position.z).distance_to(at) < 0.02 \
			and pr.angular_velocity.length() < 0.6 and not pr.lost and pr.global_position.y > -0.05
		if OS.is_debug_build() and OS.get_cmdline_user_args().has("--dbg=1"):
			print("JUDGE ", pr.id, " on_prop=", on_prop, " q=", q, " still=", still, " d=", Vector2(pr.global_position.x, pr.global_position.z).distance_to(at), " w=", pr.angular_velocity.length())
		if on_prop and q == Support.CENTER_SOLID and still:
			streak += 1
			perfect_total += 1
			Sfx.cheer()
			best_streak = maxi(best_streak, streak)
			var bonus := ""
			match mode:
				"ZAMAN_YARISI", "STRES":
					var add := 1.0 + 0.5 * minf(streak - 1, 4)
					time_left += add
					bonus = "+%.1f sn" % add
				"SONSUZ":
					if streak % 4 == 0 and lives < 3:
						lives += 1
						lives_changed.emit(lives)
						bonus = "+1 can"
				"GOREV":
					if mission.has("time"):
						time_left += 1.0
						bonus = "+1 sn"
			Sfx.play_at("perfect_%d" % mini(streak - 1, 7), cam.global_position + Vector3(0, -0.2, -0.4), -6.0)
			_haptic(14, 0.35)
			perfect.emit(streak, bonus)
		elif not still or q == Support.EDGE_DANGER:
			streak = 0)


## Zayıf titreşim güçlünün üstüne yazamaz; güçlü olan her zaman hissedilir
func _haptic(ms: int, amp: float) -> void:
	if demo_mode or state == State.MENU:
		return
	var now := Time.get_ticks_msec()
	if now - _haptic_t < 70 and amp <= _haptic_amp + 0.1:
		return
	_haptic_t = now
	_haptic_amp = amp
	if OS.has_feature("mobile") or OS.has_feature("web"):
		Input.vibrate_handheld(ms, amp)


## Kırılma: tek uzun titreşim yerine "çat - tın tın" gibi üç parça
func _shatter_haptic() -> void:
	_haptic(38, 1.0)
	for t in [0.075, 0.13]:
		get_tree().create_timer(t).timeout.connect(func():
			_haptic_amp = 0.0
			_haptic(9, 0.45))


# ------------------------------------------------------------------ Kır Geç (stres atma)
func _smash_next() -> void:
	smash_wave += 1
	_end_cine()
	_smash_done = false
	_smash_home.clear()
	for p in props:
		if is_instance_valid(p):
			p.queue_free()
	props.clear()
	for e in extras:
		if is_instance_valid(e):
			e.queue_free()
	extras.clear()
	var floors := mini(2 + smash_wave / 2, 4)
	var y := 0.001
	for f in floors:
		var leg: String = SMASH_LEGS[_rng.randi() % SMASH_LEGS.size()]
		var first: Prop = null
		for x in ([-0.105, 0.105] if f > 0 or smash_wave < 3 else [-0.105, 0.0, 0.105]):
			for z in [-0.07, 0.07]:
				first = place_static(leg, Vector3(x, y, z), Vector3(0, _rng.randf_range(0, 360) if leg != "KUMBARA" else 0.0, 0))
		y += first.top_extent + 0.001
		var board := place_static("KLASOR", Vector3(0, y, 0), Vector3(0, 0, 0))
		y += board.top_extent + 0.001
	place_static(SMASH_TOPS[_rng.randi() % SMASH_TOPS.size()], Vector3(0, y, 0))
	for x in [-0.25, 0.25]:
		place_static(SMASH_LEGS[_rng.randi() % SMASH_LEGS.size()], Vector3(x, 0.001, _rng.randf_range(-0.05, 0.12)))
	for p in props:
		_smash_home[p] = p.global_position
	smash_changed.emit(broken_count, fallen_count, smash_wave)
	if smash_wave > 1:
		toast.emit("DALGA %d" % smash_wave, "", 1)


func _smash_tick(delta: float) -> void:
	_chain_t -= delta
	if _chain_t <= 0.0:
		_chain_n = 0
	if _smash_done:
		return
	var standing := 0
	for p in _smash_home:
		if is_instance_valid(p) and not p.lost and p.global_position.distance_to(_smash_home[p]) < 0.06:
			standing += 1
	if standing <= int(_smash_home.size() * 0.2):
		_smash_done = true
		_slow_t = 0.6
		get_tree().create_timer(2.0).timeout.connect(func():
			if state == State.PLAYING and mode == "KIR_GEC" and not _ending:
				_smash_next())


## Dokunulan noktaya gülle fırlatır; yerçekimini hesaba katarak tam oraya nişan alır
func throw_at(screen: Vector2) -> void:
	if state != State.PLAYING or mode != "KIR_GEC" or _throw_cd > 0.0 or _cine_t > 0.0 or _cine_blend > 0.05:
		return
	_throw_cd = 0.16
	var from := cam.project_ray_origin(screen)
	var dir := cam.project_ray_normal(screen)
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 6.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var target: Vector3 = hit["position"] if hit else from + dir * (from.z / maxf(-dir.z, 0.1))
	# gülle sırayla sağdan ve soldan, geniş bir yayla gelir
	_throw_side = -_throw_side
	var start := cam.global_position + cam.global_basis * Vector3(_throw_side * 0.2, -0.2, -0.3)
	var t := start.distance_to(target) / 6.5
	var v := (target - start) / t + Vector3(0, 4.9 * t, 0)
	var b := _iron_ball(0.036, 1.5)
	_fx.add_child(b)
	b.global_position = start
	b.linear_velocity = v
	b.angular_velocity = Vector3(-18, 0, 0)
	get_tree().create_timer(4.0).timeout.connect(b.queue_free)
	Sfx.play_var("whoosh", start, -6.0)
	_haptic(10, 0.3)
	# en iyi vuruş: kulenin yükünü taşıyan bir eşyaya nişan alındıysa sinematik çekim
	if hit and hit["collider"] is Prop and _smash_home.has(hit["collider"]):
		var above := 0
		var standing := 0
		for p in _smash_home:
			if is_instance_valid(p) and not p.lost and p.global_position.distance_to(_smash_home[p]) < 0.06:
				standing += 1
				if p.global_position.y > target.y + 0.02:
					above += 1
		if above >= 4 and above >= int(standing * 0.4):
			_start_cine(target, "SÜPER VURUŞ!")


func _iron_ball(radius: float, m: float) -> RigidBody3D:
	var b := RigidBody3D.new()
	b.mass = m
	b.set_meta("mat", "METAL")
	b.set_meta("v0", Vector3.ZERO)
	b.add_to_group("gulle")
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.2
	pm.friction = 0.4
	b.physics_material_override = pm
	b.contact_monitor = true
	b.max_contacts_reported = 4
	b.continuous_cd = true
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = radius
	cs.shape = sp
	b.add_child(cs)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.22, 0.24)
	mat.metallic = 1.0
	mat.roughness = 0.32
	mi.material_override = mat
	b.add_child(mi)
	b.body_entered.connect(_ball_hit.bind(b))
	return b


func _ball_hit(o: Node, b: RigidBody3D) -> void:
	var v0: Vector3 = b.get_meta("v0")
	var v := v0.length()
	if v > 0.4:
		Sfx.impact("METAL", v * 0.7, b.mass, b.global_position, b.get_instance_id(), _surface_mat(o))
		trauma = clampf(maxf(trauma, v * 0.07), 0.0, 0.7)
	if o is Prop:
		var rel := (v0 - (o as Prop)._last_vel).length()
		if rel > 0.3:
			_on_impact(o as Prop, rel, b)
