# Transcrição dos prints do painel

Fluxo para transcrever as fichas que o staff sobe em `/newageguild`:

1. `tool/transcricao/pegar` — baixa todos os prints **pendentes** para
   `/tmp/transcricao` e lista `id  nome  arquivo`. Usa a porta `/transcricao`
   do Worker; o token vive em `~/.config/pw/transcricao.token`.
2. O assistente **lê** cada imagem e monta um JSON (uma lista):
   `[{"id":"…","status":"transcrito","dados":{…},"runas":[…]}, …]`
   (`status` pode ser `revisar` + `"nota":"…"` quando o print não dá para ler).
3. `tool/transcricao/salvar <arquivo.json>` — grava cada uma pela porta do
   Worker, que **cria a ficha**, atualiza o jogador e **descarta o print**.

## Rodar sem aprovar cada comando

A transcrição normal é só esses dois scripts (nada de SQL — isso é só para
depurar). Para não aprovar um a um, autorize-os uma vez (**«sempre permitir»**
no prompt) ou acrescente às permissões do Claude Code
(`.claude/settings.local.json`):

```json
{ "permissions": { "allow": [
  "Bash(tool/transcricao/pegar:*)",
  "Bash(tool/transcricao/salvar:*)"
] } }
```

A chave de serviço nunca sai do Worker; estes scripts só falam com a porta
`/transcricao`, trancada pelo `TRANSCRICAO_TOKEN`.
