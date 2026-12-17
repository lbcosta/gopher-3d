class_name CliArgs
extends RefCounted


# Interpreta argumentos de linha de comando no formato --nome=valor ou --nome.
static func parse(args: PackedStringArray) -> Dictionary:
	var parsed: Dictionary = {}
	for arg in args:
		if not arg.begins_with("--"):
			continue
		var body := arg.substr(2)
		if body.is_empty():
			continue
		var separator := body.find("=")
		if separator == -1:
			parsed[body] = "true"
		else:
			var key := body.substr(0, separator)
			if key.is_empty():
				continue
			parsed[key] = body.substr(separator + 1)
	return parsed
