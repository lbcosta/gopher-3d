# Verificação

Depois de cada entrega do AGY, o Claude roda estes passos, nesta ordem. A issue só é aceita se todos passarem; o primeiro que falha vira o feedback da próxima tentativa. A skill [`verificar-entrega`](../../.claude/skills/verificar-entrega/SKILL.md) diz como rodá-los: um script faz os passos 1 a 5.

1. **Testes intactos:** nenhum arquivo em `tests/**` mudou desde o commit dos testes, nem apareceu um novo. O `git diff` não mostra arquivos novos ainda não rastreados, então eles são conferidos à parte.
2. **Diff permitido:** só mudaram arquivos da lista "Pode criar ou mudar" da issue, e o HEAD é o mesmo (o AGY não commitou).
3. **Testes da issue:** passam.
4. **Todos os testes:** passam, incluindo o de tabelas de parâmetros contra a spec.
5. **Lint e formatação:** `gdlint` e `gdformat --check` limpos.
6. **Revisão contra a spec:** o Claude lê o diff inteiro e confere cada critério de aceite e cada regra citada, além das convenções do `CLAUDE.md` (lógica sem nós de cena, sorteios injetáveis, nada de alocação por Tick, comentários em português explicando o porquê). Comportamento a mais, não pedido, também reprova. O subagente `revisor-spec` faz uma leitura independente antes; o Claude confere os achados dele e decide.
7. **Visual (só `tipo:visual`):** o Claude roda o harness nos cenários da issue, olha os screenshots e responde por escrito, no PR, cada pergunta da seção 20 da [direção de arte](../arte/direcao-de-arte.md), e confere de novo com a profundidade de campo desligada. O subagente `critico-de-arte` dá uma segunda opinião. Também confere DES-01 quando a issue mexe no desenho.
8. **Simulação longa (a partir da E4):** uma Simulação sem tela de 10 minutos de jogo não quebra nem deixa a população fora do esperado para a Etapa.

## Depois de passar

O Claude commita o código (Conventional Commits, citando os IDs da spec), faz push, abre o PR para o `develop` com as respostas da verificação no corpo, faz merge com merge commit, fecha a issue e apaga a worktree.

## Limite de tentativas

Três entregas reprovadas na mesma issue: o Claude comenta na issue o que falhou em cada tentativa, põe `needs-info`, mantém o branch e segue ([autonomia.md](autonomia.md)).
