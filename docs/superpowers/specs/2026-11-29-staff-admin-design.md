# Tela Staff (admin) — design

> Aprovado em 29/11/2026. Uma seção **só do admin** no painel `/newageguild`
> para **listar a staff** e **subir/baixar cargo**, **trocar senha** e
> **desativar** (quem saiu da staff/guild). As operações privilegiadas vão por
> um endpoint do **Worker** que confirma que o chamador é admin e usa a chave
> de serviço — o navegador nunca recebe poder de admin, a mesma regra do resto
> do painel.

## Por que o Worker, e não RLS no navegador

Trocar senha e banir login exigem a **GoTrue Admin API** com a **chave de
serviço**, que por regra deste projeto só vive no Worker (`wrangler secret`),
nunca no bundle. Então toda a tela conversa com **um endpoint novo do Worker**;
o painel não ganha nenhuma policy de admin em `perfis`, e a chave publicável
continua impotente — *a mesa segura a linha, não a chave*.

**Autenticação do endpoint:** o painel manda o **access token (JWT) do admin
logado** no `Authorization: Bearer`. O Worker valida o token em
`GET /auth/v1/user` (com a chave publicável), pega o `uid`, e confere
`perfis.papel = 'admin'` (com a chave de serviço). Se não for admin → 403. Um
token estático seria errado aqui: estaria no bundle e qualquer um chamaria.

## Endpoints do Worker (grupo `/staff`)

Todos: validam JWT + admin; respondem CORS para `https://portalpw.net`
(preflight `OPTIONS` incluso).

- `GET /staff/lista` → `[{ id, login, papel, desativado }]` — junta
  `/auth/v1/admin/users` (email = login; `banned_until` → `desativado`) com
  `perfis` (papel). Página única (`per_page=100`); a staff é pequena.
- `POST /staff/papel` `{ id, papel }` → `PATCH /perfis` (chave de serviço).
  `papel` ∈ {admin, staff_editor, staff_basico, sala_guerras}.
- `POST /staff/senha` `{ id, senha }` → `PUT /auth/v1/admin/users/{id}`
  `{password}`. Mínimo 6 caracteres.
- `POST /staff/ativo` `{ id, ativo }` → `PUT /auth/v1/admin/users/{id}` com
  `ban_duration` (`"876000h"` para desativar, `"none"` para reativar). Banir
  impede o login de vez; o papel fica guardado, então reativar restaura tudo.

## Trilhos de segurança (no Worker, não só na tela)

- **Ninguém age sobre si mesmo** para rebaixar ou desativar (`id == uid` do
  chamador nessas duas) — evita o admin se trancar para fora. Trocar a própria
  senha é permitido.
- **Sempre ≥ 1 admin**: rebaixar/desativar o último admin é recusado
  (contagem antes de aplicar).
- A tela espelha os trilhos (botões desabilitados), mas o Worker é a trava real.

## App — `/newageguild`

- `SecaoGuild.staff`: rótulo *Staff*, ícone `Icons.manage_accounts`,
  `visivelPara: papel == admin` (só o admin vê o card).
- `MenuView._abrir` ganha o `case` → push `StaffView`.
- `StaffRepository` (data): fala com o Worker em
  `https://portalpw-cron.duhpicheth.workers.dev/staff/*`, mandando
  `Authorization: Bearer ${supa.auth.currentSession.accessToken}`. Devolve
  `Result<T>` tipado (`GuildErro`).
- `StaffViewModel extends Cubit<StaffEstado>`: `carregar` (lista), `mudarPapel`,
  `trocarSenha`, `desativar/ativar`; reemite a lista após cada ação. Registrado
  como `registerFactory` no DI.
- `StaffView`: lista de cartões — login, um seletor de papel (dropdown),
  um botão *Desativar/Reativar*, e *Trocar senha* (diálogo com campo). Os
  controles sobre a própria conta ou sobre o último admin ficam desabilitados.
  Um estado de erro mostra a mensagem do Worker; carregando mostra spinner.

## Fora de escopo

- Criar contas (continua no fluxo do signup + gatilho, já no ar).
- Apagar login de vez (usa-se *Desativar* — reversível; apagar é definitivo e
  não foi pedido).
- Histórico de quem mudou o quê.

## Restrições globais (do projeto)

- Flutter web + Bloc/Cubit; cores só de `PWColors`; UI pt, comentários/testes
  en; `Result<T>` tipado; `lib/` sem `dart:io`; rota por `Navigator.push`;
  `flutter analyze` limpo. Chave de serviço só no Worker. Sem migração (o Worker
  lê `perfis`+`auth.users` com a chave de serviço; nada novo na base).
