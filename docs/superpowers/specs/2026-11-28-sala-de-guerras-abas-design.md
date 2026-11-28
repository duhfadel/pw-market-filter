# Sala de Guerras — iteração 2: abas e filtros

> Desenho aprovado em 28/11/2026. Acrescenta **abas** (para ver os grupos de
> ataque e de defesa em separado) e **filtros** na lista de disponíveis.

## Contexto

A Sala de Guerras já está no ar (ver `2026-11-27-sala-de-guerras-design.md`):
pts de 1–10, até 20, nome/cor/líderes, arrasto, salvar compartilhado no
Supabase (`formacao_guerra`, uma linha `atual` com `pts jsonb`). Esta iteração
não toca no banco — só evolui o modelo dentro do mesmo `jsonb` e a tela.

## Abas

- A formação ganha **abas** nomeadas (ex.: *Ataque*, *Defesa*). **Cada pt
  pertence a uma aba.** Uma barra de abas no topo; a aba ativa mostra só as pts
  dela. **"Todas"** é uma aba **virtual** que mostra todas as pts de todas as
  abas juntas. **"+ nova aba"** cria uma aba (nome livre, editável; apagável).
- **Criar uma pt** entra na **aba ativa**. Em "Todas" (que é visão, não aba
  real), o "+ nova pt" cai numa aba padrão — a primeira — ou fica desabilitado
  com a dica *escolha uma aba*; decisão de UI no plano, o padrão é cair na
  primeira aba.
- **Mover uma pt entre abas** é trocar a `aba` da pt (um controlo no cartão da
  pt — um seletor de aba — não o arrasto, que é entre pts). Decisão de UI.
- Há **sempre ao menos uma aba** (como há sempre ao menos um grupo nos
  Instâncias): a formação nasce com uma aba inicial; apagar a última devolve
  uma inicial. As pts de uma aba apagada vão para outra aba (a primeira), nunca
  somem com ela — tirar uma aba não é tirar os jogadores dela.

## A regra que não muda: um jogador, uma pt — **global**

**Um jogador colocado numa pt sai da lista de disponíveis, em qualquer aba.**
Não se duplica para outra pt nem trocando de aba. Isto **já é** o invariante do
modelo (`FormacaoGuerra.disponiveis` exclui todos os colocados, varrendo todas
as pts); as abas são uma camada de *organização das pts*, não de *posse do
jogador*. `disponiveis` continua global e intacto — um teste crava que colocar
numa pt da aba "Ataque" tira o jogador da lista mesmo com a aba "Defesa" ativa.

## Filtros na lista de disponíveis

Na coluna da esquerda, acima da lista, além da busca por nome:

- **Classe** (as classes presentes).
- **Nível de ataque ≥** (mínimo).
- **Nível de defesa ≥** (mínimo).

Agem **só na lista de disponíveis** (acham quem colocar); não mexem nas pts.
Combinam-se (um *e*): classe Guerreiro **e** atq ≥ 400. São uma função pura
sobre os `Jogador` disponíveis, testada, como o `RosterFiltro` dos Jogadores.

## Modelo (Dart)

Sobre o que existe em `lib/features/guild/domain/guerra/`:

- `GrupoGuerra` ganha um campo **`aba`** (String — a aba a que pertence).
  `fromJson` com **padrão retrocompatível**: uma pt sem `aba` (as já salvas)
  assume a primeira aba. `toJson` escreve `aba`.
- `FormacaoGuerra` ganha **`abas`** (`List<String>`, ordenada — os nomes das
  abas). `fromJson` retrocompatível: uma formação sem `abas` deriva as abas das
  pts (ou uma aba inicial se não houver pts). Métodos: `comAba(nome)`,
  `semAba(nome)` (move as pts órfãs para a primeira aba; nunca deixa zero abas),
  `renomearAba(antigo, novo)` (atualiza a `aba` das pts), `ptsDaAba(nome)`,
  e `novaPt` passa a receber a aba destino. `disponiveis`/`moverMembro`/caps
  **não mudam** — a unicidade global está neles.
- Um filtro puro `disponiveisFiltrados(List<Jogador>, {String? classe, int?
  atkMin, int? defMin})` (ou um `FiltroDisponiveis` com `aplicar`), testado.

**Persistência:** tudo cabe no `pts jsonb` já existente — o `jsonb` passa a ser
`{"abas":[…], "grupos":[{…, "aba":"…"}]}` **ou** mantém-se a lista de grupos com
`aba` em cada um e as abas derivadas. Decisão no plano; o importante é o
`fromJson` **retrocompatível** com a formação já salva (sem abas). **Sem
migração** — a coluna é `jsonb`.

## UI

- `SalaGuerrasView` ganha uma **barra de abas** (Todas + as abas + "nova aba"),
  que filtra quais pts a grade desenha. Em "Todas", todas; numa aba, as dela.
- A coluna da esquerda ganha os **filtros** (classe, atq≥, def≥), que recalculam
  os disponíveis via a função pura.
- O cartão da pt ganha o **seletor de aba** (mover a pt de aba) e o "+ nova pt"
  respeita a aba ativa.
- Renomear/apagar aba na própria barra. `PWColors`, responsivo, sem overflow
  (a lição que as iterações pagaram).
- O `SalaGuerrasViewModel` ganha os setters: `novaAba`, `renomearAba`,
  `apagarAba`, `moverPtParaAba`, `setFiltro` — cada um reemite; o `salvar`
  grava a formação com as abas.

## Testes

- **Modelo**: `disponiveis` continua global (colocar numa aba tira da lista com
  outra aba ativa); `comAba`/`semAba` (pts órfãs vão p/ a primeira, nunca zero
  abas); `renomearAba` atualiza as pts; `novaPt(aba)`; round-trip `fromJson`/
  `toJson` **incluindo uma formação antiga sem `abas`** (retrocompatível).
- **Filtro**: classe + atq≥ + def≥ combinam (um *e*); sem filtro devolve tudo.
- UI onde valer, com atenção ao overflow.

## Fora de escopo

- Arrastar a **pt** entre abas (por ora um seletor; o arrasto é entre pts).
- Totais por aba (soma de NA de uma aba) — depois, se pedirem.
- As várias formações nomeadas e a presença em tempo real seguem fora (da
  iteração 1).

## Restrições globais (do projeto)

- Flutter web + Bloc/Cubit; `setState` só para visual local. Cores só de
  `PWColors`. UI pt; comentários/testes en. `Result<T>` tipado. `lib/` sem
  `dart:io`. Roteamento pelo `MaterialApp`. `flutter analyze` limpo. Sem
  migração (o `jsonb` absorve as abas; `fromJson` retrocompatível). Nada de
  dado inventado.
