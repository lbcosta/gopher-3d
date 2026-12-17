# Comida, passeio e Afinidade recalibrados na E4

Decisão autônoma do Claude, num `/vai` (`decisao-autonoma`).

Com os valores de partida, a saída da E4 não valia. Em Simulações de 10 minutos não aparecia nenhum amor, nenhum ódio e nenhuma Expulsão, e a fome matava mais da metade da Colônia com dezenas de Plantas prontas no Mundo. A REP-12 só deixa calibrar na E5, e só os valores marcados *a calibrar*; os que importam aqui não estavam marcados. Mudei-os agora, e os marquei.

O que as Simulações mostraram, e o que mudou:

| Causa | Parâmetro | De | Para |
|---|---|---|---|
| Quem Vaga gira 9 vezes por segundo e não sai do lugar, com a comida do outro lado da Maquete | `Gopher.TURN_CHANCE` | 0.15 | 0.03 |
| As sementes nascem coladas às Plantas prontas, e uma região esgotada nunca se recupera | `World.SPREAD_RADIUS` | 8 | 25 |
| A Planta passa uns 32 s crescendo, e quase toda é pisoteada antes de ficar pronta | `World.PLANT_MATURITY` (crescendo) | 960 a 1800 | 1800 a 2280 |
| | `World.PLANT_MATURITY` (pronta) | 2400 a 4200 | 2400 a 3000 |
| Nascem menos Plantas do que 40 Gophers comem | `World.SPREAD_EVERY_TICKS` | 30 | 15 |
| A vida é curta para amizade, Casal e Filhotes | `Gopher.LIFESPAN` | 6, 8 e 10 min | 9, 12 e 15 min |
| Amar ou odiar pede muitas Conversas com a mesma pessoa, e o esquecimento é quase tão rápido | `Social.LIKE_DELTA` e `DISLIKE_DELTA` | 12 e 10 | 30 e 30 |
| | `Social.DRIFT_EVERY_TICKS` | 600 | 3600 |
| | `Social.LOVE_AT` e `HATE_AT` | 60 e −60 | 50 e −30 |
| Quase toda Conversa nasce de um esbarrão com um estranho | `Social.CASUAL_CHAT_CHANCE` | 0.5 | 0.15 |

Uma briga vira ódio por um minuto, até o primeiro passo de esquecimento; duas viram um ódio que dura. É isso que junta gente bastante para uma Expulsão.

## Alternativas consideradas

- **Aumentar só a quantidade de comida:** com o triplo de sementes e o dobro da capacidade, a fome ainda matava, porque o problema era achar a comida.
- **Mudar as regras** (memória de onde há comida, reputação coletiva): daria mais vida, mas muda o comportamento que a spec descreve, e os números bastaram.
- **Deixar tudo para a E5:** a Etapa terminaria sem cumprir a própria saída.
