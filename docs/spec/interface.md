# Interface

Etapa: E1, com o conteúdo do Painel crescendo a cada Etapa.

## Janela

- **UI-01** — O jogo abre numa janela maximizada e redimensionável, com o título "Gopher 3D". F11 alterna a tela cheia. Fechar a janela encerra o jogo; Esc não fecha nada.

## Câmera

- **UI-02** — A câmera é de perspectiva, com campo de visão estreito (`View.FOV` graus), olhando a Maquete de cima, inclinada `View.PITCH` graus abaixo da horizontal, num ângulo fixo. Ao abrir, a Maquete inteira aparece enquadrada.
- **UI-03** — A roda do mouse aproxima e afasta, entre `View.ZOOM_MIN` e `View.ZOOM_MAX` de distância. Arrastar com o botão direito ou do meio move a câmera no plano do Chão. O centro da vista nunca sai da Maquete.
- **UI-04** — Com um Gopher selecionado, a câmera o segue, centralizando-o suavemente. Arrastar a câmera interrompe o seguir até a próxima Seleção.

## Hover e Seleção

- **UI-05** — O Gopher sob o mouse é o do Hover. Quando há mais de um, vence o mais perto da câmera. O Hover mostra a Etiqueta com o nome sobre a Figurinha, sempre legível, com tamanho constante na tela.
- **UI-06** — Clicar num Gopher o seleciona. Clicar no vazio ou no próprio selecionado desfaz a Seleção. O selecionado ganha um Anel no Chão.
- **UI-07** — Um Gopher selecionado que deixa a Colônia continua no Painel, com a causa e a Idade da saída, até a próxima Seleção. A Figurinha dele some como as outras (ART-08).

## Painel

- **UI-08** — O Painel aparece à direita enquanto há Seleção e mostra, cada item a partir da Etapa da sua regra: nome, Geração, Idade e Fase da vida; cor e Traços; Humor; barras de Saciedade e Solidão; Intenção atual; pais, Casal e Filhotes; quem ele ama e quem odeia; e a Linha do tempo. Os nomes no Painel são clicáveis e selecionam aquele Gopher, se ele ainda está na Colônia.
- **UI-09** — A Linha do tempo lista os Eventos do Gopher (GOP-32), em ordem, com o tempo de jogo em minutos e segundos.

## Log e informações gerais

- **UI-10** — O Log, no canto inferior esquerdo, mostra os últimos `View.LOG_LINES` Eventos da Colônia, o mais novo embaixo, com o tempo de jogo e a cor da Gravidade. Nomes no Log são clicáveis como no Painel.
- **UI-11** — No canto superior esquerdo aparecem o tempo de jogo, a população viva, o número de Casais (a partir da E5) e a maior Geração viva (a partir da E5).
- **UI-12** — Espaço pausa e retoma; as teclas 1, 2 e 3 escolhem 1x, 2x e 4x (SIM-03). A Velocidade de jogo aparece ao lado do tempo de jogo.

## Parâmetros

| Parâmetro | Valor | Significado |
|---|---|---|
| `View.FOV` | 30 | Campo de visão vertical da câmera, em graus |
| `View.PITCH` | 55 | Inclinação da câmera abaixo da horizontal, em graus |
| `View.ZOOM_MIN` | 25 | Menor distância da câmera ao ponto de foco, em cm |
| `View.ZOOM_MAX` | 220 | Maior distância da câmera ao ponto de foco, em cm |
| `View.LOG_LINES` | 8 | Eventos visíveis no Log |
