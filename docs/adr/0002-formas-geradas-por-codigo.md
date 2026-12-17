# Formas geradas por código primeiro

Gophers, Plantas, Material e Tocas começam como composições de primitivas arredondadas (cápsulas, esferas, cilindros com chanfro) montadas por código ou em cenas de texto, com materiais PBR satinados. Nada é esculpido à mão nem baixado de pacotes de assets.

Nem o Claude nem o AGY esculpem uma figurinha de resina, e o mantenedor não quer travar a Simulação esperando arte. As primitivas arredondadas já combinam com o "inflado e arredondado" da direção de arte, e a luz e os materiais carregam boa parte do efeito de maquete. É o mesmo espírito do ADR-0002 do legado (assets gerados por código).

## Consequências

- Cada coisa desenhada é uma cena própria com um contrato fixo: recebe o estado (Fase, cor, Humor, carregando Material) e se desenha. Trocar por um modelo do Blender ou de um gerador 3D por IA é trocar a cena, sem tocar na Simulação (ART-13).
- O teto de qualidade da E2 é limitado. A troca por modelos esculpidos está nas ideias futuras.

## Alternativas consideradas

- **Modelar no Blender agora:** melhor resultado, mas depende de tempo do mantenedor e trava a E2.
- **Gerador 3D por IA:** promissor, mas os resultados variam e precisam de limpeza manual.
- **Pacotes de assets:** a direção de arte proíbe a estética de pacote.
