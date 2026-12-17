# Modo autônomo: um Vai até o fim

O mantenedor dá um único comando, `/vai`, e o Claude constrói o jogo sozinho, Etapa por Etapa, até a última definida em [docs/etapas.md](../etapas.md). Ninguém aprova issues no meio. Quando o mantenedor volta, encontra tudo pronto e um Relatório.

## Regras do modo autônomo

- **Único portão humano:** o PR da definição (spec, glossário, ADRs, processo). Depois do merge dele, as issues nascem prontas, sem `needs-triage`.
- **Falha repetida:** uma issue que falha na verificação 3 vezes recebe `needs-info`, as issues que dependem dela ficam paradas, e o trabalho segue nas independentes. O Vai só para se nada mais puder andar.
- **Ambiguidade:** o Claude decide pela leitura mais provável da spec e da direção de arte, registra a decisão num ADR curto com o rótulo `decisao-autonoma` e lista no Relatório, para o mantenedor desfazer o que não gostar.
- **Relatório:** cada Vai termina com um arquivo em `docs/relatorios/` ([docs/processo/autonomia.md](../processo/autonomia.md)).

## Consequências

- O Claude Code precisa rodar na máquina do mantenedor, que fica ligada durante o Vai.
- A spec precisa estar completa antes do Vai; lacunas viram decisões autônomas, não perguntas.
- O merge no `develop` é automático quando a verificação passa. Nada vai para a `main` sem o mantenedor pedir uma release.

## Alternativas consideradas

- **Aprovar cada issue,** como no legado: mais controle, mas o mantenedor viraria o gargalo.
- **Um Vai por Etapa:** pontos de revisão naturais, recusados pelo mantenedor em favor de ir até o fim.
