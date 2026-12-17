# Modo autônomo

As regras de um Vai ([ADR-0004](../adr/0004-modo-autonomo.md)).

## Início

- O Vai começa na primeira Etapa não terminada de [docs/etapas.md](../etapas.md) e vai até a última.
- Antes de começar uma Etapa, o Claude cria as issues dela de uma vez, com dependências, no formato de [issue.md](issue.md), e o milestone. As issues nascem prontas para trabalho.
- O Claude confere o ambiente antes da primeira issue: `agy` autenticado, Godot no caminho anotado, `develop` atualizado e sem mudanças locais.

## Durante

- Uma issue por vez, na ordem das dependências.
- **Falha repetida:** `needs-info` e comentário explicando; as issues que dependem dela ficam paradas; as independentes seguem. Uma Etapa com issues bloqueadas não termina, mas a próxima Etapa pode começar pelas issues que não dependem das bloqueadas.
- **Ambiguidade na spec:** o Claude decide pela leitura mais provável, escreve um ADR curto (contexto, decisão, alternativa descartada) com o rótulo `decisao-autonoma` no PR, atualiza a spec no mesmo PR e segue.
- **Erro de ambiente** (o `agy` perdeu o login, o Godot não abre, a rede caiu): o Claude tenta de novo uma vez; se persistir, para o Vai e escreve o Relatório com o que ficou pronto.
- **Assinatura do commit:** se o 1Password falhar duas vezes seguidas, o Claude para o Vai, porque nenhum commit vai passar.
- O Vai nunca mexe na `main`, nunca faz force-push e nunca apaga branches de issues em `needs-info`.

## Fim: o Relatório

O Vai termina quando a última Etapa termina ou quando nada mais pode andar. O Claude escreve `docs/relatorios/AAAA-MM-DD-vai.md`, commita num PR próprio e faz merge. O Relatório tem:

1. **Resumo:** Etapas concluídas, issues feitas, tempo total.
2. **Bloqueios:** cada issue em `needs-info`, o que falhou e o que o Claude acha que falta.
3. **Decisões autônomas:** cada ADR `decisao-autonoma`, em uma linha, com link.
4. **Parâmetros calibrados:** valores mudados, de quanto para quanto, e por quê.
5. **Screenshots:** visão geral, de perto e com Seleção, ao fim de cada Etapa visual (em `docs/relatorios/img/`).
6. **Números:** FPS (p50 e p99) com a Colônia cheia, Tick médio, e o gráfico da população das Simulações longas.
7. **Próximos passos:** o que o Claude recomenda olhar primeiro.
