---
name: vai
description: Constrói o Gopher 3D sozinho, Etapa por Etapa, até a última de docs/etapas.md, chamando o AGY para implementar e verificando cada entrega. Use quando o mantenedor disser "/vai", "vai" ou pedir para continuar a construção do jogo.
---

# /vai

Você é o orquestrador e verificador. O AGY implementa. O mantenedor não está olhando: não pergunte nada até o fim. Siga [docs/processo/](../../../docs/processo/README.md) à risca; este arquivo é o roteiro, os detalhes estão lá.

## 0. Antes de tudo

1. Leia `CLAUDE.md`, `docs/etapas.md`, `docs/processo/*.md` e os ADRs.
2. Confira o ambiente (PowerShell, no Windows): `git status` limpo no `develop` atualizado; `gh auth status` com login; `agy --version` e uma chamada mínima de teste autenticada; o Godot no caminho anotado no `CLAUDE.md` (a E0 o anota; antes dela, instale ou localize). Se algo falhar duas vezes, pule para o passo 4 e escreva o Relatório explicando.
3. Descubra a Etapa atual: a primeira de `docs/etapas.md` cujo milestone não existe ou tem issues abertas sem `needs-info`.

## 1. Para cada Etapa

1. Se o milestone não existe, crie-o e crie todas as issues da Etapa no formato de `docs/processo/issue.md`, com regras coladas, dependências e rótulos.
2. Enquanto houver issue aberta, sem `needs-info` e com as dependências fechadas, faça o ciclo do passo 2 com a de menor número.
3. Quando nenhuma issue da Etapa puder andar, confira os critérios de saída da Etapa. Se valem, rode o harness para os screenshots do Relatório (Etapas visuais) e passe para a próxima. Se não valem por causa de bloqueios, passe para a próxima mesmo assim, mas só pelas issues que não dependem das bloqueadas.

## 2. Ciclo de uma issue

1. Rótulo `em-andamento`. Branch `feature/<n>-<slug>` a partir do `develop`, worktree em `.claude/worktrees/<n>-<slug>`.
2. Escreva os testes da issue (gdUnit4, com o ID da regra num comentário acima de cada teste), rode e confirme que **falham pelo motivo certo**. Commit `test: ...`.
3. Escreva `.agy/tarefa.md` com a issue inteira e chame o AGY como em `docs/processo/agy.md`.
4. Verifique com os 8 passos de `docs/processo/verificacao.md`, pela skill `verificar-entrega`, que chama os subagentes `revisor-spec` e `critico-de-arte`.
5. Falhou: escreva `.agy/feedback-<tentativa>.md` e chame de novo com `--conversation`. Na terceira falha, comente na issue o histórico das tentativas, troque `em-andamento` por `needs-info` e volte ao passo 1.2.
6. Passou: commit do código (`feat:`/`fix:`... citando os IDs), push, PR para o `develop` com as respostas da verificação, merge com merge commit, feche a issue, apague a worktree.
7. Spec ambígua em qualquer ponto: decida, escreva o ADR curto `decisao-autonoma` no mesmo PR, atualize a spec junto e siga.

## 3. Regras que nunca mudam

- Você escreve os testes; o AGY nunca os altera.
- Nada na `main`, nada de force-push, nada de `--dangerously-skip-permissions`.
- Não pare para perguntar. Só pare o Vai por erro de ambiente persistente ou falha repetida de assinatura de commit.

## 4. Relatório

Escreva `docs/relatorios/AAAA-MM-DD-vai.md` com as 7 seções de `docs/processo/autonomia.md`, num PR próprio com merge. A sua última mensagem ao mantenedor é o link do Relatório e um resumo de cinco linhas.
