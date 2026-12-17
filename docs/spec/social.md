# Social

Etapa: E4.

## Afinidade

- **SOC-01** — Cada Gopher guarda uma Afinidade por cada Conhecido, de −100 a 100. A Afinidade é criada com valor zero no primeiro contato social (uma Conversa ou uma Doação) e não é recíproca: cada lado guarda a sua.
- **SOC-02** — O Gopher ama um Conhecido com Afinidade a partir de `Social.LOVE_AT` e odeia com Afinidade até `Social.HATE_AT`.
- **SOC-03** — A cada `Social.DRIFT_EVERY_TICKS` Ticks, cada Afinidade se aproxima de zero em 1 ponto. Assim o ódio e o amor que não são alimentados se apagam devagar.

## Conversa

- **SOC-04** — Uma Conversa começa entre dois Gophers que falam (GOP-23), ambos fora de Conversa, quando: um deles, na Intenção Conversar, chega ao outro (o alvo aceita se não odeia quem chegou; se odeia, recusa, e o par espera o mesmo intervalo de SOC-08, [ADR-0008](../adr/0008-recusa-conta-como-conversa.md)); ou dois Gophers que Vagam colidem, com chance `Social.CASUAL_CHAT_CHANCE`.
- **SOC-05** — A Conversa dura `Social.CONVERSATION_TICKS` Ticks. Os dois ficam parados, virados um para o outro, com um Balão.
- **SOC-06** — No fim, cada lado sorteia se gostou, com chance `Social.LIKE_BASE` + Afinidade atual pelo outro / `Social.LIKE_DIVISOR`, limitada entre `Social.LIKE_MIN` e `Social.LIKE_MAX`. Quem gostou soma `Social.LIKE_DELTA` à Afinidade pelo outro; quem não gostou subtrai `Social.DISLIKE_DELTA`. Cada um reduz a própria Solidão em `Social.CONVERSATION_RELIEF`, tendo gostado ou não.
- **SOC-07** — Dica: no fim da Conversa, se um lado tem Fome e o outro vê uma Planta pronta, quem tem Fome recebe a posição dela como alvo viável de Comer, até ela sumir.
- **SOC-08** — O mesmo par só conversa de novo depois de `Social.PAIR_COOLDOWN_TICKS` Ticks.

## Solidão

- **SOC-09** — A partir da adolescência, a Solidão sobe 1 ponto a cada `Social.LONELINESS_TICKS[nível da Carência]` Ticks, até 10. Bebês e crianças não sentem Solidão. Com Solidão 10, o Gopher morre de solidão.

## Doação e rivalidade

- **SOC-10** — Um Gopher que pode doar (GOP-23), com Saciedade a partir de `Social.GIFT_MIN_SATIETY`, que toca um Gopher com Fome, tenta uma Doação uma vez por par a cada `Social.PAIR_COOLDOWN_TICKS`, com chance igual à sua Generosidade. Na Doação, ele perde `Social.GIFT_AMOUNT` de Saciedade e o outro ganha o mesmo. Quem recebe soma `Social.GIFT_GRATITUDE` à Afinidade por quem deu, e quem deu soma `Social.GIFT_WARMTH` à Afinidade por quem recebeu.
- **SOC-11** — Pais doam aos próprios Filhotes com o dobro da chance.
- **SOC-12** — Rivalidade: se um Gopher tinha uma Planta como alvo de Comer e outro Gopher, na sua Visão, a come antes, ele subtrai `Social.RIVAL_DELTA` da Afinidade por quem comeu.

## Expulsão

- **SOC-13** — A cada `Social.EXILE_CHECK_TICKS` Ticks, cada adolescente, adulto ou idoso é avaliado. Contam os adultos e idosos vivos que têm Afinidade por ele. Se são pelo menos `Social.EXILE_MIN_JUDGES` e mais da metade deles o odeia, começa a Expulsão.
- **SOC-14** — Em Expulsão, o Gopher anda até o ponto mais próximo da borda (CMP-08), sem comer, conversar ou doar. Ao tocar a borda, sai do Mundo e deixa a Colônia. Não é morte: o Evento é de Expulsão. Se estava num Casal, o Casal se desfaz na hora em que a Expulsão começa.
- **SOC-15** — Um Gopher que deixa a Colônia, por morte ou Expulsão, tem as Afinidades dos outros por ele apagadas (GOP-31).

## Parâmetros

| Parâmetro | Valor | Significado |
|---|---|---|
| `Social.LOVE_AT` | 50 | Afinidade a partir da qual o Gopher ama (*a calibrar*) |
| `Social.HATE_AT` | -30 | Afinidade até a qual o Gopher odeia (*a calibrar*) |
| `Social.DRIFT_EVERY_TICKS` | 3600 | Ticks entre dois passos de esquecimento (60 s) (*a calibrar*) |
| `Social.CASUAL_CHAT_CHANCE` | 0.15 | Chance de uma Colisão entre dois que Vagam virar Conversa (*a calibrar*) |
| `Social.CONVERSATION_TICKS` | 180 | Duração de uma Conversa (3 s) |
| `Social.LIKE_BASE` | 0.6 | Chance base de gostar de uma Conversa (*a calibrar*) |
| `Social.LIKE_DIVISOR` | 500 | Quanto a Afinidade atual pesa na chance de gostar |
| `Social.LIKE_MIN` | 0.1 | Menor chance de gostar |
| `Social.LIKE_MAX` | 0.9 | Maior chance de gostar |
| `Social.LIKE_DELTA` | 30 | Afinidade somada por quem gostou (*a calibrar*) |
| `Social.DISLIKE_DELTA` | 30 | Afinidade subtraída por quem não gostou (*a calibrar*) |
| `Social.CONVERSATION_RELIEF` | 4 | Solidão reduzida por uma Conversa |
| `Social.PAIR_COOLDOWN_TICKS` | 1200 | Ticks até o mesmo par conversar ou doar de novo (20 s) |
| `Social.LONELINESS_TICKS[Neediness.LOW]` | 2400 | Ticks para a Solidão subir 1 com Carência baixa (40 s) |
| `Social.LONELINESS_TICKS[Neediness.MEDIUM]` | 1500 | Ticks para a Solidão subir 1 com Carência média (25 s) |
| `Social.LONELINESS_TICKS[Neediness.HIGH]` | 900 | Ticks para a Solidão subir 1 com Carência alta (15 s) |
| `Social.GENEROSITY[Generosity.LOW]` | 0.05 | Chance de Doação com Generosidade baixa |
| `Social.GENEROSITY[Generosity.MEDIUM]` | 0.2 | Chance de Doação com Generosidade média |
| `Social.GENEROSITY[Generosity.HIGH]` | 0.5 | Chance de Doação com Generosidade alta |
| `Social.GIFT_MIN_SATIETY` | 7 | Saciedade mínima para doar |
| `Social.GIFT_AMOUNT` | 2 | Saciedade passada numa Doação |
| `Social.GIFT_GRATITUDE` | 20 | Afinidade somada por quem recebe |
| `Social.GIFT_WARMTH` | 5 | Afinidade somada por quem doa |
| `Social.RIVAL_DELTA` | 5 | Afinidade subtraída do rival que comeu o alvo |
| `Social.EXILE_CHECK_TICKS` | 600 | Ticks entre duas avaliações de Expulsão (10 s) |
| `Social.EXILE_MIN_JUDGES` | 4 | Mínimo de adultos com Afinidade para haver Expulsão |
