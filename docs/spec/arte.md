# Arte

Etapa: E2, com a arte de cada mecânica entrando na Etapa dela.

Toda a arte segue a [direção de arte](../arte/direcao-de-arte.md). As regras abaixo traduzem aquele guia para este jogo; onde as duas divergirem, a regra daqui vence, porque é a decisão tomada para o projeto.

## Princípio e critério

- **ART-01** — Formas não realistas com luz e materiais realistas: o jogo deve parecer uma maquete de brinquedo premium fotografada de perto. Nenhum contorno preto, nenhum cel shading, nenhuma geometria facetada, nenhuma cor neon.
- **ART-02** — Uma issue visual só fecha quando um screenshot do harness passa nas perguntas da seção 20 da direção de arte, respondidas por escrito no PR (verificação em [docs/processo/verificacao.md](../processo/verificacao.md)). O jogo também precisa passar nelas com a profundidade de campo desligada.

## Luz, câmera e efeitos (E2)

- **ART-03** — Fim de tarde dourado e fixo: uma luz direcional quente e larga, com sombras suaves, mais a luz do céu como ambiente. Sombras de contato bem visíveis sob Gophers, Plantas e Tocas: nada parece flutuar.
- **ART-04** — Efeitos, quando o renderizador permitir: oclusão ambiental moderada só nos contatos e cantos, iluminação indireta sutil, tone mapping suave, brilho só nas luzes, e profundidade de campo em tilt-shift: frente e fundo levemente desfocados, a faixa central nítida. Com um Gopher selecionado, o foco é ele. Nada de aberração cromática, grão, vinheta forte ou neblina.

## Maquete (E2)

- **ART-05** — A Maquete é uma base de madeira pintada, de cantos arredondados, sobre uma mesa de madeira. O Chão é um gramado pintado, com variação suave de verde. Na margem da base, fora do Chão, ficam decorações esculpidas (pedras arredondadas, tufos, flores, uma árvore compacta) que não fazem parte da Simulação.

## Gopher (E2, com o idoso na E3)

- **ART-06** — A Figurinha é o mascote do Go reinterpretado como boneco de resina pintada, com acabamento satinado na cor do Gopher: corpo em forma de feijão, focinho claro com dois dentes, olhos grandes brancos com pupila escura, orelhas pequenas, mãos e pés curtos. Os olhos grandes contrariam o guia (olhos pequenos) de propósito, porque são a identidade do mascote ([ADR-0006](../adr/0006-gopher-do-go.md)). O Humor muda a forma dos olhos e das pálpebras (e das sobrancelhas, se houver), sem ícones.
- **ART-07** — Cada Fase da vida se reconhece de longe: bebê é um feijão pequeno, de olhos fechados e sem orelhas; criança abre os olhos; adolescente ganha orelhas e dentes; adulto ganha mãos e pés; idoso tem focinho grisalho e postura um pouco curvada.
- **ART-08** — Animação de boneco: ao andar, um balanço curto com achatamento sutil; parado, uma respiração lenta; a Figurinha gira suavemente para a direção do movimento. Ao morrer, tomba de lado e afunda no Chão em cerca de 2 s. Na Expulsão, sai pela borda e desce para fora da base.

## Plantas, Material e Toca (E2, com Material e Toca na E6)

- **ART-09** — Cada alimento é uma escultura própria, reconhecível de cima e distinta dos outros: batata (folhagem baixa com um tubérculo à mostra), cenoura (ponta laranja e rama), rabanete (bulbo rosa e folhas), capim (tufo alto), trevo (folhas redondas de três lóbulos), alfafa (ramos com flores roxas). Semente é um montinho de terra; crescendo é um broto do tipo da Planta.
- **ART-10** — Material são gravetos e pedrinhas arredondados; o Gopher que carrega um o leva na boca. A Toca é um monte de terra com entrada arredondada e borda de pedrinhas; a Obra mostra o monte crescendo com os Materiais entregues.

## Interface (E1 funcional, E2 com estilo)

- **ART-11** — Etiqueta, Balão e Anel parecem objetos da maquete (plaquinha de madeira pintada, balão de papel, aro de resina) e continuam legíveis. O ícone do Balão mostra, no fim da Conversa, coração para quem gostou e raio para quem não gostou.
- **ART-12** — Painel e Log em tons de creme e madeira, com cantos arredondados e uma única fonte arredondada de licença aberta, embutida no jogo.

## Origem dos modelos

- **ART-13** — Gophers, Plantas, Material e Toca começam como formas geradas por código: primitivas arredondadas compostas, com materiais PBR satinados ([ADR-0002](../adr/0002-formas-geradas-por-codigo.md)). Cada um fica numa cena própria, que pode ser trocada por um modelo importado sem mudar a Simulação nem o resto do desenho.
