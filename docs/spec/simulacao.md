# Simulação

Etapa: E1.

## Tempo

- **SIM-01** — A Simulação avança em Ticks fixos, `Simulation.TICKS_PER_SECOND` por segundo de jogo. Todo estado muda dentro de um Tick; um Frame só desenha.
- **SIM-02** — A Simulação é determinística: a mesma semente e os mesmos parâmetros produzem a mesma história, Tick a Tick, com ou sem tela.
- **SIM-03** — A Velocidade de jogo pode ser pausa, 1x, 2x ou 4x. Em Nx, a Simulação avança N Ticks a cada Tick real. A Velocidade de jogo não muda nenhuma regra nem o resultado para a mesma semente (SIM-02).
- **SIM-04** — A Simulação não depende da janela: o tamanho, a resolução e o modo de tela cheia não mudam nada nela.

## Maquete

- **SIM-05** — O Chão é um retângulo de `World.WIDTH` por `World.DEPTH` centímetros. Nada da Simulação existe fora dele, e as bordas funcionam como paredes.
- **SIM-06** — Posições são pontos do Chão, em centímetros, com x de 0 a `World.WIDTH` e z de 0 a `World.DEPTH`. A altura só existe no desenho.

## População

- **SIM-07** — A Simulação começa com `Simulation.INITIAL_GOPHERS` Gophers da Geração 0, espalhados como em GOP-12. A Idade de cada um é sorteada, com a mesma chance, entre 0 e metade da sua Longevidade, para que a Colônia comece com Gophers em várias Fases da vida. A Saciedade inicial deles é sorteada entre `Simulation.INITIAL_SATIETY_MIN` e o teto.
- **SIM-08** — A Colônia tem no máximo `Colony.MAX_GOPHERS` Gophers vivos. Na Colônia cheia, nenhum Filhote nasce (REP-05).

## Ordem de um Tick

- **SIM-09** — Um Tick acontece nesta ordem, sem paralelismo:
  1. o Mundo: as Plantas envelhecem e se propagam, o Material aparece;
  2. cada Gopher vivo, na ordem de nascimento: envelhece, atualiza Saciedade e Solidão, reavalia a Intenção quando é a vez dele e age (anda, come, conversa, doa, carrega, constrói);
  3. as Conversas que terminaram neste Tick têm o resultado aplicado;
  4. Casais se formam e Filhotes nascem;
  5. as Expulsões são avaliadas;
  6. mortos e expulsos que saíram deixam a Colônia;
  7. os Eventos do Tick vão para o Log e para as Linhas do tempo, na ordem em que aconteceram.
- **SIM-10** — Um Gopher que morre no meio do Tick para de agir na hora e deixa de ser obstáculo e parceiro de Conversa para os que agem depois dele no mesmo Tick.

## Parâmetros

| Parâmetro | Valor | Significado |
|---|---|---|
| `Simulation.TICKS_PER_SECOND` | 60 | Ticks por segundo de jogo |
| `World.WIDTH` | 100 | Largura do Chão, em centímetros |
| `World.DEPTH` | 60 | Profundidade do Chão, em centímetros |
| `Simulation.INITIAL_GOPHERS` | 40 | Gophers no início (*a calibrar*) |
| `Simulation.INITIAL_SATIETY_MIN` | 6 | Menor Saciedade sorteada no início |
| `Colony.MAX_GOPHERS` | 200 | Teto de Gophers vivos |
