# Spec do Gopher 3D

Esta pasta descreve o comportamento do jogo e é a fonte da verdade sobre ele. É dela que o Claude tira as issues e os testes, e é contra ela que ele verifica o que o AGY entregou ([docs/processo/](../processo/README.md)).

## Arquivos

| Arquivo | Prefixo | Assunto | Etapas |
|---|---|---|---|
| [visao.md](visao.md) | — | O que o jogo é, fora de escopo, ideias futuras | — |
| [simulacao.md](simulacao.md) | `SIM` | Tempo, Maquete, população inicial, ordem do Tick | E1 |
| [gophers.md](gophers.md) | `GOP` | Traços, movimento, Colisão, Fases da vida, Saciedade, morte, Eventos | E1, E3 |
| [plantas.md](plantas.md) | `PLA` | Alimentos, Fases da planta, propagação, comer | E1 |
| [comportamento.md](comportamento.md) | `CMP` | Necessidades, Intenção, Humor | E3 a E6 |
| [social.md](social.md) | `SOC` | Conversa, Afinidade, Solidão, Doação, Expulsão | E4 |
| [reproducao.md](reproducao.md) | `REP` | Casal, Filhote, Herança, equilíbrio da população | E5 |
| [construcao.md](construcao.md) | `CON` | Material, Obra, Toca | E6 |
| [interface.md](interface.md) | `UI` | Janela, câmera, Hover, Seleção, Painel, Log | E1, E3 a E6 |
| [arte.md](arte.md) | `ART` | Como cada coisa se parece | E2 a E6 |
| [desempenho.md](desempenho.md) | `DES` | Metas de desempenho e regras que as garantem | E0 a E2 |

Cada seção de um arquivo diz em que Etapa entra. Uma regra sem Etapa na seção entra na primeira Etapa do arquivo.

Os termos com inicial maiúscula estão no [glossário](../../GLOSSARY.md).

## Regras e IDs

- Cada regra tem um ID estável: o prefixo do arquivo e um número, como `GOP-07`. Issues, testes, commits e PRs citam as regras pelo ID.
- Uma regra nova recebe o próximo número livre do arquivo, mesmo quando entra no meio de uma seção.
- Um ID nunca é reaproveitado. Uma regra que deixa de valer fica riscada, com a issue ou o ADR que a removeu: `~~GOP-07~~ (removida em #12)`.
- As regras descrevem comportamento observável, não implementação. A ligação com o código fica nas tabelas de parâmetros.

## Tabelas de parâmetros

Os arquivos com regras terminam numa seção `## Parâmetros`. Um teste (criado na E0) compara cada tabela com as constantes do código e falha apontando a diferença, então o formato é rígido:

| Parâmetro | Valor | Significado |
|---|---|---|
| `Gopher.MAX_SATIETY` | 10 | Teto da Saciedade |

- **Parâmetro:** a constante GDScript, entre crases, com a classe na frente. Elemento de tabela usa índice: `Gopher.SPEED_STEP[Speed.FAST]`. Um intervalo usa também um campo: `Gopher.MATURITY[Stage.CHILD].min`.
- **Valor:** só o número, na unidade do código (Ticks, centímetros, graus ou pontos), com ponto decimal.
- **Significado:** texto livre, que pode trazer a conversão para segundos.

Os valores marcados como *a calibrar* são o ponto de partida. A calibração da E5 ([REP-12](reproducao.md)) pode mudá-los, e cada mudança vai para o Relatório.

## Como a spec muda

Durante um Vai, o Claude pode mudar a spec só por um ADR curto de decisão autônoma ([ADR-0004](../adr/0004-modo-autonomo.md)), no mesmo PR da mudança de código, e lista a mudança no Relatório. Fora de um Vai, a spec muda por PR revisado pelo mantenedor.
