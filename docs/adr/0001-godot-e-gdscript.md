# Godot 4 com GDScript

O Gopher 3D é feito em Godot 4, com GDScript, no renderizador Forward+.

A direção de arte pede materiais PBR, sombras suaves, oclusão ambiental, iluminação indireta, tone mapping e profundidade de campo. O Godot 4 traz tudo isso pronto, é leve, abre projetos de texto que o git versiona bem e roda testes sem tela. O mantenedor decidiu que aprender Go deixou de ser objetivo deste projeto, o que tirou a principal razão para ficar em Go.

## Consequências

- A Simulação é escrita em classes `RefCounted` sem nós de cena, testáveis com gdUnit4 sem tela ([ADR-0005](0005-mundo-como-maquete.md)).
- O Tick fixo do legado continua: é o `_physics_process`, a 60 Hz. Ele é o que deixa a Simulação determinística e testável.
- Nada do código Go do legado é reaproveitado; a spec e a disciplina de IDs, sim.

## Alternativas consideradas

- **Godot com C#:** tipagem mais forte, mas mais peso no build e menos exemplos para o AGY.
- **Go com raylib:** manteria a linguagem, mas exigiria escrever o pós-processamento à mão, com um visual bem mais simples.
- **Unity ou Unreal:** pesados para o escopo e com projetos binários difíceis de revisar pelo git.
