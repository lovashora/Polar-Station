extends Node
# Музыка с плавной сменой, слои окружения и пул эффектов.
const LOOPS := ["music_theme", "music_evening", "amb_wind", "amb_generator", "amb_room", "radio_static", "radio_signal", "drone"]
var _cache := {}
var _loops := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
# колонка на кухне
var tracks: Array = []
var track := -1
var spk: AudioStreamPlayer
var spk_paused := false  # игрок сам поставил паузу
var spk_place := ""
var duck := false
var _lowpass: AudioEffectLowPassFilter
var _voices: Array[AudioStreamPlayer] = []
var _vnext := 0

func _ready() -> void:
	for bus in ["Music", "SFX", "Ambient", "Voice", "Speaker"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	_lowpass = AudioEffectLowPassFilter.new()
	_lowpass.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Speaker"), _lowpass)
	for i in 3:
		var v := AudioStreamPlayer.new()
		v.bus = "Voice"
		add_child(v)
		_voices.append(v)
	spk = AudioStreamPlayer.new()
	spk.bus = "Speaker"
	spk.volume_db = -60.0
	add_child(spk)
	spk.finished.connect(func(): spk_play(track + 1))
	tracks = JSON.parse_string(FileAccess.get_file_as_string("res://data/tracks.json"))
	apply_volumes()

func apply_volumes() -> void:
	for pair in [["Music", "music"], ["SFX", "sfx"], ["Ambient", "amb"], ["Voice", "voice"], ["Speaker", "speaker"]]:
		var i := AudioServer.get_bus_index(pair[0])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, Game.settings[pair[1]])))

func _stream(n: String) -> AudioStream:
	if not _cache.has(n):
		var st: AudioStreamOggVorbis = load("res://audio/%s.ogg" % n)
		st.loop = n in LOOPS
		_cache[n] = st
	return _cache[n]

func sfx(n: String, pitch := 1.0, db := 0.0) -> void:
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _stream(n)
	p.pitch_scale = pitch
	p.volume_db = db
	p.play()

func loop(n: String, vol: float, fade := 1.2) -> void:
	if not _loops.has(n):
		if vol <= 0.0:
			return
		var p := AudioStreamPlayer.new()
		p.stream = _stream(n)
		p.bus = "Music" if n.begins_with("music") else "Ambient"
		p.volume_db = -60.0
		add_child(p)
		p.play()
		_loops[n] = {"p": p, "vol": 0.0, "target": 0.0, "rate": 1.0}
	_loops[n].target = vol
	_loops[n].rate = 1.0 / maxf(0.05, fade)

# Задаёт весь звуковой фон сцены: всё, чего нет в словаре, затихает.
func scene(mix: Dictionary) -> void:
	for n in _loops:
		if not mix.has(n):
			loop(n, 0.0)
	for n in mix:
		loop(n, mix[n])

func pitch(n: String, v: float) -> void:
	if _loops.has(n):
		_loops[n].p.pitch_scale = v

func _process(delta: float) -> void:
	_spk_process(delta)
	for n in _loops.keys():
		var l: Dictionary = _loops[n]
		l.vol = move_toward(l.vol, l.target, delta * l.rate)
		l.p.volume_db = linear_to_db(maxf(0.001, l.vol))
		if l.vol <= 0.0 and l.target <= 0.0:
			l.p.queue_free()
			_loops.erase(n)

# слог бормотания; настроение меняет высоту и громкость
func voice(id: String, emotion := "") -> void:
	var p := _voices[_vnext]
	_vnext = (_vnext + 1) % _voices.size()
	var path := "res://audio/voice/%s_%d.ogg" % [id, randi() % 10]
	if not ResourceLoader.exists(path):
		return
	p.stream = load(path)
	p.pitch_scale = {"happy": 1.07, "sad": 0.92, "angry": 1.03, "surprised": 1.13}.get(emotion, 1.0) * randf_range(0.95, 1.06)
	p.volume_db = 2.0 if emotion == "angry" else -5.0 if emotion == "sad" else -1.0
	p.play()

func spk_play(i: int) -> void:
	track = posmod(i, tracks.size())
	var st: AudioStreamOggVorbis = load("res://audio/%s.ogg" % tracks[track].file)
	st.loop = false
	spk.stream = st
	spk_paused = false
	spk.play()

func spk_toggle() -> void:
	if track < 0 or not spk.playing and not spk.stream_paused:
		spk_play(maxi(track, 0))
	else:
		spk_paused = not spk_paused

func spk_on() -> bool:
	return track >= 0 and not spk_paused

# где слышно колонку: "kitchen" рядом, "near" из-за стены, "" не слышно
func spk_room(place: String) -> void:
	spk_place = place

func _spk_process(delta: float) -> void:
	if track < 0:
		return
	spk.stream_paused = spk_paused or spk_place == ""
	var target := 0.0 if spk_place == "kitchen" else -14.0
	if duck:
		target -= 9.0
	spk.volume_db = move_toward(spk.volume_db, target, delta * 30.0)
	_lowpass.cutoff_hz = move_toward(_lowpass.cutoff_hz, 20000.0 if spk_place == "kitchen" else 650.0, delta * 40000.0)
