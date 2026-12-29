extends Control
# Комнаты: фон, люди, предметы, свет и активные зоны.
signal hot(id: String)
signal hover(text: String)
const UI := preload("res://scripts/ui.gd")
const Face := preload("res://scripts/face.gd")

class Hot extends Control:
	var over := false
	var reveal := false
	func _draw() -> void:
		if not (over or reveal):
			return
		var c := Color(1.0, 0.91, 0.62, 0.95 if over else 0.6)
		for corner in [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]:
			var dx := 30.0 if corner.x == 0 else -30.0
			var dy := 30.0 if corner.y == 0 else -30.0
			draw_polyline(PackedVector2Array([corner + Vector2(dx, 0), corner, corner + Vector2(0, dy)]), c, 5.0)

class Person extends Control:
	var id := ""
	var face: Control
	var t := randf() * 10.0
	func _process(d: float) -> void:
		t += d
		face.scale = Vector2(1.0, 1.0 + sin(t * 1.8) * 0.005)

# колонка: динамики качают в такт, летят ноты
class Speaker extends Node2D:
	var beat := 0.0
	var notes: Array = []
	func _process(d: float) -> void:
		var on: bool = Audio.spk_on() and Audio.spk_place == "kitchen"
		var peak := AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index("Speaker"), 0)
		beat = maxf(clampf((peak + 34.0) / 26.0, 0.0, 1.0) if on else 0.0, beat - d * 5.0)
		if on and randf() < d * 1.5:
			notes.append([Vector2(randf_range(-40.0, 40.0), -140.0), 0.0])
		for n in notes:
			n[1] += d
		notes = notes.filter(func(n): return n[1] < 2.0)
		queue_redraw()
	func _draw() -> void:
		var body := Rect2(-62, -138, 124, 138)
		draw_rect(body.grow(5), UI.INK)
		draw_rect(body, Color("8a5630"))
		draw_rect(Rect2(-52, -128, 104, 118), Color("2b2220"))
		for c in [[Vector2(0, -96), 19.0], [Vector2(0, -45), 31.0]]:
			var rad: float = c[1] * (1.0 + beat * 0.16)
			draw_circle(c[0], rad + 5.0, Color("c9c4b4"))
			draw_circle(c[0], rad, Color("43393a"))
			draw_circle(c[0], rad * 0.45, Color("15100f"))
		draw_circle(Vector2(42, -119), 4.5, Color("7fff8a") if Audio.spk_on() else Color("7a2a22"))
		for n in notes:
			var col := Color(1.0, 0.93, 0.68, 1.0 - n[1] / 2.0)
			var at: Vector2 = n[0] + Vector2(sin(n[1] * 4.0) * 14.0, -n[1] * 55.0)
			draw_circle(at, 8.0, col)
			draw_line(at + Vector2(7, 0), at + Vector2(7, -30), col, 3.0)
			draw_line(at + Vector2(7, -30), at + Vector2(20, -21), col, 3.0)

# вертушка анемометра
class Cups extends Node2D:
	var a := 0.0
	func _process(d: float) -> void:
		a += d * (9.0 if Game.flag("dark") else 3.5)
		queue_redraw()
	func _draw() -> void:
		for i in 3:
			var p := Vector2(cos(a + i * TAU / 3.0) * 52.0, sin(a + i * TAU / 3.0) * 12.0)
			draw_line(Vector2.ZERO, p, Color("c4ced8"), 4.0, true)
			draw_circle(p, 10.0, Color("24303f"))
			draw_circle(p + Vector2(-2, -2), 7.0, Color("d9e0e6"))

class Clock extends Node2D:
	var t := 0.0
	var ticks := 0
	func _process(d: float) -> void:
		t += d
		if t >= 1.0:
			t -= 1.0
			# во второй вечер секундная стрелка иногда «задумывается»
			if not (int(Game.s.month) > 1 and randf() < 0.15) and not Game.flag("clocks_stopped"):
				ticks += 1
				Audio.sfx("tick", 1.0 if ticks % 2 == 0 else 0.84, -7.0)
				queue_redraw()
	func _draw() -> void:
		var lag := 11 if Game.flag("night1") else 3
		lag += (int(Game.s.month) - 1) * 47
		var mins := 21 * 60 + 14 - lag + ticks / 60.0
		for h in [[mins / 720.0, 38.0, 8.0], [mins / 60.0, 58.0, 5.0]]:
			var v := Vector2.UP.rotated(fposmod(h[0], 1.0) * TAU)
			draw_line(-v * 8.0, v * h[1], UI.INK, h[2], true)
		draw_line(Vector2.ZERO, Vector2.UP.rotated(ticks * TAU / 60.0) * 66.0, UI.RED, 2.5, true)
		draw_circle(Vector2.ZERO, 7.0, UI.INK)

class Wheel extends Node2D:
	func _process(d: float) -> void:
		rotation += d * 7.0
	func _draw() -> void:
		draw_circle(Vector2.ZERO, 108.0, Color("2f3b29"))
		for i in 8:
			var v := Vector2.UP.rotated(i * TAU / 8.0)
			draw_line(v * 30.0, v * 105.0, Color("8f8b7e"), 18.0, true)
		draw_circle(Vector2.ZERO, 34.0, Color("b9b4a4"))
		draw_circle(Vector2(0, -16), 6.0, Color("4a4a40"))

# кто где находится вне особых сцен
const PLACES := {"kitchen": ["artem", "dasha"], "corridor": ["sonya"], "generator": ["maxim"], "radio": ["ilya"], "storeroom": ["pasha"], "medbay": ["vera"], "lab": ["nina", "kostya"], "photolab": ["lera"], "outside": ["timur"]}
const SPOT := {"artem": 1450, "dasha": 1650, "sonya": 1110, "maxim": 420, "ilya": 520, "pasha": 1150, "vera": 1100, "nina": 450, "kostya": 1450, "lera": 1250, "timur": 800}
var id := ""
var _hots: Array[Hot] = []
var _people := {}

static func people_in(rid: String) -> Array:
	var list: Array = PLACES.get(rid, []).duplicate()
	if rid == "kitchen":
		list.push_front("olya")
	if int(Game.s.month) == 1:
		# в первом месяце Паша дежурит в коридоре
		if rid == "storeroom":
			list.erase("pasha")
		if rid == "corridor":
			list.push_front("pasha")
		if Game.flag("dark"):
			list = list.filter(func(p): return p in ["olya", "maxim", "pasha"])
	return list

static func soft_dot(color: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, color)
	g.set_color(1, Color(color, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 128
	t.height = 128
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t

func build(room_id: String) -> void:
	clear()
	id = room_id
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	call("_" + room_id)

func clear() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_hots.clear()
	_people.clear()

func reveal(on: bool) -> void:
	for h in _hots:
		if h.reveal != on:
			h.reveal = on
			h.queue_redraw()

func _bg(n: String) -> void:
	UI.image(self, UI.art(n), Rect2(0, 0, 1920, 1080))

func _sky(r: Rect2) -> void:
	UI.shader(self, r, "sky", {"size_px": r.size})

func _glow(pos: Vector2, radius: float, alpha := 0.28) -> void:
	if Game.flag("dark"):
		return
	var s := Sprite2D.new()
	s.texture = soft_dot(Color(1.0, 0.78, 0.38, alpha))
	s.position = pos
	s.scale = Vector2.ONE * radius / 64.0
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = m
	add_child(s)
	var tw := s.create_tween().set_loops()
	tw.tween_property(s, "modulate:a", 0.85, randf_range(1.2, 2.2))
	tw.tween_property(s, "modulate:a", 1.0, randf_range(0.1, 0.4))

func _particles(pos: Vector2, amount: int, life: float, box: Vector2, rise: float, sc: float, alpha: float) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.texture = soft_dot(Color(1, 1, 1, alpha))
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = box
	p.direction = Vector2.UP
	p.spread = 25.0
	p.gravity = Vector2(0, -rise * 0.3)
	p.initial_velocity_min = rise * 0.5
	p.initial_velocity_max = rise
	p.scale_amount_min = sc * 0.5
	p.scale_amount_max = sc
	add_child(p)

func _plate(r: Rect2, text: String, fs := 19) -> void:
	UI.label(self, text, r, fs, UI.INK, UI.TITLE, true)

func _hot(hid: String, text: String, r: Rect2) -> void:
	var h := Hot.new()
	h.position = r.position
	h.size = r.size
	h.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_child(h)
	_hots.append(h)
	h.mouse_entered.connect(func():
		h.over = true
		h.queue_redraw()
		if _people.has(hid):
			_people[hid].modulate = Color(1.15, 1.12, 1.05)
		Audio.sfx("hover", 1.0, -6.0)
		hover.emit(text))
	h.mouse_exited.connect(func():
		h.over = false
		h.queue_redraw()
		if _people.has(hid):
			_people[hid].modulate = Color.WHITE
		hover.emit(""))
	h.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			hot.emit(hid))

func _person(pid: String, x: float) -> void:
	var p := Person.new()
	p.id = pid
	p.position = Vector2(x - 240, 385)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.face = Face.new().setup(pid)
	p.face.pivot_offset = Vector2(240, 700)
	p.add_child(p.face)
	add_child(p)
	_people[pid] = p

func _person_hots() -> void:
	for pid in _people:
		var p: Control = _people[pid]
		var tall := 190.0 if p.scale.x > 1.0 else 0.0
		_hot(pid, Game.PEOPLE[pid][0] + ": поговорить", Rect2(p.position + Vector2(100, 40) * p.scale, Vector2(280, 410 + tall) * p.scale))

func face_of(pid: String) -> Control:
	return _people[pid].face if _people.has(pid) else null

func _kitchen() -> void:
	_bg("kitchen")
	_sky(Rect2(764, 149, 432, 342))
	var clock := Clock.new()
	clock.position = Vector2(1330, 182)
	add_child(clock)
	UI.label(self, "Дежурства", Rect2(1476, 240, 220, 40), 31, UI.RED, UI.TITLE)
	UI.label(self, "Пн: Оля\nВт: Максим\nСр: Паша\nЧт: ты", Rect2(1478, 298, 220, 190), 25)
	_plate(Rect2(1777, 276, 90, 46), "ХОЛЛ", 18)
	var here := people_in("kitchen")
	if not Game.flag("intro_done"):
		_person("artem", 1400)
		_person("maxim", 1625)
		_person("ilya", 300)
	else:
		for pid in here:
			if pid != "olya":
				_person(pid, SPOT[pid])
	for p in _people.values():
		p.position.y -= 40
		p.clip_contents = true  # ниже скатерти фигуры не видны
		p.size = Vector2(480, 530)
	UI.image(self, UI.art("table"), Rect2(0, 0, 1920, 1080))
	_person("olya", 520)  # повариха стоит перед столом, ближе к нам
	_people["olya"].scale = Vector2(1.15, 1.15)
	_people["olya"].position = Vector2(520 - 276, 1085 - 805)
	_particles(Vector2(964, 586), 14, 2.6, Vector2(3, 2), 45.0, 0.45, 0.22)
	_glow(Vector2(682, 140), 420.0)
	_particles(Vector2(682, 420), 26, 7.0, Vector2(220, 260), 9.0, 0.06, 0.55)
	_hot("clock", "Часы", Rect2(1240, 92, 180, 180))
	_hot("carpet", "Ковёр", Rect2(108, 122, 504, 385))
	_hot("window", "Окно", Rect2(752, 138, 456, 366))
	_hot("roster", "График дежурств", Rect2(1455, 215, 250, 240))
	_hot("cupboard", "Буфет", Rect2(30, 578, 280, 227))
	var sp := Speaker.new()
	sp.position = Vector2(250, 576)
	add_child(sp)
	_hot("speaker", "Колонка", Rect2(186, 436, 130, 142))
	_person_hots()
	_hot("go_corridor", "Выйти в коридор", Rect2(1752, 230, 140, 580))
	_hot("kettle", "Чайник", Rect2(752, 575, 185, 130))
	_hot("kradio", "Приёмник", Rect2(942, 550, 336, 150))

func _corridor() -> void:
	_bg("corridor")
	_sky(Rect2(353, 218, 44, 74))
	_plate(Rect2(130, 281, 141, 46), "КУХНЯ")
	_plate(Rect2(470, 281, 141, 46), "РАДИО")
	_plate(Rect2(1290, 281, 141, 46), "ДИЗЕЛЬ")
	_plate(Rect2(1650, 281, 141, 46), "ЖИЛОЙ")
	UI.label(self, "БЕРЕГИ ТЕПЛО!", Rect2(682, 102, 536, 106), 52, UI.RED, UI.TITLE, true)
	for x in [260, 960, 1660]:
		_glow(Vector2(x, 90), 330.0, 0.22)
	_hot("parkas", "Тулупы и валенки", Rect2(735, 295, 430, 330))
	_hot("poster", "Плакат", Rect2(670, 90, 560, 130))
	_hot("aid", "Аптечка", Rect2(1500, 340, 90, 100))
	_hot("go_kitchen", "Кухня", Rect2(90, 235, 220, 575))
	_hot("go_radio", "Радиорубка", Rect2(430, 235, 220, 575))
	_hot("go_generator", "Генераторная", Rect2(1250, 235, 220, 575))
	_hot("bed", "Жилой отсек: лечь спать", Rect2(1610, 235, 220, 575))
	_place()

func _place() -> void:
	if Game.flag("intro_done"):
		for pid in people_in(id):
			_person(pid, 780 if pid == "pasha" and id == "corridor" else SPOT[pid])
	_person_hots()

func _exit() -> void:
	_plate(Rect2(1777, 276, 90, 46), "ХОЛЛ", 18)
	_hot("go_corridor", "Выйти в коридор", Rect2(1752, 230, 140, 580))

func _storeroom() -> void:
	_bg("storeroom")
	_glow(Vector2(900, 100), 460.0, 0.2)
	_hot("lock", "Замок кладовой", Rect2(1690, 250, 200, 560))
	_hot("ledger", "Ведомость", Rect2(1360, 570, 260, 240))
	_hot("stash", "Мешки", Rect2(75, 590, 400, 220))
	_hot("shelfbox", "Стеллажи", Rect2(540, 170, 970, 420))
	_plate(Rect2(1700, 190, 180, 40), "КЛАДОВАЯ", 20)
	_hot("go_corridor", "Выйти в коридор", Rect2(0, 200, 70, 600))
	if int(Game.s.month) >= 2 and Game.flag("c_box"):
		var ghost := ColorRect.new()
		ghost.color = Color(0.66, 0.48, 0.24, 0.35)
		ghost.position = Vector2(1150, 660)
		ghost.size = Vector2(150, 100)
		ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(ghost)
		ghost.create_tween().set_loops().tween_property(ghost, "position:x", 940.0, 4.0).set_trans(Tween.TRANS_SINE)
	_place()

func _medbay() -> void:
	_bg("medbay")
	_exit()
	_glow(Vector2(870, 100), 400.0, 0.2)
	_hot("medcab", "Шкаф с ампулами", Rect2(1420, 200, 300, 610))
	_hot("cot", "Кушетка", Rect2(60, 600, 520, 210))
	_place()

func _lab() -> void:
	_bg("lab")
	_exit()
	_glow(Vector2(980, 520), 300.0, 0.14)
	_hot("monitor", "Монитор", Rect2(810, 400, 340, 260))
	_hot("samples", "Образцы", Rect2(70, 590, 390, 215))
	_place()

func _photolab() -> void:
	_bg("photolab")
	_exit()
	_glow(Vector2(1500, 150), 420.0, 0.3)
	_hot("photos", "Снимки", Rect2(100, 180, 1100, 200))
	_hot("trays", "Проявитель", Rect2(260, 650, 720, 100))
	_place()

func _outside() -> void:
	_sky(Rect2(0, 0, 1920, 1080))
	get_child(get_child_count() - 1).material.set_shader_parameter("mullions", 0.0)
	get_child(get_child_count() - 1).material.set_shader_parameter("hills", 0.0)
	_bg("outside")
	UI.label(self, "СТАНЦИЯ «ПОЛЯРНАЯ»", Rect2(1470, 344, 218, 26), 14, UI.PAPER, UI.TITLE, true)
	var cups := Cups.new()
	cups.position = Vector2(1165, 146)
	add_child(cups)
	_glow(Vector2(1578, 450), 250.0, 0.22)
	_particles(Vector2(250, 512), 18, 3.5, Vector2(4, 4), 40.0, 0.7, 0.22)
	_hot("mast", "Метеомачта", Rect2(1085, 130, 170, 720))
	_hot("crawler", "Вездеход", Rect2(70, 565, 640, 335))
	_hot("go_corridor", "Шлюз: вернуться в тепло", Rect2(1410, 390, 280, 320))
	_place()
	UI.shader(self, Rect2(0, 0, 1920, 1080), "snowfall", {"storm": 1.0 if Game.flag("dark") else 0.0})

func _common() -> void:
	_bg("common")
	_hot("portrait", "Фото прошлой смены", Rect2(840, 110, 240, 170))
	if Game.s.stage == "reveal":
		_person("stranger", 960)
		_people["stranger"].position.y = 340

func _generator() -> void:
	_bg("generator")
	if not Game.flag("dark"):
		var w := Wheel.new()
		w.position = Vector2(1180, 610)
		add_child(w)
		_particles(Vector2(1010, 330), 16, 3.0, Vector2(8, 4), 50.0, 0.8, 0.12)
	_glow(Vector2(960, 180), 520.0, 0.14)
	_plate(Rect2(63, 226, 84, 46), "ХОЛЛ", 18)
	for i in 4:
		UI.label(self, ["грев", "топл", "возд", "пуск"][i], Rect2(1490 + i * 70, 640, 70, 26), 17, UI.INK, UI.MONO, true)
	_hot("go_corridor", "Выйти в коридор", Rect2(40, 180, 130, 330))
	_hot("gnote", "Записка", Rect2(360, 250, 150, 180))
	_hot("barrels", "Бочки", Rect2(60, 570, 290, 240))
	_hot("engine", "Дизель", Rect2(560, 390, 780, 420))
	_hot("panel", "Щит пуска", Rect2(1470, 360, 340, 330))
	_hot("cable", "Стена за дизелем", Rect2(1360, 720, 130, 90))
	if int(Game.s.month) == 1 and Game.flag("dark"):
		var line := Line2D.new()
		line.points = PackedVector2Array([Vector2(1340, 770), Vector2(1400, 790), Vector2(1440, 750), Vector2(1470, 752)])
		line.width = 16.0
		line.default_color = Color("14120f")
		add_child(line)
	_place()

func _radio() -> void:
	_bg("radio")
	_sky(Rect2(1334, 164, 352, 272))
	_plate(Rect2(1777, 276, 90, 46), "ХОЛЛ", 18)
	_glow(Vector2(690, 575), 200.0, 0.4)
	_hot("map", "Карта Арктики", Rect2(120, 130, 520, 380))
	_hot("rack", "Радиостанция", Rect2(680, 300, 580, 390))
	_hot("window", "Окно", Rect2(1320, 150, 380, 300))
	_hot("go_corridor", "Выйти в коридор", Rect2(1752, 230, 140, 580))
	_place()
