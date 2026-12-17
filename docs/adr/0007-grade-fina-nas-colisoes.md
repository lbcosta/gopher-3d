# As Colisões usam uma grade mais fina que a Visão

Decisão autônoma do Claude, num `/vai` (`decisao-autonoma`).

A DES-04 pedia uma grade só, com células do tamanho da Visão (15 cm), para Colisão, percepção e Plantas próximas. Uma Colisão só precisa olhar uns 5 cm em volta. Com 200 Gophers, cada busca trazia 17,5 candidatos em média, e o Tick, com metade da Colônia atrás de comida, ficava em 2,0 ms, o limite da DES-02, antes de existirem Conversas, Casais e Tocas.

As Colisões passam a usar células de 5 cm (7,8 candidatos por busca). As Plantas continuam com as de 15 cm: a célula fina também foi medida nelas e piorou. Junto com as outras economias da mesma entrega, o Tick caiu para 1,23 ms.

## Alternativas consideradas

- **Manter uma grade só, de 15 cm:** mais simples, mas sem folga para as próximas Etapas.
- **Levar a Simulação para C# ou C++:** resolveria de vez, mas contraria o [ADR-0001](0001-godot-e-gdscript.md) sem necessidade.
