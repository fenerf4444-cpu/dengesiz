class_name Shot
## Otomatik ekran görüntüsü senaryoları (gerçek fizik simülasyonu + gerçek renderer).
## Kule kurulurken çizim kapatılır, fizik sabit 60 fps adımla ilerler; sonra kare alınır.

static var main: Node


static func run(m: Node, args: Dictionary) -> void:
	main = m
	var scenario: String = args.get("shot", "gameplay")
	var out: String = args.get("out", "user://shot.png")
	var game: Game = m.game
	var hud: Hud = m.hud
	await m.get_tree().process_frame
	match scenario:
		"menu":
			await _menu(game, hud)
		"gameplay":
			await _gameplay(game, hud)
		"shatter":
			await _shatter(game, hud)
		"result":
			await _result(game, hud)
		"tall":
			await _tall(game, hud)
		"movie":
			await _movie(game, hud)
			m.get_tree().quit()
			return
		"realmovie":
			await _realmovie(game, hud)
			m.get_tree().quit()
			return
		"funcs":
			await _funcs(game, hud)
			m.get_tree().quit()
			return
		"modetest":
			await _modetest(game, hud)
			m.get_tree().quit()
			return
		"lidtest":
			await PhysLab.lidtest(game)
			m.get_tree().quit()
			return
		"realtest":
			await PhysLab.realism(game)
			m.get_tree().quit()
			return
		"smashtest":
			await _smashtest(m, game, hud)
			m.get_tree().quit()
			return
		"sinema":
			_render(false)
			hud.show_play()
			game.start("KIR_GEC")
			hud.setup_mode("KIR_GEC", {})
			await _wait(game, 1.5)
			var leg: Prop = null
			for p in game._smash_home:
				if leg == null or p.global_position.y < leg.global_position.y or (p.global_position.y < leg.global_position.y + 0.02 and p.global_position.z > leg.global_position.z):
					leg = p
			game.throw_at(game.cam.unproject_position(leg.global_position + Vector3(0, leg.top_extent * 0.5, 0)))
			print("SINEMA ", game.is_cinematic())
			await _wait(game, float(args.get("t", "0.3")))
			_render(true)
			await _warm(game, 3)
			print("SINEMA_DURUM olcek=", Engine.time_scale, " tik=", Engine.physics_ticks_per_second, " blend=", game._cine_blend, " kirik=", game.broken_count)
		"smash":
			_render(false)
			hud.show_play()
			game.start("KIR_GEC")
			game.smash_wave = 2
			game._smash_next()
			hud.setup_mode("KIR_GEC", {})
			await _wait(game, 1.2)
			for q in [Vector2(270, 440), Vector2(300, 600), Vector2(240, 740), Vector2(330, 850), Vector2(160, 850)]:
				game.throw_at(q * hud.get_viewport().get_visible_rect().size / Vector2(540, 1170))
				await _wait(game, 0.24)
			await _wait(game, 0.1)
		"caydanlik":
			var k := game.place_static("CAYDANLIK", Vector3(0, 0.002, 0), Vector3.ZERO)
			if args.has("nosteam"):
				k._steam.visible = false
			hud.visible = false
			await _wait(game, 2.0)
			if args.has("dump"):
				var mm: RID = k._steam.get_base()
				for i in 26:
					print("P ", RenderingServer.multimesh_instance_get_color(mm, i), " ", RenderingServer.multimesh_instance_get_transform(mm, i))
		"darbe":
			# ağır eşya 35 cm'den masaya: toz + sarsıntı anı
			game.place_static("CAY_BARDAGI", Vector3(-0.2, 0.002, 0.08), Vector3.ZERO)
			hud.visible = false
			await _wait(game, 1.0)
			game.place_static("TUGLA", Vector3(0.05, 0.35, 0.05), Vector3(0, 20, 0))
			await _wait(game, float(args.get("t", "0.6")))
			_render(true)
			await _warm(game, 3)
		"yeni":
			var spots := {"SEMAVER": Vector3(-0.2, 0, -0.12), "TUGLA": Vector3(0.2, 0, -0.13), "SAKSI": Vector3(0.2, 0.06, -0.13), "KARPUZ": Vector3(0.0, 0, -0.1),
				"EKMEK": Vector3(0.18, 0, 0.0), "GAZOZ_SISESI": Vector3(-0.07, 0, -0.02), "KONSERVE": Vector3(-0.17, 0, 0.02), "KUMBARA": Vector3(0.02, 0, 0.05),
				"MATRUSKA": Vector3(-0.25, 0, 0.1), "YUMURTA": Vector3(-0.1, 0, 0.12), "ZEKA_KUPU": Vector3(0.12, 0, 0.12), "RESEPSIYON_ZILI": Vector3(0.24, 0, 0.13)}
			for id in spots:
				game.place_static(id, spots[id] + Vector3(0, 0.002, 0), Vector3(0, -18 if id != "ZEKA_KUPU" else 25, 0))
			hud.visible = false
			await _wait(game, 1.0)
		"oda":
			game.set_place(String(args.get("env", "OFIS")), String(args.get("table", "MERMER_TEZGAH")))
			await _gameplay(game, hud)
		"jittertest":
			await PhysLab.run(game, String(args.get("ids", "")))
			m.get_tree().quit()
			return
		"stresstest":
			await _stresstest(game, hud)
			m.get_tree().quit()
			return
		"icons":
			# SIRADAKİ kartı için tüm eşyaların simgelerini üret (Forward+ ile çalıştır)
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/ui/icons"))
			hud.show_play()
			hud.next_view.size = Vector2i(256, 232)
			await _wait(game, 0.3)
			var part := int(args.get("from", "0")) + int(args.get("part", "0"))      # --part=0/1: işi iki sürece böl
			for n in range(part, Catalog.ids().size(), 2 if args.has("part") else 1):
				var id: String = Catalog.ids()[n]
				if args.has("ids") and not id in String(args["ids"]).split(","):
					continue
				hud.set_next(id, true)
				if args.has("opaque"):       # cam: arkasını kıran shader saydam zeminde siyah çıkar
					hud.next_view.transparent_bg = false
					for c in hud.next_view.find_children("*", "WorldEnvironment", true, false):
						c.environment.background_mode = Environment.BG_COLOR
						c.environment.background_color = Color(1.0, 0.985, 0.95)
				for k in 4:
					await RenderingServer.frame_post_draw
				var img := hud.next_view.get_texture().get_image()
				img.save_png(ProjectSettings.globalize_path("res://assets/ui/icons/%s.png" % id.to_lower()))
			print("ICONS ", Catalog.ids().size())
			m.get_tree().quit()
			return
		"physt":
			await _physt(game, hud)
			m.get_tree().quit()
			return
		"plush":
			await _plush(game, hud)
		"stress":
			await _gameplay(game, hud)
			hud.setup_mode("STRES", {})
			hud.set_time(53)
			_render(false)
			game.mode = "STRES"
			game._measure()
			game._spawn_ball()
			game._st_event = "BALL"
			for i in 25:
				await game.get_tree().physics_frame
				game._stress_tick(0.0)
			game.held.visible = false
			game._ghost.visible = false
			hud.set_alert("YIKIM GÜLLESİ!", true)
			_render(true)
			await _warm(game, 8)
		"missions":
			await _menu(game, hud)
			Save.set_mission_done("ilk_adim")
			Save.set_mission_done("pelus_kulesi")
			hud._select_mode("GOREV")
			await _warm(game, 10)
		"duel":
			await _gameplay(game, hud)
			hud.setup_mode("DUELLO", {})
			hud.set_turn(1)
			hud.set_time(7)
			await _warm(game, 6)
		"endless":
			await _gameplay(game, hud)
			hud.setup_mode("SONSUZ", {})
			hud.set_lives(2)
			await _warm(game, 6)
		"mresult":
			await _result(game, hud)
			hud.show_result({"mode": "GOREV", "height": 0.62, "ok": true, "mission": 2, "headline": "BAŞARDIN!", "badge": "Görev 3/7",
				"info": "Dört Köşe: Masanın dört köşesine de birer eşya yerleştir. Sıradaki görev açıldı."}, hud.result_photo.texture)
			await _warm(game, 6)
		"lineup":
			await _lineup(game, hud)
	await _capture(m, out)
	m.get_tree().quit()


static func _render(on: bool) -> void:
	RenderingServer.render_loop_enabled = on


static func _settle(game: Game, max_time := 2.5) -> void:
	var t := 0.0
	while t < max_time:
		await game.get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		var moving := false
		for p in game.props:
			if is_instance_valid(p) and (p.linear_velocity.length() > 0.02 or p.angular_velocity.length() > 0.05):
				moving = true
				break
		if not moving and t > 0.3:
			return


static func drop_on_tower(game: Game, id: String, x := 0.0, z := 0.0, rot := Vector3.ZERO, gap := 0.03) -> Prop:
	var top := game.surface_y_at(x, z, 0.06)
	var p := game.place_static(id, Vector3(x, top + gap, z), rot)
	await _settle(game)
	return p


static func _build_tower(game: Game) -> void:
	await drop_on_tower(game, "KLASOR", 0.0, 0.0, Vector3(0, 4, 0))
	await drop_on_tower(game, "KITAP", 0.01, 0.0, Vector3(0, -8, 0))
	await drop_on_tower(game, "ZEYTIN_TENEKESI", -0.005, 0.0, Vector3(0, 6, 0))
	await drop_on_tower(game, "NOSTALJIK_RADYO", 0.004, -0.005, Vector3(0, -4, 0))
	await drop_on_tower(game, "TAHTA_KAMYON", -0.015, 0.0, Vector3(0, 10, 0))
	await drop_on_tower(game, "KITAP", 0.02, 0.0, Vector3(0, 14, 0))
	await drop_on_tower(game, "CELIK_TENCERE", 0.01, 0.0, Vector3(0, -10, 0))
	# masadaki dağınıklık
	game.place_static("CAY_TABAGI", Vector3(0.215, 0.005, 0.11))
	game.place_static("CAY_BARDAGI", Vector3(0.215, 0.02, 0.11))
	game.place_static("CAM_KAVANOZ", Vector3(-0.225, 0.005, 0.08))
	game.place_static("HARF_KUPU", Vector3(0.2, 0.005, -0.1), Vector3(0, 20, 0))
	game.place_static("CEZVE", Vector3(-0.2, 0.005, -0.12), Vector3(0, 150, 0))
	await _settle(game, 2.0)


static func _hud_play(game: Game, hud: Hud, t: float, next: String, held: String) -> void:
	hud.show_play()
	game.state = Game.State.PLAYING
	game.demo_mode = true
	game.time_left = t
	hud.set_time(t)
	game.next_id = next
	game._spawn_held(held)
	game.next_id = next
	hud.set_next(next)
	game.aim = Vector2(0.012, 0.0)
	game._measure()
	hud.set_height(game.tower_height, maxf(game.best, game.tower_height))


static func _gameplay(game: Game, hud: Hud) -> void:
	_render(false)
	game.demo_mode = true
	game.clear_props()
	await _build_tower(game)
	await _hud_play(game, hud, 34, "OYUNCAK_ORDEK", "CAYDANLIK")
	_render(true)
	await _warm(game, 40)


static func _tall(game: Game, hud: Hud) -> void:
	_render(false)
	game.demo_mode = true
	game.clear_props()
	await _build_tower(game)
	await drop_on_tower(game, "TAVLA_ZARI", 0.02, 0.0)
	await drop_on_tower(game, "OYUNCAK_ORDEK", 0.0, 0.0, Vector3(0, 30, 0))
	await _hud_play(game, hud, 9, "BASKET_TOPU", "SEKERLIK")
	_render(true)
	await _warm(game, 40)


static func _shatter(game: Game, hud: Hud) -> void:
	_render(false)
	game.demo_mode = true
	game.clear_props()
	await _build_tower(game)
	await _hud_play(game, hud, 21, "KUPA_BARDAK", "OYUNCAK_ORDEK")
	game.held.visible = false
	# tepeden bir çay bardağı düşer ve masada kırılır
	var g := game.place_static("CAY_BARDAGI", Vector3(-0.1, 0.62, 0.17), Vector3(25, 0, 40))
	g.linear_velocity = Vector3(0, -1.2, 0)
	_render(true)
	await _warm(game, 6)
	var t := 0.0
	while t < 2.0 and is_instance_valid(g) and g.is_inside_tree():
		await game.get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
	for i in 16:
		await game.get_tree().physics_frame
	await game.get_tree().process_frame


static func _modetest(game: Game, hud: Hud) -> void:
	var results: Array = []
	game.game_over.connect(func(r): results.append(r))
	game.demo_mode = false
	# --- SONSUZ: eşyaları masanın kenarından aşağı bırak -> 3 can gider
	main._on_play("SONSUZ")
	for i in 12:
		if game.state != Game.State.PLAYING:
			break
		await _wait(game, 0.7)
		if game.held:
			game.set_aim(Vector2(0.33, 0.245))
			game.held.global_position.x = 0.45
			game.drop()
			print("  sonsuz drop ", i, " lives=", game.lives, " fallen=", game.fallen_count, " broken=", game.broken_count)
	await _wait(game, 2.5)
	print("SONSUZ -> ", results.back() if results.size() else "YOK")
	# --- DUELLO: iki güvenli bırakma, sonra kenardan düşür
	main._on_play("DUELLO")
	for i in 3:
		await _wait(game, 1.5)
		print("  duello sira=", game.duel_player, " held=", game.held != null)
		if game.held:
			game.held.queue_free()
			game.held = null
			game._spawn_held(["KITAP", "KLASOR", "HARF_KUPU"][i])
			if i < 2:
				game.set_aim(Vector2(-0.2 + i * 0.25, 0.0))
				game.drop()
			else:
				game.set_aim(Vector2(0.33, 0.245))
				game.drop()
				game.props.back().global_position.x = 0.5
	await _wait(game, 4.0)
	print("DUELLO -> ", results.back())
	# --- GOREV 3 (dört köşe)
	main._on_play("GOREV", 2)
	var corners := [Vector2(-0.24, -0.17), Vector2(0.24, -0.17), Vector2(-0.24, 0.17), Vector2(0.24, 0.17)]
	for c in corners:
		await _wait(game, 0.8)
		if game.held:
			game.set_aim(c)
			game.drop()
	await _wait(game, 4.0)
	print("GOREV -> ", results.back(), " done=", Save.mission_done("dort_kose"))
	# --- GOREV 4 hiç düşürme: düşür -> başarısız
	main._on_play("GOREV", 3)
	await _wait(game, 0.8)
	game.set_aim(Vector2(0.33, 0.0))
	game.drop()
	game.props.back().global_position.x = 0.5
	await _wait(game, 3.5)
	print("GOREV4 -> ", results.back())


static func _stresstest(game: Game, hud: Hud) -> void:
	var results: Array = []
	game.game_over.connect(func(r): results.append(r))
	game.demo_mode = false
	main._on_play("STRES")
	game.auto_spawn_disabled = true
	game.held.queue_free()
	game.held = null
	for id in ["KLASOR", "KITAP", "ZEYTIN_TENEKESI", "KITAP", "PELUS_AYICIK"]:
		await drop_on_tower(game, id, 0.0, 0.0)
	game._measure()
	print("tower ", game.tower_height)
	var last := ""
	while game.state == Game.State.PLAYING:
		await game.get_tree().physics_frame
		if game._st_event != last:
			last = game._st_event
			print("t=%.1f event=%s h=%.3f props=%d fallen=%d table=%s" % [90.0 - game.time_left, last, game.tower_height, game.props.size(), game.fallen_count, game.room.table_body.position])
		if last == "BALL" and is_instance_valid(game._ball) and game.get_tree().get_frame() % 20 == 0:
			print("   ball ", game._ball.global_position, " pivot-dist ", game._ball.global_position.distance_to(game._pivot))
	print("STRES -> ", results.back())


static func _physt(game: Game, hud: Hud) -> void:
	game.clear_props()
	var id: String = main.shot_args.get("id", "NOSTALJIK_RADYO")
	var r := game.place_static(id, Vector3(0.14, 0.3, -0.14), Vector3(0, -8, 0))
	r.linear_velocity = Vector3(0, -1.2, 0)
	for k in 30:
		await game.get_tree().physics_frame
		await game.get_tree().physics_frame
		await game.get_tree().physics_frame
		await game.get_tree().physics_frame
		print("t ", k, " ", r.global_position, " ", r.global_rotation_degrees, " v ", r.linear_velocity)


## Peluşlar + köşelere yerleşim + yan yatırılmış (Tetris) kitap ve iniş hayaleti
static func _plush(game: Game, hud: Hud) -> void:
	_render(false)
	game.demo_mode = true
	game.clear_props()
	await drop_on_tower(game, "KLASOR", 0.0, 0.0, Vector3(0, 4, 0))
	await drop_on_tower(game, "KITAP", 0.01, 0.0, Vector3(0, -8, 0))
	await drop_on_tower(game, "ZEYTIN_TENEKESI", -0.005, 0.0, Vector3(0, 6, 0))
	await drop_on_tower(game, "PELUS_KAPLUMBAGA", 0.0, 0.0, Vector3(0, -15, 0))
	await drop_on_tower(game, "PELUS_AYICIK", 0.0, 0.005, Vector3(0, 10, 0))
	# sol arka köşede peluş kulesi
	await drop_on_tower(game, "PELUS_SIMIT", -0.225, -0.13)
	await drop_on_tower(game, "PELUS_LOKUM", -0.225, -0.13, Vector3(0, 20, 0))
	await drop_on_tower(game, "PELUS_MANTAR", -0.225, -0.13)
	game.place_static("PELUS_VAN_KEDISI", Vector3(0.2, 0.005, 0.12), Vector3(0, -25, 0))
	game.place_static("PELUS_PENGUEN", Vector3(0.07, 0.005, 0.16), Vector3(0, -10, 0))
	game.place_static("PELUS_AHTAPOT", Vector3(-0.2, 0.005, 0.12), Vector3(0, 20, 0))
	game.place_static("PELUS_DINOZOR", Vector3(-0.06, 0.005, 0.175), Vector3(0, 75, 0))
	await _settle(game, 2.0)
	await _hud_play(game, hud, 41, "PELUS_KELOGLAN", "KITAP")
	game.rotate_axis("X")
	game.set_aim(Vector2(0.235, -0.1))
	for i in 30:
		await game.get_tree().physics_frame
	_render(true)
	await _warm(game, 40)


## 13 peluş bebek yan yana, yakın çekim
static func _lineup(game: Game, hud: Hud) -> void:
	_render(false)
	game.demo_mode = true
	game.clear_props()
	hud.menu.visible = false
	hud.play_hud.visible = false
	var rows := [["PELUS_TAVSAN", "PELUS_KELOGLAN", "PELUS_VAN_KEDISI", "PELUS_PENGUEN"],
		["PELUS_DINOZOR", "PELUS_KUZU", "PELUS_MANTAR"],
		["PELUS_LOKUM", "PELUS_AHTAPOT", "PELUS_AYICIK", "PELUS_SIMIT", "PELUS_KAPLUMBAGA", "PELUS_YUNUS"]]
	var zs := [-0.16, -0.045, 0.085]
	for r in rows.size():
		var row: Array = rows[r]
		var sp: float = {4: 0.105, 3: 0.105, 6: 0.092}[row.size()]
		for i in row.size():
			var x: float = (i - (row.size() - 1) * 0.5) * sp
			var extra := {"PELUS_DINOZOR": 50.0, "PELUS_YUNUS": 60.0}.get(row[i], 0.0) as float
			game.place_static(row[i], Vector3(x, 0.006, zs[r]), Vector3(0, -x * 80.0 + extra, 0))
	await _settle(game, 2.0)
	game.set_process(false)
	game.cam.fov = 36
	game.cam.look_at_from_position(Vector3(0.0, 0.6, 0.62), Vector3(0, 0.04, -0.03))
	var ca := game.room.world_env.camera_attributes as CameraAttributesPractical
	if ca:
		ca.dof_blur_far_distance = 1.15
	_render(true)
	await _warm(game, 40)


## Nesne işlevleri videosu: topaç döner, kamyon yuvarlanır, saat çalar, radyo çalar, çay dökülür, peluş ezilir;
## sonra Tetris döndürme ve masa köşelerine nişan.
static func _funcs(game: Game, hud: Hud) -> void:
	game.clear_props()
	game.cam_offset_y = 0.0
	Sfx.set_room("MUTFAK")
	Sfx.music(true)
	game.demo_mode = true
	await _hud_play(game, hud, 52, "PELUS_AYICIK", "PELUS_TAVSAN")
	game.held.visible = false
	game._ghost.visible = false
	game.place_static("CAYDANLIK", Vector3(-0.22, 0.005, -0.13), Vector3(0, 0, 0))
	await _wait(game, 0.5)
	# 1) radyo sert düşer -> cızırtılı hoparlöründen müzik çalmaya başlar
	var rad := game.place_static("NOSTALJIK_RADYO", Vector3(0.12, 0.3, -0.15), Vector3(0, -6, 0))
	rad.linear_velocity = Vector3(0, -1.2, 0)
	await _wait(game, 1.6)
	# 2) topaç dik bırakılır -> jiroskopik olarak döner
	var top := game.place_static("TOPAC", Vector3(-0.17, 0.03, 0.11))
	top.on_released()
	await _wait(game, 1.4)
	# 3) tahta kamyon itilir -> tekerlekleri dönerek yuvarlanır
	var tr := game.place_static("TAHTA_KAMYON", Vector3(0.27, 0.01, 0.07), Vector3(0, 0, 0))
	await _wait(game, 0.3)
	tr.linear_velocity = Vector3(-0.45, 0, 0)
	await _wait(game, 1.5)
	# 4) masa saati radyonun üstüne düşer -> çanları bir kez tınlar (yerinden yürümez)
	var clk := game.place_static("MASA_SAATI", Vector3(0.1, 0.42, -0.15), Vector3(0, -15, 0))
	clk.linear_velocity = Vector3(0, -0.7, 0)
	await _wait(game, 2.0)
	# 5) çay bardağı devrilir -> çay dökülür
	var g := game.place_static("CAY_BARDAGI", Vector3(-0.04, 0.05, 0.15), Vector3(72, 0, 0))
	g.linear_velocity = Vector3(0.0, -0.2, 0.05)
	await _wait(game, 1.5)
	# 6) peluş ayıcık yukarıdan düşer -> ezilip geri şişer
	var b := game.place_static("PELUS_AYICIK", Vector3(-0.07, 0.6, -0.06), Vector3(0, 10, 0))
	b.linear_velocity = Vector3(0, -1.5, 0)
	await _wait(game, 1.5)
	# 7) Tetris döndürme + köşelere nişan
	game.held.visible = true
	game.set_aim(Vector2(0.2, 0.12))
	for ax in ["Y", "X", "Z", "X"]:
		await _wait(game, 0.55)
		game.rotate_axis(ax)
	await _wait(game, 0.4)
	for c in [Vector2(-0.26, 0.15), Vector2(-0.26, -0.16), Vector2(0.12, -0.15)]:
		await _aim_to(game, c, 0.6)
		await _wait(game, 0.15)
	game.drop()
	await _wait(game, 1.6)
	if main.shot_args.has("dbg"):
		for p: Prop in game.props:
			print("END ", p.id, " ", p.global_position, " up=", p.global_basis.y.y)


## Gerçekçilik videosu: cam yerde kırılır, kapak düşüp döne döne oturur, bilye yuvarlanır, kusursuz seri
static func _realmovie(game: Game, hud: Hud) -> void:
	game.perfect.connect(func(n: int, b: String): print("EV perfect ", n, " ", b))
	game.shattered.connect(func(id: String, pos: Vector3): print("EV shatter ", id, " y=", pos.y))
	game.clear_props()
	game.cam_offset_y = 0.0
	Sfx.set_room("MUTFAK")
	Sfx.music(true)
	await _hud_play(game, hud, 47, "KUPA_BARDAK", "KITAP")
	game.held.visible = false
	game._ghost.visible = false
	game.place_static("KLASOR", Vector3(-0.02, 0.005, -0.04), Vector3(0, 4, 0))
	game.place_static("SPREY_BOYA", Vector3(0.24, 0.005, -0.15))
	game.place_static("KALEMLIK", Vector3(-0.25, 0.005, -0.15))
	await _wait(game, 0.8)
	# 1) tencere masaya düşer -> kapak tıngırdar
	var pot := game.place_static("CELIK_TENCERE", Vector3(0.08, 0.12, 0.02), Vector3(0, 20, 0))
	pot.linear_velocity = Vector3(0, -0.8, 0)
	await _wait(game, 1.2)
	# devrilir -> kapak ağız yönünde kayar, kenarı üstünde döne döne oturur
	pot.global_transform = Transform3D(Basis.from_euler(Vector3(0, 0, deg_to_rad(68))), pot.global_position + Vector3(0, 0.07, 0))
	pot.linear_velocity = Vector3.ZERO
	pot.angular_velocity = Vector3(0, 0, 1.5)
	await _wait(game, 2.6)
	print("EV kapak_dustu=", not pot.lid_on if is_instance_valid(pot) else "tencere_dustu", " extras=", game.extras.size(),
		" tencere=", pot.global_position if is_instance_valid(pot) else Vector3.ZERO, " kapak=", game.extras[0].global_position if game.extras.size() > 0 else Vector3.ZERO)
	# 2) sprey ve kalemlik sarsılır -> iç tıkırtılar
	var cube := game.place_static("HARF_KUPU", Vector3(0.24, 0.32, -0.15))
	cube.linear_velocity = Vector3(0, -1.0, 0)
	var cube2 := game.place_static("TAVLA_ZARI", Vector3(-0.25, 0.3, -0.15))
	cube2.linear_velocity = Vector3(0, -1.0, 0)
	await _wait(game, 1.2)
	# 3) cam bilye masada yuvarlanır (yuvarlanma sesi)
	var ball := game.place_static("KUCUK_TOP", Vector3(-0.3, 0.012, 0.16))
	await _wait(game, 0.2)
	ball.linear_velocity = Vector3(0.55, 0, 0)
	ball.angular_velocity = Vector3(0, 0, -0.55 / 0.012)
	await _wait(game, 1.4)
	# 4) çay bardağı masanın ön kenarından düşer -> kamera aşağı bakar -> zeminde kırılır
	var g := game.place_static("CAY_BARDAGI", Vector3(0.05, 0.005, 0.2))
	await _wait(game, 0.4)
	g.linear_velocity = Vector3(0.0, 0.0, 0.55)
	for i in 24:
		game.cam_offset_y = lerpf(0.0, -0.42, smoothstep(0.0, 1.0, i / 24.0))
		await _wait(game, 1.0 / 30.0)
	await _wait(game, 1.6)
	for i in 24:
		game.cam_offset_y = lerpf(-0.42, 0.0, smoothstep(0.0, 1.0, i / 24.0))
		await _wait(game, 1.0 / 30.0)
	# 5) kusursuz yerleştirme: klasörün tam ortasına iki kez -> MÜKEMMEL ×2
	game.demo_mode = false
	game.auto_spawn_disabled = true
	game.held.visible = true
	await _aim_to(game, Vector2(-0.02, -0.04), 0.6)
	await _wait(game, 0.3)
	game.drop()
	await _wait(game, 1.6)
	game._spawn_held("DENGE_BLOKU")
	await _aim_to(game, Vector2(-0.02, -0.04), 0.5)
	await _wait(game, 0.3)
	game.drop()
	await _wait(game, 2.2)
	game.demo_mode = true


static func _aim_to(game: Game, target: Vector2, dur: float) -> void:
	var start := game.aim
	var t := 0.0
	while t < dur:
		await game.get_tree().process_frame
		t += 1.0 / 30.0
		var k := smoothstep(0.0, 1.0, t / dur)
		game.aim = start.lerp(target, k)


static func _wait(game: Game, sec: float) -> void:
	var t := 0.0
	while t < sec:
		await game.get_tree().process_frame
		t += 1.0 / 30.0


## Oynanış videosu: gerçek oyun akışı (nişan, bırak, sesler, kırılma) Movie Maker ile kaydedilir.
static func _movie(game: Game, hud: Hud) -> void:
	game.clear_props()
	game.cam_offset_y = 0.0
	Sfx.set_room("MUTFAK")
	Sfx.music(true)
	hud.show_play()
	game.auto_spawn_disabled = true
	game.start("ZAMAN_YARISI")
	game.held.queue_free()
	game.held = null
	var seq := [["KLASOR", Vector2(0.0, 0.0)], ["KITAP", Vector2(0.01, 0.0)], ["ZEYTIN_TENEKESI", Vector2(-0.005, 0.0)],
		["NOSTALJIK_RADYO", Vector2(0.004, -0.005)], ["TAHTA_KAMYON", Vector2(-0.015, 0.0)], ["KITAP", Vector2(0.02, 0.0)],
		["CELIK_TENCERE", Vector2(0.01, 0.0)], ["OYUNCAK_ORDEK", Vector2(0.0, 0.0)]]
	for i in seq.size():
		var id: String = seq[i][0]
		game.next_id = seq[i + 1][0] if i + 1 < seq.size() else "CAY_BARDAGI"
		game._spawn_held(id)
		game.next_id = seq[i + 1][0] if i + 1 < seq.size() else "CAY_BARDAGI"
		hud.set_next(game.next_id)
		game.aim = Vector2(0.18 if i % 2 == 0 else -0.18, 0.0)
		await _aim_to(game, seq[i][1], 0.55)
		await _wait(game, 0.15)
		game.drop()
		await _wait(game, 0.75)
	# son: çay bardağı kenara bırakılır, masadan düşer ve kırılır
	game._spawn_held("CAY_BARDAGI")
	game.aim = Vector2(0.0, 0.0)
	await _aim_to(game, Vector2(-0.3, 0.12), 0.8)
	game.drop()
	await _wait(game, 2.6)


static func _menu(game: Game, hud: Hud) -> void:
	_render(false)
	game.clear_props()
	await drop_on_tower(game, "KITAP", 0.0, 0.0, Vector3(0, -6, 0))
	await drop_on_tower(game, "ZEYTIN_TENEKESI", 0.0, 0.0, Vector3(0, 8, 0))
	await drop_on_tower(game, "NOSTALJIK_RADYO", 0.0, 0.0, Vector3(0, -6, 0))
	await drop_on_tower(game, "CAY_TABAGI", 0.02, 0.0)
	await drop_on_tower(game, "CAY_BARDAGI", 0.02, 0.0, Vector3.ZERO, 0.01)
	game.place_static("CAYDANLIK", Vector3(0.18, 0.005, 0.05), Vector3(0, -30, 0))
	await _settle(game)
	game._measure()
	game.cam_offset_y = -0.2
	hud.show_menu()
	_render(true)
	await _warm(game, 40)


static func _result(game: Game, hud: Hud) -> void:
	await _gameplay(game, hud)
	game.held.queue_free()
	game.held = null
	game._aim_line.visible = false
	game._aim_ring.visible = false
	hud.play_hud.visible = false
	await _warm(game, 4)
	await RenderingServer.frame_post_draw
	var img := main.get_viewport().get_texture().get_image()
	var sz := img.get_size()
	img = img.get_region(Rect2i(0, int(sz.y * 0.2), sz.x, int(sz.y * 0.62)))
	hud.show_result({"height": game.tower_height, "best": game.tower_height, "placed": 23, "fallen": 4}, ImageTexture.create_from_image(img))
	await _warm(game, 6)


static func _warm(game: Game, frames: int) -> void:
	for i in frames:
		await game.get_tree().process_frame


static func _capture(m: Node, out: String) -> void:
	await RenderingServer.frame_post_draw
	var img := m.get_viewport().get_texture().get_image()
	img.save_png(out)
	print("SHOT saved ", out, " ", img.get_size())


## Kır Geç: her dalgayı dokunuşlarla yıkar; kule atıştan önce kendiliğinden yıkılmamalı/kırılmamalı
static func _smashtest(m: Node, game: Game, hud: Hud) -> void:
	hud.show_play()
	game.start("KIR_GEC")
	hud.setup_mode("KIR_GEC", {})
	for w in 5:
		var n := game._smash_home.size()
		var b0 := game.broken_count
		var f0 := game.fallen_count
		await _wait(game, 2.0)
		var drift := 0.0
		for p in game._smash_home:
			if is_instance_valid(p):
				drift = maxf(drift, p.global_position.distance_to(game._smash_home[p]))
		print("SMASH dalga=", game.smash_wave, " esya=", n, " atissiz_kirik=", game.broken_count - b0, " atissiz_dusen=", game.fallen_count - f0, " kayma_mm=%.1f" % (drift * 1000.0), " h=%.2f" % game.tower_height)
		var shots := 0
		while not game._smash_done and shots < 60:
			var best: Prop = null
			for p in game._smash_home:
				if is_instance_valid(p) and not p.lost and p.global_position.distance_to(game._smash_home[p]) < 0.06:
					if best == null or randf() < 0.3:
						best = p
			if best == null:
				break
			game.throw_at(game.cam.unproject_position(best.global_position + Vector3(0, best.top_extent * 0.5, 0)))
			shots += 1
			await _wait(game, 0.4)
		print("SMASH dalga=", game.smash_wave, " atis=", shots, " kirik=", game.broken_count - b0, " dusen=", game.fallen_count - f0, " bitti=", game._smash_done, " parca=", Shards._alive)
		await _wait(game, 2.4)
	game._finish(true)
	print("SMASH sonuc state=", game.state, " zaman_olcegi=", Engine.time_scale, " xp=", Save.xp())
