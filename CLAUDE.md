# Gopher 3D

Simulação de vida artificial em Godot 4 (GDScript). Gophers vivem numa maquete 3D sobre uma mesa, e o jogador só observa. A arte segue a estética de diorama em miniatura de [docs/arte/direcao-de-arte.md](docs/arte/direcao-de-arte.md).

## Fontes da verdade

- **Comportamento:** [docs/spec/](docs/spec/README.md). Cada regra tem um ID, como `GOP-07`; issues, testes, commits e PRs citam esses IDs.
- **Vocabulário:** [GLOSSARY.md](GLOSSARY.md). Use os termos dele em código, testes, issues e docs.
- **Decisões:** [docs/adr/](docs/adr/). Leia os ADRs da área antes de mexer nela.
- **Ordem de construção:** [docs/etapas.md](docs/etapas.md).

Quando o código e a spec divergirem, a spec vence até um ADR dizer o contrário.

## Como o trabalho acontece

Dois agentes ([ADR-0003](docs/adr/0003-dois-agentes-claude-e-agy.md)):

- **Claude Code** (você, nesta sessão no Windows do mantenedor) é o **orquestrador e verificador**. Escreve as issues, escreve os testes que falham, chama o AGY, verifica o resultado, faz commit, PR e merge.
- **AGY** (Antigravity CLI, `agy`) é o **implementador**. Só edita arquivos de código para os testes passarem. Não mexe em testes, spec, docs nem git.

O mantenedor dá um único comando, `/vai`, e o Claude segue sozinho até a última etapa definida ([ADR-0004](docs/adr/0004-modo-autonomo.md)). O procedimento completo está na skill [`.claude/skills/vai/SKILL.md`](.claude/skills/vai/SKILL.md) e em [docs/processo/](docs/processo/README.md).

Durante um `/vai`, não pare para perguntar. Ambiguidade vira decisão sua, registrada num ADR curto e listada no relatório. Falha repetida vira `needs-info` e o trabalho segue nas issues independentes.

## Automações do Claude Code

- **`guarda-git`** (hook): barra force-push, push na `main` ou no `develop`, `gh pr merge --admin` e `--dangerously-skip-permissions`. Se ele barrar, mude o caminho, não o contorne. Ao mexer nele, rode `.claude/hooks/guarda-git.testes.ps1`.
- **`formata-gdscript`** (hook): roda o `gdformat` em cada `.gd` que você edita.
- **`verificar-entrega`** (skill): use a cada entrega do AGY. Os comandos que ela roda ficam em `.claude/verificacao.json`.
- **`revisor-spec`** e **`critico-de-arte`** (subagentes): só leem e opinam; a decisão é sua.

Os hooks só veem o que o Claude faz, não o que o AGY roda. Scripts `.ps1` com acentos são salvos em UTF-8 com BOM, senão o PowerShell 5.1 estraga o texto.

## Comandos

Rode da raiz do repositório ou da worktree, no PowerShell:

- `tools\testes.cmd`: todos os testes, sem tela (gdUnit4). Um arquivo só: `tools\testes.cmd -a tests/test_x.gd`. Saída 100 é teste reprovado; 105, erro de script.
- `tools\lint.cmd` e `tools\formato.cmd`: `gdlint` e `gdformat --check` em `src` e `tests`. Para formatar: `tools\formatar.cmd`.
- `tools\godot.cmd <argumentos>`: o Godot fixado. `GODOT_BIN` troca o executável.
- **Harness** (precisa de GPU): `tools\godot.cmd --path . res://scenes/harness.tscn -- --seed=1 --gophers=40 --advance=600 --select=0 --camera=50,30,140 --shot=C:/pasta/x.png --measure=10 --no-dof --size=1600x900`. Todos os argumentos são opcionais; `--camera` é foco x, foco z e distância. Termina com uma linha `HARNESS {json}` com Frame p50 e p99 e Tick médio.
- **Simulação longa** (sem tela): `tools\godot.cmd --headless --path . -s res://src/tools/long_run.gd -- --seed=1 --minutes=10 --out=C:/pasta/pop.csv`. Escreve a população por minuto de jogo.

Os testes importam o projeto antes de rodar, porque um `class_name` novo só existe depois do import. O CI (`.github/workflows/ci.yml`) roda os mesmos três comandos em cada PR.

## Convenções de código

- Comentários e docs em português, explicando o porquê. Identificadores em inglês, no estilo do GDScript (`snake_case`, classes em `PascalCase`). "Gopher" sempre com inicial maiúscula no texto.
- A simulação é **lógica pura**: classes `RefCounted` sem nós de cena, testáveis sem tela. As cenas só leem o estado e desenham ([ADR-0005](docs/adr/0005-mundo-como-maquete.md)).
- O tempo é contado em Ticks, 60 por segundo, no `_physics_process`. Segundos só aparecem na tela.
- Posições no plano do chão da maquete, em centímetros, como `Vector2(x, z)`. A altura só existe no desenho.
- Os sorteios são injetáveis: a simulação recebe um `RandomNumberGenerator` com semente; os testes passam semente fixa.
- Enums são tabelas indexadas em vez de `match` espalhado.
- Valores derivados são calculados no código, não escritos à mão.
- Toda constante que a spec cita na seção `## Parâmetros` existe no código com o mesmo nome, e um teste confere as duas.
- Testes: nome em inglês descrevendo o comportamento (`test_colony_reports_hunger_once_when_it_starts`), mensagens em português, e o ID da regra num comentário acima do teste.

## Git

- Git Flow: `main` só recebe releases com tag semver; `develop` é a integração e o branch padrão; cada issue tem um branch `feature/<issue>-<slug>`, criado do `develop` e mergeado por PR com merge commit.
- Conventional Commits em inglês (`feat:`, `fix:`, `test:`, `docs:`, `refactor:`, `perf:`, `build:`, `chore:`). Issues e corpos de PR em português.
- Ninguém faz push direto na `main` ou no `develop`, force-push ou reescrita de histórico compartilhado.
- As worktrees das issues ficam em `.claude/worktrees/`, que o git ignora.
- Os commits são assinados pelo 1Password. Se a primeira assinatura falhar com `failed to fill whole buffer`, repita o commit; se falhar de novo, registre no relatório e siga sem aquela issue.

## Ambiente

Tudo roda no Windows nativo do mantenedor, na pasta `C:\Users\leoba\gopher-3d`, com GPU NVIDIA: o Claude Code, o `agy` e o Godot (binário Windows, renderizador Forward+). O shell é o PowerShell. Não use o WSL para este projeto.

Cuidados do PowerShell: aspas e `$` em argumentos do `agy` precisam de escape, então textos longos vão por arquivo, não pela linha de comando.

Versões fixadas na E0:

- **Godot 4.8-stable**, do winget (`GodotEngine.GodotEngine`), em `%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe`. Confirmado em Forward+ na GTX 1650 Ti (4 GB).
- **gdUnit4 6.2.3**, copiado em `addons/gdUnit4` sem os testes dele. Ele não lista o Godot 4.8 como suportado, mas funciona.
- **gdtoolkit 4.8.0**, instalado pelo `uv tool`, em `%USERPROFILE%\.local\bin` (fora do `PATH`; os scripts de `tools` o acham).

O AGY roda com `--model gemini-4-neon-high`. A documentação não diz qual modelo é o mais capaz; este é o primeiro da lista do `agy models`, e entregou bem na issue #5. A saída JSON chega inteira fora de um terminal, e `--mode auto` aprova sozinho as edições e os comandos dos testes, sem regra extra em `settings.json`.

Nos testes parametrizados do gdUnit4, o argumento se chama `_test_parameters`, com sublinhado, senão o gdlint reprova.

No Git Bash, chame os scripts como `./tools/godot.cmd` e com `MSYS_NO_PATHCONV=1`, senão ele estraga os caminhos `res://`.
