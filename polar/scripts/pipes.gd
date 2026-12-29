extends "res://scripts/modal.gd"
# Топливная линия: поворачивайте колена, чтобы солярка дошла до насоса. N=1 E=2 S=4 W=8.
const W := 6
const H := 4
const CELL := 140
const PATH := [Vector2i(0,1), Vector2i(1,1), Vector2i(1,0), Vector2i(2,0), Vector2i(3,0), Vector2i(3,1), Vector2i(2,1), Vector2i(2,2), Vector2i(2,3), Vector2i(3,3), Vector2i(4,3), Vector2i(4,2), Vector2i(5,2)]
const DIRS := {1: Vector2i(0,-1), 2: Vector2i(1,0), 4: Vector2i(0,1), 8: Vector2i(-1,0)}
var mask := {}
var anim := {}
var wet := {}
var board: Control
var clicks := 0
var won := false

func _ready() -> void:
	var p := frame("Топливная линия", Rect2(440, 110, 1040, 860))
	UI.label(p, "Нажимайте на колена, чтобы повернуть. Ведите солярку от бака (слева) к насосу (справа).", Rect2(36, 90, 970, 60), 22)
	board = Control.new()
	board.position = Vector2(100, 190)
	board.size = Vector2(W, H) * CELL
	board.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	p.add_child(board)
	board.draw.connect(_draw_board)
	board.gui_input.connect(_click)
	UI.label(p, "Бак", Rect2(20, 190 + CELL * 1.5 - 72, 80, 30), 22, UI.RED)
	UI.label(p, "Насос", Rect2(950, 190 + CELL * 2.5 - 72, 90, 30), 22, UI.RED)
	for y in H:
		for x in W:
			mask[Vector2i(x, y)] = [5, 3][randi() % 2]
	for i in PATH.size():
		var c: Vector2i = PATH[i]
		var a := 8 if i == 0 else _bit(PATH[i - 1] - c)
		var b := 2 if i == PATH.size() - 1 else _bit(PATH[i + 1] - c)
		mask[c] = a | b
	for c in mask:
		for k in randi() % 4:
			mask[c] = _rot(mask[c])
		anim[c] = 0.0
	_flood()
	if won or wet.has(PATH[2]):
		mask[PATH[0]] = _rot(mask[PATH[0]])
		won = false
		_flood()

func _bit(d: Vector2i) -> int:
	for k in DIRS:
		if DIRS[k] == d:
			return k
	return 0

func _rot(m: int) -> int:
	return ((m << 1) | (m >> 3)) & 15

func _flood() -> void:
	wet.clear()
	var todo: Array[Vector2i] = []
	if mask[PATH[0]] & 8:
		todo.append(PATH[0])
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		if wet.has(c):
			continue
		wet[c] = true
		for k in DIRS:
			var n: Vector2i = c + DIRS[k]
			var back: int = ((k << 2) | (k >> 2)) & 15
			if mask[c] & k and mask.has(n) and mask[n] & back:
				todo.append(n)
	won = wet.has(PATH[-1]) and (mask[PATH[-1]] & 2) != 0

func _click(e: InputEvent) -> void:
	if won or not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	var c := Vector2i(e.position / CELL)
	if not mask.has(c):
		return
	mask[c] = _rot(mask[c])
	anim[c] = -PI / 2.0
	Audio.sfx("pipe", randf_range(0.9, 1.15))
	var before := wet.size()
	_flood()
	if wet.size() > before:
		Audio.sfx("blip", 0.8 + wet.size() * 0.07)
	clicks += 1
	if clicks == 45:
		UI.button(panel_ref(), "Пусть Максим доделает", Rect2(340, 772, 360, 62), func(): done.emit(true))
	if won:
		Audio.sfx("success")
		get_tree().create_timer(1.1).timeout.connect(func(): done.emit(true))

func panel_ref() -> Panel:
	return board.get_parent()

func _process(d: float) -> void:
	for c in anim:
		anim[c] = move_toward(anim[c], 0.0, d * 10.0)
	board.queue_redraw()

func _draw_board() -> void:
	board.draw_line(Vector2(-60, CELL * 1.5), Vector2(0, CELL * 1.5), Color("e0952f"), 34.0)
	board.draw_line(Vector2(W * CELL, CELL * 2.5), Vector2(W * CELL + 60, CELL * 2.5), Color("e0952f") if won else Color("7d837c"), 34.0)
	for c in mask:
		var o := Vector2(c) * CELL
		board.draw_rect(Rect2(o + Vector2(3, 3), Vector2(CELL - 6, CELL - 6)), Color("3f4a3e"))
		for s in [Vector2(14, 14), Vector2(CELL - 14, 14), Vector2(14, CELL - 14), Vector2(CELL - 14, CELL - 14)]:
			board.draw_circle(o + s, 4.0, Color("8d9186"))
		board.draw_set_transform(o + Vector2(CELL, CELL) / 2.0, anim[c])
		var fill := Color("e0952f") if wet.has(c) else Color("8d938b")
		for pass_i in [[48.0, Color("1f241f")], [34.0, fill], [8.0, fill.lightened(0.35)]]:
			for k in DIRS:
				if mask[c] & k:
					board.draw_line(Vector2.ZERO, Vector2(DIRS[k]) * (CELL / 2.0), pass_i[1], pass_i[0])
			board.draw_circle(Vector2.ZERO, pass_i[0] / 2.0, pass_i[1])
		board.draw_set_transform(Vector2.ZERO)
