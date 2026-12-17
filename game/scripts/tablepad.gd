class_name TablePad
extends Control
## Masanın kuşbakışı haritası: nesneler nokta, nişan artı işareti. Dokun/sürükle = oraya nişan al.

signal aim_set(p: Vector2)

var game: Game
const WOOD := Color("#8a5a36")
const WOOD_EDGE := Color("#5d3a20")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _to_table(p: Vector2) -> Vector2:
	var r := _rect()
	var u := (p - r.position) / r.size
	return Vector2((u.x - 0.5) * 2.0 * Game.TABLE_HALF.x, (u.y - 0.5) * 2.0 * Game.TABLE_HALF.y)


func _to_pad(t: Vector2) -> Vector2:
	var r := _rect()
	return r.position + Vector2((t.x / Game.TABLE_HALF.x * 0.5 + 0.5) * r.size.x, (t.y / Game.TABLE_HALF.y * 0.5 + 0.5) * r.size.y)


func _rect() -> Rect2:
	# masa oranı 0.66 x 0.49 korunur
	var asp := Game.TABLE_HALF.x / Game.TABLE_HALF.y
	var w := size.x - 8.0
	var h := w / asp
	if h > size.y - 8.0:
		h = size.y - 8.0
		w = h * asp
	return Rect2((size - Vector2(w, h)) * 0.5, Vector2(w, h))


func _gui_input(e: InputEvent) -> void:
	var pos := Vector2.INF
	if e is InputEventScreenTouch and (e as InputEventScreenTouch).pressed:
		pos = (e as InputEventScreenTouch).position
	elif e is InputEventScreenDrag:
		pos = (e as InputEventScreenDrag).position
	elif e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
		pos = (e as InputEventMouseButton).position
	elif e is InputEventMouseMotion and ((e as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT):
		pos = (e as InputEventMouseMotion).position
	if pos != Vector2.INF:
		aim_set.emit(_to_table(pos))
		accept_event()


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	var r := _rect()
	draw_rect(r.grow(3), WOOD_EDGE)
	draw_rect(r, WOOD)
	# damarlar
	for i in 6:
		var y := r.position.y + r.size.y * (i + 0.5) / 6.0
		draw_line(Vector2(r.position.x + 6, y), Vector2(r.end.x - 6, y + 3), Color(1, 1, 1, 0.06), 2)
	# gerçek masa kenarı (0.31 x 0.23)
	var inner := Rect2(_to_pad(Vector2(-0.31, -0.23)), _to_pad(Vector2(0.31, 0.23)) - _to_pad(Vector2(-0.31, -0.23)))
	draw_rect(inner, Color(1, 1, 1, 0.18), false, 2)
	if game == null:
		return
	for p: Prop in game.props:
		if not is_instance_valid(p) or p.global_position.y < -0.05:
			continue
		var c := _to_pad(Vector2(p.global_position.x, p.global_position.z))
		var rad := clampf(p.half_width * r.size.x / (Game.TABLE_HALF.x * 2.0), 4.0, 30.0)
		draw_circle(c, rad, Color(1, 0.98, 0.92, 0.75))
		draw_arc(c, rad, 0, TAU, 24, Color(0.17, 0.14, 0.12, 0.5), 2)
	var a := _to_pad(game.aim)
	var col := Color("#FF6D3B")
	draw_circle(a, 9, col)
	draw_arc(a, 16, 0, TAU, 32, col, 3)
	draw_line(a - Vector2(26, 0), a - Vector2(18, 0), col, 3)
	draw_line(a + Vector2(18, 0), a + Vector2(26, 0), col, 3)
	draw_line(a - Vector2(0, 26), a - Vector2(0, 18), col, 3)
	draw_line(a + Vector2(0, 18), a + Vector2(0, 26), col, 3)
