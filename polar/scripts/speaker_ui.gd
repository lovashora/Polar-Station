extends "res://scripts/modal.gd"
# Колонка на кухне: список треков и управление.
var rows: Array = []
var play_btn: Button
var bar: ColorRect

func _ready() -> void:
	var p := frame("Колонка на кухне", Rect2(460, 90, 1000, 900))
	for i in Audio.tracks.size():
		var tr: Dictionary = Audio.tracks[i]
		var n: int = i
		var b := UI.button(p, "%s: %s" % [tr.artist, tr.title], Rect2(50, 100 + i * 76, 900, 66), func(): Audio.spk_play(n))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		rows.append(b)
	UI.rect(p, Rect2(50, 650, 900, 14), Color("3a2d22"))
	bar = UI.rect(p, Rect2(50, 650, 0, 14), Color("e0952f"))
	UI.button(p, "Назад", Rect2(180, 690, 180, 70), func(): Audio.spk_play(Audio.track - 1))
	play_btn = UI.button(p, "Пауза", Rect2(390, 690, 220, 70), func(): Audio.spk_toggle())
	UI.button(p, "Дальше", Rect2(640, 690, 180, 70), func(): Audio.spk_play(Audio.track + 1))
	UI.label(p, "Громкость", Rect2(90, 800, 220, 40), 26)
	var s := HSlider.new()
	s.position = Vector2(330, 808)
	s.size = Vector2(560, 30)
	s.max_value = 1.0
	s.step = 0.01
	s.value = Game.settings.speaker
	s.focus_mode = Control.FOCUS_NONE
	s.value_changed.connect(func(v: float):
		Game.settings.speaker = v
		Audio.apply_volumes()
		Game.save_settings())
	p.add_child(s)

func _process(_d: float) -> void:
	play_btn.text = "Пауза" if Audio.spk_on() else "Играть"
	for i in rows.size():
		rows[i].modulate = Color(1.25, 1.05, 0.6) if i == Audio.track else Color.WHITE
	if Audio.track >= 0:
		bar.size.x = 900.0 * clampf(Audio.spk.get_playback_position() / maxf(1.0, float(Audio.tracks[Audio.track].length)), 0.0, 1.0)
