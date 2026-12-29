extends "res://scripts/modal.gd"
# Испытание 3: мост видит один спутник. Слушать, проверять камешком и решаться.
const ROWS := 6
const CELL := Vector2(170, 92)
var path: Array = []
var row := -1
var col := 1
var seer := ""
var vague := false
var stones := false
var falls := 0
var won := false
var board: Control
var say: Label
var stone_btn: Button
var ask_btn: Button
var choice: Array = []
var panel: Panel
var known := {}

func _ready() -> void:
	locked = true
	panel = frame("Невидимый мост", Rect2(260, 70, 1400, 940))
	seer = Game.s.team[randi() % Game.s.team.size()]
	var c := 1
	for i in ROWS:
		c = clampi(c + randi() % 3 - 1, 0, 2)
		path.append(c)
	UI.image(panel, UI.head(seer), Rect2(60, 110, 240, 270))
	UI.label(panel, Game.PEOPLE[seer][0] + " видит мост", Rect2(40, 390, 280, 70), 26, UI.RED, UI.TITLE, true)
	say = UI.label(panel, "", Rect2(960, 130, 400, 260), 28)
	ask_btn = UI.button(panel, "Уточнить", Rect2(960, 420, 380, 70), _ask)
	stone_btn = UI.button(panel, "Бросить камешек", Rect2(960, 510, 380, 70), func():
		stones = true
		say.text = "Нажмите на опору, в которую бросить.")
	board = Control.new()
	board.position = Vector2(390, 150)
	board.size = Vector2(3 * CELL.x, (ROWS + 1) * CELL.y)
	board.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	panel.add_child(board)
	board.draw.connect(_draw_board)
	board.gui_input.connect(_click)
	_describe()

func _describe() -> void:
	var d: int = path[row + 1] - col
	var word: String = "прямо" if d == 0 else "левее" if d < 0 else "правее"
	vague = Game.trust(seer) < 1 and randf() < 0.6
	say.text = "«Вроде… %s? Или нет. Да погоди ты»." % word if vague else "«Следующая %s. Вижу её, шагай»." % word
	if vague:
		say.text = "«Хрен разберёшь, там рябит»."
	ask_btn.disabled = not vague

func _ask() -> void:
	var d: int = path[row + 1] - col
	say.text = "«Молодец, что переспросил. Точно %s»." % ("прямо" if d == 0 else "левее" if d < 0 else "правее")
	vague = false
	ask_btn.disabled = true

func _click(e: InputEvent) -> void:
	if won or not choice.is_empty() or not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	var c := clampi(int(e.position.x / CELL.x), 0, 2)
	var r: int = ROWS - 1 - int(e.position.y / CELL.y)
	if r != row + 1:
		return
	if stones:
		stones = false
		var solid: bool = path[r] == c
		known[Vector2i(c, r)] = solid
		Audio.sfx("metal" if solid else "step", 1.3 if solid else 0.5)
		say.text = "Камешек звякнул: там опора." if solid else "Камешек исчез без звука."
		return
	if path[r] == c:
		row = r
		col = c
		Audio.sfx("metal", 0.8 + row * 0.1)
		if row == ROWS - 1:
			won = true
			say.text = "Другая сторона. Мост видел один, а прошли все."
			Audio.sfx("success")
			finish_later(1.8)
		else:
			_describe()
	else:
		falls += 1
		Audio.sfx("fail")
		row = 2 if row >= 2 else -1
		col = 1 if row < 0 else path[row]
		say.text = "Провал. Вы снова на последней устойчивой площадке."
		if falls == 2:
			_fear()
		else:
			get_tree().create_timer(1.3).timeout.connect(_describe)

func _fear() -> void:
	say.text = "%s: «Всё, я не поведу. Опять накосячу»." % Game.PEOPLE[seer][0]
	choice.append(UI.button(panel, "«Мне тоже страшно. Это я торопил»", Rect2(330, 830, 500, 80), func(): _calm(false)))
	choice.append(UI.button(panel, "«Соберись! Некогда»", Rect2(860, 830, 460, 80), func(): _calm(true)))

func _calm(push: bool) -> void:
	for b in choice:
		b.queue_free()
	choice.clear()
	if push:
		Game.s.grip += 1
		Game.s.strain += 1
		Game.s.trust[seer] = Game.trust(seer) - 1
	else:
		Game.s.grip -= 1
		Game.s.trust[seer] = Game.trust(seer) + 1
	_describe()

func _draw_board() -> void:
	board.draw_rect(Rect2(Vector2(-30, -20), board.size + Vector2(60, 40)), Color("101626"))
	for r in ROWS:
		for c in 3:
			var cell := Rect2(Vector2(c * CELL.x, (ROWS - 1 - r) * CELL.y), CELL).grow(-10)
			if r <= row and path[r] == c:
				board.draw_rect(cell, Color("d9a550"))
			elif r == row + 1:
				board.draw_rect(cell, Color(0.8, 0.85, 1.0, 0.14))
				board.draw_rect(cell, Color(0.8, 0.85, 1.0, 0.5), false, 3.0)
			if known.has(Vector2i(c, r)) and r > row:
				board.draw_circle(cell.get_center(), 14.0, Color("7fbf6a") if known[Vector2i(c, r)] else Color("c0453a"))
	board.draw_rect(Rect2(0, ROWS * CELL.y + 4, 3 * CELL.x, CELL.y - 8), Color("6b4a30"))
	board.draw_rect(Rect2(0, -18, 3 * CELL.x, 12), Color("6b4a30"))
	var at := Vector2((col + 0.5) * CELL.x, (ROWS - 1 - row + 0.5) * CELL.y)
	board.draw_circle(at, 24.0, Color("e9e0c9"))
	board.draw_circle(at, 12.0, Color("a62b20"))
