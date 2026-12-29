extends "res://scripts/modal.gd"
# Мини-игры вечеров: выбрать need карточек. Ошибка не останавливает игру, а ставит другие флаги.
const ACTS := {
	"soup": {"title": "Три добавки", "hint": "Нажмите на троих, кому достанется мясо.", "need": 3, "next": "olya_s2",
		"items": [["Максиму: чинил свет", "fed_maxim"], ["Паше: считал банки", "fed_pasha"], ["Тимуру: с мороза", "fed_timur"], ["Соне: молчит и мёрзнет", "fed_sonya"], ["Оле: она не ела", "fed_olya"], ["Себе: а чё такого", "fed_me"]]},
	"log": {"title": "Журнал связи", "hint": "Нажимайте листки по порядку событий.", "need": 4, "next": "ilya_s2", "right": [2, 0, 3, 1], "flag": "log_ok",
		"items": [["«Повторяю, трещина уже выше вешки!»", ""], ["«Ким под машиной. Врача, быстро!»", ""], ["«Артём, склон не держит. Сворачивай»", ""], ["«Тимур, не выезжай. Третий раз говорю!»", ""]]},
	"kettle": {"title": "Реанимация чайника", "hint": "Нажимайте шаги по порядку.", "need": 4, "next": "maxim_s2", "right": [2, 1, 3, 0], "flag": "kettle_ok",
		"items": [["Воткнуть в розетку", ""], ["Зачистить провод", ""], ["Выдернуть из розетки", ""], ["Замотать изолентой", ""]]},
	"bag": {"title": "Сумка для Тимура", "hint": "Выберите три вещи.", "need": 3, "next": "vera_s2",
		"items": [["Химическая грелка", "bag_heat"], ["Бинт", "bag_bint"], ["Спирт: внутрь, для духа", "bag_spirt"], ["Сгущёнка", "bag_milk"], ["Ртутный градусник", "bag_temp"]]},
	"shift": {"title": "Ночное дежурство", "hint": "Выберите двоих.", "need": 2, "next": "artem_s2",
		"items": [["Максим", "duty_maxim"], ["Костя", "duty_kostya"], ["Соня", "duty_sonya"], ["Паша", "duty_pasha"], ["Артём", "duty_artem"]]},
	"meteo": {"title": "Показания", "hint": "Выберите два прибора.", "need": 2, "next": "dasha_s2",
		"items": [["Барометр", "read_baro"], ["Флюгер", "read_vane"], ["Термометр", "read_temp"]]},
	"crawler": {"title": "Вездеход перед выездом", "hint": "Выберите две вещи.", "need": 2, "next": "timur_s2",
		"items": [["Гусеничный палец", "chk_track"], ["Рацию", "chk_radio"], ["Печку в кабине", ""], ["Музыку", ""]]},
	"cores": {"title": "Керны", "hint": "Нажимайте сверху вниз: от свежего к старому.", "need": 4, "next": "nina_s2", "right": [2, 0, 3, 1], "flag": "cores_ok",
		"items": [["Крупные пузырьки, пыль", ""], ["Пузырьки еле видны", ""], ["Рыхлый свежий снег", ""], ["Мелкие пузырьки", ""]]},
	"check": {"title": "Проверка модели", "hint": "Выберите два теста.", "need": 2, "next": "kostya_s2",
		"items": [["Прогнать на пустой комнате", "test_empty"], ["Сверить с рулеткой", "test_tape"], ["Перезагрузить и помолиться", ""], ["Спросить Пашу", ""]]},
	"frame": {"title": "Один кадр", "hint": "Выберите один.", "need": 1, "next": "lera_s2",
		"items": [["Максим с чайником", ""], ["Артём в фуражке", ""], ["Оля спит за столом", "print_olya"], ["Лера, негатив без подписи", "print_lera"]]},
	"stock": {"title": "Акт списания", "hint": "Выберите три позиции.", "need": 3, "next": "pasha_s2",
		"items": [["Вздутая банка кильки", "drop_bad"], ["Сгущёнка, срок вчера", ""], ["Сухари 1998 года", "drop_old"], ["Шоколад, заначка Паши", "drop_choc"], ["Тушёнка, свежая", ""]]},
	"diary": {"title": "Дневник практики", "hint": "Выберите две записи.", "need": 2, "next": "sonya_s2",
		"items": [["Тень в коридоре длиннее коридора", "note_shadow"], ["Сегодня на ужин суп", ""], ["Часы в кухне отстают", "note_clock"], ["Всё идёт по плану", ""]]},
}
var act := ""
var picked: Array = []

func _ready() -> void:
	locked = true
	var a: Dictionary = ACTS[act]
	var p := frame(a.title, Rect2(360, 130, 1200, 820))
	UI.label(p, a.hint, Rect2(60, 90, 1080, 40), 26, UI.RED, UI.MONO, true)
	for i in a.items.size():
		var n: int = i
		var b := UI.button(p, a.items[i][0], Rect2(100, 150 + i * 105, 1000, 90), func(): pass)
		b.pressed.connect(func(): _pick(n, b))

func _pick(i: int, b: Button) -> void:
	var a: Dictionary = ACTS[act]
	if picked.size() >= a.need or picked.has(i):
		return
	picked.append(i)
	b.disabled = true
	if a.has("right"):
		b.text = "%d. %s" % [picked.size(), b.text]
	Audio.sfx("paper")
	if picked.size() < a.need:
		return
	for k in picked:
		if a.items[k][1] != "":
			Game.set_flag(a.items[k][1])
	if a.has("right"):
		Game.set_flag(a.flag, picked == a.right)
	finish_later(1.2)
