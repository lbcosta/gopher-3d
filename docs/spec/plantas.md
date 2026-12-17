# Plantas

Etapa: E1.

## Alimentos e Fases

- **PLA-01** — Há seis alimentos, cada um com o seu valor de Saciedade: batata, cenoura e rabanete valem 2; capim, trevo e alfafa valem 1.
- **PLA-02** — Uma Planta passa por três Fases da planta, nesta ordem: semente, crescendo e pronta. Ao nascer, ela sorteia a Maturidade: a Idade em que começa a crescer e a Idade em que fica pronta, dentro dos intervalos da tabela. Uma Planta pronta não murcha.
- **PLA-03** — Uma Planta ocupa um círculo de raio `World.PLANT_RADIUS` no Chão, inteiro dentro dele, e nasce a pelo menos `World.PLANT_SPACING` de outras Plantas e longe de Tocas e Obras.

## Plantio e propagação

- **PLA-04** — No início, a Maquete recebe `World.INITIAL_PLANTS` Plantas em lugares sorteados, de tipo sorteado com a mesma chance, com Idades sorteadas entre 0 e `World.INITIAL_AGE_FACTOR` vezes a Idade em que cada uma fica pronta. Assim, parte delas já começa pronta.
- **PLA-05** — A cada `World.SPREAD_EVERY_TICKS` Ticks, se há menos Plantas que a Capacidade (`World.PLANT_CAPACITY`), nasce uma semente. Ela nasce perto de uma Planta pronta sorteada, a uma distância sorteada até `World.SPREAD_RADIUS`, e é do mesmo tipo com chance `World.SAME_KIND_CHANCE`, ou de um tipo sorteado no resto das vezes. Cada semente tenta até `World.SPAWN_ATTEMPTS` lugares que respeitem PLA-03, e não nasce se nenhum servir.
- **PLA-06** — Se não há nenhuma Planta pronta, a semente nasce num lugar sorteado da Maquete. Assim, o Mundo nunca fica sem comida para sempre.

## Comer e pisotear

- **PLA-07** — Quando o Raio de colisão de um Gopher sobrepõe uma Planta: a semente é ignorada; a crescendo é pisoteada e some; a pronta é comida, se o Gopher não está Cheio, e some. A Saciedade sobe pelo valor dela (GOP-27).
- **PLA-08** — Numa mesma passagem, o Gopher come as Plantas prontas sob ele uma de cada vez enquanto não está Cheio. As que sobram continuam no Mundo.

## Parâmetros

| Parâmetro | Valor | Significado |
|---|---|---|
| `World.KIND_SATIETY[Kind.POTATO]` | 2 | Saciedade da batata |
| `World.KIND_SATIETY[Kind.CARROT]` | 2 | Saciedade da cenoura |
| `World.KIND_SATIETY[Kind.RADISH]` | 2 | Saciedade do rabanete |
| `World.KIND_SATIETY[Kind.GRASS]` | 1 | Saciedade do capim |
| `World.KIND_SATIETY[Kind.CLOVER]` | 1 | Saciedade do trevo |
| `World.KIND_SATIETY[Kind.ALFALFA]` | 1 | Saciedade da alfafa |
| `World.PLANT_MATURITY[PlantStage.GROWING].min` | 1800 | Idade mínima para começar a crescer, em Ticks (30 s) (*a calibrar*) |
| `World.PLANT_MATURITY[PlantStage.GROWING].max` | 2280 | Idade máxima para começar a crescer, em Ticks (38 s) (*a calibrar*) |
| `World.PLANT_MATURITY[PlantStage.READY].min` | 2400 | Idade mínima para ficar pronta, em Ticks (40 s) (*a calibrar*) |
| `World.PLANT_MATURITY[PlantStage.READY].max` | 3000 | Idade máxima para ficar pronta, em Ticks (50 s) (*a calibrar*) |
| `World.PLANT_RADIUS` | 0.9 | Raio de uma Planta, em cm |
| `World.PLANT_SPACING` | 1.8 | Distância mínima entre os centros de duas Plantas, em cm |
| `World.INITIAL_PLANTS` | 100 | Plantas no início (*a calibrar*) |
| `World.INITIAL_AGE_FACTOR` | 1.5 | Limite da Idade inicial, em múltiplos da Idade em que a Planta fica pronta |
| `World.PLANT_CAPACITY` | 150 | Capacidade da Maquete (*a calibrar*; ~150 Plantas sustentam cerca de 60 Gophers) |
| `World.SPREAD_EVERY_TICKS` | 15 | Ticks entre duas sementes (0,25 s) (*a calibrar*) |
| `World.SPREAD_RADIUS` | 25 | Distância máxima da semente até a Planta de origem, em cm (*a calibrar*) |
| `World.SAME_KIND_CHANCE` | 0.8 | Chance de a semente ser do tipo da Planta de origem |
| `World.SPAWN_ATTEMPTS` | 20 | Lugares tentados para cada semente |
