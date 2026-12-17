---
name: verificar-entrega
description: Verifica uma entrega do AGY numa issue do Gopher 3D, com um script para os passos mecânicos e subagentes para a revisão. Use toda vez que o AGY devolver uma tarefa, dentro ou fora de um /vai, antes de commitar o código dele.
---

# Verificar uma entrega

Os critérios estão em [docs/processo/verificacao.md](../../../docs/processo/verificacao.md). Aqui está como rodá-los.

## 1. Passos 1 a 5, pelo script

Na raiz da worktree da issue, com `<sha>` sendo o último commit `test:` do branch:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .claude/skills/verificar-entrega/verificar.ps1 -CommitDosTestes <sha>
```

| Saída | Significa | O que fazer |
|---|---|---|
| 0 | Passou | Siga para a revisão |
| 1 | Reprovado | Conta como tentativa. A saída do script é o feedback do AGY |
| 2 | Não verificado | O problema é nosso, não do AGY: corrija a tarefa ou o `.claude/verificacao.json` e rode de novo. Não conta como tentativa e nunca conta como aprovação |

Na E0, enquanto um comando ainda não existe, a saída 2 é esperada. Confira à mão o que der e escreva no PR o que ficou sem verificar.

O script lê de `.agy/tarefa.md` os caminhos **entre crases** dos itens "Pode criar ou mudar" e "Arquivos" (dos testes). Curingas como `src/sim/*.gd` valem, e `*` também atravessa pastas.

## 2. Passo 6, com o `revisor-spec`

Chame o subagente `revisor-spec` com o caminho absoluto da worktree e o número da tentativa, sem a sua opinião sobre a entrega. Ele lê a tarefa e o `.agy/entrega.diff` que o script gerou.

A decisão é sua. Confira cada achado no código e descarte os que não se sustentam. Um achado confirmado que viola uma regra, um critério de aceite ou uma convenção reprova a entrega.

## 3. Passo 7, com o `critico-de-arte` (só `tipo:visual`)

Rode o harness nos cenários da issue, com e sem profundidade de campo. Chame o subagente `critico-de-arte` com os caminhos absolutos dos screenshots, dizendo o que cada um mostra. Olhe os screenshots você também: as respostas vão no PR em seu nome.

## 4. Passo 8, Simulação longa (a partir da E4)

Rode o comando anotado no `CLAUDE.md`.
