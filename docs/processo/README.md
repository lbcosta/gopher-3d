# Processo

Como o Gopher 3D é construído: o mantenedor dá um `/vai`, o Claude orquestra e verifica, o AGY implementa ([ADR-0003](../adr/0003-dois-agentes-claude-e-agy.md), [ADR-0004](../adr/0004-modo-autonomo.md)).

## O ciclo de uma issue

```
Claude                                   AGY
──────                                   ───
1. escolhe a próxima issue da Etapa
2. cria o branch e a worktree
3. escreve os testes que falham
   e confere que falham
4. commita os testes
5. escreve o arquivo da tarefa ───────▶ 6. lê a tarefa, a spec e o código
                                          7. edita o código até os testes passarem
                                          8. devolve um resumo em JSON
9. verifica (8 passos)
   ├─ falhou e tentativa < 3: manda o feedback na mesma conversa ─▶ volta ao 7
   ├─ falhou na 3ª: needs-info, segue para a próxima
   └─ passou: commita, abre o PR, faz merge no develop, fecha a issue
```

## Arquivos

- [issue.md](issue.md): o formato da issue e como quebrar uma Etapa em issues.
- [agy.md](agy.md): como o Claude chama o AGY.
- [verificacao.md](verificacao.md): os passos da verificação.
- [autonomia.md](autonomia.md): as regras do Vai, rótulos, falhas, decisões e o Relatório.

O procedimento executável está na skill [`/vai`](../../.claude/skills/vai/SKILL.md).
