# Etapas

O jogo é construído em sete Etapas, nesta ordem. Um Vai percorre todas, da primeira não terminada até a última definida aqui ([ADR-0004](adr/0004-modo-autonomo.md)). Cada Etapa vira um milestone no GitHub, com as suas issues.

Uma Etapa termina quando todas as issues dela estão fechadas (ou em `needs-info`, explicadas no Relatório) e os critérios de saída valem. A Etapa seguinte só começa depois disso, exceto pelas issues que não dependem das bloqueadas.

## E0, Fundação

**Objetivo:** o ambiente e o processo funcionando de ponta a ponta antes de qualquer regra do jogo.

- Projeto Godot 4 na versão estável mais recente, fixada no repositório, com o renderizador Forward+.
- Instalar o Godot para Windows, anotar o caminho e a versão no `CLAUDE.md` e provar que o Forward+ usa a GPU NVIDIA, não um renderizador de software.
- gdUnit4 rodando sem tela; `gdtoolkit` (gdlint e gdformat) instalado e configurado. Ele precisa de Python, que a máquina não tem: instale pelo `uv`.
- Os comandos de teste, lint e formatação preenchidos em `.claude/verificacao.json`, e a skill `verificar-entrega` passando com eles.
- Teste que confere as tabelas de `## Parâmetros` da spec contra as constantes do código.
- Harness: roda o jogo com um cenário por argumentos (semente, Gophers, Ticks a avançar, Gopher selecionado, posição da câmera), salva um screenshot e mede o Frame (p50, p99) e o Tick.
- Runner de Simulação longa sem tela: roda N minutos de jogo com uma semente e escreve a população por minuto num CSV.
- GitHub Actions rodando testes e lint sem tela a cada PR.
- `.gitignore` do Godot e de `.claude/worktrees/`.
- Rótulos e milestones no GitHub ([docs/processo/autonomia.md](processo/autonomia.md)).
- Uma issue de teste feita pelo AGY ponta a ponta: o Claude escreve issue e teste, o AGY implementa, o Claude verifica e faz merge.

**Saída:** os comandos de teste, lint, harness e Simulação longa anotados no `CLAUDE.md`; o AGY entregou uma issue que passou na verificação.

## E1, Paridade com o legado

**Objetivo:** o jogo do legado, em 3D, com formas provisórias.

**Regras:** SIM inteiro; GOP-01 a GOP-05, GOP-11 a GOP-17, GOP-19 a GOP-29, GOP-31 a GOP-33 (só os Eventos que já existem); PLA inteiro; CMP-07 (só Vagar); UI-01 a UI-12 (UI-11 só com tempo e população); DES-02, DES-04 a DES-06.

**Saída:** 40 Gophers Vagam, colidem, comem, crescem em quatro Fases, passam Fome e morrem; as Plantas se propagam; Hover, Seleção, Painel e Log funcionam; screenshot no Relatório.

## E2, Arte

**Objetivo:** o visual de diorama, cedo, porque é o maior risco.

**Regras:** ART-01 a ART-09, ART-11 a ART-13 (a parte de Material e Toca fica para a E6); DES-01, DES-07.

**Saída:** screenshots de visão geral, de perto e de um Gopher selecionado, cada um com as respostas da seção 20 da direção de arte; DES-01 medido.

## E3, Vida

**Objetivo:** cada Gopher com Traços, mente e fim natural.

**Regras:** GOP-06 a GOP-10, GOP-18, GOP-22 e GOP-23 (com o idoso), GOP-30; CMP-01 a CMP-06 com Comer e Vagar, CMP-09 e CMP-10 com os Humores da E3; ART-06 a ART-08 com o idoso; UI-08 com Traços, Humor e Intenção.

**Saída:** Gophers vão até a comida que veem; morrem de velhice; o Humor aparece no rosto.

## E4, Social

**Objetivo:** Conversa, Afinidade, Solidão, Doação e Expulsão.

**Regras:** SOC inteiro; CMP com Conversar, Sair e os Humores da E4; ART-11 (Balão); UI-08 com Solidão, amados e odiados.

**Saída:** Conversas acontecem; aparecem amores, ódios e Expulsões; Gophers isolados morrem de solidão; Simulação longa sem extinção nos primeiros 5 minutos.

## E5, Reprodução

**Objetivo:** Casais, Filhotes, Herança e a população em equilíbrio.

**Regras:** REP inteiro (sem a Toca); CMP com Encontrar o par e o Humor apaixonado; UI-08 com família; UI-11 com Casais e Geração.

**Saída:** REP-12 vale, com as 10 Simulações e o gráfico de população no Relatório.

## E6, Construção

**Objetivo:** Material, Obras e Tocas, e os Filhotes nascendo nelas.

**Regras:** CON inteiro; REP-04 e REP-05 com a Toca; CMP com Juntar material, Construir e Ir para a Toca; ART-10.

**Saída:** Casais constroem e adotam Tocas; Filhotes nascem nelas; REP-12 continua valendo com a Toca exigida.
