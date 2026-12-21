extends Node
## Uygulama girişi: oyun + HUD bağlantısı, dokunma girdileri ve otomatik ekran görüntüsü senaryoları.
## Senaryo: godot --path game -- --shot=gameplay --out=/path/file.png

var game: Game
var hud: Hud
var _last_tap := 0.0
var _drag_start := Vector2.ZERO
var _dragging := false
var shot_args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var kv := a.substr(2).split("=", true, 1)
			shot_args[kv[0]] = kv[1]
	game = Game.new()
	game.name = "Game"
	add_child(game)
	hud = Hud.new()
	add_child(hud)
	game.height_changed.connect(hud.set_height)
	game.time_changed.connect(hud.set_time)
	game.next_changed.connect(hud.set_next)
	game.support_changed.connect(hud.set_support)
	game.game_over.connect(_on_game_over)
	hud.play_pressed.connect(_on_play)
	hud.drop_pressed.connect(game.drop)
	hud.swap_pressed.connect(game.swap_held)
	hud.rotate_pressed.connect(game.rotate_held)
	hud.rotate_axis_pressed.connect(game.rotate_axis)
	hud.aim_set.connect(game.set_aim)
	hud.table_pad.game = game
	hud.fine_toggled.connect(func(on): game.fine_aim = on)
	hud.mission_pressed.connect(func(i): _on_play("GOREV", i))
	game.lives_changed.connect(hud.set_lives)
	game.turn_changed.connect(hud.set_turn)
	game.goal_changed.connect(hud.set_goal)
	game.stress_alert.connect(hud.set_alert)
	game.perfect.connect(hud.show_perfect)
	hud.replay_pressed.connect(func(): _on_play(game.mode, _replay_mission()))
	hud.home_pressed.connect(_to_menu)
	if shot_args.has("shot"):
		Shot.run(self, shot_args)
	else:
		_build_menu_tower()


## Görevi bitirdiysen "Tekrar Oyna" bir sonraki görevi açar
func _replay_mission() -> int:
	if game.mode != "GOREV":
		return -1
	var i := game.mission_index
	if Save.mission_done(String(Game.MISSIONS[i]["id"])) and i + 1 < Game.MISSIONS.size():
		return i + 1
	return i


func _on_play(mode: String, mission := -1) -> void:
	game.cam_offset_y = 0.0
	Sfx.set_room(game.room.env_id)
	Sfx.music(true)
	hud.show_play()
	game.start(mode, mission)
	hud.setup_mode(mode, game.mission)


func _to_menu() -> void:
	game.clear_props()
	game.state = Game.State.MENU
	hud.show_menu()
	game.cam_offset_y = -0.2
	_build_menu_tower()


func _build_menu_tower() -> void:
	game.place_static("KITAP", Vector3(0, 0.0, 0))
	game.place_static("ZEYTIN_TENEKESI", Vector3(0, 0.045, 0))
	game.place_static("NOSTALJIK_RADYO", Vector3(0, 0.30, 0))


func _on_game_over(r: Dictionary) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var sz := img.get_size()
	img = img.get_region(Rect2i(0, int(sz.y * 0.22), sz.x, int(sz.y * 0.6)))
	hud.show_result(r, ImageTexture.create_from_image(img))


func _unhandled_input(e: InputEvent) -> void:
	if game.state != Game.State.PLAYING:
		return
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed:
			var now := Time.get_ticks_msec() / 1000.0
			if now - _last_tap < 0.3:
				game.drop()
				Input.vibrate_handheld(30)
			_last_tap = now
			_dragging = true
		else:
			_dragging = false
	elif e is InputEventScreenDrag and _dragging:
		var d := e as InputEventScreenDrag
		game.move_aim(d.relative)
