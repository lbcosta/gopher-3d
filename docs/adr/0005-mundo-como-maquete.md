# O Mundo é uma maquete, e a Simulação não conhece a tela

No legado, a Tela era o limite do Mundo, e redimensionar a janela puxava Gophers e apagava Plantas. No Gopher 3D, o Mundo é uma Maquete de tamanho fixo (100 × 60 cm) sobre uma mesa. As bordas da Maquete são o limite, e a janela só muda o que a câmera mostra.

## Consequências

- A Simulação é lógica pura, em coordenadas do Chão (centímetros, `Vector2(x, z)`), sem nós de cena. As cenas leem o estado e desenham. Isso permite testes sem tela, Simulações longas aceleradas para a calibração e o harness.
- As regras do legado sobre redimensionar (SIM-07 e PLA-09 de lá) deixam de existir, a pedido do mantenedor.
- A colisão continua em círculos, agora no plano do Chão. A altura só existe no desenho.

## Alternativas consideradas

- **Física do Godot (corpos rígidos):** daria colisões "de verdade", mas tiraria o determinismo e a testabilidade sem tela.
- **Mundo infinito com câmera livre:** foge da ideia de maquete e da direção de arte.
