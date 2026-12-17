# Como o Claude chama o AGY

O AGY é o [Antigravity CLI](https://antigravity.google/docs/cli/headless) (`agy`) em modo headless, rodando no Windows do mantenedor, com o login dele.

## Preparação (uma vez, na E0)

- `agy` instalado e autenticado de forma interativa uma vez (no modo headless, sem login, ele falha com `authentication required`).
- O modelo fixado: o Claude roda `agy models`, escolhe o modelo de código mais capaz disponível, anota o slug no `CLAUDE.md` e usa sempre `--model <slug>`. Um slug desconhecido faz o `agy` falhar, sem cair em outro modelo.
- Regras de permissão em `~/.gemini/antigravity-cli/settings.json`, em `permissions.allow`, liberando só o que a implementação precisa: o executável do Godot (para rodar os testes) e `gdformat`. `git` fica de fora.
- Teste do bug de saída: há relato de que `agy -p` perde a saída quando não roda num terminal ([issue 76](https://github.com/google-antigravity/antigravity-cli/issues/76)). A E0 confirma que o Claude recebe o JSON; se não receber, o contorno escolhido vai para o `CLAUDE.md`.

## Chamada por tarefa

1. O Claude escreve a issue inteira num arquivo da worktree, `.agy/tarefa.md`, que o git ignora. Textos longos nunca vão pela linha de comando do PowerShell.
2. A partir da pasta da worktree (o `agy` usa a pasta atual como espaço de trabalho):

   ```powershell
   Set-Location <worktree>
   agy -p "Leia .agy/tarefa.md e implemente exatamente o que ela pede. Não altere testes, docs nem arquivos fora da lista permitida. Não rode git. Termine com o resumo no formato pedido." `
     --model <slug> --mode auto --output-format json `
     --json-schema .agy/resposta.schema.json --print-timeout 45m
   ```

3. O `resposta.schema.json` pede: `status` (`feito` ou `bloqueado`), `resumo`, `arquivos_alterados` e `duvidas`.
4. O Claude lê `conversation_id`, `status` e `structured_output` do JSON. Uma saída com `status` diferente de `SUCCESS` conta como tentativa falha.

## Feedback

Quando a verificação falha, o Claude escreve o feedback em `.agy/feedback-<n>.md` (o que falhou, a saída do comando, o critério violado) e chama de novo na mesma conversa:

```powershell
agy -p "Leia .agy/feedback-<n>.md e corrija." --conversation <conversation_id> --model <slug> --mode auto --output-format json --json-schema .agy/resposta.schema.json --print-timeout 45m
```

## O que o AGY nunca faz

- Rodar com `--dangerously-skip-permissions`.
- Commitar, criar branch, fazer push ou mexer em issues e PRs.
- Alterar arquivos de teste, a spec ou qualquer arquivo fora da lista da issue. A verificação reprova se isso acontecer.
