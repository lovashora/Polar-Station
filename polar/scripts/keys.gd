extends "res://scripts/modal.gd"
# Испытание 2: один ключ в трёх комнатах. Поворот в одной меняет остальные (по модулю 4).
const EFFECT := [[1, 2, 0], [0, 1, 1], [1, 0, 1]]
const GOAL := [0, 1, 3]
var state := [0, 0, 0]
var shown := [0.0, 0.0, 0.0]
var view: Control
var msg: Label
var presses := 0
var matched := [false, false, false]
var team: Array = []
var won := false

func _ready() -> void:
	locked = true
	team = Game.s.team
	var p := frame("Один ключ в трёх местах", Rect2(200, 100, 1520, 880))
	msg = UI.label(p, "Ключ должен совпасть со всеми тремя пазами сразу. Поворот в одной комнате крутит его и в других.", Rect2(60, 90, 1400, 90), 27, UI.INK, UI.MONO, true)
	view = Control.new()
	view.size = Vector2(1520, 880)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(view)
	view.draw.connect(_draw_rooms)
	for i in 3:
		var n: int = i
		UI.button(p, "Повернуть здесь", Rect2(80 + i * 480, 700, 400, 80), func(): _turn(n))
	while _solved() or presses == 0:
		presses = 1
		for k in 6:
			_apply(randi() % 3)
	presses = 0
	for i in 3:
		shown[i] = state[i] * PI / 2.0
		matched[i] = state[i] == GOAL[i]

func _apply(i: int) -> void:
	for k in 3:
		state[k] = (state[k] + EFFECT[i][k]) % 4

func _solved() -> bool:
	return state == GOAL

func _turn(i: int) -> void:
	if won:
		return
	_apply(i)
	presses += 1
	Audio.sfx("lever", 1.0 + i * 0.12)
	for k in 3:
		var now: bool = state[k] == GOAL[k]
		if now and not matched[k]:
			Audio.sfx("metal", 1.0 + k * 0.25)
			if not team.is_empty():
				msg.text = "%s: «Щелчок! В комнате %d совпало»." % [Game.PEOPLE[team[k % team.size()]][0], k + 1]
		matched[k] = now
	if presses % 9 == 0 and not _solved():
		var best := _next_move()
		var who: String = team[presses / 9 % team.size()] if not team.is_empty() else "nina"
		msg.text = "%s: «Дайте договорить. Мне отсюда видно: поверните в комнате %d»." % [Game.PEOPLE[who][0], best + 1]
	if _solved():
		won = true
		msg.text = "Три паза, один ключ. Замок открывается в трёх комнатах разом."
		Audio.sfx("success")
		finish_later(1.8)

# кратчайший путь к решению: первый ход
func _next_move() -> int:
	var queue: Array = [[state.duplicate(), -1]]
	var seen := {str(state): true}
	while not queue.is_empty():
		var cur: Array = queue.pop_front()
		for i in 3:
			var n: Array = [0, 0, 0]
			for k in 3:
				n[k] = (cur[0][k] + EFFECT[i][k]) % 4
			var first: int = i if cur[1] < 0 else cur[1]
			if n == GOAL:
				return first
			if not seen.has(str(n)):
				seen[str(n)] = true
				queue.append([n, first])
	return 0

func _process(d: float) -> void:
	for i in 3:
		var want: float = state[i] * PI / 2.0
		shown[i] = lerp_angle(shown[i], want, minf(1.0, d * 10.0))
	view.queue_redraw()

func _key(at: Vector2, a: float, col: Color, w: float) -> void:
	view.draw_set_transform(at, a)
	view.draw_arc(Vector2(0, -70), 42.0, 0, TAU, 32, col, w)
	view.draw_line(Vector2(0, -28), Vector2(0, 110), col, w)
	view.draw_line(Vector2(0, 70), Vector2(48, 70), col, w)
	view.draw_line(Vector2(0, 105), Vector2(34, 105), col, w)
	view.draw_set_transform(Vector2.ZERO)

func _draw_rooms() -> void:
	for i in 3:
		var r := Rect2(80 + i * 480, 210, 400, 460)
		view.draw_rect(r, [Color("2f3c4e"), Color("3d4a36"), Color("4a2f33")][i])
		view.draw_rect(r, Color("e0952f") if matched[i] else UI.INK, false, 10.0)
		var c := r.get_center() + Vector2(0, 0)
		view.draw_circle(c, 160.0, Color(0, 0, 0, 0.25))
		_key(c, GOAL[i] * PI / 2.0, Color(1, 1, 1, 0.22), 30.0)
		_key(c, shown[i], UI.INK, 24.0)
		_key(c, shown[i], Color("d9a550"), 14.0)
		view.draw_string(UI.TITLE, r.position + Vector2(20, 40), "Комната %d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, UI.PAPER)
