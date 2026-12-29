extends "res://scripts/modal.gd"
var detail: Control

func _ready() -> void:
	var p := frame("Личные дела", Rect2(180, 70, 1560, 940))
	var i := 0
	for pid in Game.PEOPLE:
		var r := Rect2(36 + (i % 4) * 224, 104 + (i / 4) * 272, 210, 258)
		var b := UI.button(p, "", r, func(): _show(pid))
		UI.image(b, UI.head(pid), Rect2(15, 10, 180, 192))
		var marks := "  *" if Game.s.hold.has(pid) else ""
		UI.label(b, Game.PEOPLE[pid][0] + marks, Rect2(0, 208, 210, 40), 25, UI.INK, UI.MONO, true)
		i += 1
	UI.label(p, "* раскрыто, что держит человека", Rect2(40, 908, 700, 28), 19, Color("8a7a5e"))
	detail = Control.new()
	detail.position = Vector2(960, 104)
	p.add_child(detail)
	_show("olya")

func _show(pid: String) -> void:
	for c in detail.get_children():
		detail.remove_child(c)
		c.queue_free()
	var d: Array = Game.PEOPLE[pid]
	UI.panel(detail, Rect2(0, 0, 564, 802), UI.box(Color("fbf6e6"), Color("a8956c"), 3))
	UI.image(detail, UI.head(pid), Rect2(132, 18, 300, 320))
	UI.label(detail, d[0], Rect2(0, 346, 564, 52), 42, Color(d[4]), UI.TITLE, true)
	UI.label(detail, d[1], Rect2(0, 398, 564, 34), 23, UI.INK, UI.MONO, true)
	UI.label(detail, "Какой человек", Rect2(34, 458, 500, 30), 22, UI.RED)
	UI.label(detail, d[2] if Game.s.know.has(pid) else "Пока неизвестно. Проведите вечер вместе.", Rect2(34, 492, 500, 100), 26)
	UI.label(detail, "Что держит", Rect2(34, 604, 500, 30), 22, UI.RED)
	UI.label(detail, d[3] if Game.s.hold.has(pid) else "Не раскрыто. Нужны верные слова.", Rect2(34, 638, 500, 100), 26)
	var t := Game.trust(pid)
	var word := "настороженность" if t < 0 else "знакомые" if t == 0 else "приятели" if t == 1 else "доверяет тебе"
	UI.label(detail, "Отношения: " + word, Rect2(34, 748, 500, 34), 24)
