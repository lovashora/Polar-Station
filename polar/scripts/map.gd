extends "res://scripts/modal.gd"
# План станции: лист под углом на столе, фишки людей, подсветка комнат.
const Room := preload("res://scripts/room.gd")
const NAMES := {"kitchen": "Кухня", "corridor": "Коридор", "radio": "Радиорубка", "generator": "Дизельная", "storeroom": "Склад", "medbay": "Медпункт", "lab": "Лаборатория", "photolab": "Фотолаборатория", "outside": "Метеоплощадка"}
var target := ""
var hovered := ""
var rooms := {}
var dots: Array = []
var overlay: Control
var tip: Label

func _ready() -> void:
	size = Vector2(1920, 1080)
	UI.image(self, UI.art("map"), Rect2(0, 0, 1920, 1080))
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/map.json"))
	for rid in data:
		var poly := PackedVector2Array()
		for p in data[rid].poly:
			poly.append(Vector2(p[0], p[1]))
		rooms[rid] = {"poly": poly, "center": Vector2(data[rid].center[0], data[rid].center[1])}
	for rid in rooms:
		var here: Array = Room.people_in(rid)
		var step := 66.0 if rid != "outside" else 56.0
		for i in here.size():
			var at: Vector2 = rooms[rid].center + Vector2((i - (here.size() - 1) / 2.0) * step, 16)
			var token := UI.panel(self, Rect2(at - Vector2(31, 31), Vector2(62, 62)), UI.box(UI.PAPER, UI.INK, 3, 31, 0))
			token.mouse_filter = Control.MOUSE_FILTER_IGNORE
			token.clip_contents = true
			UI.image(token, UI.head(here[i]), Rect2(3, 3, 56, 58))
			if Game.flag("evening_open") and not Game.flag("spent_" + here[i]):
				dots.append(at + Vector2(24, -24))
	overlay = Control.new()
	overlay.size = size
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	overlay.draw.connect(_draw_marks)
	tip = UI.label(self, "", Rect2(560, 32, 800, 56), 30, UI.PAPER, UI.TITLE, true)
	UI.label(self, "Выберите комнату. Красная точка: с человеком ещё можно провести вечер.", Rect2(360, 1030, 1200, 40), 21, UI.PAPER, UI.MONO, true)
	UI.button(self, "Убрать карту", Rect2(1620, 30, 260, 64), func(): done.emit(false))
	Audio.sfx("paper")

func _draw_marks() -> void:
	if hovered != "":
		var poly: PackedVector2Array = rooms[hovered].poly
		overlay.draw_colored_polygon(poly, Color(0.95, 0.66, 0.2, 0.28))
		var loop := poly.duplicate()
		loop.append(poly[0])
		overlay.draw_polyline(loop, Color("a62b20"), 5.0, true)
	for d in dots:
		overlay.draw_circle(d, 11.0, UI.PAPER)
		overlay.draw_circle(d, 8.0, Color("b7332a"))
	if rooms.has(Game.s.room):
		# булавка «вы здесь»
		var at: Vector2 = rooms[Game.s.room].center + Vector2(0, -34 + sin(Time.get_ticks_msec() / 250.0) * 6.0)
		overlay.draw_line(at, at + Vector2(0, 26), UI.INK, 3.0, true)
		overlay.draw_circle(at, 14.0, Color("a62b20"))
		overlay.draw_circle(at + Vector2(-4, -4), 4.0, Color(1, 0.8, 0.7))

func _room_at(p: Vector2) -> String:
	for rid in rooms:
		if Geometry2D.is_point_in_polygon(p, rooms[rid].poly):
			return rid
	return ""

func _process(_d: float) -> void:
	overlay.queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var now := _room_at(e.position)
		if now != hovered:
			hovered = now
			tip.text = NAMES.get(now, "")
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if now != "" else Control.CURSOR_ARROW
			if now != "":
				Audio.sfx("hover", 1.0, -4.0)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var rid := _room_at(e.position)
		if rid != "":
			target = rid
			done.emit(true)
