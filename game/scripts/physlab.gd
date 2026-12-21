class_name PhysLab
## Başsız fizik laboratuvarı: her eşyanın masada ve kulede durgun kalıp kalmadığını ölçer.
## godot --headless --path . --fixed-fps 60 -- --shot=jittertest
## Çıktı: JIT <durum> <id> v=<en yüksek hız> w=<en yüksek açısal hız> drift=<kayma mm> sleep=<uyku oranı>

const SETTLE := 2.5     # yerleşme süresi (s)
const WATCH := 2.0      # ölçüm süresi (s)


static func run(game: Game, filter: String) -> void:
	var ids: Array = Catalog.ids() if filter == "" else filter.split(",")
	var bad := 0
	if filter == "kule":
		ids = []
	print("=== TEK BAŞINA (masa ortası) ===")
	for id in ids:
		game.clear_props()
		var p := game.place_static(id, Vector3(0, game.surface_y_at(0, 0, 0.06) + 0.02, 0), Vector3(0, 17, 0))
		bad += await _watch(game, [p], "tek")
	print("=== ÜSTÜNE KİTAP ===")
	for id in ids:
		game.clear_props()
		var a := game.place_static(id, Vector3(0, game.surface_y_at(0, 0, 0.06) + 0.02, 0), Vector3(0, 17, 0))
		await _wait(game, 1.2)
		var b := game.place_static("KITAP", Vector3(0, game.surface_y_at(0, 0, 0.06) + 0.02, 0), Vector3(0, -6, 0))
		bad += await _watch(game, [a, b], "kitapli")
	print("=== KLASÖR ÜSTÜNDE ===")
	for id in ids:
		game.clear_props()
		var k := game.place_static("KLASOR", Vector3(0, 0.02, 0), Vector3(0, 4, 0))
		await _wait(game, 1.0)
		var c := game.place_static(id, Vector3(0, game.surface_y_at(0, 0, 0.06) + 0.02, 0), Vector3(0, 23, 0))
		bad += await _watch(game, [k, c], "klasor")
	print("=== ÖZEL EŞYA ÜSTÜNDE KULE ===")
	for base in ["TAHTA_KAMYON", "MASA_SAATI", "TOPAC", "PELUS_AYICIK", "ARABA_TEKERI", "NOSTALJIK_RADYO", "CAYDANLIK", "PELUS_KAPLUMBAGA"]:
		if filter != "" and filter != "kule" and not base in ids:
			continue
		game.clear_props()
		var ps: Array = []
		ps.append(game.place_static("KLASOR", Vector3(0, 0.02, 0), Vector3(0, 4, 0)))
		await _wait(game, 0.8)
		ps.append(game.place_static(base, Vector3(0, game.surface_y_at(0, 0, 0.06) + 0.02, 0), Vector3(0, 8, 0)))
		await _wait(game, 1.2)
		for top in ["KITAP", "DENGE_BLOKU", "CAY_BARDAGI"]:
			ps.append(game.place_static(top, Vector3(0.004, game.surface_y_at(0, 0, 0.06) + 0.02, 0), Vector3(0, -6, 0)))
			await _wait(game, 1.0)
		bad += await _watch(game, ps, base.substr(0, 8))
	print("JIT_TOPLAM sorunlu=", bad)


static func _wait(game: Game, t: float) -> void:
	var n := int(t * Engine.physics_ticks_per_second)
	for i in n:
		await game.get_tree().physics_frame


static func _watch(game: Game, ps: Array, tag: String) -> int:
	await _wait(game, SETTLE)
	var start := {}
	var vmax := {}
	var wmax := {}
	var slept := {}
	for p in ps:
		if is_instance_valid(p):
			start[p] = p.global_position
			vmax[p] = 0.0
			wmax[p] = 0.0
			slept[p] = 0
	var n := int(WATCH * Engine.physics_ticks_per_second)
	for i in n:
		await game.get_tree().physics_frame
		for p in ps:
			if not is_instance_valid(p) or not start.has(p):
				continue
			vmax[p] = maxf(vmax[p], p.linear_velocity.length())
			wmax[p] = maxf(wmax[p], p.angular_velocity.length())
			if p.sleeping:
				slept[p] += 1
	var bad := 0
	for p in ps:
		if not is_instance_valid(p) or not start.has(p):
			continue
		var drift: float = (p.global_position - start[p]).length() * 1000.0
		var sl: float = float(slept[p]) / n
		# düşen/yuvarlanan (top, bilye) hariç: hareketsiz kalması gereken eşya titriyorsa "SORUN"
		var rolls: bool = p.id in ["BASKET_TOPU", "KUCUK_TOP", "TOPAC", "MERDANE"]
		var shaky: bool = (vmax[p] > 0.03 or wmax[p] > 0.25 or drift > 2.0) and not rolls and p.global_position.y > -0.05
		if shaky:
			bad += 1
		print("JIT %s %-8s %-18s v=%.3f w=%.2f drift=%.1f sleep=%.2f y=%.3f" % [
			"SORUN" if shaky else "ok   ", tag, p.id, vmax[p], wmax[p], drift, sl, p.global_position.y])
	return bad


## Gerçekçilik senaryoları: cam yere düşünce kırılır mı, peluşa düşünce sağlam mı, kapak düşer mi, topaç durur mu
static func realism(game: Game) -> void:
	game.demo_mode = true
	var broke := []
	game.shattered.connect(func(id: String, pos: Vector3): broke.append([id, pos]))
	# 1) çay bardağı masadan zemine
	game.clear_props()
	var g := game.place_static("CAY_BARDAGI", Vector3(0.31, 0.01, 0.0))
	g.linear_velocity = Vector3(0.9, 0, 0)
	await _wait(game, 2.0)
	print("REAL cam_zemin kirildi=", broke.any(func(b): return b[0] == "CAY_BARDAGI" and b[1].y < -0.5), " y=", broke)
	# 2) çay bardağı 30 cm'den peluş ayıcığın üstüne: kırılmamalı
	broke.clear()
	game.clear_props()
	game.place_static("PELUS_KAPLUMBAGA", Vector3(0, 0.01, 0))
	await _wait(game, 1.0)
	var g2 := game.place_static("CAY_BARDAGI", Vector3(0, 0.38, 0))
	g2.linear_velocity = Vector3(0, -1.5, 0)
	await _wait(game, 1.5)
	print("REAL cam_pelus kirildi=", broke.size() > 0, " (beklenen false)")
	# 3) çay bardağı 40 cm'den masaya düz: v≈2.8 m/s -> kırılmalı
	broke.clear()
	game.clear_props()
	var g3 := game.place_static("CAY_BARDAGI", Vector3(0, 0.4, 0))
	await _wait(game, 1.0)
	print("REAL cam_masa_40cm kirildi=", broke.size() > 0, " (beklenen true)")
	# 4) kavanoz 15 cm'den masaya: kırılmamalı
	broke.clear()
	game.clear_props()
	game.place_static("CAM_KAVANOZ", Vector3(0, 0.15, 0))
	await _wait(game, 1.0)
	print("REAL kavanoz_15cm kirildi=", broke.size() > 0, " (beklenen false)")
	# 5) tencere devrilince kapak düşer
	game.clear_props()
	var pot := game.place_static("CELIK_TENCERE", Vector3(0, 0.01, 0))
	await _wait(game, 0.8)
	print("REAL kapak_yerinde=", pot.lid_on)
	pot.angular_velocity = Vector3(0, 0, 9.0)
	pot.linear_velocity = Vector3(-0.5, 0.6, 0)
	await _wait(game, 2.5)
	print("REAL kapak_dustu=", not pot.lid_on, " ekstra=", game.extras.size(), " kapak_y=",
		game.extras[0].global_position.y if game.extras.size() > 0 else -99.0)
	# 6) tencereye üstten sert darbe: kapak tıkırdar ama yerinde kalır (hafif), çok sert darbe zıplatır
	game.clear_props()
	var pot2 := game.place_static("CELIK_TENCERE", Vector3(0, 0.01, 0))
	await _wait(game, 0.8)
	game.place_static("KITAP", Vector3(0, 0.26, 0))
	await _wait(game, 1.5)
	print("REAL kitap_tencerede kapak_yerinde=", pot2.lid_on, " (beklenen true)")
	# 7) masa saati darbe alınca yürümez
	game.clear_props()
	var clk := game.place_static("MASA_SAATI", Vector3(0, 0.01, 0))
	await _wait(game, 1.0)
	var c0 := clk.global_position
	game.place_static("KITAP", Vector3(0.02, 0.3, 0))
	await _wait(game, 2.0)
	print("REAL saat_kayma_mm=%.1f" % ((clk.global_position - c0).length() * 1000.0))
	# 8) dönen topaç: üstüne bir şey binerse durur; tek başına uzun süre döner
	game.clear_props()
	var top := game.place_static("TOPAC", Vector3(0, 0.005, 0))
	await _wait(game, 0.5)
	top.on_released()
	print("REAL topac_t0 w=", top.angular_velocity, " sleep=", top.sleeping, " freeze=", top.freeze, " basis_y=", top.global_basis.y)
	for k in 6:
		await _wait(game, 0.05)
		print("REAL topac_t", k, " w=", top.angular_velocity, " sleep=", top.sleeping)
	await _wait(game, 2.7)
	var spin3 := top.angular_velocity.dot(top.global_basis.y)
	print("REAL topac_3sn_donus=%.1f dik=%.2f" % [spin3, top.global_basis.y.y])
	game.place_static("KITAP", Vector3(0, top.world_top() + 0.02, 0))
	await _wait(game, 1.5)
	print("REAL topac_kitapli_donus=%.1f (beklenen ~0)" % top.angular_velocity.dot(top.global_basis.y))
	# 9) kamyon uyuyabiliyor mu
	game.clear_props()
	var tr := game.place_static("TAHTA_KAMYON", Vector3(0, 0.01, 0))
	await _wait(game, 3.0)
	print("REAL kamyon_uyudu=", tr.sleeping)
	game.clear_props()


static func lidtest(game: Game) -> void:
	game.demo_mode = true
	game.clear_props()
	var pot := game.place_static("CELIK_TENCERE", Vector3(0.08, 0.005, 0.02), Vector3(0, 20, 0))
	await _wait(game, 1.0)
	pot.global_transform = Transform3D(Basis.from_euler(Vector3(0, 0, deg_to_rad(68))), pot.global_position + Vector3(0, 0.07, 0))
	pot.linear_velocity = Vector3.ZERO
	pot.angular_velocity = Vector3(0, 0, 1.5)
	for k in 40:
		await game.get_tree().physics_frame
		if game.extras.size() > 0:
			var l: Prop = game.extras[0]
			if k % 3 == 0:
				print("LID k=", k, " p=", l.global_position, " v=", l.linear_velocity, " pot_v=", pot.linear_velocity)
