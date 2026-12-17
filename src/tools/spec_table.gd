class_name SpecTable
extends RefCounted
# Leitor das tabelas "## Parâmetros" da spec e avaliador das constantes correspondentes.

const SECTION_HEADER := "## Parâmetros"


static func parse(text: String) -> Dictionary:
	var values := {}
	var errors := PackedStringArray()
	var lines := text.replace("\r\n", "\n").replace("\r", "\n").split("\n")
	var in_section := false

	for i in lines.size():
		var line := lines[i].strip_edges()
		if not in_section:
			if line == SECTION_HEADER:
				in_section = true
			continue
		if line.begins_with("## "):
			break
		if not line.begins_with("|") or _is_separator_line(line):
			continue
		# O cabeçalho da tabela vem logo antes da linha de traços.
		if i + 1 < lines.size() and _is_separator_line(lines[i + 1].strip_edges()):
			continue
		var error := _parse_row(line, values)
		if not error.is_empty():
			errors.append(error)

	return {"values": values, "errors": errors}


static func lookup(constants: Dictionary, parameter: String) -> Variant:
	var first_dot := parameter.find(".")
	if first_dot <= 0 or first_dot == parameter.length() - 1:
		return null
	var path := parameter.substr(first_dot + 1)
	var open_bracket := path.find("[")
	if open_bracket == -1:
		return _as_number(_dict_get(constants, path))
	var close_bracket := path.find("]", open_bracket)
	if open_bracket == 0 or close_bracket == -1:
		return null
	var container: Variant = _dict_get(constants, path.substr(0, open_bracket))
	var index: Variant = _resolve_enum_index(
		constants, path.substr(open_bracket + 1, close_bracket - open_bracket - 1)
	)
	var item: Variant = _get_indexed_item(container, index)
	var tail := path.substr(close_bracket + 1)
	if tail.is_empty():
		return _as_number(item)
	if not tail.begins_with(".") or not (item is Dictionary):
		return null
	return _as_number(_dict_get(item, tail.substr(1)))


static func _parse_row(row: String, values: Dictionary) -> String:
	var cells := _split_cells(row)
	if cells.size() < 3:
		return "Linha com menos de 3 colunas: %s" % row
	var name := _extract_parameter_name(cells[0])
	if name.is_empty():
		return "Parâmetro sem crases: %s" % row
	var value_cell := cells[1].strip_edges()
	if not value_cell.is_valid_float() or value_cell.begins_with("+"):
		return "Valor inválido: %s" % row
	if values.has(name):
		return "Parâmetro repetido (%s): %s" % [name, row]
	values[name] = value_cell.to_float()
	return ""


static func _split_cells(row: String) -> PackedStringArray:
	var inner := row.substr(1)
	if inner.ends_with("|"):
		inner = inner.substr(0, inner.length() - 1)
	return inner.split("|")


static func _extract_parameter_name(cell: String) -> String:
	var trimmed := cell.strip_edges()
	if trimmed.length() < 3 or not trimmed.begins_with("`") or not trimmed.ends_with("`"):
		return ""
	var name := trimmed.substr(1, trimmed.length() - 2)
	if name.strip_edges().is_empty() or name.contains("`"):
		return ""
	return name


static func _is_separator_line(line: String) -> bool:
	if not line.begins_with("|"):
		return false
	var has_dash := false
	for i in line.length():
		var ch := line[i]
		if ch == "-":
			has_dash = true
		elif ch != "|" and ch != ":" and ch != " " and ch != "\t":
			return false
	return has_dash


static func _resolve_enum_index(constants: Dictionary, expr: String) -> Variant:
	var parts := expr.split(".")
	if parts.size() != 2:
		return null
	var enum_map: Variant = _dict_get(constants, parts[0])
	if not (enum_map is Dictionary):
		return null
	return _dict_get(enum_map, parts[1])


static func _get_indexed_item(container: Variant, index: Variant) -> Variant:
	if index == null:
		return null
	if container is Array:
		if index is int and index >= 0 and index < container.size():
			return container[index]
		return null
	if container is Dictionary and container.has(index):
		return container[index]
	return null


static func _dict_get(dict: Dictionary, key: String) -> Variant:
	if dict.has(key):
		return dict[key]
	# Constantes de script e tabelas podem usar StringName como chave.
	var name_key := StringName(key)
	if dict.has(name_key):
		return dict[name_key]
	return null


static func _as_number(value: Variant) -> Variant:
	if value is int or value is float:
		return value
	return null
