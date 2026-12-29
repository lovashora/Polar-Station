extends "res://scripts/modal.gd"
# Выбор четырёх спутников: вместо чисел личные наблюдения.
const Data := preload("res://scripts/final_data.gd")
var chosen: Array = []
var cards := {}
var note: Label
var go_btn: Button

func _ready() -> void:
	locked = true
	var p := frame("Кто пойдёт с тобой", Rect2(100, 60, 1720, 960))
	var i := 0
	for pid in Game.PEOPLE:
		var id: String = pid
		var b := UI.button(p, "", Rect2(40 + (i % 4) * 232, 100 + (i / 4) * 280, 216, 264), func(): _toggle(id))
		UI.image(b, UI.head(id), Rect2(13, 6, 190, 210))
		UI.label(b, Game.PEOPLE[id][0], Rect2(0, 218, 216, 40), 26, UI.INK, UI.MONO, true)
		b.mouse_entered.connect(func(): _show(id))
		cards[id] = b
		i += 1
	note = UI.label(p, "Выберите четверых. Наведите на карточку, чтобы вспомнить, что вы видели.", Rect2(1010, 110, 660, 640), 30)
	go_btn = UI.button(p, "Выбрано 0 из 4", Rect2(1010, 820, 660, 100), func(): done.emit(true))
	go_btn.disabled = true

func _show(pid: String) -> void:
	var d: Array = Game.PEOPLE[pid]
	var text := "%s, %s\n\n" % [d[0], d[1]]
	text += Data.OBS[pid] if Game.s.know.has(pid) else "Вы почти не говорили. Остаётся судить по тому, что видели мельком."
	if Game.s.hold.has(pid):
		text += "\n\nЧто держит: " + d[3] + "."
	var t := Game.trust(pid)
	text += "\n\n" + ("Доверяет тебе." if t >= 2 else "Относится настороженно." if t < 0 else "Вы приятели." if t == 1 else "Вы едва знакомы.")
	note.text = text

func _toggle(pid: String) -> void:
	_show(pid)
	if Game.trust(pid) <= -2:
		note.text = "%s: «Не. С тобой — не пойду»." % Game.PEOPLE[pid][0]
		Audio.sfx("fail")
		return
	if chosen.has(pid):
		chosen.erase(pid)
	elif chosen.size() < 4:
		chosen.append(pid)
	for id in cards:
		cards[id].modulate = Color(1.25, 1.05, 0.6) if chosen.has(id) else Color.WHITE
	Game.s.team = chosen.duplicate()
	go_btn.text = "Идём" if chosen.size() == 4 else "Выбрано %d из 4" % chosen.size()
	go_btn.disabled = chosen.size() != 4
