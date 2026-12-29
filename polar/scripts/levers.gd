extends "res://scripts/modal.gd"
# Пуск дизеля: порядок рычагов выводится из двух подсказок.
const ORDER := ["heat", "air", "fuel", "start"]
const LEVERS := [["heat", "Подогрев"], ["fuel", "Топливо"], ["air", "Воздух"], ["start", "Стартер"]]
var pulled: Array = []
var knobs := {}
var msg: Label

func _ready() -> void:
	var p := frame("Щит пуска", Rect2(460, 130, 1000, 800))
	for i in 4:
		var x := 90 + i * 225
		var lid: String = LEVERS[i][0]
		UI.panel(p, Rect2(x + 50, 110, 50, 320), UI.box(Color("2e302b"), Color("15160f"), 4, 22, 0))
		var b := UI.button(p, "", Rect2(x + 20, 122, 110, 110), func(): _pull(lid))
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, UI.box(Color("d04a38") if st == "hover" else Color("b7332a"), UI.INK, 4, 55, 0))
		knobs[lid] = b
		UI.label(p, LEVERS[i][1], Rect2(x, 445, 150, 40), 26, UI.INK, UI.MONO, true)
	msg = UI.label(p, "Дёргайте рычаги по порядку.", Rect2(40, 505, 920, 40), 25, UI.RED, UI.MONO, true)
	var clues := "Что известно:\n"
	clues += "• Максим: «На морозе сначала грей, всё остальное потом».\n" if Game.flag("maxim_hint") else "• Что-то может знать Максим.\n"
	clues += "• Записка: «Топливо только после воздуха. Стартер последним»." if Game.flag("read_note") else "• На стене генераторной висит записка."
	UI.label(p, clues, Rect2(50, 575, 900, 200), 24)

func _pull(lid: String) -> void:
	if lid in pulled or pulled.size() >= 4:
		return
	pulled.append(lid)
	Audio.sfx("lever")
	create_tween().tween_property(knobs[lid], "position:y", 308.0, 0.18).set_trans(Tween.TRANS_BACK)
	if ORDER[pulled.size() - 1] != lid:
		msg.text = "Дед чихнул и обиделся. Всё сначала."
		Audio.sfx("gen_cough")
		var list := pulled.duplicate()
		pulled = ORDER.duplicate()  # блокируем щит на время кашля
		await get_tree().create_timer(1.4).timeout
		for k in list:
			create_tween().tween_property(knobs[k], "position:y", 122.0, 0.3)
		pulled = []
		return
	msg.text = ["Свечи накаляются...", "Воздух пошёл.", "Солярка в насосе.", "Крутится!"][pulled.size() - 1]
	if pulled.size() == 4:
		Audio.sfx("gen_start")
		await get_tree().create_timer(2.2).timeout
		done.emit(true)
