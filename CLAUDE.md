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

Ficam definidos na etapa E0 e são anotados aqui pela issue que os criar:

- testes de lógica, sem tela (gdUnit4, `--headless`);
- lint e formatação (`gdlint`, `gdformat`, do pacote `gdtoolkit`);
- harness de screenshot e medida de FPS (precisa de GPU);
- simulação longa sem tela, com relatório de população.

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

Cuidados do PowerShell: aspas e `$` em argumentos do `agy` precisam de escape, então textos longos vão por arquivo, não pela linha de comando. A versão exata do Godot e o caminho do executável são fixados na E0 e anotados aqui.
