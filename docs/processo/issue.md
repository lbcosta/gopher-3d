# Issues

## Como quebrar uma Etapa

- Uma issue é uma unidade que o AGY consegue fazer numa conversa: um comportamento, com os testes dele. Como referência, até umas 300 linhas de diff, sem contar testes.
- Cada issue cita as regras da spec que implementa. Uma regra pode ser dividida entre issues, desde que cada issue diga qual parte dela cobre.
- As dependências entre issues ficam explícitas no campo "Depende de", para o Vai saber o que pular quando uma falha.
- Issues visuais (rótulo `tipo:visual`) têm critério de screenshot; issues de lógica não abrem o jogo.
- A ordem dentro da Etapa vai da Simulação para o desenho: primeiro a lógica pura testável, depois as cenas que a mostram.

## Formato

Toda issue segue o modelo abaixo, em português, sem omitir seções (escreva "nenhum" quando for o caso). O AGY não lê esta conversa nem outras issues: tudo o que ele precisa está na issue, na spec citada e no código.

```markdown
## Regras da spec
- GOP-15: <texto da regra, colado na íntegra>
- (parâmetros usados, colados da tabela)

## Objetivo
<uma frase: o que passa a acontecer no jogo>

## Fora de escopo
- <o que parece relacionado e não deve ser feito>

## Arquivos
- Pode criar ou mudar: <lista de caminhos, cada um entre crases>
- Não pode mudar: `tests/**`, `docs/**`, `GLOSSARY.md`, `CLAUDE.md`, `.claude/**`, `.github/**`, <outros>

## Interface esperada
<classes, funções, sinais e constantes com os nomes exatos que os testes usam>

## Passos sugeridos
1. ...

## Critérios de aceite
- [ ] <verificável por comando ou screenshot; cita a regra>

## Testes
- Arquivos: <caminhos dos testes já commitados no branch, cada um entre crases>
- Comando: <comando exato para rodá-los>

## Depende de
#<n>, ou nenhum

## Etapa
E<n>
```

O script da verificação lê os caminhos entre crases de "Pode criar ou mudar" e de "Arquivos" (dos testes). Sem as crases, ele não consegue verificar a entrega.

## Rótulos

- `etapa:E0` a `etapa:E6`: a Etapa da issue (também é o milestone).
- `tipo:logica` ou `tipo:visual`.
- `em-andamento`: o Claude está trabalhando nela.
- `needs-info`: falhou 3 vezes; o motivo está num comentário.
- `decisao-autonoma`: PRs e ADRs com decisões que o Claude tomou sozinho.
