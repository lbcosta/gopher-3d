# Gophers

## Traços (E1, com Longevidade, Generosidade, Carência e Metabolismo na E3)

- **GOP-01** — Todo Gopher nasce bebê, com Idade zero, Saciedade `Gopher.MAX_SATIETY` e Solidão zero. Os Gophers do início são a exceção (SIM-07).
- **GOP-02** — Cada Traço tem níveis com a mesma chance de sorteio. Os Gophers do início sorteiam cada Traço de forma independente; os Filhotes herdam (REP-07).
- **GOP-03** — Velocidade: lento, normal ou rápido. É o tamanho do Passo, em centímetros por Tick.
- **GOP-04** — Cor: uma das sete cores da Paleta, nenhuma verde: Clássico (o azul do Go), Cereja, Tangerina, Ouro, Chiclete, Uva e Cacau. Os Gophers do início recebem as cores sem repetição: a Paleta é embaralhada e distribuída em ordem, e embaralhada de novo a cada sete.
- **GOP-05** — Nome: um prenome da lista de 1000 do legado (do 101º ao 1100º mais comum nos Censos do IBGE, sem acentos). Dois Gophers vivos nunca têm o mesmo nome. Um nome já usado por um Gopher que morreu ou foi expulso ganha um numeral romano na próxima vez: "Ana", depois "Ana II", "Ana III". Os Gophers do início sorteiam sem repetição.
- **GOP-06** — Longevidade: curta, média ou longa. O valor em Ticks é o do nível multiplicado por um fator sorteado entre `Gopher.LIFESPAN_JITTER_MIN` e `Gopher.LIFESPAN_JITTER_MAX`.
- **GOP-07** — Generosidade: baixa, média ou alta. É a chance de uma Doação (SOC-10).
- **GOP-08** — Carência: baixa, média ou alta. Define quantos Ticks a Solidão leva para subir 1 ponto (SOC-09).
- **GOP-09** — Metabolismo: lento, normal ou acelerado. Multiplica a perda de Saciedade (GOP-26).
- **GOP-10** — No nascimento, cada Gopher sorteia a Maturidade: a Idade em que vira criança, adolescente e adulto, com a mesma chance para cada valor dentro dos intervalos da tabela. Ele vira idoso na Idade `Gopher.ELDER_AT` × Longevidade.
- **GOP-11** — A direção inicial é sorteada entre 0º e 359º, em graus inteiros.

## Posição inicial (E1)

- **GOP-12** — Os Gophers do início são espalhados um de cada vez, com o Raio de colisão inteiro dentro do Chão. Cada um tenta até `Gopher.SPAWN_ATTEMPTS` posições sem sobrepor Gophers, Plantas e Tocas já colocados e, se não achar, fica na última sorteada.

## Movimento (E1)

- **GOP-13** — Um Gopher vivo dá um Passo por Tick na sua direção, a não ser que a Intenção o mantenha parado (comendo, em Conversa, construindo).
- **GOP-14** — Os ângulos são em graus: 0º aponta para +x, e o ângulo cresce de +x para +z.
- **GOP-15** — Na Intenção Vagar, antes de cada Passo, com chance `Gopher.TURN_CHANCE`, o Gopher gira um ângulo inteiro sorteado entre −`Gopher.MAX_TURN` e +`Gopher.MAX_TURN`. Nos outros Passos, segue reto.
- **GOP-16** — Numa Intenção com alvo, a direção aponta para o alvo a cada Tick. O Gopher chegou quando o seu Raio de colisão toca o alvo.
- **GOP-17** — Se o Passo levaria o Raio de colisão para fora do Chão, o Gopher quica: a componente do Passo perpendicular à borda se inverte (nos cantos, as duas). O Raio de colisão nunca sai do Chão.
- **GOP-18** — O idoso anda com o Passo multiplicado por `Gopher.ELDER_SPEED_FACTOR`.

## Colisão (E1)

- **GOP-19** — Há Colisão quando o Passo faria o Raio de colisão sobrepor o de outro Gopher vivo, ou o de uma Toca ou Obra, e além disso aproximaria os dois. Quem já se sobrepõe pode dar Passos que afastam. Centros coincidentes não colidem.
- **GOP-20** — Na Colisão, o Gopher quica como numa parede: a componente do Passo ao longo da reta entre os dois centros se inverte, e a outra se mantém. A direção passa a ser a do Passo resultante.
- **GOP-21** — O Passo resultante não é conferido de novo, então pequenas sobreposições podem acontecer. Mortos não são obstáculos.

## Fases da vida e tamanho (E1, com o idoso na E3)

- **GOP-22** — As Fases da vida são bebê, criança, adolescente, adulto e idoso, nessa ordem, nas Idades de GOP-10.
- **GOP-23** — O que cada Fase pode fazer:

  | Fase | Ver, andar, comer | Falar e escutar | Doar | Formar Casal, reproduzir, juntar Material, construir |
  |---|---|---|---|---|
  | bebê, criança | sim | não | não | não |
  | adolescente | sim | sim | sim | não |
  | adulto | sim | sim | sim | sim |
  | idoso | sim | sim | sim | não; continua no Casal que já tinha |

- **GOP-24** — A escala do Gopher cresce em linha reta com a Idade: `Gopher.SCALE_BABY` ao nascer, `Gopher.SCALE_CHILD` ao virar criança, `Gopher.SCALE_TEEN` ao virar adolescente e 1 ao virar adulto, e depois não muda. O Raio de colisão é `Gopher.HIT_RADIUS` vezes a escala. A Figurinha é dimensionada para caber nele.
- **GOP-25** — Um Gopher que cresce encostado na borda ou num obstáculo é empurrado para longe dele.

## Saciedade, Fome e morte (E1, com Metabolismo e velhice na E3)

- **GOP-26** — A cada Tick, a Saciedade cai `Gopher.SATIETY_LOSS` × custo da Velocidade × fator do Metabolismo, parado ou não.
- **GOP-27** — A Saciedade tem teto `Gopher.MAX_SATIETY`; o que passar dele ao comer se perde.
- **GOP-28** — O Gopher tem Fome com Saciedade até `Gopher.HUNGRY_AT`, e está Cheio com Saciedade no teto. Cheio não come.
- **GOP-29** — Com Saciedade zero, o Gopher morre de fome.
- **GOP-30** — Com Idade igual à Longevidade, o Gopher morre de velhice.
- **GOP-31** — Um Gopher morto para na hora e deixa a Colônia no fim do Tick (SIM-09). As Afinidades dos outros por ele são apagadas, e os Eventos que o citam continuam no Log e nas Linhas do tempo.

## Eventos (E1, cada um a partir da Etapa da sua regra)

- **GOP-32** — Geram Eventos: nascer (só Filhotes), mudar de Fase da vida, passar a ter Fome (uma vez, até sair da Fome), morrer de fome, de velhice ou de solidão, formar Casal, ter Filhote, ser expulso, terminar uma Toca.
- **GOP-33** — Cada Evento tem Gravidade: perda para mortes e Expulsões, alerta para Fome, informação para o resto.

## Parâmetros

| Parâmetro | Valor | Significado |
|---|---|---|
| `Gopher.MAX_SATIETY` | 10 | Teto da Saciedade |
| `Gopher.HUNGRY_AT` | 3 | Saciedade em que a Fome começa |
| `Gopher.SATIETY_LOSS` | 0.001 | Saciedade perdida por Tick, antes dos multiplicadores (1 ponto a cada ~16,7 s) |
| `Gopher.SPEED_STEP[Speed.SLOW]` | 0.0125 | Passo do lento, em cm por Tick (0,75 cm/s) |
| `Gopher.SPEED_STEP[Speed.NORMAL]` | 0.025 | Passo do normal, em cm por Tick (1,5 cm/s) |
| `Gopher.SPEED_STEP[Speed.FAST]` | 0.05 | Passo do rápido, em cm por Tick (3 cm/s) |
| `Gopher.SPEED_COST[Speed.SLOW]` | 0.8 | Multiplicador da perda de Saciedade do lento |
| `Gopher.SPEED_COST[Speed.NORMAL]` | 1.0 | Multiplicador da perda de Saciedade do normal |
| `Gopher.SPEED_COST[Speed.FAST]` | 1.3 | Multiplicador da perda de Saciedade do rápido |
| `Gopher.METABOLISM_FACTOR[Metabolism.SLOW]` | 0.8 | Multiplicador do Metabolismo lento |
| `Gopher.METABOLISM_FACTOR[Metabolism.NORMAL]` | 1.0 | Multiplicador do Metabolismo normal |
| `Gopher.METABOLISM_FACTOR[Metabolism.FAST]` | 1.25 | Multiplicador do Metabolismo acelerado |
| `Gopher.LIFESPAN[Lifespan.SHORT]` | 32400 | Longevidade curta, em Ticks (9 min) (*a calibrar*) |
| `Gopher.LIFESPAN[Lifespan.MEDIUM]` | 43200 | Longevidade média, em Ticks (12 min) (*a calibrar*) |
| `Gopher.LIFESPAN[Lifespan.LONG]` | 54000 | Longevidade longa, em Ticks (15 min) (*a calibrar*) |
| `Gopher.LIFESPAN_JITTER_MIN` | 0.9 | Menor fator sorteado sobre a Longevidade |
| `Gopher.LIFESPAN_JITTER_MAX` | 1.1 | Maior fator sorteado sobre a Longevidade |
| `Gopher.ELDER_AT` | 0.8 | Fração da Longevidade em que o Gopher vira idoso |
| `Gopher.ELDER_SPEED_FACTOR` | 0.6 | Multiplicador do Passo do idoso |
| `Gopher.MATURITY[Stage.CHILD].min` | 600 | Idade mínima para virar criança, em Ticks (10 s) |
| `Gopher.MATURITY[Stage.CHILD].max` | 1200 | Idade máxima para virar criança, em Ticks (20 s) |
| `Gopher.MATURITY[Stage.TEEN].min` | 1500 | Idade mínima para virar adolescente, em Ticks (25 s) |
| `Gopher.MATURITY[Stage.TEEN].max` | 2400 | Idade máxima para virar adolescente, em Ticks (40 s) |
| `Gopher.MATURITY[Stage.ADULT].min` | 2700 | Idade mínima para virar adulto, em Ticks (45 s) |
| `Gopher.MATURITY[Stage.ADULT].max` | 3600 | Idade máxima para virar adulto, em Ticks (60 s) |
| `Gopher.TURN_CHANCE` | 0.03 | Chance de girar antes de um Passo, ao Vagar (*a calibrar*) |
| `Gopher.MAX_TURN` | 90 | Maior giro para cada lado, em graus |
| `Gopher.SPAWN_ATTEMPTS` | 100 | Posições tentadas ao espalhar um Gopher |
| `Gopher.HIT_RADIUS` | 1.6 | Raio de colisão do adulto, em cm |
| `Gopher.SCALE_BABY` | 0.35 | Escala ao nascer |
| `Gopher.SCALE_CHILD` | 0.55 | Escala ao virar criança |
| `Gopher.SCALE_TEEN` | 0.8 | Escala ao virar adolescente |
