extends "res://scripts/modal.gd"
# Месяц 2: три вывода, каждый нужно подтвердить уликой.
const CLUES := [["lock", "Замок цел, ключ один"], ["box", "Коробка в двух местах"], ["ledger", "Пропало 38 банок"], ["stash", "В тайнике 8 банок"]]
const Q := [["Прятал ли Паша еду?", "stash", "Да: в тайнике за мешками его запас."], ["Взял ли он всё, что пропало?", "ledger", "Нет: пропало намного больше восьми."], ["Что ещё происходит на складе?", "box", "Коробка стоит не там, где лежат её следы."]]
var step := 0
var question: Label
var answer: Label

func _ready() -> void:
	locked = true
	var p := frame("Доска улик", Rect2(360, 140, 1200, 780))
	question = UI.label(p, Q[0][0], Rect2(60, 110, 1080, 50), 36, UI.INK, UI.TITLE, true)
	answer = UI.label(p, "Выберите улику, которая отвечает на вопрос.", Rect2(60, 590, 1080, 140), 28, UI.RED, UI.MONO, true)
	for i in 4:
		var id: String = CLUES[i][0]
		var b := UI.button(p, CLUES[i][1], Rect2(90 + (i % 2) * 530, 210 + (i / 2) * 180, 490, 140), func(): _pick(id))
		b.rotation = [-0.02, 0.015, 0.02, -0.015][i]

func _pick(id: String) -> void:
	if step >= Q.size():
		return
	if id != Q[step][1]:
		answer.text = "Эта улика отвечает на другое."
		Audio.sfx("fail")
		return
	answer.text = Q[step][2]
	Audio.sfx("success")
	step += 1
	if step < Q.size():
		question.text = Q[step][0]
	else:
		finish_later(1.8)
