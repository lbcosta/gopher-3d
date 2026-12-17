# Glossário do Gopher 3D

Este glossário fixa os nomes dos conceitos do jogo. Entre parênteses está o nome usado no código, que é em inglês. Termos com inicial maiúscula na spec e nas issues são os daqui.

## Simulação e Mundo

**Simulação** (`Simulation`):
O Mundo e a Colônia avançando juntos, Tick a Tick, sem intervenção do jogador. É lógica pura, sem nós de cena.

**Tick** (`tick`):
A unidade de tempo da Simulação. São 60 por segundo, e toda idade ou duração é contada em Ticks.
_Evite_: frame, quadro

**Frame**:
Um desenho da tela. Um Frame nunca muda a Simulação.

**Velocidade de jogo** (`time_scale`):
Quantos Ticks a Simulação avança por Tick real: pausa, 1x, 2x ou 4x. Não muda nenhuma regra.

**Maquete** (`Diorama`):
A base física sobre a mesa onde tudo acontece. As bordas da Maquete são o limite do Mundo.
_Evite_: mapa, tela (para o limite)

**Mundo** (`World`):
A Maquete e tudo o que há nela, menos os Gophers: Plantas, Material e Tocas.

**Chão** (`ground`):
A superfície plana da Maquete. As posições da Simulação são pontos do Chão, em centímetros.

**Colônia** (`Colony`):
Todos os Gophers vivos da Maquete.

## Gophers

**Gopher** (`Gopher`):
Um indivíduo da Colônia. Escrito sempre com inicial maiúscula.

**Figurinha** (`Figurine`):
O desenho 3D de um Gopher, como um boneco de resina pintada. Só lê o estado do Gopher.

**Traço** (`Trait`):
Uma característica fixa, decidida no nascimento: cor, Velocidade, Longevidade, Generosidade, Carência e Metabolismo. O nome não é Traço.

**Velocidade** (`speed`):
Traço: lento, normal ou rápido. Mais rápido anda mais e gasta mais Saciedade.

**Longevidade** (`lifespan`):
Traço: a Idade em que o Gopher morre de velhice.

**Generosidade** (`generosity`):
Traço: a chance de dividir comida com um Gopher com Fome por perto.

**Carência** (`neediness`):
Traço: a rapidez com que a Solidão sobe.

**Metabolismo** (`metabolism`):
Traço: a rapidez com que a Saciedade cai.
_Evite_: fome (para o Traço; Fome é um estado)

**Idade** (`age`):
Ticks vividos desde o nascimento.

**Fase da vida** (`Stage`):
Bebê, criança, adolescente, adulto ou idoso.

**Maturidade** (`maturity`):
As Idades, sorteadas no nascimento, em que o Gopher entra em cada Fase da vida.

**Passo** (`step`):
O deslocamento de um Tick, do tamanho da Velocidade.

**Raio de colisão** (`hit_radius`):
O círculo no Chão que o Gopher ocupa. Duas Figurinhas não se atravessam porque os Raios de colisão não se sobrepõem.
_Evite_: hit box (termo do legado, que era um sprite)

**Colisão**:
Quando o Passo faria dois Raios de colisão se sobreporem e aproximaria os dois.

**Saciedade** (`satiety`):
De 0 a 10. Cai com o tempo e sobe ao comer. Em 0, o Gopher morre de fome.

**Fome** (`hungry`):
Estado de quem tem Saciedade igual ou abaixo do limiar de Fome.

**Cheio** (`full`):
Estado de quem tem Saciedade no teto. Não come.

**Solidão** (`loneliness`):
De 0 a 10. Sobe sem Conversas, a partir da adolescência. Em 10, o Gopher morre de solidão.

**Visão** (`sight`):
O raio em que o Gopher percebe Plantas, Material, Tocas e outros Gophers.

## Mente

**Necessidade** (`Need`):
Uma urgência medida de 0 a 1: comer, conversar, juntar Material, construir, ir para a Toca.

**Intenção** (`Intent`):
O que o Gopher está fazendo agora, escolhida pela Necessidade mais urgente: Comer, Conversar, Juntar material, Construir, Ir para a Toca ou Vagar.

**Vagar** (`Wander`):
A Intenção padrão: o passeio aleatório do legado.

**Humor** (`Mood`):
Como o Gopher está se sentindo, calculado do estado atual a cada Tick. Não é sorteado nem guardado. Aparece no rosto da Figurinha e no Painel.
_Evite_: emoção (o legado sorteava uma Emoção fixa; o Humor substitui)

## Social

**Conversa** (`Conversation`):
Encontro de dois Gophers que falam. Dura alguns segundos, mostra um Balão e muda a Afinidade.

**Balão** (`Bubble`):
O ícone que aparece sobre os dois Gophers durante uma Conversa.

**Dica** (`Tip`):
Informação passada numa Conversa: onde há comida pronta.

**Doação** (`Gift`):
Quando um Gopher generoso dá parte da sua Saciedade a outro com Fome.

**Afinidade** (`affinity`):
O que um Gopher sente por outro, de −100 a 100. Não é recíproca: a Afinidade de A por B pode ser diferente da de B por A.

**Conhecido** (`acquaintance`):
Um Gopher por quem há Afinidade registrada.

**Amar / Odiar**:
Ter Afinidade acima do limiar de amor ou abaixo do limiar de ódio.

**Expulsão** (`exile`):
Quando a maioria dos Conhecidos adultos odeia um Gopher, ele anda até a borda da Maquete e sai do Mundo. Não é morte.

## Família e Construção

**Casal** (`Couple`):
Dois adultos que se amam mutuamente. É fixo até um dos dois morrer ou ser expulso.

**Filhote** (`offspring`):
Gopher nascido de um Casal durante a Simulação.

**Herança** (`inheritance`):
Cada Traço do Filhote vem de um dos pais, sorteado, com chance de Mutação.

**Mutação** (`mutation`):
Quando um Traço herdado é trocado por um valor novo sorteado.

**Geração** (`generation`):
0 para os Gophers do início; um a mais que o maior dos pais para os Filhotes.

**Material** (`Material`):
Gravetos e pedrinhas espalhados pela Maquete, que um adulto carrega um por vez.

**Toca** (`Burrow`):
Construção de um Casal, feita de Material. Filhotes nascem nela.

**Obra** (`construction site`):
Uma Toca ainda incompleta.

## Plantas

**Planta** (`Plant`):
Um alimento no Chão: batata, cenoura, rabanete, capim, trevo ou alfafa.

**Fase da planta**:
Semente, crescendo ou pronta. Só a pronta é comida; a crescendo é pisoteada.

**Capacidade** (`capacity`):
O máximo de Plantas que a Maquete sustenta. É o limite natural da população.

## Interface

**Hover**:
O Gopher sob o mouse. Mostra o nome numa Etiqueta.

**Etiqueta** (`NameTag`):
O nome flutuando sobre a Figurinha.

**Seleção**:
O Gopher clicado. Ganha um Anel no Chão, abre o Painel e a câmera passa a segui-lo.

**Painel** (`ProfilePanel`):
A ficha do Gopher selecionado: dados, Traços, estados, família, relações e Linha do tempo.

**Linha do tempo** (`Timeline`):
Os Eventos da vida de um Gopher, em ordem.

**Evento** (`Event`):
Algo que aconteceu na Simulação e vale contar: nascer, mudar de fase, passar a ter Fome, formar Casal, ter Filhote, morrer, ser expulso.

**Log** (`Log`):
A lista dos Eventos da Colônia, na tela.

**Gravidade** (`Severity`):
O peso de um Evento no Log: informação, alerta ou perda.

## Processo

**Etapa**:
Um bloco de construção do jogo, de E0 a E6 ([docs/etapas.md](docs/etapas.md)).

**Vai** (`/vai`):
O comando do mantenedor que faz o Claude construir sozinho até a última Etapa definida.

**Relatório**:
O resumo de um Vai, em `docs/relatorios/`.
