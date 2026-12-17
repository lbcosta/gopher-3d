# Reprodução

Etapa: E5, com a exigência da Toca na E6.

## Casal

- **REP-01** — No fim de uma Conversa entre dois adultos sem Casal, se cada um ama o outro (SOC-02), os dois formam um Casal.
- **REP-02** — Não formam Casal pais e Filhotes, nem irmãos (Filhotes de um mesmo pai ou mãe).
- **REP-03** — O Casal dura até um dos dois deixar a Colônia ou entrar em Expulsão. Quem fica pode formar outro Casal. Um idoso continua no Casal que já tinha, mas não forma um novo (GOP-23).

## Filhote

- **REP-04** — O Casal pode reproduzir quando: os dois são adultos; os dois têm Saciedade a partir de `Family.BREED_MIN_SATIETY`; o último Filhote do Casal nasceu há pelo menos `Family.BREED_INTERVAL_TICKS` Ticks; e a Colônia não está cheia (SIM-08). Na E5, eles reproduzem quando se tocam (Intenção Encontrar o par). A partir da E6, só quando os dois tocam a Toca completa do Casal (Intenção Ir para a Toca).
- **REP-05** — Ao reproduzir, cada um perde `Family.BREED_COST` de Saciedade, e nasce um Filhote (GOP-01) num lugar livre encostado na Toca, ou entre os pais antes da E6. Se não há lugar livre em `Gopher.SPAWN_ATTEMPTS` tentativas, o Filhote não nasce e ninguém perde Saciedade.
- **REP-06** — A Geração do Filhote é um a mais que a maior Geração dos pais.

## Herança

- **REP-07** — Cada Traço do Filhote (cor, Velocidade, Longevidade, Generosidade, Carência, Metabolismo) vem de um dos pais, sorteado com a mesma chance e de forma independente para cada Traço. O fator sorteado da Longevidade (GOP-06) é sorteado de novo.
- **REP-08** — Mutação: para cada Traço, com chance `Family.MUTATION_CHANCE`, o valor herdado é trocado por um sorteado entre todos os níveis, com a mesma chance.
- **REP-09** — O nome do Filhote segue GOP-05.

## Laços de família

- **REP-10** — Ao nascer, cada pai passa a ter Afinidade `Family.PARENT_AFFINITY` pelo Filhote, e o Filhote a mesma pelos pais.
- **REP-11** — O Painel mostra pais, Casal e Filhotes de cada Gopher, inclusive os que já deixaram a Colônia (UI-08).

## Equilíbrio da população

- **REP-12** — Com os parâmetros da spec, em 10 Simulações sem tela de 60 minutos de jogo, com as sementes 1 a 10: em pelo menos 9, a Colônia nunca se extingue; e, em cada Simulação que não se extingue, a população fica entre `Family.POP_MIN` e `Family.POP_MAX` em pelo menos 90% dos Ticks depois dos 10 primeiros minutos. A E5 só termina quando isso vale. Para chegar lá, o Claude pode mudar os valores marcados *a calibrar* em qualquer arquivo da spec, registrando cada mudança e o resultado das Simulações no Relatório.

## Parâmetros

| Parâmetro | Valor | Significado |
|---|---|---|
| `Family.BREED_MIN_SATIETY` | 7 | Saciedade mínima de cada um para reproduzir (*a calibrar*) |
| `Family.BREED_INTERVAL_TICKS` | 3600 | Ticks mínimos entre dois Filhotes do mesmo Casal (60 s) (*a calibrar*) |
| `Family.BREED_COST` | 3 | Saciedade que cada um perde ao reproduzir (*a calibrar*) |
| `Family.MUTATION_CHANCE` | 0.1 | Chance de Mutação de cada Traço |
| `Family.PARENT_AFFINITY` | 50 | Afinidade inicial entre pais e Filhote |
| `Family.POP_MIN` | 20 | Menor população aceita na calibração |
| `Family.POP_MAX` | 120 | Maior população aceita na calibração |
