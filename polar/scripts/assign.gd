extends "res://scripts/modal.gd"
# Месяц 3: распределить людей по местам.
const WHO := ["maxim", "vera", "ilya", "timur"]
const PLACES := [["timur", "Внешняя антенна"], ["ilya", "Радиорубка"], ["maxim", "Генератор"], ["vera", "Медпункт"]]
var picked := ""
var placed := {}
var msg: Label
var people := {}
var spots: Array = []

func _ready() -> void:
	locked = true
	var p := frame("Буран: кто куда", Rect2(360, 130, 1200, 820))
	msg = UI.label(p, "Нажмите на человека, потом на место.", Rect2(60, 90, 1080, 40), 25, UI.RED, UI.MONO, true)
	for i in 4:
		var id: String = WHO[i]
		var b := UI.button(p, "", Rect2(90 + i * 265, 150, 230, 290), func():
			picked = id
			msg.text = Game.PEOPLE[id][0] + ": куда?")
		UI.image(b, UI.head(id), Rect2(15, 8, 200, 225))
		UI.label(b, Game.PEOPLE[id][0], Rect2(0, 236, 230, 40), 26, UI.INK, UI.MONO, true)
		people[id] = b
	for i in 4:
		var want: String = PLACES[i][0]
		var title: String = PLACES[i][1]
		var b := UI.button(p, title, Rect2(90 + (i % 2) * 530, 490 + (i / 2) * 150, 490, 120), func(): pass)
		b.pressed.connect(func(): _place(want, title, b))
		spots.append(b)

func _place(want: String, title: String, b: Button) -> void:
	if picked == "" or placed.has(want):
		return
	if picked != want:
		msg.text = "%s: «Не, тут от меня толку ноль. Ставь туда, где я шарю»." % Game.PEOPLE[picked][0]
		Audio.sfx("fail")
		return
	placed[want] = true
	b.text = title + ": " + Game.PEOPLE[picked][0]
	b.disabled = true
	people[picked].disabled = true
	people[picked].modulate.a = 0.4
	picked = ""
	msg.text = "Пошёл."
	Audio.sfx("lever")
	if placed.size() == 4:
		Audio.sfx("success")
		finish_later(1.2)
