extends "res://scripts/modal.gd"
# Испытание 4: сдвинуть вещь по четвёртой оси. Держите кнопку.
var item := ""
var owner_id := ""
var t := 0.0
var view: Control
var btn: Button
var sent := false

func _ready() -> void:
	locked = true
	var p := frame(item, Rect2(460, 150, 1000, 780))
	view = Control.new()
	view.size = Vector2(1000, 780)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(view)
	view.draw.connect(_draw_item)
	btn = UI.button(p, "Держать: сдвинуть по четвёртой оси", Rect2(200, 660, 600, 80), func(): pass)
	Audio.sfx("rotate4d")

func _process(d: float) -> void:
	if sent:
		return
	t = clampf(t + (d / 1.6 if btn.button_pressed else -d), 0.0, 1.0)
	Audio.loop("drone", 0.2 + t * 0.5, 0.1)
	Audio.pitch("drone", 0.8 + t * 0.9)
	if t >= 1.0:
		sent = true
		Audio.sfx("chime")
		finish_later(1.2)
	view.queue_redraw()

func _draw_item() -> void:
	view.draw_rect(Rect2(100, 100, 800, 520), Color("1b2233"))
	var c := Vector2(500, 360)
	for i in range(5, -1, -1):
		var off := Vector2(i * 55.0, -i * 30.0) * t
		var k := 1.0 - i * 0.09 * t
		var a := 1.0 if i == 0 else 0.35 * t
		if i == 0:
			a = 1.0 - t * 0.8
		var r := Rect2(c + off - Vector2(110, 140) * k, Vector2(220, 280) * k)
		view.draw_rect(r, Color(0.95, 0.91, 0.8, a))
		view.draw_rect(r, Color(0.85, 0.65, 0.3, a + 0.2 * t), false, 6.0)
		for l in 5:
			view.draw_line(r.position + Vector2(28, 50 + l * 40) * k, r.position + Vector2(190, 50 + l * 40) * k, Color(0.17, 0.11, 0.09, a), 4.0)
	view.draw_rect(Rect2(200, 748, 600 * t, 14), Color("e0952f"))
