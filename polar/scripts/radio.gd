extends "res://scripts/modal.gd"
# Настройка приёмника на слух: колесо мыши, стрелки или перетаскивание шкалы.
var freq := 31.0
var target := 0.0
var hold := 0.0
var scale_ctl: Control
var bar: ColorRect

func _ready() -> void:
	Audio.sfx("chime")
	target = randf_range(58.0, 88.0)
	var p := frame("Поймать Большую землю", Rect2(410, 180, 1100, 640))
	UI.label(p, "Крутите колесо мыши или тяните стрелку. Слушайте: помехи стихают у нужной волны. Задержитесь на ней.", Rect2(50, 100, 1000, 80), 23)
	scale_ctl = Control.new()
	scale_ctl.position = Vector2(70, 210)
	scale_ctl.size = Vector2(960, 220)
	scale_ctl.mouse_default_cursor_shape = Control.CURSOR_HSIZE
	p.add_child(scale_ctl)
	scale_ctl.draw.connect(_draw_scale)
	scale_ctl.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT):
			freq = clampf(e.position.x / 9.6, 0.0, 100.0))
	UI.label(p, "Захват сигнала", Rect2(70, 470, 400, 36), 24)
	UI.rect(p, Rect2(70, 515, 960, 44), Color("3a2d22"))
	bar = UI.rect(p, Rect2(76, 521, 0, 32), Color("e0952f"))

func _draw_scale() -> void:
	scale_ctl.draw_rect(Rect2(Vector2.ZERO, scale_ctl.size), Color("cbb27c"))
	scale_ctl.draw_rect(Rect2(Vector2.ZERO, scale_ctl.size), UI.INK, false, 6.0)
	for i in 101:
		var x := i * 9.6
		scale_ctl.draw_line(Vector2(x, 130), Vector2(x, 180 if i % 10 == 0 else 155), UI.INK, 3.0 if i % 10 == 0 else 1.5)
		if i % 20 == 0 and i < 100:
			scale_ctl.draw_string(UI.MONO, Vector2(x + 6, 205), str(4 + i / 10) + " МГц", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UI.INK)
	var clear := clampf(1.0 - absf(freq - target) / 12.0, 0.0, 1.0)
	var pts := PackedVector2Array()
	var t := Time.get_ticks_msec() / 1000.0
	for i in 121:
		var noise := randf_range(-30.0, 30.0) * (1.0 - clear)
		pts.append(Vector2(i * 8.0, 65.0 + sin(i * 0.35 - t * 9.0) * 34.0 * clear + noise))
	scale_ctl.draw_polyline(pts, Color("2f5d3a"), 3.0, true)
	scale_ctl.draw_line(Vector2(freq * 9.6, 8), Vector2(freq * 9.6, 212), Color("b7332a"), 6.0)

func _process(d: float) -> void:
	freq = clampf(freq + Input.get_axis("ui_left", "ui_right") * d * 9.0, 0.0, 100.0)
	var dist := absf(freq - target)
	Audio.loop("radio_static", clampf(dist / 10.0, 0.08, 1.0) * 0.6, 0.1)
	Audio.loop("radio_signal", clampf(1.0 - dist / 10.0, 0.0, 1.0) * 0.9, 0.1)
	if hold < 1.0:
		hold = clampf(hold + (d / 1.6 if dist < 1.4 else -d), 0.0, 1.0)
		if hold >= 1.0:
			Audio.sfx("success")
			get_tree().create_timer(1.2).timeout.connect(func(): done.emit(true))
	bar.size.x = 948.0 * hold
	scale_ctl.queue_redraw()

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			freq = minf(100.0, freq + 0.8)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			freq = maxf(0.0, freq - 0.8)
