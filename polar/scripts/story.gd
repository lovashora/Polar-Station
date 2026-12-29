extends RefCounted
# Читает data/story.txt: «== узел», «кто: реплика», «* выбор -> узел», «? условие -> узел», «~ команда».
static var _nodes := {}

static func nodes() -> Dictionary:
	if _nodes.is_empty():
		var cur := ""
		for raw in FileAccess.get_file_as_string("res://data/story.txt").split("\n"):
			var line := raw.strip_edges()
			if line.is_empty() or line.begins_with("#"):
				continue
			if line.begins_with("=="):
				cur = line.substr(2).strip_edges()
				_nodes[cur] = []
			else:
				_nodes[cur].append(line)
	return _nodes
