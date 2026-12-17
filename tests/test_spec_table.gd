extends GdUnitTestSuite
# O leitor das tabelas "## Parâmetros" da spec (docs/spec/README.md).

const TABLE := """# Gophers

Um texto com `Gopher.FORA` | 99 | que não é tabela.

| Parâmetro | Valor | Significado |
|---|---|---|
| `Gopher.OUTRA_SECAO` | 1 | Antes da seção certa |

## Parâmetros

| Parâmetro | Valor | Significado |
|---|---|---|
%s

## Depois

| `Gopher.TARDE` | 7 | Fora da seção |
"""

enum Speed { SLOW, FAST }
enum Stage { BABY, CHILD }

const CONSTANTS := {
	"Speed": {"SLOW": 0, "FAST": 1},
	"Stage": {"BABY": 0, "CHILD": 1},
	"MAX_SATIETY": 10,
	"SPEED_STEP": [0.0125, 0.05],
	"MATURITY": {1: {"min": 600, "max": 1200}},
}


func _parse_rows(rows: String) -> Dictionary:
	return SpecTable.parse(TABLE % rows)


func test_parse_reads_only_the_parameters_section() -> void:
	var result := _parse_rows(
		"| `Gopher.MAX_SATIETY` | 10 | Teto |\n| `Social.HATE_AT` | -60 | Ódio |"
	)
	assert_array(result["errors"]).is_empty()
	assert_dict(result["values"]).is_equal({"Gopher.MAX_SATIETY": 10.0, "Social.HATE_AT": -60.0})


func test_parse_reads_indexed_parameters_and_decimals() -> void:
	var result := _parse_rows(
		(
			"| `Gopher.SPEED_STEP[Speed.SLOW]` | 0.0125 | Passo, 0,75 cm/s |\n"
			+ "| `Gopher.MATURITY[Stage.CHILD].min` | 600 | Idade |"
		)
	)
	assert_array(result["errors"]).is_empty()
	assert_dict(result["values"]).is_equal(
		{"Gopher.SPEED_STEP[Speed.SLOW]": 0.0125, "Gopher.MATURITY[Stage.CHILD].min": 600.0}
	)


func test_parse_accepts_windows_line_endings() -> void:
	var text := (TABLE % "| `Gopher.MAX_SATIETY` | 10 | Teto |").replace("\n", "\r\n")
	var result := SpecTable.parse(text)
	assert_array(result["errors"]).is_empty()
	assert_dict(result["values"]).is_equal({"Gopher.MAX_SATIETY": 10.0})


func test_parse_without_the_section_is_empty() -> void:
	var result := SpecTable.parse("# Visão\n\nSem tabela.\n")
	assert_array(result["errors"]).is_empty()
	assert_dict(result["values"]).is_empty()


func test_parse_reads_a_section_that_ends_the_file() -> void:
	var result := SpecTable.parse(
		"## Parâmetros\n\n| Parâmetro | Valor | Significado |\n|---|---|---|\n| `A.B` | 1 | x |"
	)
	assert_dict(result["values"]).is_equal({"A.B": 1.0})


@warning_ignore("unused_parameter")
func test_parse_reports_malformed_rows(
	row: String,
	test_parameters := [
		["| Gopher.SEM_CRASE | 1 | x |"],
		["| `Gopher.VIRGULA` | 0,5 | x |"],
		["| `Gopher.TEXTO` | dez | x |"],
		["| `Gopher.SINAL` | +5 | x |"],
		["| `Gopher.VAZIO` |  | x |"],
		["| `Gopher.CURTA` | 1 |"],
	]
) -> void:
	var result := _parse_rows("| `Gopher.BOA` | 3 | x |\n" + row)
	assert_array(result["errors"]).has_size(1)
	assert_str(result["errors"][0]).contains(row)
	assert_dict(result["values"]).is_equal({"Gopher.BOA": 3.0})


func test_parse_reports_a_repeated_name_and_keeps_the_first() -> void:
	var result := _parse_rows("| `Gopher.A` | 1 | x |\n| `Gopher.A` | 2 | y |")
	assert_array(result["errors"]).has_size(1)
	assert_dict(result["values"]).is_equal({"Gopher.A": 1.0})


@warning_ignore("unused_parameter")
func test_lookup_finds_constants(
	parameter: String,
	expected: float,
	test_parameters := [
		["Gopher.MAX_SATIETY", 10.0],
		["Gopher.SPEED_STEP[Speed.SLOW]", 0.0125],
		["Gopher.SPEED_STEP[Speed.FAST]", 0.05],
		["Gopher.MATURITY[Stage.CHILD].min", 600.0],
		["Gopher.MATURITY[Stage.CHILD].max", 1200.0],
	]
) -> void:
	assert_float(float(SpecTable.lookup(CONSTANTS, parameter))).is_equal(expected)


@warning_ignore("unused_parameter")
func test_lookup_returns_null_when_any_part_is_missing(
	parameter: String,
	test_parameters := [
		["Gopher.NADA"],
		["Gopher.SPEED_STEP[Speed.TURBO]"],
		["Gopher.SPEED_STEP[Ritmo.SLOW]"],
		["Gopher.NADA[Speed.SLOW]"],
		["Gopher.MATURITY[Stage.BABY].min"],
		["Gopher.MATURITY[Stage.CHILD].meio"],
		["Gopher.MAX_SATIETY[Speed.SLOW]"],
		["Gopher"],
	]
) -> void:
	assert_object(SpecTable.lookup(CONSTANTS, parameter)).is_null()


# O caso real: um mapa de constantes vindo de um script.
func test_lookup_reads_a_real_script_constant_map() -> void:
	var constants: Dictionary = (get_script() as Script).get_script_constant_map()
	assert_dict(constants).contains_keys(["Speed", "CONSTANTS"])
	assert_int(constants["Speed"]["FAST"]).is_equal(Speed.FAST)
	assert_int(constants["Stage"]["CHILD"]).is_equal(Stage.CHILD)
