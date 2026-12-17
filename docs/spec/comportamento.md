# Comportamento

A mente do Gopher: o que ele percebe, o que quer fazer e como se sente. Substitui o passeio aleatório do legado, que continua existindo como a Intenção Vagar.

## Visão (E3)

- **CMP-01** — O Gopher percebe Plantas, Material, Tocas, Obras e outros Gophers cujo centro está a até `Mind.SIGHT_RADIUS` do seu. Todas as Fases da vida veem.

## Necessidades e Intenção (E3, com cada Intenção a partir da sua Etapa)

- **CMP-02** — Cada Gopher reavalia a Intenção a cada `Mind.THINK_EVERY_TICKS` Ticks, começando num Tick sorteado para que os Gophers não pensem todos juntos. Também reavalia na hora quando a Intenção atual termina ou fica impossível (o alvo sumiu, morreu ou saiu da Visão).
- **CMP-03** — As Intenções, com a Necessidade de cada uma (de 0 a 1) e a Etapa em que entram:

  | Intenção | Necessidade | Quem pode | Alvo viável | Etapa |
  |---|---|---|---|---|
  | Comer | 0 se Cheio; senão (`MAX_SATIETY` − Saciedade) / `MAX_SATIETY`, multiplicada por `Mind.HUNGER_URGENCY` com Fome, até 1 | todos | uma Planta pronta na Visão, ou uma Dica (SOC-07) | E3 |
  | Conversar | Solidão / 10 | quem fala (GOP-23) | um Gopher que fala, na Visão, fora de Conversa, sem Expulsão, não odiado e fora do intervalo do par (SOC-08) | E4 |
  | Encontrar o par | `Mind.MATE_URGENCY` quando o Casal pode reproduzir (REP-04) | adulto em Casal | o outro do Casal | E5 |
  | Juntar material | `Mind.BUILD_URGENCY` | adulto de Casal sem Toca completa, sem Material na boca | Material na Visão | E6 |
  | Construir | `Mind.BUILD_URGENCY` | adulto de Casal sem Toca completa, com Material na boca | a Obra do Casal, ou um lugar para começá-la (CON-03) | E6 |
  | Vagar | `Mind.WANDER_URGENCY` | todos | sempre viável | E1 |

  Na E6, Encontrar o par passa a ter como alvo a Toca do Casal e se chama Ir para a Toca (REP-04).
- **CMP-04** — O Gopher escolhe a Intenção viável de maior Necessidade. Empate fica com a que vem antes na tabela. Uma Intenção sem alvo viável não conta.
- **CMP-05** — O Gopher só troca de Intenção se a nova tiver Necessidade maior que a atual em mais de `Mind.HYSTERESIS`. Assim ele não fica indeciso entre duas.
- **CMP-06** — Escolha do alvo: em Comer, a Planta pronta mais próxima, ou a da Dica se for a única; em Conversar, o Gopher de maior Afinidade, e com Afinidade igual o mais próximo, preferindo sempre o outro do Casal; em Juntar material, o mais próximo.
- **CMP-07** — Antes da E3, todos os Gophers só Vagam, como no legado, e comem o que pisam (PLA-07).
- **CMP-08** — Um Gopher em Expulsão (SOC-13) tem uma só Intenção, Sair, que vence todas as outras e tem como alvo o ponto da borda mais próximo.

## Humor (E3, com os Humores sociais na E4 e na E5)

- **CMP-09** — O Humor não é sorteado nem guardado: é calculado a cada Tick do estado do Gopher, pela primeira linha verdadeira desta tabela:

  | Humor | Quando | Etapa |
  |---|---|---|
  | exilado | em Expulsão | E4 |
  | bravo | um Gopher que ele odeia está a até `Mind.ANGER_RADIUS` | E4 |
  | faminto | com Fome | E3 |
  | solitário | Solidão a partir de `Mind.LONELY_AT` | E4 |
  | apaixonado | em Conversa com quem ele ama, ou a até `Mind.ANGER_RADIUS` do outro do Casal | E5 |
  | feliz | gostou de uma Conversa ou comeu nos últimos `Mind.HAPPY_TICKS` Ticks | E3 |
  | sonolento | idoso | E3 |
  | neutro | nenhuma das anteriores | E3 |

- **CMP-10** — O Humor aparece no rosto da Figurinha (ART-06) e no Painel. Ele não muda o comportamento.

## Parâmetros

| Parâmetro | Valor | Significado |
|---|---|---|
| `Mind.SIGHT_RADIUS` | 15 | Raio da Visão, em cm |
| `Mind.THINK_EVERY_TICKS` | 30 | Ticks entre duas reavaliações da Intenção (0,5 s) |
| `Mind.HUNGER_URGENCY` | 2 | Multiplicador da Necessidade de comer com Fome |
| `Mind.MATE_URGENCY` | 0.5 | Necessidade de encontrar o par |
| `Mind.BUILD_URGENCY` | 0.4 | Necessidade de juntar Material e construir |
| `Mind.WANDER_URGENCY` | 0.15 | Necessidade de Vagar |
| `Mind.HYSTERESIS` | 0.1 | Vantagem mínima para trocar de Intenção |
| `Mind.ANGER_RADIUS` | 5 | Distância em que o Humor reage a quem ele odeia ou ao par, em cm |
| `Mind.LONELY_AT` | 7 | Solidão a partir da qual o Gopher fica solitário |
| `Mind.HAPPY_TICKS` | 600 | Ticks em que uma Conversa boa ou uma refeição deixam o Gopher feliz (10 s) |
