extends Control
# Вечер вдвоём: вы куда-то идёте, садитесь рядом, собеседник крупно и со своими эмоциями.
const UI := preload("res://scripts/ui.gd")
const Face := preload("res://scripts/face.gd")
const Room := preload("res://scripts/room.gd")
# комната, точка наезда, что происходит
const SCENES := {
	"olya": ["kitchen", Vector2(700, 520), "Вы садитесь у плиты чистить картошку."],
	"maxim": ["generator", Vector2(900, 560), "Вы спускаетесь в дизельную с фонариком."],
	"ilya": ["radio", Vector2(960, 520), "Илья молча выдвигает второй стул."],
	"vera": ["medbay", Vector2(1350, 500), "Вы идёте в медпункт считать аптечку."],
	"artem": ["common", Vector2(960, 420), "Вы уходите в кают-компанию с журналом."],
	"dasha": ["outside", Vector2(900, 560), "Вы выходите на площадку снимать показания."],
	"timur": ["outside", Vector2(420, 700), "Вы идёте к вездеходу."],
	"nina": ["lab", Vector2(500, 560), "Вы садитесь разбирать керны."],
	"kostya": ["lab", Vector2(1000, 520), "Вы подсаживаетесь к его монитору."],
	"lera": ["photolab", Vector2(800, 500), "Лера закрывает дверь и включает красный свет."],
	"pasha": ["storeroom", Vector2(700, 600), "Вы идёте на склад. Паша гремит ключами."],
	"sonya": ["corridor", Vector2(600, 560), "Вы садитесь в коридоре с её дневником."],
}
const AT := Vector2(1120, 360)  # где оказывается лицо
var pid := ""
var holder: Control
var face: Control
var t := 0.0
var seated := false
var _tween: Tween

func setup(id: String) -> Control:
	pid = id
	size = Vector2(1920, 1080)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	var d: Array = SCENES[pid]
	var world := Control.new()
	world.size = size
	world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.pivot_offset = d[1]
	world.scale = Vector2(1.35, 1.35)
	add_child(world)
	if d[0] == "outside":
		UI.shader(world, Rect2(0, 0, 1920, 1080), "sky", {"size_px": size, "mullions": 0.0, "hills": 0.0})
	UI.image(world, UI.art(d[0]), Rect2(0, 0, 1920, 1080))
	if d[0] == "kitchen":
		UI.shader(world, Rect2(764, 149, 432, 342), "sky", {"size_px": Vector2(432, 342)})
	if d[0] == "radio":
		UI.shader(world, Rect2(1334, 164, 352, 272), "sky", {"size_px": Vector2(352, 272)})
	UI.rect(self, Rect2(0, 0, 1920, 1080), Color(0.09, 0.04, 0.03, 0.42))
	_glow(AT + Vector2(-60, 60), 620.0, 0.22)
	holder = Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	face = Face.new().setup(pid)
	face.scale = Vector2(1.42, 1.42)
	face.pivot_offset = Vector2.ZERO
	holder.add_child(face)
	if d[0] == "outside":
		UI.shader(self, Rect2(0, 0, 1920, 1080), "snowfall")
	UI.image(self, UI.art("prop_" + pid), Rect2(0, 0, 1920, 1080))
	_dust()
	var title := UI.label(self, "Вечер вдвоём: " + Game.PEOPLE[pid][0], Rect2(36, 30, 640, 70), 34, UI.PAPER, UI.TITLE, true)
	title.add_theme_stylebox_override("normal", UI.box(Color("1d1712"), Color("a62b20"), 2, 2, 8))
	# собеседник подходит к столу и садится
	var home := AT - Vector2(240, 180) * 1.42
	holder.position = home + Vector2(820, -40)
	_tween = create_tween()
	_tween.tween_property(holder, "position:x", home.x, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_method(func(k: float): holder.position.y = home.y - 40.0 - absf(sin(k * PI * 4.0)) * 22.0, 0.0, 1.0, 1.3)
	_tween.tween_property(holder, "position:y", home.y, 0.45).set_trans(Tween.TRANS_BACK)
	_tween.tween_callback(func(): seated = true)
	return self

func _glow(pos: Vector2, radius: float, alpha: float) -> void:
	var s := Sprite2D.new()
	s.texture = Room.soft_dot(Color(1.0, 0.74, 0.36, alpha))
	s.position = pos
	s.scale = Vector2.ONE * radius / 64.0
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = m
	add_child(s)
	var tw := s.create_tween().set_loops()
	tw.tween_property(s, "modulate:a", 0.78, 1.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(s, "modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE)

func _dust() -> void:
	var p := CPUParticles2D.new()
	p.position = Vector2(900, 500)
	p.amount = 40
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.texture = Room.soft_dot(Color(1, 0.92, 0.75, 0.5))
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(800, 380)
	p.gravity = Vector2(0, -2)
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 10.0
	p.spread = 180.0
	p.scale_amount_min = 0.03
	p.scale_amount_max = 0.09
	add_child(p)

func _process(d: float) -> void:
	t += d
	if face:
		# дыхание и лёгкие движения руками по делу
		face.scale = Vector2(1.42, 1.42 * (1.0 + sin(t * 1.7) * 0.006))
		face.position = Vector2(sin(t * 0.55) * 7.0, maxf(0.0, sin(t * 2.6)) * 3.0 if seated else 0.0)

func emote(e: String) -> void:
	face.set_emotion(e)
	if not seated or e == "":
		return
	var y: float = AT.y - 180.0 * 1.42
	var x: float = AT.x - 240.0 * 1.42
	if _tween:
		_tween.kill()
	holder.position = Vector2(x, y)
	_tween = create_tween()
	match e:
		"happy":
			for i in 2:
				_tween.tween_property(holder, "position:y", y - 24.0, 0.11)
				_tween.tween_property(holder, "position:y", y, 0.13)
		"sad":
			_tween.tween_property(holder, "position:y", y + 30.0, 0.9).set_trans(Tween.TRANS_SINE)
		"angry":
			for dx in [-20.0, 18.0, -12.0, 8.0, 0.0]:
				_tween.tween_property(holder, "position:x", x + dx, 0.05)
		"surprised":
			_tween.tween_property(holder, "position:y", y - 38.0, 0.1)
			_tween.tween_property(holder, "position:y", y, 0.45).set_trans(Tween.TRANS_BOUNCE)

func talk() -> void:
	face.talk()
