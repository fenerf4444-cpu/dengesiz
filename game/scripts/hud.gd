class_name Hud
extends CanvasLayer
## Claymorphism arayüz: lobi, oyun içi HUD, sonuç kartı. 1080 px genişlik tabanlı.

signal play_pressed(mode: String)
signal drop_pressed
signal swap_pressed
signal rotate_pressed
signal rotate_axis_pressed(axis: String)
signal aim_set(p: Vector2)
signal fine_toggled(on: bool)
signal mission_pressed(index: int)
signal replay_pressed
signal home_pressed
signal finish_pressed
signal place_changed(env: String, table: String)

const CREAM := Color("#FFFCF5")
const CREAM_LIP := Color("#E0CCB0")
const ORANGE := Color("#FF6D3B")
const ORANGE_LIP := Color("#C83F16")
const GOLD := Color("#FFCA3A")
const GOLD_LIP := Color("#D39408")
const TEAL := Color("#22C19E")
const TEAL_LIP := Color("#10866C")
const SKY := Color("#3DAEFF")
const SKY_LIP := Color("#1674BD")
const CORAL := Color("#FF5252")
const CORAL_LIP := Color("#C22424")
const LAVENDER := Color("#8C6EFF")
const LAVENDER_LIP := Color("#5A3EC9")
const INK := Color("#2B2420")
const INK_SOFT := Color("#7A6A5E")
var IC_SWAP := String.chr(0xe8d4)
var IC_ROT := String.chr(0xe41a)
var IC_AIM := String.chr(0xe55c)
var IC_TURN := String.chr(0xe41a)      # rotate_right
var IC_TIP := String.chr(0xe418)       # rotate_90_degrees_ccw
var IC_SIDE := String.chr(0xeaab)      # rotate_90_degrees_cw
var IC_TIMER := String.chr(0xe425)
var IC_INF := String.chr(0xeb3d)
var IC_GROUP := String.chr(0xe7ef)
var IC_STAR := String.chr(0xe838)
var IC_HEART := String.chr(0xe87d)
var IC_LOCK := String.chr(0xe897)
var IC_CHECK := String.chr(0xe5ca)
var IC_PLAY := String.chr(0xe037)
var IC_WARN := String.chr(0xe002)
var IC_BOLT := String.chr(0xea0b)
var IC_HAMMER := String.chr(0xe90e)
var IC_CLOSE := String.chr(0xe5cd)
var IC_SWAPH := String.chr(0xe5cc)

var f_black: FontFile
var f_med: FontFile
var f_slab: FontFile

var menu: Control
var play_hud: Control
var result: Control
var lbl_time: Label
var lbl_time_cap: Label
var lbl_height: Label
var lbl_best: Label
var next_view: SubViewport
var next_holder: Node3D
var next_svc: SubViewportContainer
var next_icon: TextureRect
var support_badge: PanelContainer
var support_lbl: Label
var result_height: Label
var result_info: Label
var result_photo: TextureRect
var table_pad: TablePad
var selected_mode := "ZAMAN_YARISI"
var mode_buttons := {}
var mode_desc: Label
var record_lbl: Label
var missions_panel: Control
var missions_list: VBoxContainer
var goal_badge: PanelContainer
var goal_lbl: Label
var alert_badge: PanelContainer
var perfect_box: VBoxContainer
var perfect_lbl: Label
var perfect_sub: Label
var _perfect_tw: Tween
var alert_lbl: Label
var result_badge_lbl: Label
var again_btn: Button
var share_btn: Button
var result_xp: Label
var level_lbl: Label
var level_bar: ProgressBar
var daily_lbl: Label
var env_btn: Button
var table_btn: Button
var aim_ui: Array[Control] = []      # Kır Geç modunda gizlenen nişan/bırakma arayüzü
var smash_ui: Control
var smash_lbl: Label
var _bars: Array[ColorRect] = []
var _cine_tw: Tween
var _cards := {}             # mod kimliği -> {button, icon_box, icon, title, sub, color, lip}
var _menu_tws: Array[Tween] = []
var _menu_parts: Array[Control] = []
var _smash := false
var _last_result := {}
var _vig: ShaderMaterial


func _ready() -> void:
	f_black = load("res://assets/fonts/Rubik_800.ttf")
	f_med = load("res://assets/fonts/Rubik_500.ttf")
	f_slab = load("res://assets/fonts/Alfa_Slab_One.ttf")
	var sym: FontFile = load("res://assets/fonts/MaterialSymbolsRounded.ttf")
	for f in [f_black, f_med, f_slab]:
		f.fallbacks = [sym]
	var vig := ColorRect.new()
	_full(vig)
	var vm := ShaderMaterial.new()
	vm.shader = load("res://shaders/vignette.gdshader")
	vig.material = vm
	_vig = vm
	add_child(vig)
	_build_menu()
	_build_play()
	_build_result()
	show_menu()


# ------------------------------------------------------------------ style helpers
func clay(bg: Color, lip: Color, radius := 44, lip_h := 10, shadow := 22) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_width_bottom = lip_h
	s.border_color = lip
	s.shadow_color = Color(lip.r * 0.5, lip.g * 0.4, lip.b * 0.3, 0.28)
	s.shadow_size = shadow
	s.shadow_offset = Vector2(0, 10)
	s.anti_aliasing = true
	s.corner_detail = 12
	s.content_margin_left = 24
	s.content_margin_right = 24
	s.content_margin_top = 14
	s.content_margin_bottom = 14 + lip_h
	return s


func label(text: String, size: int, color := INK, font: Font = null, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font if font else f_black)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func clay_button(text: String, bg: Color, lip: Color, size: int, min_size: Vector2, fg := Color.WHITE, radius := 44) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_override("font", f_black)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_color_override("font_focus_color", fg)
	var n := clay(bg, lip, radius)
	var h := clay(bg.lightened(0.05), lip, radius)
	var p := clay(bg.darkened(0.04), lip, radius, 3, 8)
	p.content_margin_top = 21
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pivot_offset = min_size / 2
	b.button_down.connect(func():
		Sfx.ui_tap()
		if OS.has_feature("mobile") or OS.has_feature("web"):
			Input.vibrate_handheld(8, 0.25)
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(0.985, 0.935), 0.06))
	b.button_up.connect(func():
		var tw := b.create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "scale", Vector2.ONE, 0.45))
	return b


func icon_button(glyph: String, caption: String, bg: Color, lip: Color) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	var b := clay_button(glyph, bg, lip, 64, Vector2(132, 132), INK if bg == CREAM else Color.WHITE, 66)
	b.add_theme_font_override("font", f_black)
	v.add_child(b)
	var c := label(caption, 30, INK, f_black)
	c.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.85))
	c.add_theme_constant_override("outline_size", 10)
	v.add_child(c)
	return v


func _full(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE


# ------------------------------------------------------------------ MENU
func _build_menu() -> void:
	menu = Control.new()
	_full(menu)
	add_child(menu)
	# logo kartı
	var logo := PanelContainer.new()
	var ls := clay(CREAM, CREAM_LIP, 40, 14, 30)
	ls.border_width_left = 8
	ls.border_width_right = 8
	ls.border_width_top = 8
	ls.border_color = Color("#D23A2C")
	ls.border_width_bottom = 18
	logo.add_theme_stylebox_override("panel", ls)
	logo.position = Vector2(90, 215)
	logo.rotation_degrees = -4
	logo.custom_minimum_size = Vector2(620, 0)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", -10)
	lv.add_child(label("· Türkiye'nin en sallantılı oyunu ·", 30, Color("#D23A2C"), f_med))
	lv.add_child(label("DENGESİZ", 150, Color("#D23A2C"), f_slab))
	var sub := label("KULE  SİMÜLATÖRÜ", 40, INK, f_black)
	lv.add_child(sub)
	logo.add_child(lv)
	menu.add_child(logo)
	# rekor rozeti
	var rec := PanelContainer.new()
	rec.add_theme_stylebox_override("panel", clay(GOLD, GOLD_LIP, 34, 8, 14))
	rec.position = Vector2(640, 580)
	rec.rotation_degrees = 5
	record_lbl = label("REKOR 0.00 m", 40, INK)
	rec.add_child(record_lbl)
	menu.add_child(rec)
	# mod kartları (alt)
	var deck := PanelContainer.new()
	deck.add_theme_stylebox_override("panel", clay(Color(1, 0.985, 0.95, 0.96), CREAM_LIP, 60, 14, 34))
	deck.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	deck.offset_left = 30
	deck.offset_right = -30
	deck.offset_top = -910
	deck.offset_bottom = -46
	menu.add_child(deck)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 20)
	deck.add_child(dv)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	dv.add_child(grid)
	var modes := [["ZAMAN_YARISI", IC_TIMER, "Zaman Yarışı", "60 saniyelik yarış", ORANGE, ORANGE_LIP],
		["SONSUZ", IC_INF, "Sonsuz Denge", "3 can, süre yok", TEAL, TEAL_LIP],
		["DUELLO", IC_GROUP, "2 Kişilik", "Aynı telefonda düello", SKY, SKY_LIP],
		["GOREV", IC_STAR, "Görevler", "Sırayla açılan hedefler", LAVENDER, LAVENDER_LIP],
		["STRES", IC_BOLT, "Fırtına", "Sarsıntı, rüzgâr, gülle", Color("#F2A20C"), Color("#B06F00")],
		["KIR_GEC", IC_HAMMER, "Kır Geç", "Stres at, kır dök", CORAL, CORAL_LIP]]
	for m in modes:
		var id: String = m[0]
		var card := _mode_card(id, m[1], m[2], m[3], m[4], m[5])
		card.pressed.connect(func(): _select_mode(id))
		mode_buttons[id] = card
		grid.add_child(card)
	mode_desc = label("", 29, INK_SOFT, f_med)
	mode_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	mode_desc.custom_minimum_size = Vector2(0, 84)
	dv.add_child(mode_desc)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	dv.add_child(row)
	var chips := VBoxContainer.new()
	chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chips.add_theme_constant_override("separation", 14)
	env_btn = clay_button("", CREAM, CREAM_LIP, 30, Vector2(0, 76), INK, 30)
	table_btn = clay_button("", CREAM, CREAM_LIP, 30, Vector2(0, 76), INK, 30)
	for b in [env_btn, table_btn]:
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		chips.add_child(b)
	env_btn.pressed.connect(func(): _cycle("env"))
	table_btn.pressed.connect(func(): _cycle("table"))
	row.add_child(chips)
	var play := clay_button("OYNA!", CORAL, CORAL_LIP, 72, Vector2(380, 164))
	play.pressed.connect(func():
		if selected_mode == "GOREV":
			_open_missions()
		else:
			play_pressed.emit(selected_mode))
	row.add_child(play)
	_menu_parts = [logo, deck, rec, play]
	_build_progress()
	_build_missions()
	_select_mode("ZAMAN_YARISI")
	_animate_menu()


## Büyük simge rozeti + ad + tek satır açıklama
func _mode_card(id: String, glyph: String, title: String, sub_text: String, color: Color, lip: Color) -> Button:
	var b := clay_button("", CREAM, lip, 30, Vector2(465, 148), INK, 40)
	var h := HBoxContainer.new()
	_full(h)
	h.offset_left = 18
	h.offset_right = -10
	h.offset_bottom = -10
	h.add_theme_constant_override("separation", 16)
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(92, 92)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := label(glyph, 54, Color.WHITE, f_black)
	badge.add_child(icon)
	h.add_child(badge)
	var tv := VBoxContainer.new()
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", -2)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := label(title, 37, INK, f_black, HORIZONTAL_ALIGNMENT_LEFT)
	var st := label(sub_text, 23, INK_SOFT, f_med, HORIZONTAL_ALIGNMENT_LEFT)
	st.autowrap_mode = TextServer.AUTOWRAP_WORD
	tv.add_child(t)
	tv.add_child(st)
	h.add_child(tv)
	b.add_child(h)
	_cards[id] = {"badge": badge, "icon": icon, "title": t, "sub": st, "color": color, "lip": lip}
	return b


func _select_mode(id: String) -> void:
	selected_mode = id
	for k in mode_buttons:
		var b: Button = mode_buttons[k]
		var c: Dictionary = _cards[k]
		var on: bool = k == id
		var bg: Color = c["color"] if on else CREAM
		var lip: Color = c["lip"]
		for st in [["normal", bg, 10], ["hover", bg.lightened(0.04), 10], ["pressed", bg.darkened(0.04), 3]]:
			var sb := clay(st[1], lip if on else CREAM_LIP, 40, st[2], 16 if on else 8)
			if on:
				sb.border_width_left = 6
				sb.border_width_right = 6
				sb.border_width_top = 6
			b.add_theme_stylebox_override(st[0], sb)
		var circle := StyleBoxFlat.new()
		circle.set_corner_radius_all(46)
		circle.bg_color = Color(1, 1, 1, 0.95) if on else c["color"]
		c["badge"].add_theme_stylebox_override("panel", circle)
		c["icon"].add_theme_color_override("font_color", c["lip"] if on else Color.WHITE)
		c["title"].add_theme_color_override("font_color", Color.WHITE if on else INK)
		c["sub"].add_theme_color_override("font_color", Color(1, 1, 1, 0.92) if on else INK_SOFT)
		if on and menu.visible:
			b.scale = Vector2(0.93, 0.93)
			b.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(b, "scale", Vector2.ONE, 0.32)
	mode_desc.text = Game.MODE_INFO[id]
	if id == "GOREV":
		_open_missions()


## Menü her açıldığında: kartlar aşağıdan süzülür, logo sallanır, OYNA nabız gibi atar
func _animate_menu() -> void:
	for t in _menu_tws:
		t.kill()
	_menu_tws.clear()
	if _menu_parts.is_empty():
		return
	var logo := _menu_parts[0]
	var deck := _menu_parts[1]
	var rec := _menu_parts[2]
	var play := _menu_parts[3]
	var enter := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	deck.offset_top = -810
	deck.offset_bottom = 54
	enter.tween_property(deck, "offset_top", -910.0, 0.45)
	enter.tween_property(deck, "offset_bottom", -46.0, 0.45)
	logo.scale = Vector2(0.7, 0.7)
	logo.pivot_offset = Vector2(350, 150)
	enter.tween_property(logo, "scale", Vector2.ONE, 0.55)
	_menu_tws.append(enter)
	var sway := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	sway.tween_property(logo, "rotation_degrees", -2.2, 1.7)
	sway.tween_property(logo, "rotation_degrees", -5.0, 1.7)
	_menu_tws.append(sway)
	var bob := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	bob.tween_property(rec, "rotation_degrees", 2.0, 1.2)
	bob.tween_property(rec, "rotation_degrees", 7.0, 1.2)
	_menu_tws.append(bob)
	play.pivot_offset = Vector2(190, 82)
	var pulse := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	pulse.tween_property(play, "scale", Vector2(1.045, 1.045), 0.7)
	pulse.tween_property(play, "scale", Vector2.ONE, 0.7)
	_menu_tws.append(pulse)


## Sinematik çekim: üstten ve alttan siyah şerit, düğmeler kenara çekilir
func set_cinematic(on: bool) -> void:
	if _bars.is_empty():
		for i in 2:
			var r := ColorRect.new()
			r.color = Color(0.05, 0.03, 0.02)
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r.set_anchors_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE)
			add_child(r)
			_bars.append(r)
	if _cine_tw:
		_cine_tw.kill()
	var h := 210.0 if on else 0.0
	_cine_tw = create_tween().set_parallel(true).set_ignore_time_scale(true)
	_cine_tw.tween_property(_bars[0], "offset_bottom", h, 0.3)
	_cine_tw.tween_property(_bars[1], "offset_top", -h, 0.3)
	for c in play_hud.get_children():
		if c != perfect_box:
			_cine_tw.tween_property(c, "modulate:a", 0.0 if on else 1.0, 0.2)


## Üst şerit: seviye çubuğu + günün hedefi
func _build_progress() -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", clay(Color(1, 0.99, 0.96, 0.94), CREAM_LIP, 34, 8, 14))
	card.set_anchors_preset(Control.PRESET_TOP_WIDE)
	card.offset_left = 40
	card.offset_right = -40
	card.offset_top = 36
	menu.add_child(card)
	menu.move_child(card, 0)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	card.add_child(h)
	var lv := VBoxContainer.new()
	lv.custom_minimum_size = Vector2(330, 0)
	lv.add_theme_constant_override("separation", 6)
	level_lbl = label("", 30, INK, f_black, HORIZONTAL_ALIGNMENT_LEFT)
	lv.add_child(level_lbl)
	level_bar = ProgressBar.new()
	level_bar.custom_minimum_size = Vector2(0, 18)
	level_bar.show_percentage = false
	level_bar.max_value = 1.0
	level_bar.step = 0.001
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#E9DCC6")
	bg.set_corner_radius_all(9)
	var fg := StyleBoxFlat.new()
	fg.bg_color = TEAL
	fg.set_corner_radius_all(9)
	level_bar.add_theme_stylebox_override("background", bg)
	level_bar.add_theme_stylebox_override("fill", fg)
	lv.add_child(level_bar)
	h.add_child(lv)
	daily_lbl = label("", 28, INK_SOFT, f_med, HORIZONTAL_ALIGNMENT_LEFT)
	daily_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	daily_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	h.add_child(daily_lbl)


func _cycle(kind: String) -> void:
	var list := Save.unlocked(kind)
	var i := list.find(Save.selected(kind))
	Save.set_v("player", kind, list[(i + 1) % list.size()])
	refresh_place()
	place_changed.emit(Save.selected("env"), Save.selected("table"))


func refresh_place() -> void:
	env_btn.text = "Mekân: %s" % Room.ENVS[Save.selected("env")]["name"]
	table_btn.text = "Masa: %s" % Room.TABLES[Save.selected("table")]["name"]
	for a in [[env_btn, "env"], [table_btn, "table"]]:
		if Save.unlocked(a[1]).size() > 1:
			a[0].text += "  " + IC_SWAPH


func refresh_record() -> void:
	refresh_place()
	var nu := Save.next_unlock()
	level_lbl.text = "SEVİYE %d" % Save.level()
	level_bar.value = Save.level_progress()
	var d := Save.daily()
	var fmt: String = "%.2f/%.2f" if d["key"] == "height" else "%d/%d"
	daily_lbl.text = "%s  %s  %s" % [IC_CHECK if d["done"] else IC_STAR, d["text"], "(tamam)" if d["done"] else "(" + fmt % [d["progress"], d["target"]] + ")"]
	if not nu.is_empty():
		daily_lbl.text += "\nSeviye %d ödülü: %s" % [nu[0], nu[3]]
	record_lbl.text = "REKOR %.2f m" % Save.best("ZAMAN_YARISI")


# ------------------------------------------------------------------ GÖREVLER
func _build_missions() -> void:
	missions_panel = Control.new()
	_full(missions_panel)
	missions_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	missions_panel.visible = false
	add_child(missions_panel)
	var dim := ColorRect.new()
	dim.color = Color(0.18, 0.13, 0.1, 0.55)
	_full(dim)
	missions_panel.add_child(dim)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", clay(CREAM, CREAM_LIP, 56, 16, 40))
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -470
	card.offset_right = 470
	card.offset_top = -900
	card.offset_bottom = 900
	missions_panel.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	card.add_child(v)
	v.add_child(label(IC_STAR + "  GÖREVLER", 64, LAVENDER_LIP, f_black))
	v.add_child(label("Her görev bir öncekini bitirince açılır.", 30, INK_SOFT, f_med))
	missions_list = VBoxContainer.new()
	missions_list.add_theme_constant_override("separation", 16)
	missions_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(missions_list)
	var back := clay_button("Geri", CREAM, CREAM_LIP, 40, Vector2(0, 110), INK)
	back.pressed.connect(func():
		missions_panel.visible = false
		_select_mode("ZAMAN_YARISI"))
	v.add_child(back)


func _open_missions() -> void:
	for c in missions_list.get_children():
		c.queue_free()
	var unlocked := true
	for i in Game.MISSIONS.size():
		var m: Dictionary = Game.MISSIONS[i]
		var done := Save.mission_done(String(m["id"]))
		var open := unlocked
		unlocked = unlocked and done
		var bg := TEAL if done else (LAVENDER if open else Color("#D9CFC2"))
		var lip := TEAL_LIP if done else (LAVENDER_LIP if open else Color("#B5A897"))
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 176)
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			var sb := clay(bg, lip, 36, 9, 12)
			sb.content_margin_left = 30
			sb.content_margin_right = 30
			b.add_theme_stylebox_override(st, sb)
		b.disabled = not open
		var h := HBoxContainer.new()
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_full(h)
		h.offset_left = 30
		h.offset_right = -30
		h.add_theme_constant_override("separation", 24)
		var icon := label(IC_CHECK if done else (IC_PLAY if open else IC_LOCK), 64, Color.WHITE if open else INK_SOFT, f_black)
		icon.custom_minimum_size = Vector2(70, 0)
		h.add_child(icon)
		var tv := VBoxContainer.new()
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_theme_constant_override("separation", 0)
		var fg := Color.WHITE if open else INK_SOFT
		tv.add_child(label("%d. %s" % [i + 1, m["title"]], 42, fg, f_black, HORIZONTAL_ALIGNMENT_LEFT))
		var d := label(String(m["desc"]) + "  ·  %d sn" % int(m["time"]), 27, fg, f_med, HORIZONTAL_ALIGNMENT_LEFT)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD
		tv.add_child(d)
		h.add_child(tv)
		b.add_child(h)
		var idx := i
		b.pressed.connect(func():
			missions_panel.visible = false
			mission_pressed.emit(idx))
		missions_list.add_child(b)
	missions_panel.visible = true


func _chip(t: String, bg: Color, lip: Color) -> Control:
	var p := PanelContainer.new()
	var s := clay(bg, lip, 30, 6, 8)
	s.content_margin_top = 10
	s.content_margin_bottom = 16
	p.add_theme_stylebox_override("panel", s)
	p.add_child(label(t, 32, INK, f_med, HORIZONTAL_ALIGNMENT_LEFT))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_bottom", 10)
	m.add_child(p)
	return m


# ------------------------------------------------------------------ PLAY HUD
func _build_play() -> void:
	play_hud = Control.new()
	_full(play_hud)
	add_child(play_hud)
	# üst şerit
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 36
	top.offset_right = -36
	top.offset_top = 70
	top.offset_bottom = 290
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_hud.add_child(top)
	# süre kartı
	var tcard := PanelContainer.new()
	tcard.add_theme_stylebox_override("panel", clay(CREAM, CREAM_LIP, 40, 10, 20))
	tcard.custom_minimum_size = Vector2(168, 170)
	var tv := VBoxContainer.new()
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_theme_constant_override("separation", -8)
	lbl_time = label("60", 74, INK)
	lbl_time_cap = label("SÜRE", 26, INK_SOFT, f_black)
	tv.add_child(lbl_time)
	tv.add_child(lbl_time_cap)
	tcard.add_child(tv)
	top.add_child(tcard)
	# yükseklik
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.alignment = BoxContainer.ALIGNMENT_CENTER
	hv.add_theme_constant_override("separation", -12)
	lbl_height = label("0.00 m", 108, INK)
	lbl_height.add_theme_color_override("font_outline_color", Color(1, 0.98, 0.93, 0.9))
	lbl_height.add_theme_constant_override("outline_size", 18)
	lbl_best = label("EN İYİ 3.27 m", 30, INK_SOFT, f_black)
	lbl_best.add_theme_color_override("font_outline_color", Color(1, 0.98, 0.93, 0.9))
	lbl_best.add_theme_constant_override("outline_size", 10)
	hv.add_child(lbl_height)
	hv.add_child(lbl_best)
	top.add_child(hv)
	# sıradaki
	var ncard := PanelContainer.new()
	ncard.add_theme_stylebox_override("panel", clay(CREAM, CREAM_LIP, 40, 10, 20))
	ncard.custom_minimum_size = Vector2(168, 170)
	var nv := VBoxContainer.new()
	nv.alignment = BoxContainer.ALIGNMENT_CENTER
	nv.add_theme_constant_override("separation", -4)
	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(110, 100)
	svc.stretch = true
	svc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	next_view = SubViewport.new()
	next_view.own_world_3d = true
	next_view.transparent_bg = true
	next_view.size = Vector2i(220, 200)
	# WebGL2'de çoklu örneklemeli alt görüntü siyah çıkabiliyor: tarayıcıda kapalı
	next_view.msaa_3d = Viewport.MSAA_DISABLED if OS.has_feature("web") else Viewport.MSAA_4X
	svc.add_child(next_view)
	_setup_next_world()
	nv.add_child(svc)
	next_svc = svc
	# önceden çizilmiş simge (assets/ui/icons): her çizim modunda aynı görünür, canlı 3B'den hafif
	next_icon = TextureRect.new()
	next_icon.custom_minimum_size = Vector2(110, 100)
	next_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	next_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	next_icon.visible = false
	nv.add_child(next_icon)
	nv.move_child(next_icon, 1)
	nv.add_child(label("SIRADAKİ", 26, INK_SOFT, f_black))
	ncard.add_child(nv)
	top.add_child(ncard)
	# çıkış: oyunu bitirmeden menüye dön
	var close := clay_button(IC_CLOSE, CREAM, CREAM_LIP, 40, Vector2(84, 84), INK_SOFT, 42)
	close.position = Vector2(36, 300)
	close.add_theme_font_override("font", f_black)
	close.pressed.connect(func(): home_pressed.emit())
	play_hud.add_child(close)
	aim_ui = [ncard]
	_build_smash()
	# destek rozeti
	support_badge = PanelContainer.new()
	support_badge.set_anchors_preset(Control.PRESET_CENTER_TOP)
	support_badge.position = Vector2(-170, 320)
	support_badge.custom_minimum_size = Vector2(340, 0)
	support_lbl = label("Sağlam Merkez", 32, Color.WHITE)
	support_badge.add_child(support_lbl)
	play_hud.add_child(support_badge)
	set_support(0)
	# mod hedefi / sıra rozeti
	goal_badge = PanelContainer.new()
	goal_badge.set_anchors_preset(Control.PRESET_CENTER_TOP)
	goal_badge.position = Vector2(-300, 418)
	goal_badge.custom_minimum_size = Vector2(600, 0)
	goal_lbl = label("", 34, Color.WHITE)
	goal_badge.add_child(goal_lbl)
	play_hud.add_child(goal_badge)
	goal_badge.visible = false
	# Stres modu uyarısı: büyük, kırmızı, ortada
	alert_badge = PanelContainer.new()
	alert_badge.set_anchors_preset(Control.PRESET_CENTER_TOP)
	alert_badge.position = Vector2(-360, 520)
	alert_badge.custom_minimum_size = Vector2(720, 0)
	_badge_style(alert_badge, CORAL, CORAL_LIP)
	alert_lbl = label("", 50, Color.WHITE)
	alert_badge.add_child(alert_lbl)
	play_hud.add_child(alert_badge)
	alert_badge.visible = false
	# kusursuz yerleştirme serisi: ortada büyüyüp sönen yazı
	perfect_box = VBoxContainer.new()
	perfect_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	perfect_box.position = Vector2(-400, 640)
	perfect_box.custom_minimum_size = Vector2(800, 0)
	perfect_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	perfect_lbl = label("MÜKEMMEL!", 92, GOLD, f_slab)
	perfect_lbl.add_theme_constant_override("outline_size", 22)
	perfect_lbl.add_theme_color_override("font_outline_color", Color(0.24, 0.15, 0.1))
	perfect_sub = label("", 46, Color.WHITE, f_black)
	perfect_sub.add_theme_constant_override("outline_size", 16)
	perfect_sub.add_theme_color_override("font_outline_color", Color(0.24, 0.15, 0.1))
	perfect_box.add_child(perfect_lbl)
	perfect_box.add_child(perfect_sub)
	play_hud.add_child(perfect_box)
	perfect_box.visible = false
	# alt güverte
	var bottom := HBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 40
	bottom.offset_right = -40
	bottom.offset_top = -300
	bottom.offset_bottom = -70
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.add_theme_constant_override("separation", 22)
	play_hud.add_child(bottom)
	var swap := icon_button(IC_SWAP, "Değiştir", CREAM, CREAM_LIP)
	(swap.get_child(0) as Button).pressed.connect(func(): swap_pressed.emit())
	var fine := icon_button(IC_AIM, "Hassas", CREAM, CREAM_LIP)
	var fb := fine.get_child(0) as Button
	fb.toggle_mode = true
	fb.toggled.connect(func(on): fine_toggled.emit(on))
	for w in [swap, fine]:
		bottom.add_child(w)
	# döndürme güvertesi (Tetris mantığı, 90° adım): Çevir / Yatır / Yana
	var rot_row := HBoxContainer.new()
	rot_row.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	rot_row.offset_left = 40
	rot_row.offset_top = -540
	rot_row.offset_bottom = -320
	rot_row.add_theme_constant_override("separation", 18)
	play_hud.add_child(rot_row)
	for r in [[IC_TURN, "Çevir", "Y", SKY, SKY_LIP], [IC_TIP, "Yatır", "X", TEAL, TEAL_LIP], [IC_SIDE, "Yana", "Z", LAVENDER, LAVENDER_LIP]]:
		var w := icon_button(r[0], r[1], r[3], r[4])
		var ax: String = r[2]
		(w.get_child(0) as Button).pressed.connect(func(): rotate_axis_pressed.emit(ax))
		rot_row.add_child(w)
	# masa mini haritası: dokun/sürükle -> nişan doğrudan o noktaya
	var pad_card := PanelContainer.new()
	pad_card.add_theme_stylebox_override("panel", clay(CREAM, CREAM_LIP, 34, 8, 14))
	pad_card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	pad_card.offset_left = -360
	pad_card.offset_right = -40
	pad_card.offset_top = -560
	pad_card.offset_bottom = -318
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 2)
	table_pad = TablePad.new()
	table_pad.custom_minimum_size = Vector2(290, 196)
	table_pad.aim_set.connect(func(p): aim_set.emit(p))
	pv.add_child(table_pad)
	pv.add_child(label("MASA HARİTASI", 22, INK_SOFT, f_black))
	pad_card.add_child(pv)
	play_hud.add_child(pad_card)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(spacer)
	var dropb := clay_button("BIRAK", ORANGE, ORANGE_LIP, 64, Vector2(300, 190), Color.WHITE, 60)
	dropb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dropb.pressed.connect(func(): drop_pressed.emit())
	bottom.add_child(dropb)
	aim_ui.append_array([support_badge, bottom, rot_row, pad_card])


func _build_smash() -> void:
	smash_ui = Control.new()
	_full(smash_ui)
	play_hud.add_child(smash_ui)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	v.offset_left = 60
	v.offset_right = -60
	v.offset_top = -330
	v.offset_bottom = -90
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 20)
	smash_lbl = label("Dokun, fırlat, kır!", 46, Color.WHITE, f_black)
	smash_lbl.add_theme_constant_override("outline_size", 16)
	smash_lbl.add_theme_color_override("font_outline_color", Color(0.24, 0.15, 0.1))
	v.add_child(smash_lbl)
	var end := clay_button("Rahatladım, bitir", TEAL, TEAL_LIP, 44, Vector2(560, 130), Color.WHITE, 50)
	end.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	end.pressed.connect(func(): finish_pressed.emit())
	v.add_child(end)
	smash_ui.add_child(v)
	smash_ui.visible = false


func set_smash(broken: int, toppled: int, wave: int) -> void:
	lbl_time.text = str(wave)
	lbl_time.add_theme_color_override("font_color", INK)
	lbl_height.text = "%d kırık" % broken
	lbl_best.text = "%d devrilen" % toppled
	smash_lbl.visible = broken == 0


## Kule sallandıkça ekran kenarları koyulaşır, kırmızıya döner
func set_tension(t: float) -> void:
	_vig.set_shader_parameter("strength", lerpf(0.5, 0.95, t))
	_vig.set_shader_parameter("tint", Color(0.22, 0.13, 0.07).lerp(Color(0.5, 0.05, 0.04), t))


func _setup_next_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 0.97, 0.92)
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	# metal ve cam simgelerde siyah çıkmasın: yansıyacak bir gökyüzü
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.95, 0.93, 0.9)
	sm.sky_horizon_color = Color(1.0, 0.97, 0.92)
	sm.ground_bottom_color = Color(0.35, 0.28, 0.22)
	sm.ground_horizon_color = Color(0.7, 0.62, 0.54)
	sky.sky_material = sm
	e.sky = sky
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.environment = e
	next_view.add_child(env)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-45, -35, 0)
	l.light_energy = 1.6
	next_view.add_child(l)
	var c := Camera3D.new()
	c.fov = 30
	c.position = Vector3(0, 0.22, 0.52)
	c.look_at_from_position(c.position, Vector3(0, 0.06, 0))
	next_view.add_child(c)
	next_holder = Node3D.new()
	next_view.add_child(next_holder)


func set_next(id: String, live := false) -> void:
	for ch in next_holder.get_children():
		ch.queue_free()
	if id == "":
		return
	var icon_path := "res://assets/ui/icons/%s.png" % id.to_lower()
	if not live and ResourceLoader.exists(icon_path):
		next_icon.texture = load(icon_path)
		next_icon.visible = true
		next_svc.visible = false
		next_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	next_icon.visible = false
	next_svc.visible = true
	next_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var vis: Node3D = Catalog.scene(id).instantiate()
	DMaterials.apply_tree(vis)
	var aabb := Prop._visual_aabb(vis)
	var s := 0.29 / maxf(aabb.size.length(), 0.01)
	vis.scale = Vector3.ONE * s
	vis.position = -aabb.get_center() * s + Vector3(0, 0.06, 0)
	vis.rotation_degrees.y = -20
	next_holder.add_child(vis)


func set_time(t: float) -> void:
	lbl_time.text = str(ceili(t))
	lbl_time.add_theme_font_size_override("font_size", 74)
	lbl_time.add_theme_color_override("font_color", CORAL_LIP if t <= (4.0 if lbl_time_cap.text == "SIRA" else 10.0) else INK)


## Oyun başında moda göre HUD: süre kartı / can kartı / sıra kartı + hedef rozeti
func setup_mode(mode: String, mission: Dictionary) -> void:
	goal_badge.visible = false
	alert_badge.visible = false
	_smash = mode == "KIR_GEC"
	for c in aim_ui:
		c.visible = not _smash
	smash_ui.visible = _smash
	match mode:
		"KIR_GEC":
			lbl_time_cap.text = "DALGA"
			set_smash(0, 0, 1)
		"SONSUZ":
			lbl_time_cap.text = "CAN"
			set_lives(3)
		"DUELLO":
			lbl_time_cap.text = "SIRA"
			set_turn(0)
		"GOREV":
			lbl_time_cap.text = "SÜRE"
			set_goal("%s" % mission["desc"], false)
		"STRES":
			lbl_time_cap.text = "SÜRE"
			set_goal(IC_BOLT + " Her 12 sn'de bir sürpriz!", false)
		_:
			lbl_time_cap.text = "SÜRE"


func set_alert(text: String, active: bool) -> void:
	alert_badge.visible = active and text != ""
	alert_lbl.text = IC_WARN + "  " + text
	alert_badge.pivot_offset = alert_badge.size * 0.5
	alert_badge.rotation_degrees = -2.0 if text.ends_with("!") else 0.0


func show_perfect(streak_n: int, bonus: String) -> void:
	show_toast("MÜKEMMEL!" if streak_n < 2 else "MÜKEMMEL ×%d" % streak_n, bonus, mini(streak_n - 1, 3))


func show_toast(title: String, bonus: String, tone: int) -> void:
	perfect_lbl.text = title
	perfect_lbl.add_theme_font_size_override("font_size", 92 if title.length() <= 12 else 76)
	var col: Color = [GOLD, TEAL, SKY, CORAL][clampi(tone, 0, 3)]
	perfect_lbl.add_theme_color_override("font_color", col)
	perfect_sub.text = bonus
	perfect_sub.visible = bonus != ""
	perfect_box.visible = true
	perfect_box.pivot_offset = Vector2(400, 80)
	perfect_box.modulate = Color(1, 1, 1, 0)
	perfect_box.scale = Vector2(0.6, 0.6)
	perfect_box.rotation_degrees = randf_range(-4.0, 4.0)
	if _perfect_tw:
		_perfect_tw.kill()
	_perfect_tw = create_tween()
	_perfect_tw.set_parallel(true)
	_perfect_tw.tween_property(perfect_box, "modulate:a", 1.0, 0.12)
	_perfect_tw.tween_property(perfect_box, "scale", Vector2(1.08, 1.08), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_perfect_tw.chain().tween_property(perfect_box, "scale", Vector2.ONE, 0.12)
	_perfect_tw.chain().tween_interval(0.55)
	_perfect_tw.chain().tween_property(perfect_box, "modulate:a", 0.0, 0.35)
	_perfect_tw.chain().tween_callback(func(): perfect_box.visible = false)


func set_lives(n: int) -> void:
	lbl_time.text = IC_HEART.repeat(maxi(n, 0)) if n > 0 else "0"
	lbl_time.add_theme_font_size_override("font_size", 44 if n >= 3 else 56)
	lbl_time.add_theme_color_override("font_color", CORAL)


func set_turn(player: int) -> void:
	var c: Array = [[ORANGE, ORANGE_LIP], [SKY, SKY_LIP]][player]
	_badge_style(goal_badge, c[0], c[1])
	goal_lbl.text = "%d. OYUNCUNUN SIRASI" % (player + 1)
	goal_lbl.add_theme_color_override("font_color", Color.WHITE)
	goal_badge.visible = true


func set_goal(text: String, done: bool) -> void:
	_badge_style(goal_badge, TEAL if done else CREAM, TEAL_LIP if done else CREAM_LIP)
	goal_lbl.text = text
	goal_lbl.add_theme_color_override("font_color", Color.WHITE if done else INK)
	goal_badge.visible = true


func _badge_style(b: PanelContainer, bg: Color, lip: Color) -> void:
	var s := clay(bg, lip, 34, 7, 10)
	s.content_margin_top = 10
	s.content_margin_bottom = 17
	s.content_margin_left = 24
	s.content_margin_right = 24
	b.add_theme_stylebox_override("panel", s)


func set_height(h: float, best: float) -> void:
	if _smash:
		return
	lbl_height.text = "%.2f m" % h
	lbl_best.text = "EN İYİ %.2f m" % best


func set_support(q: int) -> void:
	var cols := [[TEAL, TEAL_LIP, "Sağlam Merkez"], [GOLD, GOLD_LIP, "Kenara Yakın"], [CORAL, CORAL_LIP, "Düşme Tehlikesi!"]]
	var c: Array = cols[q]
	var s := clay(c[0], c[1], 34, 7, 10)
	s.content_margin_top = 8
	s.content_margin_bottom = 15
	support_badge.add_theme_stylebox_override("panel", s)
	support_lbl.text = c[2]
	support_lbl.add_theme_color_override("font_color", INK if q == 1 else Color.WHITE)


# ------------------------------------------------------------------ RESULT
func _build_result() -> void:
	result = Control.new()
	_full(result)
	add_child(result)
	var dim := ColorRect.new()
	dim.color = Color(0.95, 0.9, 0.82, 0.55)
	_full(dim)
	result.add_child(dim)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", clay(CREAM, CREAM_LIP, 56, 16, 40))
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -440
	card.offset_right = 440
	card.offset_top = -820
	card.offset_bottom = 560
	result.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)
	var hh := HBoxContainer.new()
	result_height = label("0.00 m", 120, INK, f_black, HORIZONTAL_ALIGNMENT_LEFT)
	hh.add_child(result_height)
	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", clay(GOLD, GOLD_LIP, 30, 6, 8))
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	result_badge_lbl = label("Kalfa", 36, INK)
	badge.add_child(result_badge_lbl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hh.add_child(sp)
	hh.add_child(badge)
	v.add_child(hh)
	result_info = label("", 32, INK_SOFT, f_med, HORIZONTAL_ALIGNMENT_LEFT)
	result_info.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(result_info)
	result_xp = label("", 32, TEAL_LIP, f_black, HORIZONTAL_ALIGNMENT_LEFT)
	result_xp.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(result_xp)
	var frame := PanelContainer.new()
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color(0.2, 0.17, 0.15)
	fs.set_corner_radius_all(36)
	fs.content_margin_left = 10
	fs.content_margin_right = 10
	fs.content_margin_top = 10
	fs.content_margin_bottom = 10
	frame.add_theme_stylebox_override("panel", fs)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	result_photo = TextureRect.new()
	result_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	result_photo.custom_minimum_size = Vector2(0, 740)
	frame.add_child(result_photo)
	v.add_child(frame)
	var stamp := label("DENGESİZ · KULE SİMÜLATÖRÜ · " + Time.get_date_string_from_system().replace("-", "."), 24, INK_SOFT, f_black, HORIZONTAL_ALIGNMENT_LEFT)
	v.add_child(stamp)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var share := clay_button("Paylaş", INK, Color("#120E0C"), 44, Vector2(390, 130), Color.WHITE)
	var again := clay_button("Tekrar Oyna", CORAL, CORAL_LIP, 44, Vector2(390, 130), Color.WHITE)
	share_btn = share
	share.pressed.connect(_share)
	again.pressed.connect(func(): replay_pressed.emit())
	again_btn = again
	row.add_child(share)
	row.add_child(again)
	v.add_child(row)
	var home := Button.new()
	home.text = "Ana Menüye Dön"
	home.flat = true
	home.add_theme_font_override("font", f_black)
	home.add_theme_font_size_override("font_size", 32)
	home.add_theme_color_override("font_color", INK_SOFT)
	home.pressed.connect(func(): home_pressed.emit())
	v.add_child(home)


func rank_for(h: float) -> String:
	if h >= 3.0: return "Denge Ustası"
	if h >= 2.2: return "Baş Dengeci"
	if h >= 1.5: return "Usta"
	if h >= 0.8: return "Kalfa"
	return "Çırak"


## Tarayıcıda telefonun paylaşım menüsünü açar; desteklenmiyorsa metni panoya kopyalar
func _share() -> void:
	var txt := "DENGESİZ'de sonucum: %s! Sen kaç yaparsın?" % result_height.text
	if OS.has_feature("web"):
		var js := "(function(){var t=%s,u=location.href;if(navigator.share){navigator.share({title:'DENGESİZ',text:t,url:u}).catch(function(){});return true}return false})()" % JSON.stringify(txt)
		if bool(JavaScriptBridge.eval(js, true)):
			return
	DisplayServer.clipboard_set(txt)
	share_btn.text = "Kopyalandı"
	get_tree().create_timer(1.6).timeout.connect(func(): share_btn.text = "Paylaş")


func show_result(r: Dictionary, photo: Texture2D) -> void:
	var lines := []
	if r.has("xp"):
		lines.append("+%d puan · Seviye %d" % [r["xp"], Save.level()])
	if r.get("daily", false):
		lines.append(IC_STAR + " Günün hedefi tamam! +%d puan" % Save.DAILY_XP)
	for u in r.get("unlocked", []):
		lines.append(IC_CHECK + " Açıldı: " + String(u))
	result_xp.text = "\n".join(lines)
	result_xp.visible = not lines.is_empty()
	menu.visible = false
	play_hud.visible = false
	result.visible = true
	var head: String = r.get("headline", "%.2f m" % r["height"])
	result_height.text = head
	result_height.add_theme_font_size_override("font_size", 120 if head.length() <= 8 else 74)
	var col := INK
	if r.get("mode", "") == "GOREV":
		col = TEAL_LIP if r.get("ok", false) else CORAL_LIP
	elif r.get("mode", "") == "DUELLO":
		col = [ORANGE_LIP, SKY_LIP][int(r.get("winner", 0))]
	result_height.add_theme_color_override("font_color", col)
	result_info.text = r.get("info", "")
	result_badge_lbl.text = r.get("badge", rank_for(r["height"]))
	var next_mission: bool = r.get("mode", "") == "GOREV" and r.get("ok", false) and int(r.get("mission", 0)) + 1 < Game.MISSIONS.size()
	again_btn.text = "Sıradaki Görev" if next_mission else ("Rövanş" if r.get("mode", "") == "DUELLO" else "Tekrar Oyna")
	result_photo.texture = photo


## Geri tuşu: açık bir alt pencere varsa onu kapatır
func close_overlay() -> bool:
	if not missions_panel.visible:
		return false
	missions_panel.visible = false
	_select_mode("ZAMAN_YARISI")
	return true


var _hint: Label
var _hint_tw: Tween


## Ekranın altında kısa süreli bilgi yazısı (her ekranda görünür)
func show_hint(text: String) -> void:
	if _hint == null:
		_hint = label("", 40, Color.WHITE, f_black)
		_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		_hint.offset_top = -210
		_hint.offset_bottom = -110
		_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hint.add_theme_constant_override("outline_size", 20)
		_hint.add_theme_color_override("font_outline_color", Color(0.2, 0.12, 0.08))
		add_child(_hint)
	_hint.text = text
	_hint.modulate.a = 1.0
	if _hint_tw:
		_hint_tw.kill()
	_hint_tw = create_tween()
	_hint_tw.tween_interval(1.9)
	_hint_tw.tween_property(_hint, "modulate:a", 0.0, 0.4)


func show_menu() -> void:
	refresh_record()
	menu.visible = true
	play_hud.visible = false
	result.visible = false
	_animate_menu()


func show_play() -> void:
	menu.visible = false
	play_hud.visible = true
	result.visible = false
