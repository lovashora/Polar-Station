extends RefCounted
# Общие элементы интерфейса.
const INK := Color("1d1712")
const PAPER := Color("e9e0c9")
const RED := Color("a62b20")
const MONO := preload("res://fonts/mono.ttf")
const TITLE := preload("res://fonts/title.ttf")
const ITALIC := preload("res://fonts/italic.ttf")

static func box(bg: Color, border: Color, bw := 4, radius := 3, pad := 16) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(bw)
	b.set_corner_radius_all(radius)
	b.set_content_margin_all(pad)
	b.shadow_color = Color(0, 0, 0, 0.3)
	b.shadow_size = 6
	b.shadow_offset = Vector2(5, 7)
	return b

static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = MONO
	t.default_font_size = 26
	t.set_stylebox("normal", "Button", box(PAPER, INK, 3, 3, 12))
	t.set_stylebox("hover", "Button", box(Color("f4ecda"), RED, 4, 3, 12))
	t.set_stylebox("pressed", "Button", box(Color("cbb98d"), INK, 4, 3, 12))
	t.set_stylebox("disabled", "Button", box(Color("b9ad8d"), Color("6b604c"), 3, 3, 12))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "Button", INK)
		t.set_color(c, "CheckBox", INK)
	t.set_color("font_disabled_color", "Button", Color("6b604c"))
	return t

static func rect(parent: Node, r: Rect2, color: Color, stop := false) -> ColorRect:
	var c := ColorRect.new()
	c.position = r.position
	c.size = r.size
	c.color = color
	c.mouse_filter = Control.MOUSE_FILTER_STOP if stop else Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c

static func panel(parent: Node, r: Rect2, style: StyleBox) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	p.add_theme_stylebox_override("panel", style)
	parent.add_child(p)
	return p

static func label(parent: Node, text: String, r: Rect2, fs := 26, color := INK, font: Font = MONO, center := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = r.position
	l.size = r.size
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

static func button(parent: Node, text: String, r: Rect2, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = r.position
	b.size = r.size
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_entered.connect(func(): Audio.sfx("hover"))
	b.pressed.connect(func(): Audio.sfx("click"))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

static func image(parent: Node, tex: Texture2D, r: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = r.position
	t.size = r.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t

static func art(n: String) -> Texture2D:
	return load("res://art/%s.png" % n)

static func head(id: String) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = art("p_" + id)
	a.region = Rect2(85, 0, 310, 340)
	return a

static func shader(parent: Node, r: Rect2, n: String, params := {}) -> ColorRect:
	var c := rect(parent, r, Color.WHITE)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % n)
	for k in params:
		m.set_shader_parameter(k, params[k])
	c.material = m
	return c
