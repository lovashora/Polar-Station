extends "res://scripts/modal.gd"
# Месяц 3: белая мгла. Колокольчик на леске звучит тем чаще и выше, чем ближе.
var target := Vector2.ZERO
var found := 0
var timer := 0.0
var field: Control
var msg: Label
var close := 0.0

func _ready() -> void:
	locked = true
	size = Vector2(1920, 1080)
	UI.shader(self, Rect2(0, 0, 1920, 1080), "sky", {"size_px": size, "mullions": 0.0, "hills": 0.0})
	UI.rect(self, Rect2(0, 0, 1920, 1080), Color(0.82, 0.87, 0.93, 0.78))
	field = Control.new()
	field.size = size
	add_child(field)
	field.draw.connect(_draw_field)
	field.gui_input.connect(_click)
	msg = UI.label(self, "Ничего не видно. Водите мышью и слушайте колокольчик. Щёлкните там, где он звенит чаще всего.", Rect2(260, 130, 1400, 90), 28, UI.INK, UI.MONO, true)
	_new_target()

func _new_target() -> void:
	target = Vector2(randf_range(250, 1670), randf_range(230, 900))

func _process(d: float) -> void:
	var dist := field.get_local_mouse_position().distance_to(target)
	close = clampf(1.0 - dist / 900.0, 0.0, 1.0)
	timer -= d
	if timer <= 0.0 and found < 3:
		timer = lerpf(1.3, 0.18, close * close)
		Audio.sfx("metal", 0.7 + close * 1.1, -14.0 + close * 12.0)
	field.queue_redraw()

func _click(e: InputEvent) -> void:
	if found >= 3 or not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	if e.position.distance_to(target) > 120.0:
		Audio.sfx("step", 0.8)
		return
	found += 1
	Audio.sfx("success")
	msg.text = ["Леска. Дальше вдоль неё.", "Второй столб. Антенна близко.", "Антенна!"][found - 1]
	if found < 3:
		_new_target()
	else:
		finish_later(1.4)

func _draw_field() -> void:
	var m := field.get_local_mouse_position()
	for i in 3:
		var t := fposmod(Time.get_ticks_msec() / (900.0 - close * 600.0) + i / 3.0, 1.0)
		field.draw_arc(m, 20.0 + t * 90.0 * close, 0, TAU, 40, Color(0.56, 0.13, 0.1, (1.0 - t) * close), 4.0)
	for i in found:
		field.draw_circle(Vector2(760 + i * 200, 990), 18.0, Color("a62b20"))
