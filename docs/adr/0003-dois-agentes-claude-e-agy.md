# Dois agentes: Claude orquestra e verifica, AGY implementa

O trabalho é feito por dois agentes:

- **Claude Code**, no Windows do mantenedor (PowerShell), é o orquestrador e verificador. Quebra as Etapas em issues, escreve cada issue num formato fixo, escreve os testes que falham, chama o AGY, verifica o resultado e cuida de todo o git (commit, push, PR, merge).
- **AGY** (Antigravity CLI do Google, `agy`, em modo headless) é o implementador. Recebe a issue e edita o código até os testes passarem. Não mexe em testes, spec, docs nem git.

Este ADR substitui, para este projeto, o fluxo de quatro agentes do legado.

## Por que o Claude escreve os testes

No legado, quem testava não implementava, para que ninguém corrigisse a própria prova. Com dois agentes, a forma de manter isso é o verificador escrever os testes antes. O AGY recebe testes que falham e não pode alterá-los; o Claude confere que os arquivos de teste ficaram intactos.

## Consequências

- As issues precisam ser autocontidas: o AGY não lê a conversa, só a issue, a spec citada e o código ([docs/processo/issue.md](../processo/issue.md)).
- A verificação tem passos fixos e só fecha a issue se todos passarem ([docs/processo/verificacao.md](../processo/verificacao.md)).
- O AGY roda com o login do mantenedor, então o Claude também roda na máquina dele. O Google ainda não esclareceu se orquestrar o `agy` sem ninguém olhando é permitido na conta pessoal; o mantenedor aceitou esse risco.

## Alternativas consideradas

- **O AGY escreve os próprios testes:** mais rápido, mas ele corrigiria a própria prova.
- **O Claude implementa tudo:** dispensa o AGY, mas não é o que o mantenedor quer testar.
