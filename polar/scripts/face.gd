extends Control
# Живое лицо: базовый портрет плюс слои бровей, рта и глаз.
const BROWS := {"happy": "b_happy", "sad": "b_sad", "angry": "b_angry", "surprised": "b_surprised"}
const MOUTHS := {"happy": "m_smile", "sad": "m_sad", "angry": "m_angry", "surprised": "m_o"}
static var _meta := {}
var id := ""
var emotion := ""
var _brows: TextureRect
var _mouth: TextureRect
var _eyes: TextureRect
var _wait := randf_range(1.0, 4.0)
var _blink := -1.0
var _talk := -1.0
var _shown := {}

func setup(pid: String) -> Control:
	if _meta.is_empty():
		_meta = JSON.parse_string(FileAccess.get_file_as_string("res://data/faces.json"))
	id = pid
	size = Vector2(480, 700)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base := TextureRect.new()
	base.texture = load("res://art/p_%s.png" % pid)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	var layers: Array[TextureRect] = []
	for i in 3:
		var t := TextureRect.new()
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.visible = false
		add_child(t)
		layers.append(t)
	_brows = layers[0]
	_mouth = layers[1]
	_eyes = layers[2]
	return self

func set_emotion(e: String) -> void:
	emotion = e
	if _brows:
		_patch(_brows, BROWS.get(e, ""))
		_patch(_mouth, MOUTHS.get(e, ""))
		_patch(_eyes, "eyes_wide" if e == "surprised" else "")

func talk() -> void:
	_talk = 0.0

func _patch(layer: TextureRect, n: String) -> void:
	if _shown.get(layer, "-") == n:
		return
	_shown[layer] = n
	var m: Dictionary = _meta.get(id, {})
	layer.visible = m.has(n)
	if layer.visible:
		layer.texture = load("res://art/face/%s_%s.png" % [id, n])
		layer.size = layer.texture.get_size()
		layer.position = Vector2(m[n][0], m[n][1])

func _process(d: float) -> void:
	# плавное моргание: полуприкрытые веки проявляются, смыкаются и открываются
	if _blink < 0.0:
		_wait -= d
		if _wait <= 0.0:
			_blink = 0.0
	else:
		_blink += d
		var alpha := 1.0
		if _blink < 0.07:
			_patch(_eyes, "eyes_half")
			alpha = _blink / 0.07
		elif _blink < 0.16:
			_patch(_eyes, "eyes_closed")
		elif _blink < 0.25:
			_patch(_eyes, "eyes_half")
			alpha = 1.0 - maxf(0.0, _blink - 0.19) / 0.06
		else:
			_blink = -1.0
			_wait = randf_range(2.0, 5.5) if randf() > 0.15 else 0.12
			_patch(_eyes, "eyes_wide" if emotion == "surprised" else "")
		_eyes.modulate.a = alpha if _blink >= 0.0 else 1.0
	if _talk >= 0.0:
		_talk += d
		if _talk < 0.04 or (_talk >= 0.11 and _talk < 0.15):
			_patch(_mouth, "m_talk1")
		elif _talk < 0.11:
			_patch(_mouth, "m_talk2")
		else:
			_talk = -1.0
			_patch(_mouth, MOUTHS.get(emotion, ""))
