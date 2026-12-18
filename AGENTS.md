# Gopher 3D

Diorama de simulação em Godot 4.8 (GDScript) na branch isolada `ensaio/kit`.

## Fontes de verdade

- `docs/spec/`: regras de simulação identificadas por ID (ex.: `GOP-07`). A spec vence sobre o código, salvo ADR contrária.
- `GLOSSARY.md`: vocabulário canônico do domínio.
- `docs/adr/`: decisões arquiteturais (ex.: `ADR-0005`).
- `docs/etapas.md`: marcos e progresso do projeto.

## Convenções de código e testes

- **Idioma:** comentários e documentação em português explicando o porquê; identificadores em inglês (`snake_case`, classes `PascalCase`); escrever "Gopher" capitalizado na prosa.
- **Lógica pura:** simulação em classes `RefCounted`, sem nós de cena (`ADR-0005`).
- **Tempo e espaço:** tempo em Ticks (60/s no `_physics_process`); coordenadas 2D no solo em cm como `Vector2(x, z)`.
- **Aleatoriedade:** injetar `RandomNumberGenerator`, sempre com seed fixa nos testes.
- **Dados e constantes:** usar enums como lookup tables indexadas; calcular valores derivados no código. Toda constante sob `## Parâmetros` nas specs deve bater com o nome no código (`tests/test_spec_parameters.gd` verifica).
- **Testes (`gdUnit4`):** nomes em inglês (`test_...`), mensagens de falha em português e comentário com o ID da regra acima de cada teste; parâmetro de testes parametrizados deve chamar-se `_test_parameters` (`gdlint`).
- **Formatação:** indentação com TAB (`gdformat`, largura máxima de 100 caracteres).

## Fluxo do ai-kit (`/vai` pausado nesta branch)

- **`spec`:** escreve somente `changes/NNN/spec.md`, em inglês, incluindo a seção `## Code seams`.
- **`write`:** único escritor do código; lê `intent.md` e o `spec.md` aprovado (começando por `## Code seams`), edita código e testes em `src/` e `tests/`, nunca altera `changes/NNN/` e nunca executa `git commit`, `git push` ou `gh pr`.
- **`verify`:** revisa diff, gates e aderência à spec em modo somente leitura; nunca edita arquivos do repositório.
- **Gates (WSL2 Ubuntu):** `gdlint src tests`, `gdformat --check src tests` (para formatar: `gdformat src tests`), `gdUnit4` headless (`"${GODOT_BIN:-godot}" --headless --path . --import && CI=1 "${GODOT_BIN:-godot}" --headless --path . -s -d --remote-debug tcp://127.0.0.1:0 res://addons/gdUnit4/bin/GdUnitCmdTool.gd --ignoreHeadlessMode -c -rd .godot/relatorios -a tests/test_x.gd`) e `gitleaks`. Nunca use `tools\*.cmd` no Linux.
