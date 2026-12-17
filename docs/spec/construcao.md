# Construção

Etapa: E6.

## Material

- **CON-01** — A cada `Build.MATERIAL_EVERY_TICKS` Ticks, se há menos de `Build.MAX_MATERIAL` Materiais soltos no Chão, aparece um graveto ou uma pedrinha, com a mesma chance, num lugar livre sorteado (sem sobrepor Plantas, Tocas e Obras). Material não é comida e não é obstáculo.
- **CON-02** — Um adulto de Casal sem Toca completa, na Intenção Juntar material, pega o Material ao tocá-lo e o carrega na boca. Carrega um de cada vez. Se ele deixa a Colônia carregando, o Material cai onde ele estava.

## Obra e Toca

- **CON-03** — O primeiro Material entregue por um Casal funda a Obra do Casal, onde está quem o entregou, se ali cabe um círculo de raio `Build.BURROW_RADIUS` dentro do Chão, a pelo menos `Build.BURROW_SPACING` de outras Tocas e Obras e sem Plantas embaixo; senão, no lugar livre mais próximo que sirva, procurado em até `Build.SITE_ATTEMPTS` tentativas. As Plantas crescendo e as sementes que ficarem embaixo depois disso são destruídas.
- **CON-04** — Antes de fundar uma Obra, o Casal adota a Toca abandonada (CON-06) mais próxima que algum dos dois veja, se houver. Uma Toca adotada já está completa.
- **CON-05** — Cada Material entregue soma 1 à Obra. Com `Build.BURROW_COST` Materiais, a Obra vira Toca completa, e o Evento é registrado (GOP-32). A Obra e a Toca são obstáculos (GOP-19).
- **CON-06** — Uma Toca cujo Casal se desfez fica abandonada e pode ser adotada (CON-04). Uma Obra cujo Casal se desfez some depois de `Build.ABANDONED_SITE_TICKS` Ticks, e o Material dela se perde.
- **CON-07** — Filhotes nascem encostados na Toca do Casal (REP-05).

## Parâmetros

| Parâmetro | Valor | Significado |
|---|---|---|
| `Build.MATERIAL_EVERY_TICKS` | 300 | Ticks entre dois Materiais novos (5 s) |
| `Build.MAX_MATERIAL` | 30 | Máximo de Materiais soltos no Chão |
| `Build.BURROW_RADIUS` | 3 | Raio de uma Toca ou Obra, em cm |
| `Build.BURROW_SPACING` | 10 | Distância mínima entre centros de Tocas e Obras, em cm |
| `Build.SITE_ATTEMPTS` | 50 | Lugares tentados para fundar uma Obra |
| `Build.BURROW_COST` | 6 | Materiais para completar uma Toca |
| `Build.ABANDONED_SITE_TICKS` | 3600 | Ticks até sumir uma Obra abandonada (60 s) |
