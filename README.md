# Gopher 3D

Simulação de vida artificial num diorama 3D. Gophers nascem, crescem, conversam, se amam ou se odeiam, formam Casais, constroem Tocas, têm filhotes e morrem, numa maquete sobre uma mesa. O jogador só observa: passa o mouse, clica num Gopher e acompanha a vida dele no Painel.

É a continuação do [Gophers Life](https://github.com/lbcosta/gophers-life-game), um jogo 2D em Go. O Gopher 3D reaproveita a mecânica e a disciplina de spec do legado, com arte nova e mecânicas sociais.

## Estado

Em construção, uma Etapa de cada vez ([docs/etapas.md](docs/etapas.md)). A E0, o ambiente e o processo, está pronta.

## Onde está cada coisa

- [docs/spec/](docs/spec/README.md): o comportamento do jogo, regra a regra, com IDs.
- [GLOSSARY.md](GLOSSARY.md): o vocabulário.
- [docs/adr/](docs/adr/): as decisões e por que foram tomadas.
- [docs/etapas.md](docs/etapas.md): a ordem de construção, de E0 a E6.
- [docs/processo/](docs/processo/README.md): como o Claude e o AGY constroem o jogo.
- [docs/arte/direcao-de-arte.md](docs/arte/direcao-de-arte.md): a direção de arte.

## Tecnologia

Godot 4 com GDScript ([ADR-0001](docs/adr/0001-godot-e-gdscript.md)).

## Créditos

O Gopher é uma reinterpretação do mascote do Go, criado por [Renee French](https://reneefrench.blogspot.com/) e distribuído sob [Creative Commons Attribution 4.0](https://creativecommons.org/licenses/by/4.0/).
