extends Control
# Связывает меню, комнаты, интерфейс, сюжет и головоломки.
const UI := preload("res://scripts/ui.gd")
const Room := preload("res://scripts/room.gd")
const Dialogue := preload("res://scripts/dialogue.gd")
const Journal := preload("res://scripts/journal.gd")
const Pipes := preload("res://scripts/pipes.gd")
const Levers := preload("res://scripts/levers.gd")
const Radio := preload("res://scripts/radio.gd")
const FourD := preload("res://scripts/fourd.gd")
const Evidence := preload("res://scripts/evidence.gd")
const Assign := preload("res://scripts/assign.gd")
const Search := preload("res://scripts/search.gd")
const Keys := preload("res://scripts/keys.gd")
const Bridge := preload("res://scripts/bridge.gd")
const Shift := preload("res://scripts/shift.gd")
const Act := preload("res://scripts/act.gd")
const Team := preload("res://scripts/team.gd")
const MapView := preload("res://scripts/map.gd")
const Data := preload("res://scripts/final_data.gd")
const Evening := preload("res://scripts/evening.gd")
const SpeakerUI := preload("res://scripts/speaker_ui.gd")
var scene_layer: Control
var evening: Control
const Story := preload("res://scripts/story.gd")
const MONTHS := ["Приезд", "Пропажа", "Буран", "Странности"]
const MIX := {"kitchen": {"music_evening": 0.55, "amb_room": 0.5, "amb_wind": 0.12}, "corridor": {"music_evening": 0.25, "amb_room": 0.4, "amb_wind": 0.4}, "generator": {"amb_generator": 0.7, "amb_room": 0.2}, "radio": {"music_evening": 0.18, "amb_room": 0.5, "radio_static": 0.08}, "storeroom": {"amb_room": 0.6, "amb_wind": 0.2}, "medbay": {"music_evening": 0.3, "amb_room": 0.5}, "lab": {"amb_room": 0.6, "music_evening": 0.2}, "photolab": {"amb_room": 0.4, "drone": 0.08}, "outside": {"amb_wind": 0.9, "music_theme": 0.15}, "common": {"drone": 0.14}}
var item_i := 0
const FULL := Rect2(0, 0, 1920, 1080)

var room: Control
var dark: ColorRect
var hud: Control
var dialogue: Control
var modal: Control
var fader: ColorRect
var tip: Label
var toast: Label
var cursor: TextureRect
var date_label: Label
var goal_label: Label
var slots: Control
var playing := false
var busy := false
var selected := ""

func _ready() -> void:
	theme = UI.theme()
	room = Room.new()
	room.size = FULL.size
	add_child(room)
	room.hot.connect(_on_hot)
	room.hover.connect(func(t: String): tip.text = t)
	dark = UI.shader(self, FULL, "dark")
	hud = _layer()
	_build_hud()
	scene_layer = _layer()
	dialogue = Dialogue.new()
	add_child(dialogue)
	dialogue.finished.connect(_after_talk)
	dialogue.note.connect(_toast)
	dialogue.scene.connect(_evening_start)
	dialogue.mood.connect(_on_mood)
	dialogue.syllable.connect(_on_syllable)
	modal = _layer()
	toast = UI.label(self, "", Rect2(560, 36, 800, 56), 26, UI.PAPER, UI.MONO, true)
	toast.add_theme_stylebox_override("normal", UI.box(Color(0.16, 0.12, 0.09, 0.92), Color("d4a75a"), 2, 4, 10))
	toast.modulate.a = 0.0
	cursor = UI.image(self, null, Rect2(0, 0, 84, 84))
	tip = UI.label(self, "", Rect2(0, 0, 0, 0), 23, UI.PAPER)
	tip.autowrap_mode = TextServer.AUTOWRAP_OFF
	tip.add_theme_stylebox_override("normal", UI.box(Color(0.16, 0.12, 0.09, 0.93), Color("d4a75a"), 2, 3, 9))
	UI.shader(self, FULL, "post")
	fader = UI.rect(self, FULL, Color.BLACK)
	_apply_fullscreen()
	show_menu()
	create_tween().tween_property(fader, "color:a", 0.0, 1.0)

func _layer() -> Control:
	var c := Control.new()
	c.size = FULL.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c

# ---------- интерфейс ----------
func _build_hud() -> void:
	var dp := UI.panel(hud, Rect2(36, 30, 370, 70), UI.box(Color("1d1712"), Color("1d1712"), 0, 2, 0))
	date_label = UI.label(dp, "", Rect2(0, 0, 370, 70), 30, UI.PAPER, UI.MONO, true)
	goal_label = UI.label(hud, "", Rect2(36, 114, 620, 0), 21, UI.PAPER)
	goal_label.add_theme_stylebox_override("normal", UI.box(Color(0.16, 0.12, 0.09, 0.78), Color("d4a75a"), 1, 2, 10))
	UI.button(hud, "План станции", Rect2(1200, 30, 270, 64), _map)
	UI.button(hud, "Личные дела", Rect2(1490, 30, 250, 64), func(): _open(Journal.new()))
	UI.button(hud, "Пауза", Rect2(1756, 30, 128, 64), _pause)
	UI.panel(hud, Rect2(1420, 826, 464, 222), UI.box(Color("a87b4b"), Color("5e3f27"), 10))
	UI.label(hud, "Карманы", Rect2(1420, 842, 464, 40), 28, UI.PAPER, UI.TITLE, true)
	UI.label(hud, "Пробел: подсветить. Правый клик: убрать", Rect2(1420, 1004, 464, 30), 16, UI.PAPER, UI.MONO, true)
	slots = Control.new()
	slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(slots)

func refresh_hud() -> void:
	var m := int(Game.s.month)
	var when: String = MONTHS[m - 1]
	if m == 1:
		when = "Вечер 1" if not Game.flag("night1") else "Утро 2" if Game.flag("dark") else "Вечер 2"
	date_label.text = "Часы стоят" if Game.s.stage != "" else "Месяц %d · %s" % [m, when]
	Game.set_flag("evening_open", int(Game.s.evenings) > 0)
	goal_label.text = Game.s.goal if Game.s.stage == "" else ""
	if int(Game.s.evenings) > 0:
		goal_label.text += "  (вечеров: %d)" % int(Game.s.evenings)
	goal_label.visible = goal_label.text != ""
	goal_label.size = Vector2(620, 0)
	for c in slots.get_children():
		slots.remove_child(c)
		c.queue_free()
	for i in 5:
		var r := Rect2(1434 + i * 88, 890, 84, 108)
		if i >= Game.s.inv.size():
			UI.panel(slots, r, UI.box(Color("8d6439"), Color("5e3f27"), 3, 3, 0))
			continue
		var item: String = Game.s.inv[i]
		var b := UI.button(slots, "", r, func(): _pick(item))
		if item == selected:
			b.add_theme_stylebox_override("normal", UI.box(Color("ffe7a8"), UI.RED, 5))
		UI.image(b, UI.art("i_" + item), Rect2(4, 16, 76, 76))
		b.mouse_entered.connect(func(): tip.text = Game.ITEMS[item][0] + " (правый клик: осмотреть)")
		b.mouse_exited.connect(func(): tip.text = "")
		b.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and not dialogue.active:
				dialogue.say("narr", Game.ITEMS[item][1]))

func _pick(item: String) -> void:
	if item == "files":
		_open(Journal.new())
		return
	select("" if selected == item else item)

func select(item: String) -> void:
	if item == selected:
		return
	selected = item
	cursor.texture = UI.art("i_" + item) if item != "" else null
	refresh_hud()

func _toast(text: String) -> void:
	toast.text = text
	var tw := create_tween()
	tw.tween_property(toast, "modulate:a", 1.0, 0.2)
	tw.tween_interval(2.0)
	tw.tween_property(toast, "modulate:a", 0.0, 0.5)

func _process(_d: float) -> void:
	var m := get_local_mouse_position()
	var idle: bool = playing and not dialogue.active and modal.get_child_count() == 0
	tip.visible = tip.text != "" and idle
	tip.size = Vector2.ZERO
	tip.position = Vector2(minf(m.x + 26, 1900 - tip.size.x), m.y + 30)
	cursor.visible = selected != "" and idle
	cursor.position = m - Vector2(20, 20)
	dark.visible = playing and Game.flag("dark")
	dark.material.set_shader_parameter("mouse", m)
	hud.visible = playing
	room.reveal(idle and Input.is_key_pressed(KEY_SPACE))

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and selected != "":
		select("")
		get_viewport().set_input_as_handled()

func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		if modal.get_child_count() == 0:
			if playing:
				_pause()
		elif modal.get_child(-1).has_signal("done"):
			if not modal.get_child(-1).get("locked"):
				modal.get_child(-1).done.emit(false)
		elif playing:
			_close()

# ---------- окна ----------
func _close() -> void:
	for c in modal.get_children():
		modal.remove_child(c)
		c.queue_free()

func _open(node: Control, on_done := Callable()) -> void:
	_close()
	select("")
	tip.text = ""
	modal.add_child(node)
	node.done.connect(func(ok: bool):
		_close()
		if playing:
			_ambience()
			refresh_hud()
		if on_done.is_valid():
			on_done.call(ok))

func _screen(dim := 0.75) -> Control:
	_close()
	var c := Control.new()
	c.size = FULL.size
	modal.add_child(c)
	UI.rect(c, FULL, Color(0.02, 0.02, 0.05, dim), true)
	return c

func show_menu() -> void:
	playing = false
	_end_evening()
	Audio.spk_room("")
	room.visible = false
	room.clear()
	var c := _screen(1.0)
	UI.shader(c, FULL, "sky", {"size_px": FULL.size, "mullions": 0.0, "hills": 0.0})
	UI.image(c, UI.art("title"), FULL)
	UI.label(c, "Полярная станция", Rect2(110, 90, 1200, 130), 104, UI.PAPER, UI.TITLE)
	UI.label(c, "Тринадцать человек, четыре месяца и дверь, которой нет", Rect2(116, 232, 1200, 50), 29, Color("b9d3e8"), UI.ITALIC)
	var y := 340
	var items := []
	if Game.has_save():
		items.append(["Продолжить", _continue])
	items.append_array([["Новая игра", _new_game], ["Проба 4D: кривой склад", _trial], ["Настройки", func(): _settings(show_menu)], ["Выйти", func(): get_tree().quit()]])
	for it in items:
		UI.button(c, it[0], Rect2(116, y, 470, 72), it[1])
		y += 90
	Audio.scene({"music_theme": 0.8, "amb_wind": 0.35})

func _trial() -> void:
	room.visible = false
	room.clear()
	_open(FourD.new(), func(_ok: bool): show_menu())

func _pause() -> void:
	if dialogue.active or busy:
		return
	select("")
	var c := _screen()
	var p := UI.panel(c, Rect2(700, 270, 520, 500), UI.box(UI.PAPER, UI.INK, 6))
	UI.label(p, "Пауза", Rect2(0, 30, 520, 70), 50, UI.RED, UI.TITLE, true)
	UI.button(p, "Продолжить", Rect2(80, 130, 360, 70), _close)
	UI.button(p, "Настройки", Rect2(80, 220, 360, 70), func(): _settings(_pause))
	UI.button(p, "В главное меню", Rect2(80, 310, 360, 70), func():
		Game.save_game()
		show_menu())
	UI.label(p, "Игра сохраняется сама.", Rect2(0, 420, 520, 40), 21, UI.INK, UI.MONO, true)

func _settings(back: Callable) -> void:
	var c := _screen(0.85)
	var p := UI.panel(c, Rect2(560, 180, 800, 700), UI.box(UI.PAPER, UI.INK, 6))
	UI.label(p, "Настройки", Rect2(0, 30, 800, 70), 46, UI.RED, UI.TITLE, true)
	var y := 120
	for row in [["Музыка", "music", 0.0, 1.0], ["Звуки", "sfx", 0.0, 1.0], ["Окружение", "amb", 0.0, 1.0], ["Голоса", "voice", 0.0, 1.0], ["Колонка на кухне", "speaker", 0.0, 1.0], ["Скорость текста", "speed", 20.0, 140.0]]:
		UI.label(p, row[0], Rect2(60, y, 300, 40), 27)
		var s := HSlider.new()
		s.position = Vector2(380, y + 8)
		s.size = Vector2(360, 30)
		s.min_value = row[2]
		s.max_value = row[3]
		s.step = 0.01
		s.value = Game.settings[row[1]]
		var key: String = row[1]
		s.focus_mode = Control.FOCUS_NONE
		s.value_changed.connect(func(v: float):
			Game.settings[key] = v
			Audio.apply_volumes())
		p.add_child(s)
		y += 72
	var full := CheckBox.new()
	full.text = "Во весь экран"
	full.focus_mode = Control.FOCUS_NONE
	full.position = Vector2(60, y)
	full.button_pressed = Game.settings.full
	full.toggled.connect(func(on: bool):
		Game.settings.full = on
		_apply_fullscreen())
	p.add_child(full)
	UI.button(p, "Готово", Rect2(260, 590, 280, 70), func():
		Game.save_settings()
		back.call())

func _apply_fullscreen() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if Game.settings.full else DisplayServer.WINDOW_MODE_WINDOWED)

# ---------- ход игры ----------
func _new_game() -> void:
	Game.new_game()
	_begin()

func _continue() -> void:
	if Game.load_game():
		_begin()

func _begin() -> void:
	_close()
	selected = ""
	cursor.texture = null
	playing = true
	room.visible = true
	await go(Game.s.room, false)
	match Game.s.stage:
		"reveal": dialogue.play("revelation")
		"team": _after_talk("team")
		"t1", "t2", "t3", "t4": dialogue.play(Game.s.stage + "_intro")
		"final": _final_door()
		"end": _epilogue()
		_:
			var m := int(Game.s.month)
			if not Game.flag("intro_done"):
				dialogue.play("intro")
			elif m > 1 and not Game.flag("m%d_started" % m):
				_month_start(m)

func _ambience() -> void:
	if Game.flag("dark"):
		Audio.scene({"amb_wind": 1.0 if int(Game.s.month) == 3 else 0.8, "drone": 0.12})
		Audio.pitch("drone", 0.6)
		return
	var mix: Dictionary = MIX.get(Game.s.room, {}).duplicate()
	if Game.s.room == "kitchen" and Audio.spk_on():
		mix.erase("music_evening")  # на кухне играет колонка
	Audio.scene(mix)

func _card(title: String, sub: String) -> void:
	var c := _screen(1.0)
	UI.label(c, title, Rect2(0, 380, 1920, 130), 92, UI.PAPER, UI.TITLE, true)
	UI.label(c, sub, Rect2(0, 540, 1920, 60), 34, Color("b9d3e8"), UI.ITALIC, true)
	Audio.sfx("chime")
	await get_tree().create_timer(2.6).timeout
	_close()

func _month(n: int) -> void:
	Game.s.month = n
	Game.s.evenings = 0
	Game.set_flag("ready_sleep", false)
	Game.set_flag("dark", n == 3)
	Game.s.room = "kitchen"
	Game.s.goal = ""
	await _card("Месяц %d. %s" % [n, MONTHS[n - 1]], ["Пропадают продукты.", "Нет света и связи.", "Комнаты меняют форму."][n - 2])
	await go("kitchen", false)
	_month_start(n)

func _month_start(n: int) -> void:
	Game.set_flag("m%d_started" % n)
	dialogue.play("m%d_start" % n)

func go(rid: String, door := true) -> void:
	busy = true
	tip.text = ""
	if door:
		Audio.sfx("door")
	fader.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(fader, "color:a", 1.0, 0.22)
	await tw.finished
	Game.s.room = rid
	room.build(rid)
	refresh_hud()
	_speaker_place()
	if rid == "kitchen" and Audio.track < 0:
		Audio.spk_play(0)
	_ambience()
	Game.save_game()
	tw = create_tween()
	tw.tween_property(fader, "color:a", 0.0, 0.3)
	await tw.finished
	fader.mouse_filter = Control.MOUSE_FILTER_IGNORE
	busy = false
	_autos()

func _autos() -> void:
	if int(Game.s.month) == 1 and Game.s.room == "kitchen" and Game.flag("gen_fixed") and not Game.flag("olya_line") and not dialogue.active:
		dialogue.play("olya_clock")

func _stage(n: String) -> void:
	Game.s.stage = n
	Game.save_game()

# сюжетная головоломка: нельзя закрыть, по завершении идёт разговор
func _puzzle(node: Control, next: String, stage := "") -> void:
	node.locked = true
	_open(node, func(_ok: bool):
		if stage != "":
			_stage(stage)
		if next != "":
			dialogue.play(next))

func _fourd(mode: String) -> Control:
	var f := FourD.new()
	f.mode = mode
	return f

func _after_talk(call_name: String) -> void:
	if not playing:
		return
	# мини-игра внутри вечера: вечер не закрываем
	if call_name.begins_with("act_"):
		var a := Act.new()
		a.act = call_name.substr(4)
		_puzzle(a, Act.ACTS[a.act].next)
		return
	if call_name != "radio":
		_end_evening()
	match call_name:
		"radio":
			_open(Radio.new(), func(ok: bool):
				if ok:
					dialogue.play("ilya_found")
				else:
					_end_evening()
					_ambience())
		"radio3": _puzzle(Radio.new(), "m3_signal")
		"morning":
			Game.set_flag("dark")
			Game.s.goal = "Генератор заглох. Найди Максима в дизельной"
			Audio.sfx("gen_cough")
			go("corridor", false)
		"month2": _month(2)
		"month3": _month(3)
		"month4": _month(4)
		"evidence": _puzzle(Evidence.new(), "evidence_done")
		"assign": _puzzle(Assign.new(), "m3_assigned")
		"search": _puzzle(Search.new(), "search_done")
		"tutorial": _puzzle(_fourd("tutorial"), "tutorial_done")
		"revelation":
			Game.set_flag("clocks_stopped")
			_stage("reveal")
			await _card("Часы остановились", "Каждый вспоминает, что сам согласился приехать.")
			await go("common", false)
			dialogue.play("revelation")
		"team":
			_stage("team")
			_puzzle(Team.new(), "t1_intro", "t1")
		"trial1": _puzzle(_fourd("trial"), "t2_intro", "t2")
		"trial2": _puzzle(Keys.new(), "t3_intro", "t3")
		"trial3": _puzzle(Bridge.new(), "t4_intro", "t4")
		"trial4":
			item_i = 0
			_item()
		"shift":
			var s := Shift.new()
			var pid: String = Game.s.team[item_i]
			s.item = Data.ITEM[pid][0]
			_open(s, func(_ok: bool):
				item_i += 1
				_ambience()
				_item())
		"door": _final_door()
		"epilogue": _epilogue()
		_:
			room.build(Game.s.room)
			refresh_hud()
			_ambience()
			Game.save_game()
			_autos()

# ---------- вечер вдвоём ----------
func _evening_start(pid: String) -> void:
	if is_instance_valid(evening) and evening.pid == pid:
		dialogue.resume()
		return
	busy = true
	var where: String = Evening.SCENES[pid][0]
	var tw := create_tween()
	tw.tween_property(fader, "color:a", 1.0, 0.45)
	await tw.finished
	var text := UI.label(fader, Evening.SCENES[pid][2], Rect2(260, 440, 1400, 200), 44, UI.PAPER, UI.ITALIC, true)
	for i in 4:
		Audio.sfx("step", 0.9 + 0.15 * (i % 2), -2.0)
		await get_tree().create_timer(0.42).timeout
	Audio.sfx("door")
	await get_tree().create_timer(0.7).timeout
	text.queue_free()
	_end_evening()
	evening = Evening.new()
	scene_layer.add_child(evening)
	evening.setup(pid)
	Audio.spk_room("kitchen" if where == "kitchen" else "")
	Audio.scene({"amb_wind": 0.7} if where == "outside" else {"music_evening": 0.0 if where == "kitchen" and Audio.spk_on() else 0.45, "amb_room": 0.45})
	tw = create_tween()
	tw.tween_property(fader, "color:a", 0.0, 0.5)
	await get_tree().create_timer(1.7).timeout
	busy = false
	dialogue.resume()

func _end_evening() -> void:
	if is_instance_valid(evening):
		evening.queue_free()
		_speaker_place()
	evening = null

func _on_mood(who: String, emotion: String) -> void:
	if is_instance_valid(evening):
		if who == evening.pid or who == "narr":
			evening.emote(emotion)
		return
	var f: Control = room.face_of(who)
	if f:
		f.set_emotion(emotion)

func _on_syllable(who: String) -> void:
	if is_instance_valid(evening):
		if who == evening.pid:
			evening.talk()
		return
	var f: Control = room.face_of(who)
	if f:
		f.talk()

func _speaker_place() -> void:
	var rid: String = Game.s.room
	Audio.spk_room("" if not playing else "kitchen" if rid == "kitchen" else "near" if rid == "corridor" else "")

func _item() -> void:
	if item_i >= Game.s.team.size():
		dialogue.play("letter")
		return
	var pid: String = Game.s.team[item_i]
	var d: Array = Data.ITEM[pid]
	var n := Story.nodes()
	n["item"] = ["narr: %s. %s: %s" % [Game.PEOPLE[pid][0], d[0], d[1]], "%s: Не знаю, как это сказать." % pid, "* Молча ждать. -> item_say", "* Подсказать нужные слова. -> item_push"]
	n["item_push"] = ["~ grip 1", "%s: Нет. Это должны быть мои слова." % pid, "-> item_say"]
	n["item_say"] = ["%s: %s" % [pid, d[2]], "~ call shift"]
	dialogue.play("item")

# ---------- у двери ----------
func _strain() -> int:
	var n := int(Game.s.strain)
	for pair in [["artem", "ilya", "artem_confessed"], ["artem", "timur", "artem_confessed"], ["dasha", "sonya", "dasha_spoke"], ["pasha", "dasha", "pasha_kind"]]:
		if Game.s.team.has(pair[0]) and Game.s.team.has(pair[1]) and not Game.flag(pair[2]):
			n += 1
	return n

func _final_door() -> void:
	_stage("final")
	var n := Story.nodes()
	var seq: Array = []
	var alone := _strain() >= 2
	if not Game.flag("letter_moved"):
		n["door_seq"] = ["narr: Дверь есть для всех, кроме тебя. Шаг не получается.", "narr: Спутники смотрят на тебя. Кто-то идёт дальше, кто-то возвращается вместе с тобой.", "narr: Часы снова начинают идти.", "~ call epilogue"]
		dialogue.play("door_seq")
		return
	seq.append("narr: Восемь человек ждут у прохода. Незнакомец никого не торопит.")
	for pid in Game.PEOPLE:
		if Game.s.team.has(pid):
			continue
		var d: Array = Data.DOOR[pid]
		var friend: String = ""
		for f in Data.TRUSTS[pid]:
			if Game.s.team.has(f):
				friend = f
		seq.append("-> door_" + pid)
		var after: String = "door_after_" + pid
		var lines: Array = ["%s: %s" % [pid, d[0]]]
		if not alone and (friend != "" or Game.trust(pid) >= 2):
			lines.append("narr: %s" % ("Впереди %s, и этого достаточно, чтобы решиться." % Game.PEOPLE[friend][0] if friend != "" else "Ты не раз выслушал и не давил. Этого достаточно."))
			lines += ["~ set go_" + pid, "%s: %s" % [pid, d[1]], "-> " + after]
		elif Game.s.hold.has(pid):
			lines += ["* Я не знаю. Но дверь открыта. Решаешь ты. -> yes_" + pid, "* Пойдём, так будет правильно. -> push_" + pid, "* Там всё будет хорошо, обещаю. -> no_" + pid]
			n["yes_" + pid] = ["~ set go_" + pid, "%s: %s" % [pid, d[1]], "-> " + after]
			n["push_" + pid] = ["~ grip 1", "%s: %s" % [pid, d[2]], "-> " + after]
			n["no_" + pid] = ["%s: Ты не можешь этого знать. %s" % [pid, d[2]], "-> " + after]
		else:
			lines += ["%s: %s" % [pid, d[2]], "-> " + after]
		n["door_" + pid] = lines
		n[after] = []
		seq.pop_back()
		seq.append(pid)
	# разговоры идут по цепочке
	var order: Array = seq.slice(1)
	for i in order.size():
		var next: Array = ["-> door_" + order[i + 1]] if i + 1 < order.size() else ["-> stranger_final"]
		n["door_after_" + order[i]] = next
	n["door_seq"] = [seq[0], "-> door_" + order[0]]
	dialogue.play("door_seq")

func _ending_kind() -> String:
	if not Game.flag("letter_moved"):
		return "Зимовка"
	if _strain() >= 2:
		return "Поодиночке"
	for pid in Game.PEOPLE:
		if not Game.s.team.has(pid) and not Game.flag("go_" + pid):
			return "Открытая дверь"
	return "Все вышли"

func _passed(pid: String) -> bool:
	if Game.s.team.has(pid):
		return Game.flag("letter_moved") or Game.trust(pid) < 2
	return Game.flag("go_" + pid)

func _on_hot(hid: String) -> void:
	if busy or dialogue.active or modal.get_child_count() > 0:
		return
	var item := selected
	select("")
	tip.text = ""
	if item != "":
		if hid == "engine" and item == "wrench" and Game.flag("dark") and not Game.flag("gen_open"):
			Game.set_flag("gen_open")
			Audio.sfx("metal")
			dialogue.play("engine_opened")
		elif hid == "pasha" and item == "milk" and Game.flag("need_wrench") and not Game.has_item("wrench"):
			dialogue.play("pasha_milk")
		else:
			dialogue.play("letter_use" if item == "letter" and Game.PEOPLE.has(hid) else "wrong_use")
		return
	if hid.begins_with("go_"):
		go(hid.substr(3))
		return
	match hid:
		"speaker":
			_open(SpeakerUI.new())
		"bed":
			dialogue.play("bed")
		"engine": _engine()
		"panel":
			if not Game.flag("dark"):
				dialogue.play("panel_ok")
			elif not Game.flag("fuel_ok"):
				dialogue.play("panel_dead")
			else:
				_open(Levers.new(), func(ok: bool):
					if ok:
						Game.set_flag("gen_fixed")
						Game.set_flag("dark", false)
						room.build("generator")
						refresh_hud()
						_ambience()
						dialogue.play("fixed"))
		_:
			dialogue.play(hid)

func _engine() -> void:
	if not Game.flag("dark"):
		dialogue.play("engine_ok")
	elif Game.flag("fuel_ok"):
		dialogue.play("engine_ready")
	elif Game.flag("gen_open"):
		_open(Pipes.new(), func(ok: bool):
			if ok:
				Game.set_flag("fuel_ok")
				dialogue.play("fuel_done"))
	else:
		dialogue.play("engine_hint" if Game.has_item("wrench") else "engine_closed")

func _map() -> void:
	if dialogue.active or busy or Game.s.stage != "" or modal.get_child_count() > 0:
		return
	var m := MapView.new()
	_open(m, func(ok: bool):
		if ok:
			go(m.target))

func _epilogue() -> void:
	_stage("end")
	playing = false
	Audio.spk_room("")
	room.visible = false
	room.clear()
	Audio.scene({"music_theme": 0.8, "amb_wind": 0.25})
	_epilogue_page(0)

func _epilogue_page(page: int) -> void:
	var c := _screen(1.0)
	var ids: Array = Game.PEOPLE.keys()
	var kind := _ending_kind()
	if page == 0:
		var texts := {"Все вышли": "За героем идут все. За дверью всё ещё неизвестность.", "Открытая дверь": "Не все решились. Дверь остаётся открытой: это незавершённая свобода.", "Поодиночке": "Обид накопилось слишком много. Проход открыт, но одним целым они не стали.", "Зимовка": "Письмо не сдвинулось. Герой остаётся на станции: он пока не готов."}
		UI.label(c, "Концовка: " + kind, Rect2(0, 300, 1920, 110), 72, UI.PAPER, UI.TITLE, true)
		UI.label(c, texts[kind], Rect2(360, 460, 1200, 130), 34, Color("b9d3e8"), UI.ITALIC, true)
		UI.label(c, "«Дверь открыл не Я»", Rect2(0, 640, 1920, 60), 32, UI.PAPER, UI.ITALIC, true)
	elif page <= 3:
		for k in 4:
			var pid: String = ids[(page - 1) * 4 + k]
			var y := 40 + k * 232
			UI.image(c, UI.head(pid), Rect2(190, y, 200, 215))
			var went := _passed(pid)
			UI.label(c, "%s · %s" % [Game.PEOPLE[pid][0], "за дверью" if went else "на станции"], Rect2(430, y + 30, 1300, 44), 34, Color("d9b36a"), UI.TITLE)
			UI.label(c, Data.EPI[pid][0 if went else 1], Rect2(430, y + 84, 1260, 120), 28, UI.PAPER)
	else:
		UI.label(c, "Герой", Rect2(0, 280, 1920, 100), 68, UI.PAPER, UI.TITLE, true)
		var hero := "Письмо остаётся при нём. Он может однажды отправить его, а может и нет. Оно больше не обещает вернуть прошлое."
		if kind == "Зимовка":
			hero = "Он кладёт письмо обратно в ящик, но впервые не делает вид, что завтра будет готов к разговору."
		UI.label(c, hero, Rect2(360, 440, 1200, 160), 34, Color("b9d3e8"), UI.ITALIC, true)
		UI.label(c, "Конец", Rect2(0, 660, 1920, 90), 60, UI.PAPER, UI.TITLE, true)
	if page < 4:
		UI.button(c, "Дальше", Rect2(1520, 970, 340, 74), func(): _epilogue_page(page + 1))
	else:
		UI.button(c, "В главное меню", Rect2(720, 890, 480, 74), show_menu)
