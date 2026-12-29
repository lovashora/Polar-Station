extends Control
# Испытание 1: «Кривой склад». У каждой точки есть четвёртая координата w;
# управление одно: поворот в плоскости x–w. Дверь собирается только с одной точки в одном положении.
signal done(ok: bool)
const UI := preload("res://scripts/ui.gd")
const F := 1050.0
const CENTER := Vector2(960, 470)
const EYE := 1.7
const CAMS := [-2.4, -1.2, 0.0, 1.2, 2.4]
const GOAL_CAM := 3
const GOAL_ROT := 2
const STEP := TAU / 3.0  # три устойчивых состояния
const REF_Z := 9.6
const ROMAN := ["I", "II", "III"]
const Data := preload("res://scripts/final_data.gd")
var mode := "demo"  # demo, tutorial, trial
var locked := false
var ghost := 0.0

var cam_i := 1
var rot_i := 0
var cam_x := -1.2
var theta := 0.0
var moves := 0
var solved := false
var busy := false
var segs: Array = []   # [a: Vector3, b: Vector3, w, цель_a, цель_b]
var boxes: Array = []  # [x, y, z, w, sx, sy, sz, цвет]
var view: Control
var hint: Label
var state_label: Label
var err := 1000.0
var glow := 0.0
var time := 0.0

func _ready() -> void:
	size = Vector2(1920, 1080)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1906
	view = Control.new()
	view.size = size
	view.mouse_default_cursor_shape = Control.CURSOR_ARROW
	add_child(view)
	view.draw.connect(_draw_room)
	view.gui_input.connect(_view_input)
	# дверной проём в виртуальной плоскости REF_Z
	var pts := [Vector2(0.4, 0.0), Vector2(0.4, 1.3), Vector2(0.4, 2.6), Vector2(1.1, 2.6), Vector2(1.8, 2.6), Vector2(1.8, 1.3), Vector2(1.8, 0.0), Vector2(1.1, 0.0), Vector2(0.4, 0.0)]
	var depths := [5.2, 7.8, 6.1, 8.6, 4.8, 7.0, 5.7, 8.1]
	var ws := [1.7, -1.1, 0.8, -1.9, 1.3, -0.6, -1.5, 2.0]
	for i in 8:
		var k: float = depths[i] / REF_Z
		var ends: Array = []
		var goals: Array = []
		for q in [pts[i], pts[i + 1]]:
			var cx: float = CAMS[GOAL_CAM]
			ends.append(Vector3(cx + (q.x - cx) * k, EYE + (q.y - EYE) * k, depths[i]))
			goals.append(CENTER + Vector2(q.x - cx, EYE - q.y) * F / REF_Z)
		segs.append([ends[0], ends[1], ws[i], goals[0], goals[1]])
	# стеллажи и ящики
	for side in [-1.0, 1.0]:
		for z in [5.0, 7.6]:
			for y in [0.9, 1.9]:
				boxes.append([side * 4.1 - 0.6, y, z, rng.randf_range(-0.5, 0.5), 1.2, 0.09, 1.7, Color("8a6340")])
				boxes.append([side * 4.1 - 0.4, y + 0.09, z + rng.randf_range(0.2, 0.9), rng.randf_range(-1.0, 1.0), 0.7, 0.5, 0.6, Color("a8793e")])
	for i in 7:
		var s := rng.randf_range(0.6, 1.0)
		boxes.append([rng.randf_range(-3.4, 2.6), 0.0, rng.randf_range(5.0, 9.0), rng.randf_range(-2.6, 2.6), s, s * 0.8, s, [Color("9a6b3a"), Color("566d70"), Color("7a3f34"), Color("6e6a3e")][i % 4]])
	UI.label(self, "Комната, которую можно повернуть" if mode == "tutorial" else "Кривой склад", Rect2(60, 34, 1500, 60), 46, UI.PAPER, UI.TITLE)
	hint = UI.label(self, "Выход виден только с одной точки. Встаньте куда нужно и поверните склад по четвёртой оси.", Rect2(60, 100, 1400, 70), 24, Color("c9d6e8"))
	if mode == "demo":
		UI.button(self, "Выйти", Rect2(1720, 34, 140, 62), func(): done.emit(solved))
	else:
		UI.button(self, "Фото Леры", Rect2(1640, 34, 220, 62), func():
			Audio.sfx("paper")
			create_tween().tween_property(self, "ghost", 0.0, 4.0).from(1.0))
	if mode == "tutorial":
		cam_i = GOAL_CAM
		cam_x = CAMS[GOAL_CAM]
		hint.text = "Поверните комнату по четвёртой оси и найдите положение, в котором появится дверь."
	else:
		UI.button(self, "Шаг влево (A)", Rect2(60, 970, 300, 74), func(): _walk(cam_i - 1))
		UI.button(self, "Шаг вправо (D)", Rect2(376, 970, 300, 74), func(): _walk(cam_i + 1))
	UI.button(self, "Повернуть назад (Q)", Rect2(1150, 970, 340, 74), func(): _turn(-1))
	UI.button(self, "Повернуть вперёд (E)", Rect2(1506, 970, 354, 74), func(): _turn(1))
	state_label = UI.label(self, "", Rect2(720, 978, 390, 60), 30, UI.PAPER, UI.TITLE, true)
	_update_state()
	Audio.scene({"drone": 0.3, "amb_wind": 0.2})

func _update_state() -> void:
	state_label.text = "Положение " + ROMAN[posmod(rot_i, 3)]

func _count() -> void:
	moves += 1
	if mode == "trial" and moves % 7 == 3 and not Game.s.team.is_empty():
		var who: String = Game.s.team[moves / 7 % Game.s.team.size()]
		hint.text = "%s: «%s»" % [Game.PEOPLE[who][0], Data.HINT[who]]
		return
	if moves == 14:
		hint.text = "Дверь не спрятана, она разобрана на части. Слушайте гул: чем он выше, тем вы ближе."
	elif moves == 30:
		hint.text = "Попробуйте встать правее середины и пройти все четыре положения."

func _walk(i: int) -> void:
	if mode == "tutorial" or solved or busy or i < 0 or i >= CAMS.size() or i == cam_i:
		return
	cam_i = i
	busy = true
	Audio.sfx("step", randf_range(0.9, 1.1))
	var tw := create_tween()
	tw.tween_property(self, "cam_x", CAMS[i], 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): busy = false)
	_count()

func _turn(d: int) -> void:
	if solved or busy:
		return
	rot_i += d
	busy = true
	Audio.sfx("rotate4d", 1.0 if d > 0 else 0.85)
	var tw := create_tween()
	tw.tween_property(self, "theta", rot_i * STEP, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func(): busy = false)
	_update_state()
	_count()

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.echo:
		return
	match e.physical_keycode:
		KEY_A, KEY_LEFT: _walk(cam_i - 1)
		KEY_D, KEY_RIGHT: _walk(cam_i + 1)
		KEY_Q: _turn(-1)
		KEY_E: _turn(1)

func _view_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed):
		return
	if e.button_index == MOUSE_BUTTON_WHEEL_UP:
		_turn(1)
	elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_turn(-1)
	elif e.button_index == MOUSE_BUTTON_LEFT:
		if solved and Rect2(segs[2][3], Vector2.ZERO).expand(segs[6][3]).has_point(e.position):
			_finish()
		for i in CAMS.size():
			if e.position.distance_to(_project(Vector3(CAMS[i], 0.0, 4.6))) < 45.0:
				_walk(i)

func _project(p: Vector3) -> Vector2:
	return CENTER + Vector2(p.x - cam_x, EYE - p.y) * F / maxf(p.z, 0.5)

# положение отрезка при текущем повороте: [a, b, w]
func _turned(s: Array) -> Array:
	var d := theta - GOAL_ROT * STEP
	var a: Vector3 = s[0]
	var b: Vector3 = s[1]
	var w: float = s[2]
	var mid := (a.x + b.x) / 2.0
	var shift := mid * cos(d) - w * sin(d) - mid
	return [a + Vector3(shift, 0, 0), b + Vector3(shift, 0, 0), mid * sin(d) + w * cos(d)]

func _poly(pts: Array, col: Color) -> void:
	var out := PackedVector2Array()
	for p in pts:
		out.append(_project(p))
	view.draw_colored_polygon(out, col)

func _line3(a: Vector3, b: Vector3, col: Color, w := 2.0) -> void:
	view.draw_line(_project(a), _project(b), col, w, true)

func _draw_room() -> void:
	var tint := Color.from_hsv(0.58 + 0.12 * sin(theta), 0.45, 0.16)
	view.draw_rect(Rect2(Vector2.ZERO, size), tint)
	# сама комната тоже меняет форму
	var back := 10.0 - 1.4 * pow(sin(theta), 2.0)
	var hw := 5.0 + 0.7 * sin(theta)
	var hh := 4.2 - 0.5 * pow(sin(theta / 2.0), 2.0)
	var n := 3.0
	_poly([Vector3(-hw, hh, back), Vector3(hw, hh, back), Vector3(hw, 0, back), Vector3(-hw, 0, back)], tint.lightened(0.2))
	_poly([Vector3(-hw, 0, back), Vector3(hw, 0, back), Vector3(hw, 0, n), Vector3(-hw, 0, n)], Color("3f2f25").lerp(tint, 0.25))
	for side in [-1.0, 1.0]:
		var x: float = side * hw
		_poly([Vector3(x, hh, back), Vector3(x, hh, n), Vector3(x, 0, n), Vector3(x, 0, back)], tint.lightened(0.1))
	var line := Color(0.75, 0.85, 1.0, 0.14)
	for i in range(-5, 6):
		_line3(Vector3(i * hw / 5.0, 0, n), Vector3(i * hw / 5.0, 0, back), line)
		_line3(Vector3(i * hw / 5.0, 0, back), Vector3(i * hw / 5.0, hh, back), line)
	for z in range(4, 10):
		_line3(Vector3(-hw, 0, z), Vector3(hw, 0, z), line)
		_line3(Vector3(-hw, 0, z), Vector3(-hw, hh, z), line)
		_line3(Vector3(hw, 0, z), Vector3(hw, hh, z), line)
	# метки, где можно встать
	for i in CAMS.size():
		var m := _project(Vector3(CAMS[i], 0.0, 4.6))
		view.draw_set_transform(m, 0.0, Vector2(1.0, 0.4))
		view.draw_circle(Vector2.ZERO, 36.0, Color(1.0, 0.85, 0.5, 0.75 if i == cam_i else 0.2))
		view.draw_arc(Vector2.ZERO, 40.0, 0, TAU, 32, Color(1.0, 0.9, 0.65, 0.7), 4.0)
		view.draw_set_transform(Vector2.ZERO)
	var items: Array = []
	for b in boxes:
		var x0: float = b[0] + b[4] / 2.0
		var x: float = x0 * cos(theta) - b[3] * sin(theta)
		var w: float = x0 * sin(theta) + b[3] * cos(theta)
		items.append([b[2] + b[6] / 2.0, 0, b, x, w])
	for s in segs:
		var t := _turned(s)
		items.append([t[0].z, 1, t])
	items.sort_custom(func(a, b): return a[0] > b[0])
	for it in items:
		if it[1] == 0:
			_draw_box(it[2], clampf(it[3], -hw + 0.3, hw - 0.3), it[4])
		else:
			var t: Array = it[2]
			var a := _project(t[0])
			var b := _project(t[1])
			var al := clampf(1.1 - absf(t[2]) * 0.3, 0.3, 1.0)
			var th: float = F * 0.11 / t[0].z
			view.draw_line(a, b, Color(1.0, 0.75, 0.3, al * 0.18), th * 2.4, true)
			view.draw_line(a, b, Color(0.83, 0.62, 0.32, al), th, true)
			view.draw_line(a, b, Color(1.0, 0.92, 0.65, al), th * 0.3, true)
	if ghost > 0.0:
		view.draw_rect(Rect2(segs[2][3], Vector2.ZERO).expand(segs[6][3]), Color(1, 1, 1, ghost * 0.6), false, 6.0)
	if glow > 0.0:
		var r := Rect2(segs[2][3], Vector2.ZERO).expand(segs[6][3])
		view.draw_rect(r.grow(18.0 + sin(time * 3.0) * 5.0), Color(1.0, 0.85, 0.5, glow * 0.18))
		view.draw_rect(r, Color(1.0, 0.93, 0.72, glow * 0.92))
		view.draw_rect(r, Color(0.45, 0.28, 0.12, glow), false, 12.0)

func _draw_box(b: Array, cx: float, w: float) -> void:
	var k := 1.0 - minf(absf(w), 4.0) * 0.07
	var sx: float = b[4] * k
	var x0 := cx - sx / 2.0
	var x1 := cx + sx / 2.0
	var y0: float = b[1]
	var y1: float = y0 + b[5] * k
	var z0: float = b[2]
	var z1: float = z0 + b[6] * k
	var c: Color = b[7]
	c.a = clampf(1.15 - absf(w) * 0.25, 0.22, 1.0)
	if cam_x < x0:
		_poly([Vector3(x0, y1, z0), Vector3(x0, y1, z1), Vector3(x0, y0, z1), Vector3(x0, y0, z0)], c.darkened(0.35))
	elif cam_x > x1:
		_poly([Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x1, y0, z1), Vector3(x1, y0, z0)], c.darkened(0.35))
	if y1 < EYE - 0.02:
		_poly([Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1)], c.lightened(0.18))
	elif y0 > EYE + 0.02:
		_poly([Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1)], c.darkened(0.5))
	_poly([Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y0, z0), Vector3(x0, y0, z0)], c)
	var edge := Color(0, 0, 0, c.a * 0.5)
	_line3(Vector3(x0, y1, z0), Vector3(x1, y1, z0), edge)
	_line3(Vector3(x0, y0, z0), Vector3(x1, y1, z0), edge)

func _process(d: float) -> void:
	time += d
	var total := 0.0
	for s in segs:
		var t := _turned(s)
		total += _project(t[0]).distance_to(s[3]) + _project(t[1]).distance_to(s[4])
	err = total / 16.0
	var close := clampf(1.0 - err / 260.0, 0.0, 1.0)
	Audio.loop("drone", 0.2 + close * 0.5, 0.2)
	Audio.pitch("drone", 0.75 + close * 0.75)
	if not solved and not busy and err < 4.0:
		solved = true
		Audio.sfx("chime")
		Audio.sfx("success")
		hint.text = "Дверь собралась. Нажмите на неё."
		create_tween().tween_property(self, "glow", 1.0, 1.2)
	view.queue_redraw()

func _finish() -> void:
	Audio.sfx("door")
	var p := UI.panel(self, Rect2(560, 330, 800, 340), UI.box(UI.PAPER, UI.INK, 6))
	UI.label(p, "Выход найден", Rect2(0, 34, 800, 60), 46, UI.RED, UI.TITLE, true)
	UI.label(p, "Он всё время был здесь. Просто с любой другой точки это были только доски.\n\nХодов: %d" % moves, Rect2(50, 110, 700, 120), 24, UI.INK, UI.MONO, true)
	UI.button(p, "Дальше", Rect2(270, 248, 260, 64), func(): done.emit(true))
