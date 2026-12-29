extends Node
# Состояние игры, персонажи, предметы, сохранение.
const SAVE := "user://save.json"
const SETTINGS := "user://settings.cfg"

# имя, должность, какой, что держит, цвет имени, высота голоса
const PEOPLE := {
	"maxim": ["Максим", "механик", "Вечно шутит, но в беде первым лезет помогать", "Боится, что без шуток никому не нужен", "#2f5d8a", 0.9],
	"olya": ["Оля", "повар", "Тихая, всё замечает", "Не верит, что выход существует", "#a62b20", 1.35],
	"artem": ["Артём", "начальник станции", "Выглядит лидером, в опасности теряется", "Не умеет признавать ошибки", "#2f5a3a", 0.8],
	"vera": ["Вера", "врач", "Резкая и холодная, но помогает всем", "После предательства никому не доверяет", "#2d6a6a", 1.15],
	"ilya": ["Илья", "радист", "Ворчит и спорит, а в деле самый надёжный", "Обида на Артёма, которую зовёт справедливостью", "#6e4525", 0.65],
	"dasha": ["Даша", "метеоролог", "Дружит со всеми, встаёт на сторону сильного", "Боится остаться одна", "#a03a2e", 1.5],
	"timur": ["Тимур", "водитель вездехода", "Молчаливый и смелый", "Винит себя в чужой беде", "#36474a", 0.7],
	"nina": ["Нина", "геолог", "Самая умная", "Устала и ничего не хочет менять", "#8a641c", 1.05],
	"kostya": ["Костя", "программист", "Кажется трусом, решает то, что другим не по силам", "Не верит в себя", "#4a5566", 1.1],
	"lera": ["Лера", "фотограф", "Умеет нравиться людям", "Привыкла притворяться и не знает, какая она", "#7c2f45", 1.25],
	"pasha": ["Паша", "завхоз", "Всё прячет, но может отдать последнее", "Страх, что не хватит", "#5c5a24", 0.85],
	"sonya": ["Соня", "практикантка", "Самая младшая, смелее многих", "Ждёт, что всё решат за неё", "#1f6b66", 1.6],
}
const ITEMS := {
	"letter": ["Неотправленное письмо", "Ты брал его в руки много раз. Правильные слова всё не находятся."],
	"files": ["Личные дела", "Двенадцать тонких папок. Записи пополняются, когда узнаёшь людей."],
	"wrench": ["Разводной ключ", "Тяжёлый, с чужими инициалами."],
	"milk": ["Сгущёнка", "Банка с синей этикеткой. Местная твёрдая валюта."],
	"fuse": ["Предохранитель", "Из коробки с надписью «НЕ ТРОГАТЬ»."],
}

var s := {}
var settings := {"music": 0.7, "sfx": 0.8, "amb": 0.7, "voice": 0.7, "speaker": 0.75, "speed": 55.0, "full": false}

func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(SETTINGS) == OK:
		for k in settings:
			settings[k] = c.get_value("s", k, settings[k])
	new_game()

func save_settings() -> void:
	var c := ConfigFile.new()
	for k in settings:
		c.set_value("s", k, settings[k])
	c.save(SETTINGS)

func new_game() -> void:
	s = {"month": 1, "room": "kitchen", "flags": {}, "trust": {}, "know": {}, "hold": {}, "inv": ["letter", "files"], "goal": "", "grip": 0, "evenings": 0, "team": [], "stage": "", "strain": 0}

func flag(n: String) -> bool:
	return s.flags.get(n, false)

func set_flag(n: String, v := true) -> void:
	s.flags[n] = v

func has_item(i: String) -> bool:
	return s.inv.has(i)

func trust(id: String) -> int:
	return int(s.trust.get(id, 0))

# условия вида: flag, !flag, has:item, day:2 — через &
func check(cond: String) -> bool:
	for part in cond.split("&", false):
		var p: String = part.strip_edges()
		var no := p.begins_with("!")
		p = p.trim_prefix("!")
		var ok := false
		if p.begins_with("has:"):
			ok = has_item(p.substr(4))
		elif p.begins_with("month:"):
			ok = int(s.month) == int(p.substr(6))
		elif p == "evening":
			ok = int(s.evenings) > 0
		elif p.begins_with("grip>="):
			ok = int(s.grip) >= int(p.substr(6))
		elif p == "weird3":
			ok = ["w_model", "w_photo", "w_door", "w_memory"].filter(flag).size() >= 3
		else:
			ok = flag(p)
		if ok == no:
			return false
	return true

func has_save() -> bool:
	if not FileAccess.file_exists(SAVE):
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	return d is Dictionary and d.has("month")  # сохранения первого эпизода не подходят

func save_game() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(s))

func load_game() -> bool:
	if not has_save():
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not (d is Dictionary and d.has("month")):
		return false
	s = d
	return true
