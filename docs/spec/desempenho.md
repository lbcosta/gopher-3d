# Desempenho

Etapas: E0 (medidas), E1 (Simulação), E2 (desenho).

## Metas

- **DES-01** — Com `Colony.MAX_GOPHERS` Gophers, a Capacidade de Plantas, o máximo de Material e 20 Tocas, o jogo mantém 60 FPS com todos os efeitos ligados, na GPU do mantenedor: o Frame mais lento de 99% dos Frames leva até `Perf.FRAME_P99_MS` ms, medido pelo harness durante 30 s.
- **DES-02** — Sem tela, um Tick com `Colony.MAX_GOPHERS` Gophers leva em média até `Perf.TICK_AVG_MS` ms.
- **DES-03** — Uma Simulação sem tela de 60 minutos de jogo, com a população típica, termina em até `Perf.LONG_RUN_MAX_SECONDS` segundos reais. É o que torna viável a calibração de REP-12.

## Regras que garantem as metas

- **DES-04** — A vizinhança (Colisão, Visão, Plantas sob o Gopher) usa grades espaciais: com células do tamanho da Visão para a Visão e as Plantas, e mais finas para a Colisão ([ADR-0007](../adr/0007-grade-fina-nas-colisoes.md)). Nunca se testam todos contra todos.
- **DES-05** — O laço do Tick não aloca o que pode ser reaproveitado: listas e dicionários de trabalho são criados uma vez e limpos a cada Tick.
- **DES-06** — Malhas e materiais de cada tipo de Figurinha, Planta, Material e Toca são criados uma vez e compartilhados entre as instâncias.
- **DES-07** — Se DES-01 não for atingida, os efeitos são reduzidos nesta ordem, antes de qualquer corte na forma, nos materiais ou na luz principal (direção de arte, seção 18): profundidade de campo, iluminação indireta, resolução da oclusão ambiental, resolução das sombras.

## Parâmetros

| Parâmetro | Valor | Significado |
|---|---|---|
| `Perf.FRAME_P99_MS` | 18 | Limite do Frame no percentil 99, em ms |
| `Perf.TICK_AVG_MS` | 2 | Limite do Tick médio sem tela, em ms |
| `Perf.LONG_RUN_MAX_SECONDS` | 120 | Limite, em segundos reais, para 60 minutos de jogo sem tela |
