extends GdUnitTestSuite
# As constantes do código e as tabelas "## Parâmetros" da spec dizem o mesmo.
# A spec vence: se este teste falha, é o código que muda, ou a spec por um ADR.

const SPEC_DIR := "res://docs/spec"

# Onde mora cada classe citada na spec. Uma classe que ainda não existe fica
# pendente: os parâmetros dela são listados na saída, mas não reprovam.
const SCRIPTS := {
	"Simulation": "res://src/sim/simulation.gd",
	"World": "res://src/sim/world.gd",
	"Colony": "res://src/sim/colony.gd",
	"Gopher": "res://src/sim/gopher.gd",
	"Mind": "res://src/sim/mind.gd",
	"Social": "res://src/sim/social.gd",
	"Family": "res://src/sim/family.gd",
	"Build": "res://src/sim/build.gd",
	"View": "res://src/view/view.gd",
	"Perf": "res://src/tools/perf.gd",
}

# Parâmetros de classes que já existem, mas cuja Etapa ainda não chegou.
# A issue que criar a constante tira o parâmetro daqui.
const NOT_YET: Array[String] = []


func _spec_files() -> PackedStringArray:
	# O .gdignore de docs/ esconde a pasta do import, não do DirAccess.
	var files := PackedStringArray()
	for file in DirAccess.get_files_at(SPEC_DIR):
		if file.ends_with(".md") and file != "README.md":
			files.append(SPEC_DIR.path_join(file))
	return files


func test_every_spec_table_is_well_formed() -> void:
	assert_int(_spec_files().size()).is_greater_equal(10)
	var total := 0
	for path in _spec_files():
		var table := SpecTable.parse(FileAccess.get_file_as_string(path))
		(
			assert_array(table["errors"])
			. override_failure_message("%s tem linhas malformadas: %s" % [path, table["errors"]])
			. is_empty()
		)
		total += table["values"].size()
	# Um leitor que não acha nada passaria calado.
	assert_int(total).is_greater(100)


func test_code_constants_match_the_spec() -> void:
	var problems: Array[String] = []
	var pending: Array[String] = []
	for path in _spec_files():
		var values: Dictionary = SpecTable.parse(FileAccess.get_file_as_string(path))["values"]
		for parameter: String in values:
			var owner := parameter.get_slice(".", 0)
			if not SCRIPTS.has(owner):
				problems.append("%s: a classe %s não está em SCRIPTS" % [parameter, owner])
				continue
			if not ResourceLoader.exists(SCRIPTS[owner]):
				pending.append(parameter)
				continue
			var constants: Dictionary = load(SCRIPTS[owner]).get_script_constant_map()
			var found: Variant = SpecTable.lookup(constants, parameter)
			if NOT_YET.has(parameter):
				if found != null:
					problems.append("%s já existe no código: tire de NOT_YET" % parameter)
				continue
			if found == null:
				problems.append("%s não existe em %s" % [parameter, SCRIPTS[owner]])
			elif not is_equal_approx(float(found), values[parameter]):
				problems.append(
					"%s: a spec diz %s, o código diz %s" % [parameter, values[parameter], found]
				)
	if not pending.is_empty():
		print("parâmetros à espera da Etapa deles: %d" % pending.size())
	assert_array(problems).override_failure_message("\n".join(problems)).is_empty()
