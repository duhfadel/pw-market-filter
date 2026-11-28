# Mapa de Guerra — design

> Desenho aprovado em 28/11/2026, depois de iterar o mockup com o dono. Um
> quadro tático que lê as pts da **Sala de Guerras** e deixa posicionar cada
> jogador livremente sobre o mapa da TW, mais setas de ataque. Companheiro da
> Sala, não substituto: a Sala decide **quem** está em cada pt; o Mapa decide
> **onde** cada um fica e **para onde** ataca.

## Contexto

A Sala de Guerras já está no ar (`2026-11-27-sala-de-guerras-design.md` e a
iteração `2026-11-28-sala-de-guerras-abas-design.md`): a formação é uma linha
única `atual` em `formacao_guerra.pts jsonb`, com pts (nome/cor/líderes/aba) e
os membros por `jogador_id`. `FormacaoGuerra.deJsonb`/`paraJsonb` fazem a
travessia. O Mapa **lê essa mesma formação** e o roster (`JogadoresRepository.
lista`, que dá `Jogador` com `nome` e `classe`), e guarda o **seu próprio
estado** — posições e setas — numa tabela à parte.

Painel privado em `/newageguild`, **não anunciado em lugar nenhum do
portalpw** — fora do menu público, só por URL + login. (Mantém a regra das três
seções existentes.)

## A peça é um jogador

Cada peça no mapa é **um jogador**: o ícone pequeno da classe
(`ocupacaoDaClasse[jogador.classe]` → `ClassIcon`) com o **nome embaixo**, e a
**borda na cor da pt** a que ele pertence. Bate o olho e sabe de qual pt é.

- **A cor vem da formação, ao vivo — nunca é guardada no Mapa.** Um jogador que
  muda de pt na Sala muda de cor no Mapa sozinho, porque a cor é derivada de
  qual pt o contém agora. Uma segunda cópia da cor divergiria na primeira
  troca — a lição do `require_level` e do pulso da home.
- **O universo de peças é quem está colocado numa pt.** Um jogador no roster
  mas fora de toda pt não está no quadro de guerra, logo não aparece no Mapa.
  `FormacaoGuerra` já sabe quem está colocado (o complemento de `disponiveis`).

## Fora do mapa, e o mapa

- Uma coluna **"Fora do mapa"**: os jogadores colocados em pts que ainda **não
  têm posição** no Mapa, agrupados por pt (como o mockup), arrastáveis para o
  mapa. Arrastar um para o mapa cria a posição dele.
- O **mapa** é a imagem fixa `assets/images/mapa_tw.webp` (o mapa da TW, já com
  o logo PWI removido e a moldura do canto refeita), embarcada no app. As peças
  posicionadas são desenhadas por cima, em coordenadas **fracionárias** (x,y em
  0..1 da caixa do mapa), para a posição sobreviver a qualquer tamanho de tela.
- No modo **Mover peças** (padrão) arrasta-se cada peça pelo mapa. Tirar uma
  peça do mapa (botão ✕ na peça, ou arrastar de volta) devolve-a à coluna "Fora
  do mapa" — apaga a posição, não tira o jogador da pt.

## As setas

Uma seta liga **dois pontos livres** do mapa (de uma peça ou de qualquer
lugar a qualquer lugar) e diz um movimento/ataque. Guardadas como quatro
frações `{x1,y1,x2,y2}` e um **rótulo curto opcional**.

- **Dois modos, um seletor no topo** (`✋ Mover peças` / `✏ Desenhar seta`),
  porque um gesto só não serve aos dois: arrastar uma peça não pode virar seta
  sem querer. No modo **Seta**, arrastar de um ponto a outro do mapa cria a
  seta; tocar numa seta a apaga. Sair do modo volta a mover peças.
- As setas **não se prendem** a peças — são pontos no mapa. Mover uma peça não
  move a seta (decisão de simplicidade; prendê-las fica fora de escopo).

## Modelo (Dart) — `lib/features/guild/domain/guerra/`

Puro, testado, espelhando `FormacaoGuerra`:

- `PosicaoPeca { String jogadorId; double x; double y; }` — `fromJson`/`toJson`
  (`{jogador_id, x, y}`).
- `SetaMapa { double x1,y1,x2,y2; String? rotulo; }` — `fromJson`/`toJson`
  (`{x1,y1,x2,y2, rotulo?}`; `rotulo` só é escrito quando há, como os campos
  opcionais do índice).
- `MapaGuerra { List<PosicaoPeca> pecas; List<SetaMapa> setas; }` com:
  - `comPeca(jogadorId, x, y)` — **upsert por jogadorId** (reposicionar não
    duplica; mesma identidade, nova posição).
  - `semPeca(jogadorId)` — tira a posição.
  - `comSeta(SetaMapa)` / `semSeta(int indice)`.
  - `fromJson`/`toJson`, e `deJsonb(Object?)`/`paraJsonb()` retrocompatíveis —
    um `estado` vazio ou nulo carrega num Mapa vazio, exatamente como a
    formação faz com uma linha antiga.
  - `posicionados(Set<String> colocados)` e `foraDoMapa(...)` — a
    **reconciliação** contra a formação: uma `PosicaoPeca` cujo `jogadorId`
    não está mais colocado é **ignorada ao desenhar e podada ao salvar** (não
    some em silêncio do banco antes disso, mas nunca é desenhada). `colocados`
    é o conjunto de `jogador_id` em alguma pt, derivado da formação.

Um helper de cor — `corDaPeca(FormacaoGuerra, jogadorId) -> String?` (a `cor`
da pt que contém o jogador) — vive onde a tela o usa; a formação é a fonte.

## Persistência — tabela nova `mapa_guerra`

Espelha `formacao_guerra`, **linha única `atual`**, sem histórico:

```sql
create table if not exists public.mapa_guerra (
  id text primary key,
  estado jsonb not null default '{}'::jsonb,
  salvo_em timestamptz,
  salvo_por uuid references auth.users(id),
  salvo_por_email text
);
insert into public.mapa_guerra (id, estado) values ('atual', '{}'::jsonb)
  on conflict (id) do nothing;
alter table public.mapa_guerra enable row level security;
create policy mapa_staff_select on public.mapa_guerra
  for select to authenticated using (papel_do(auth.uid()) is not null);
create policy mapa_staff_write on public.mapa_guerra
  for all to authenticated
  using (papel_do(auth.uid()) is not null)
  with check (papel_do(auth.uid()) is not null);
```

Mesma regra read-open/write-staff das outras tabelas do painel: só quem tem
papel lê e escreve; a chave publicável sozinha não toca. Aplicada por migração
(`supabase/migracoes/2026-11-28_mapa_guerra.sql`) **e no banco real** via MCP.

`MapaRepository` (em `data/`) espelha `FormacaoRepository`: `carregar()`
devolve `MapaCarregado(mapa, salvoEm, salvoPorEmail)`; `salvar(MapaGuerra)`
dá upsert de `{estado: mapa.paraJsonb(), salvo_em, salvo_por, salvo_por_email}`
e devolve o email. `Result<T>` tipado, `GuildErro.carregar`/`salvar`. O
`MapaGuerra` salvo é **podado** (só posições de quem ainda está colocado).

## Tela e ViewModel — `ui/guerra/`

- `MapaGuerraViewModel extends Cubit<MapaEstado>` (como `SalaGuerrasViewModel`),
  construído com `FormacaoRepository`, `JogadoresRepository`, `MapaRepository`
  e registrado em `injection.dart` como `registerFactory`. `carregar()` lê os
  três (formação, roster, mapa) e emite `MapaPronto(formacao, jogadores, mapa,
  salvoEm, salvoPorEmail, modo)`. Falha de qualquer um → `MapaFalha`.
  Setters: `moverPeca(id,x,y)`, `tirarDoMapa(id)`, `adicionarSeta(seta)`,
  `apagarSeta(indice)`, `trocarModo(ModoMapa)`, `salvar()`. Cada um reemite; o
  `estado` da peça/seta vive no `MapaGuerra`.
- `MapaGuerraView` (push por `MaterialPageRoute` a partir de `MenuView`, como
  as outras seções): barra com o seletor de modo + "Salvar" + o rótulo de
  *salvo por … em …* (o mesmo rastro da Sala). A coluna "Fora do mapa"
  (`ChipJogador` reaproveitado ou um chip próprio) e a caixa do mapa com a
  imagem de fundo (`AspectRatio` da imagem) e as peças posicionadas.
  - **Peça no mapa** = ícone de classe + nome embaixo, borda na cor da pt,
    `Draggable`/posição absoluta; soltar no mapa chama `moverPeca` com as
    frações calculadas do `RenderBox`. No modo Seta, o mapa captura
    arrasto-de-ponto-a-ponto (um `GestureDetector` sobre a caixa) e chama
    `adicionarSeta`; tocar numa seta chama `apagarSeta`.
  - As setas desenhadas por um `CustomPainter` sobre a caixa (linha + ponta +
    rótulo), em coordenadas fracionárias × tamanho da caixa.
- Overflow e responsivo com o cuidado que as iterações da Sala pagaram; no
  estreito a coluna "Fora do mapa" vira uma faixa acima do mapa.

## Menu

`SecaoGuild` ganha **`mapaGuerra`**: rótulo *Mapa de Guerra*, subtítulo
*Posiciona as pts no mapa e planeja os ataques*, ícone `Icons.map`, `pronta:
true`, `visivelPara: true` (como `salaGuerras` — é a ferramenta do mesmo papel
de guerra, e o servidor gateia a escrita). `MenuView._abrir` ganha o `case` que
dá push em `MapaGuerraView`.

## Testes

- **Modelo** (puro, TDD): `comPeca` dá upsert por jogadorId (reposicionar não
  duplica); `semPeca` tira; `comSeta`/`semSeta`; round-trip
  `fromJson`/`toJson` e `deJsonb`/`paraJsonb` incluindo **estado vazio/nulo**
  (retrocompatível); `posicionados`/`foraDoMapa` reconciliam contra um conjunto
  de colocados, e uma posição de quem saiu da formação **não é desenhada nem
  salva**.
- **Repositório/tela**: onde valer. O `salvar` poda; o `carregar` junta os três
  sem explodir. UI com atenção ao overflow; o drag em si é difícil de unitar —
  espelha os padrões já testados da Sala.

## Fora de escopo

- Setas presas a peças (seguem um ponto quando a peça move).
- Trocar/subir outros mapas — o mapa é fixo embarcado por ora.
- Vários mapas nomeados / histórico — uma linha única `atual`, como a formação.
- Presença em tempo real.

## Restrições globais (do projeto)

- Flutter web + Bloc/Cubit; `setState` só para visual local. Cores só de
  `PWColors` — a **cor da pt** (hex por grupo) é a exceção dinâmica já aceita
  na Sala. UI em português; comentários/testes em inglês. `Result<T>` tipado,
  nunca exceção vazada. `lib/` sem `dart:io`. Números nunca na face de display.
  Roteamento por push do `Navigator` sob o `MaterialApp` (padrão do `MenuView`).
  `flutter analyze` termina limpo. Migração como arquivo em
  `supabase/migracoes/` **e** aplicada no banco real. Nada de dado inventado —
  a peça só existe se o jogador está colocado numa pt.
