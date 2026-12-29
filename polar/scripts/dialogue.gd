extends Control
# Окно разговора: печатающийся текст, голоса, выборы и команды сюжета.
signal finished(call_name: String)
signal note(text: String)
signal mood(who: String, emotion: String)
signal syllable(who: String)
signal scene(pid: String)
const Face := preload("res://scripts/face.gd")
const UI := preload("res://scripts/ui.gd")
const Story := preload("res://scripts/story.gd")

var active := false
var speaker := ""
var _lines: Array = []
var _i := 0
var _call := ""
var _shown := 0.0
var _pitch := 1.0
var _box: Panel
var _name: Label
var _text: Label
var _more: Label
var _portrait: Control
var _face: Control
var _paused := false
var _emotion := ""
var _voice_wait := 0.0
var _choices: VBoxContainer

func _ready() -> void:
	size = Vector2(1920, 1080)
	visible = false
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_box = UI.panel(self, Rect2(36, 826, 1356, 222), UI.box(UI.PAPER, UI.INK, 5))
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait = Control.new()
	_portrait.position = Vector2(18, 20)
	_portrait.size = Vector2(174, 186)
	_portrait.clip_contents = true
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_portrait)
	_name = UI.label(_box, "", Rect2(216, 18, 1100, 40), 30, UI.RED)
	_text = UI.label(_box, "", Rect2(216, 66, 1100, 150), 29)
	_more = UI.label(_box, "дальше", Rect2(1220, 176, 120, 34), 20, Color("8a7a5e"))
	_choices = VBoxContainer.new()
	_choices.position = Vector2(252, 420)
	_choices.size = Vector2(1140, 390)
	_choices.alignment = BoxContainer.ALIGNMENT_END
	_choices.add_theme_constant_override("separation", 12)
	_choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_choices)

func play(node: String) -> void:
	_start(Story.nodes().get(node, []))

func say(who: String, text: String) -> void:
	_start(["%s: %s" % [who, text]])

func _start(lines: Array) -> void:
	_lines = lines
	_i = 0
	_call = ""
	active = true
	visible = true
	_step()

func _jump(target: String) -> void:
	_lines = Story.nodes().get(target.strip_edges(), [])
	_i = 0

func _step() -> void:
	_clear_choices()
	while _i < _lines.size():
		var l: String = _lines[_i]
		_i += 1
		if l.begins_with("?"):
			var p := l.substr(1).split("->")
			if Game.check(p[0].strip_edges()):
				_jump(p[1])
		elif l.begins_with("->"):
			_jump(l.substr(2))
		elif l.begins_with("~"):
			_command(l.substr(1).strip_edges())
			if _paused:
				visible = false
				return
		elif not l.begins_with("*"):
			_show_line(l)
			_collect_choices()
			return
	active = false
	visible = false
	speaker = ""
	finished.emit(_call)

func _collect_choices() -> void:
	while _i < _lines.size() and _lines[_i].begins_with("*"):
		var l: String = _lines[_i].substr(1).strip_edges()
		_i += 1
		if l.begins_with("{"):
			var end := l.find("}")
			if not Game.check(l.substr(1, end - 1)):
				continue
			l = l.substr(end + 1).strip_edges()
		var p := l.split("->")
		var target := p[1]
		var b := UI.button(_choices, p[0].strip_edges(), Rect2(), func():
			_jump(target)
			_step())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(1140, 58)
	_choices.visible = false

func resume() -> void:
	_paused = false
	visible = true
	_step()

func _clear_choices() -> void:
	for c in _choices.get_children():
		_choices.remove_child(c)
		c.queue_free()

func _show_line(l: String) -> void:
	var cut := l.find(":")
	speaker = l.substr(0, cut)
	# «кто(настроение): реплика»
	var tag := ""
	if speaker.ends_with(")"):
		tag = speaker.get_slice("(", 1).trim_suffix(")")
		speaker = speaker.get_slice("(", 0)
	_text.text = l.substr(cut + 1).strip_edges()
	_text.visible_characters = 0
	_shown = 0.0
	var narr := speaker == "narr"
	_emotion = tag
	if not narr or tag != "":
		mood.emit(speaker, tag)
	var person: Array = ["Незнакомец", "", "", "", "#4a4944", 0.75] if speaker == "stranger" else Game.PEOPLE.get(speaker, [])
	_portrait.visible = not person.is_empty()
	if not person.is_empty():
		_set_portrait(speaker)
		_name.text = person[0] if person[1] == "" else "%s, %s" % [person[0], person[1]]
		_name.add_theme_color_override("font_color", Color(person[4]))
		_pitch = person[5]
	else:
		_name.text = "" if narr else "Ты"
		_name.add_theme_color_override("font_color", UI.INK)
		_pitch = 1.0
	var x := 216.0 if _portrait.visible else 46.0
	_name.position.x = x
	_text.position = Vector2(x, 46 if narr else 68)
	_text.size.x = 1316.0 - x
	_text.add_theme_font_override("font", UI.ITALIC if narr else UI.MONO)
	_text.add_theme_font_size_override("font_size", 33 if narr else 29)

func _set_portrait(pid: String) -> void:
	if not is_instance_valid(_face) or _face.id != pid:
		for c in _portrait.get_children():
			c.queue_free()
		_face = Face.new().setup(pid)
		_face.scale = Vector2(0.55, 0.55)
		_face.position = Vector2(-45, 0)
		_portrait.add_child(_face)
	_face.set_emotion(_emotion)

func _command(c: String) -> void:
	var p := c.split(" ", false, 1)
	var a: String = p[1] if p.size() > 1 else ""
	match p[0]:
		"scene":
			_paused = true
			scene.emit(a)
		"set":
			Game.set_flag(a)
		"unset":
			Game.set_flag(a, false)
		"goal":
			Game.s.goal = a
		"sfx":
			Audio.sfx(a)
		"call":
			_call = a
		"grip":
			Game.s.grip = maxi(0, int(Game.s.grip) + int(a))
		"spend":
			Game.s.evenings = maxi(0, int(Game.s.evenings) - 1)
		"evenings":
			Game.s.evenings = int(a)
			Game.set_flag("ready_sleep", false)
		"give":
			if not Game.has_item(a):
				Game.s.inv.append(a)
				Audio.sfx("pickup")
				note.emit("Получено: " + Game.ITEMS[a][0])
		"take":
			Game.s.inv.erase(a)
		"trust":
			var w := a.split(" ")
			Game.s.trust[w[0]] = Game.trust(w[0]) + int(w[1])
			note.emit(Game.PEOPLE[w[0]][0] + (" это запомнит" if int(w[1]) > 0 else " недовольна" if w[0] == "olya" else " недоволен"))
		"know", "hold":
			var book: Dictionary = Game.s[p[0]]
			if not book.has(a):
				book[a] = true
				Audio.sfx("paper")
				note.emit("Личные дела: новая запись")

func _typing() -> bool:
	return _text.visible_characters >= 0 and _text.visible_characters < _text.text.length()

func _process(delta: float) -> void:
	Audio.duck = active
	if not active or _paused:
		return
	if _typing():
		_shown += delta * float(Game.settings.speed)
		_text.visible_characters = mini(int(_shown), _text.text.length())
		_voice_wait -= delta
		if _voice_wait <= 0.0 and speaker != "narr":
			_voice_wait = randf_range(0.13, 0.19)
			Audio.voice(speaker, _emotion)
			syllable.emit(speaker)
			if _portrait.visible and is_instance_valid(_face):
				_face.talk()
	var typed := not _typing()
	_choices.visible = typed
	_more.visible = typed and _choices.get_child_count() == 0

func advance() -> void:
	if _paused:
		return
	if _typing():
		_text.visible_characters = _text.text.length()
	elif _choices.get_child_count() == 0:
		Audio.sfx("click", 1.3, -8.0)
		_step()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		advance()
		accept_event()

func _unhandled_key_input(e: InputEvent) -> void:
	if active and e.pressed and not e.echo and e.keycode in [KEY_SPACE, KEY_ENTER]:
		advance()
		get_viewport().set_input_as_handled()
