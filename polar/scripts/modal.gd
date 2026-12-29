extends Control
# Основа для всех окон поверх сцены. locked: сюжетное окно, его нельзя закрыть.
signal done(ok: bool)
const UI := preload("res://scripts/ui.gd")
var locked := false

func frame(title: String, r: Rect2) -> Panel:
	size = Vector2(1920, 1080)
	UI.rect(self, Rect2(0, 0, 1920, 1080), Color(0.02, 0.02, 0.05, 0.75), true)
	var p := UI.panel(self, r, UI.box(UI.PAPER, UI.INK, 6))
	UI.label(p, title, Rect2(34, 20, r.size.x - 130, 60), 40, UI.RED, UI.TITLE)
	if not locked:
		UI.button(p, "×", Rect2(r.size.x - 84, 20, 60, 60), func(): done.emit(false))
	return p

func finish_later(t: float) -> void:
	get_tree().create_timer(t).timeout.connect(func(): done.emit(true))
