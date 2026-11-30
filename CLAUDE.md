# Portal PW

> ## Fechado entre 14 e 18/09/2026, e reaberto
>
> Depois de um mês de tickets, o suporte do The Classic respondeu que não tem
> interesse em parcerias externas, e o site foi fechado: o `portalpw.net`
> passou quatro dias servindo uma única página estática com a resposta. Em
> 18/09 veio a segunda resposta, num ticket novo, e ela é a que vale:
> **"Não iremos impedir ou bloquear as criações realizadas. No entanto, não
> podemos nos responsabilizar por quaisquer problemas, perdas ou
> eventualidades que possam ocorrer em decorrência delas."**
>
> Não é parceria e não é aval — é permissão para existir, e é sob ela que o
> site voltou ao ar. Qualquer texto do site que arredonde isso para "autorizado
> pela The Classic" é mentira e custa o projeto.
>
> **A pasta `fechado/` continua aqui, pronta.** Fechar de novo é publicá-la no
> lugar de `build/web` no `publish.yml` e zerar `crons` no
> `tool/cron/wrangler.toml` — os dois estão comentados dizendo isso. Foi o que
> se fez em 14/09, e tirar o `market_index.json` do ar faz parte: bloquear a
> página e continuar servindo 3 MB do mercado deles seria fechar a porta e
> deixar a janela aberta.
>
> Uma armadilha que só apareceu no fechamento e vale para sempre: **os
> artefatos de build do Actions carregam o `market_index.json` inteiro** e,
> num repositório público, qualquer um baixa. Eles expiram em um dia; se o
> site fechar de novo, apague-os na hora.

A hub of tools for The Classic PW 1.8.7. One exists so far — the **Market
Filter** — and `lib/features/home/domain/tool.dart` is the menu: a tool with a
null route is listed, dimmed and labelled *em breve*, so the page shows the
shape of the place from the start and shipping a tool is a one-line change.

## Market Filter

Filters the character marketplace of The Classic PW 1.8.7
(`marketplace.theclassic.games/pw187`) **by the attributes of the equipped
items** — the one thing the site itself cannot do. A local tool, for one user,
on one server.

Flutter web + Bloc + GetIt, fed by an offline index that a Dart CLI collects.

## Current state

| | Scope | Status |
|---|---|---|
| Collector | listing + detail parsers, pacing, resume, index writing | **Done** |
| Index | the JSON contract between collector and app | **Done** |
| Screen | criteria form, filtered cards, empty and stale states | **Done** |
| First visit | Cartaz, Destaques, pill bar with drawers, preset chips, phone filters, shareable link, preview | **Done** |
| Anedotas e itens | progresso, contagem de relíquias e chaves, no índice e na tela | **Done, awaiting the collection** |
| Registros | a janela do NPC, 126 receitas do Supabase, filtro por atributo | **Done, não anunciado** |

The first full collection ran on 2026-08-09: 770 characters, no failures, 538
distinct items, 101 attributes, 1.0 MB of index. All fourteen slots are named.

What it confirmed, and what the product rests on: **every class has its own
weapon capping at exactly 70 attack level** — seventeen different names for the
same tier — and 139 of the 770 characters carry one, from 130 TCC (tmzin,
Tormentador) to 8000 (Gege, Espiritualista). Sixty times the price for the same
weapon tier is the gap this tool exists to show.

Open: the results grid has no widget tests beyond the card itself.

**The visit, done on 2026-08-17.** The site now receives people who have never
seen it, through two doors and only two — the front page, from a link pasted in
the community, and `/filtro`, from word of mouth. What that round added: a front
page that says what the site does before it says its name; five preset chips
(`domain/presets.dart`); a labelled filter entrance and a bottom sheet with a
live count on phones; a search that writes itself into the address bar and
reads itself back (`search_query_url.dart`); and `og:` tags, without which a
link pasted in Discord arrived as a bare line. What said what the site does was
a row of figures built off the chips, and that mechanism is gone now — see
*A home trocou o pulso por um Cartaz e uma Vitrine* and *A Vitrine virou seis
Destaques* below for what replaced it, twice, and why.

Still open from that round, and named on purpose: **the market has no memory.**
Each collection overwrites the last, so there is no "new today", no "dropped
from 500 to 400", and therefore no reason to come back tomorrow. It is cheap —
the collector's state file already keeps `roleId` and `price` per character, so
recording first-seen and previous price costs no extra request — and it is the
only thing here that earns a second visit. Spec:
`docs/superpowers/specs/2026-08-17-primeira-visita-design.md`.

**The two filters from outside, written on 2026-08-19.** The first requests
that came from someone other than the person who built the site: how many
Anedotas a character has completed (`Progresso total 1265/2756`, in the
`anecdote` panel) and how many of the counted items he carries — the three
`Relíquia Maravilha` and the `Chave da Sorte`, out of the inventory's
`data-item` JSON. Spec:
`docs/superpowers/specs/2026-08-17-anedotas-e-itens-design.md`.

The code is shipped and the **collection is what is still owed**: neither field
is in any state file written before them, so `CollectedPage.version` marks
every stored entry stale and the next CI run re-fetches the whole market —
about forty minutes, which is why `timeout-minutes` is 75. Until that run
lands, `countedItems` is empty, the filters draw no section, and
`counted_items_test` skips: an index that predates the fields must not fail the
suite for being old.

That run also takes everything else the page offers, as the rule says: the
whole inventory — 292 distinct stacks on the fixture's character — stored by
id so the next counted item costs `--rebuild` and no network, and
`require_level` and `weapon_level` per worn piece, which the parser had been
reading since 2026-08-09 and the **state had been throwing away**. The index
made that visible and nothing else did: 969 characters carried a sex and only
88 carried a `requireLevel`, because a live fetch kept it and every reload of
the state lost it. A codec with no test is where a field goes to die, which is
why `CollectedPage` now lives in `lib/` and has one.

**The sex is on the card as a glyph**, blue or pink, beside `nv 105 · Bardo`
and outside the text that ellipsizes — nine letters of `· Feminino` is what
tips that line over on a narrow card, and 14 px is not. `PWColors.male` and
`PWColors.female` are lifted towards the light end for the same reason every
colour here is: at 7.3 and 7.1 against `surface` they sit with `textMuted`
(6.5) and `ok` (8.0), where a saturated blue or pink would go muddy at 14 px.
A value the site does not print draws nothing rather than a third colour, and
the glyph carries `semanticLabel` because the colour is the whole message and
it is the one thing on the card written nowhere. It was collected in August and
shown nowhere until 2026-08-19 — which is worth noticing as a shape of waste:
a field can sit correct and complete in the index, costing a full crawl, and
answer nobody. It cannot be derived from the class either: Perfect World locks
classes to a gender and this server mostly follows, but sampling two
characters of each of the seventeen found **Bardo with both**, which is enough
to kill the rule. Andarilho, Arcano, Arqueiro, Bárbaro and Ceifador came back
male; Atiradora, Espiritualista and Feiticeira female.

**Read the spec before starting any feature:**
`docs/superpowers/specs/2026-08-09-filtro-por-itens-design.md`

The three real pages the whole parser rests on are already saved:
`test/fixtures/listing_pw187.html` (1.8 MB, 779 cards),
`test/fixtures/detail_64112.html` (1.1 MB, the Guerreiro Leandrim) and
`test/fixtures/detail_330640.html` (1.4 MB, the Feiticeira LeRato, who carries
both legendary pets and has renamed both).

## Commands

| Command | Description |
|---------|-------------|
| `dart run tool/collect.dart` | Collects the market and writes `web/market_index.json` (~40 min) |
| `dart run tool/collect.dart --resume` | Continues an interrupted collection |
| `dart run tool/collect.dart --rebuild` | Rewrites the index from the saved state — no network, seconds |
| `dart run tool/fetch_icons.dart` | Downloads class and item icons named by the index; skips what is already on disk |
| `dart run tool/build_fixture_index.dart` | Builds an index from the saved fixtures — no network, for working on the screen |
| `python3 tool/mapa/pagina.py` | Rebuilds both pages of `web/guerras/` from the map's SVG and the models in `tool/mapa/` |
| `dart run tool/guias/pagina.dart` | Reescreve a lista de `web/guias/index.html` a partir da declaração dos guias |
| `python3 tool/registros/semear.py` | Reads the registries spreadsheet and writes the SQL that seeds the table — one-off, already run |
| `gh workflow run publish.yml` | Collects and publishes now, when the schedule has gone quiet |
| `python3 tool/servir.py` | Serve `build/web` como o GitHub Pages serve — endereços sem extensão incluídos |
| `flutter run -d chrome` | Runs the app |
| `flutter test` | Runs every test |
| `flutter analyze` | Static analysis |
| `dart format lib/ test/ tool/` | Formats the code |

There is no codegen. DI is three registrations written by hand in
`core/di/injection.dart`; `injectable` and `freezed` would each add a
`build_runner` step to save a handful of lines.

## Architecture

Two programs, one repository, one file between them.

```
site  ──►  tool/collect.dart  ──►  web/market_index.json  ──►  Flutter web app
           dart:io, ~40 min          the contract                 in memory, ms
```

The collector never knows what a filter is; the app never knows what HTML is.
The site changing touches only the collector.

```
lib/
├── core/
│   ├── di/          # GetIt, by hand
│   ├── result/      # Result<T>, AppFailure
│   └── theme/       # PWColors, PWTheme
├── market/          # the index model — the only thing both programs share
├── collector/       # listing_parser.dart, detail_parser.dart — pure Dart
├── features/home/
│   ├── data/        # VisitRepository, VisitMemory (conditional import)
│   ├── domain/      # the menu, the visit label
│   └── ui/          # HomeView, VisitCounterViewModel, widgets/
└── features/search/
    ├── domain/      # Criterion, SearchQuery, the matcher
    └── ui/          # SearchView, SearchViewModel (Bloc), widgets/
tool/collect.dart    # dart:io: HTTP, pacing, resume, writing the file
```

MVVM: the ViewModel **is** the Bloc. There is no UseCases layer and none should
be introduced — at this size it only breeds one-line classes that forward calls.

`market/` depends on nothing. `collector/` depends on `market/`. `features/`
depends on `market/` and `core/`, never on `collector/`. Nothing depends on
`tool/`.

### The one server

Everything above is static. The exceptions are the visit counter in the footer,
which a static site cannot compute, and the territory map's owners, which
change weekly and must not cost a deploy. Both live in a Supabase project
called `portal-pw` (`yadfbwsolmkcaylbxviw`, São Paulo).

Seven tables and a view, and **the two halves are opposite on purpose**, which is the part
to read before changing either.

#### The counter: RLS with no policy

`visit_days (day, hits)`, plus two functions.
The publishable key is compiled into every visitor's browser and there is no
hiding it, so the table — not the key — is what holds the line: RLS is on with
**no policy at all**, which denies the anon role every direct read, insert and
delete. The two `security definer` functions are the only door, and they are
granted `execute` deliberately:

- `register_visit()` — adds one to today, returns the running total
- `visit_total()` — returns the total, changes nothing

Both were probed with curl before shipping; a direct insert answers `42501`.
The Supabase linter reports five warnings about exactly this arrangement
(`rls_enabled_no_policy`, and `anon`/`authenticated` executing definer
functions). They are the design, not findings — it cannot tell an intentional
public endpoint from an accident. Do not "fix" them by adding a policy.

A day is Brazil's day, in both places: the SQL uses
`now() at time zone 'America/Sao_Paulo'` and `VisitRepository._today()`
subtracts three hours from UTC. If one is ever changed, change both, or a
browser will ask `visit_total` for a day the server has not opened yet.

Nothing prevents someone calling `register_visit` in a loop. On a static site
there is no session and no server to rate-limit at, and the cost of being wrong
is a wrong number in a footer, so it is accepted; `visit_days` at least keeps
the damage to one dated row.

#### The map: RLS with a read policy, on purpose

`territorios (numero, nome, capital, gold, guilda, em_guerra, comentario,
comentario_por, resumo, + three dates)`, `guildas (nome, cor, brasao)` and
`streamers (territorio, nome, url, ordem)` are the other case, and copying the
counter's arrangement onto them would be wrong. Here the rows **are** the page's content, so both
carry `for select to anon, authenticated using (true)` and an explicit
`grant select`. What stays shut is writing: no insert, update or delete policy
exists, so the anon role changes nothing and updating a conquest is editing a
row in the dashboard — no build, no CI, no deploy.

Probed with curl before shipping, and the probe has a trap worth remembering:
an anon `PATCH` or `DELETE` answers **204, not 403**, because RLS filters the
row out rather than refusing the verb, and PostgREST reports zero rows changed
as success. Believe the follow-up `select`, not the status code — the row was
read back intact and the count was still 52.

`atualizado_em` is maintained by a trigger that fires **only when `guilda`
actually changes**, so it dates the conquest and not the last time somebody
touched the table. The page shows that date, and shows it only when at least
one territory has an owner: on the day the table was created every row was
"updated today" while nothing had been conquered. `texto_em` is the same
trigger for `texto`, and it is a second column rather than a reuse of the
first because a corrected comma is not a conquest.

**`public.mapa` is a view, and it exists to answer one question cheaply.**
The map page needs to know which territories are worth clicking — that is
`tem_ficha` — and computing it in the browser would mean downloading the
comment and the summary of all 52 just to find out which are empty: paying for
the whole text in order to show none of it. The view carries
`security_invoker = true`, without which a view ignores RLS and becomes the
back door to the tables it reads.

`tem_ficha` must agree exactly with what the ficha will render, and the first
version did not: it counted a territory's streamers whether or not there was a
war, while the page only lists them *during* one. A territory with a streamer
and no war was therefore clickable and opened an empty page — precisely the
defect the rule exists to prevent. When a section's visibility gains a
condition, the flag gains the same one.

`streamers.url` becomes an `href`, and it is checked **twice on purpose**. The
table refuses anything that is not `http(s)`, and the page checks the scheme
again before rendering — otherwise the protection lives in one system and the
risk in the other, and dropping the constraint would silently open the hole.
Escaping does not help here: `javascript:alert(1)` contains none of the
characters an HTML escaper replaces, so it would travel intact into the `href`.
`enderecoWeb()` parses with `new URL` and keeps only `http:`/`https:`, which
also turns away `data:`, `vbscript:`, `file:`, leading whitespace and mixed
case. A streamer that fails is dropped rather than pointed at `#`: a dead link
promises a broadcast that does not exist.

#### The news: written in Discord, read from Supabase

`novidades (mensagem_id, autor, texto, publicada_em, visivel, vista_em)` holds
what the owner posts in `#📢・novidades`. The Worker copies the channel every
five minutes; **nothing on the front page is written in code any more**, which
also means nothing waits for a deploy.

**Its safety is a Discord permission and not a column.** Whoever can post in
that channel publishes on the home page, so the channel is restricted to the
owner. No parsing on this side could replace that.

Three words survive the trip — paragraph, bold, link — and everything else
arrives as the characters somebody typed. A first line that is *wholly* bold
becomes the heading: bold mid-sentence is emphasis, and promoting it would
turn a remark into a title with the rest orphaned beneath. A message with no
bold first line draws as a paragraph, because a short note is not a shout.
Only a blank line starts a paragraph, for the reason the war map already
learned: Discord hard-wraps as you type.

Deleting in Discord hides it here, within the twenty-message window the Worker
reads.

**Um recado diz a que mercado pertence, numa linha de marcadores.** Pedido do
dono a 27/10/2026: com dois mercados no ar e um terceiro a caminho, metade dos
recados não é para metade das pessoas, e até aí só se descobria lendo o
parágrafo. A convenção é uma linha — logo a seguir ao título — **só** com
versões entre parênteses retos:

```
**Três semanas de novidades**
[1.8.7] [1.2.6]

Faz tempo que não escrevo aqui…
```

Vale `[todos]` quando serve os dois, e esse é o único que sai na cor do
acento: a etiqueta que diz *isto é para si, seja quem for* é a que vale
destacar; uma versão é uma distinção, não uma notícia maior.

**Vive no texto e não numa coluna**, que é o que o torna barato: sem migração,
sem campo novo para o Worker enviar, sem duas cópias para divergirem. O
Discord continua a ser a única fonte. O preço é que um marcador mal escrito
aparece como texto — o pior caso certo, porque se vê na página em vez de
desaparecer em silêncio.

**A linha tem de ser só marcadores.** `Falei do [1.8.7] aqui` é alguém a citar
uma versão, não a etiquetar o recado, e promovê-la seria o mesmo erro que
promover um negrito do meio da frase a título — e ainda comeria esse pedaço do
texto. `novidade_test` crava os dois lados.

**Sem marcador é vazio, nunca "para todos".** Os recados anteriores a esta
regra não têm linha nenhuma, e inventar-lhes uma etiqueta seria o site afirmar
o que ninguém escreveu — a mesma razão pela qual um conduíte sem atributo não
desenha zero. Older than that and it is left alone — out of range is not a decision
to remove something.

**The `MESSAGE CONTENT INTENT` is the one that has to be on.** Without it
Discord returns the messages with `content` empty — no error, no warning — so
the channel looks empty and the bug looks like a wrong channel ID. The log
counts `N vieram, M com texto` precisely to tell those two apart.

#### Os vídeos de guerra: o Worker procura, e quem decide é uma pessoa

`canais_youtube (canal, nome, personagem, classe, ativo, visto_em)` guarda os
doze canais que publicam TW. Uma vez por dia o Worker lê os feeds RSS
(`/feeds/videos.xml?channel_id=…`, doze pedidos) e **avisa no Discord** o que
apareceu e o que morreu.

**Avisa e não insere, e são três coisas que o feed não dá.** *TW não é a única
guerra* — os mesmos canais publicam NW, GVG, Soldo e Mini TW, e ao levantar
isto à mão a 02/11/2026 cinco vídeos foram descartados por isso. *A data da
guerra não é a do upload* — o LeoBiju publicou a 27/10 uma guerra de 24/10.
E *a classe e o personagem não estão no feed*: o canal «Akkah» publica vídeos
do ANTIФak, que é Místico, e é por isso que a tabela os guarda.

**Olha nos dois sentidos, e a segunda metade custou um defeito.** A 02/11
inseri o vídeo do WinX-Sombrao; a 03/11 ele respondia 404 — apagado ou tornado
privado em menos de um dia. Um cartão morto no site é pior do que um cartão a
menos. O job esconde (`visivel = false`, nunca apaga) **só com um 404 na mão**:
uma falha de rede não é prova de morte, que é a mesma regra da Twitch.

**A marca de «parece TW» é negativa.** A primeira versão exigia a palavra *TW*
no título e reprovava os sete vídeos do Mozaum, que são todos guerra
territorial — ele escreve «Ragnarok x Nexus 31/10/2026» e mais nada. Marca-se
➖ só com prova de ser outra coisa; *Mini TW* tem *TW* lá dentro e é por isso
que a lista do que **não** é ganha.

**E a data do título tem uma armadilha que só a medição mostra.** `The Classic
PW 1.8.7` casa como 1 de Agosto antes da data verdadeira. A primeira correcção
foi apagar `\d+.\d+.\d+` antes de procurar — e isso **apagou também as
datas**, porque `24.10.26` tem exactamente a mesma forma que `1.8.7`. Não há
como distinguir os dois pela forma. O que os distingue é o resultado, portanto
varrem-se todos os candidatos e fica o primeiro que cai perto do upload. O
mesmo teste apanha o «31.11.2026» que o Sombrão escreveu: 31 de Novembro não
existe.

**O aviso morreu em silêncio quando a tabela passou do teto do plano Free, e o
`visto_em` escrito cedo mascarou a falha.** Descoberto a 30/11/2026: três TWs
de 28/11 foram inseridas à mão porque nenhum aviso chegou ao Discord — e o job
tinha rodado. O **Workers Free corta em 50 subrequisições por execução**, e o
job fazia ~99: duas leituras, 15 feeds, 15 `visto_em`, **um `oembed` por vídeo
visível** na varredura de mortos (65 deles), e o POST no fim. Estourava no meio
da varredura, e o `marcarCanalVisto` — escrito logo no loop dos feeds, muito
antes — já tinha gravado «rodei». A lição transferível: **um carimbo de "rodei"
posto antes do trabalho que importa esconde a falha desse trabalho**, a mesma
forma do `visto_em` do Twitch e do carimbo da coleta, aqui a morder o aviso em
vez do dado.

**E já funcionou, o que é o pior caso.** O custo da varredura é um `oembed` por
vídeo visível, portanto cresce a cada guerra cadastrada: com ~15 vídeos raspava
as 50, e ao passar disso quebrou sozinho, sem erro na tela e sem ninguém tocar
no código — a mesma forma da conta contra o `timeout` da coleta, um teto que o
próprio acervo empurra para cima com o tempo.

Duas correções, a 30/11: **o aviso dos novos sai antes da varredura** (nunca
depende do pedaço caro, e o POST deixou de ser a 99ª subrequisição para ser a
~33ª), e a varredura checa só uma **fatia rotativa de `MORTOS_POR_RODADA`**
(seis) por rodada, cobrindo os ~65 em ~11 dias — um vídeo apagado não é
urgência. A conta nova cabe em ~40 num dia de TW e ~47 no pior caso; tem de ser
refeita se um terceiro mercado dobrar os canais ou o acervo visível crescer
muito, que é o mesmo aviso que o `timeout` da coleta já carrega.

#### The streamers: a third table, and the Worker as the only writer

`canais_twitch (canal, nome, ativo, ao_vivo, titulo, jogo, espectadores,
thumb, avatar, visto_em)` holds who from the community is streaming. The browser
cannot ask Twitch this — the Helix API needs a secret, and a secret compiled
into the bundle is not a secret — so the Cloudflare Worker asks every five
minutes on its own cron and writes the answer here.

It is the first table the site **reads but never writes**: the select policy
is open and there is no insert, update or delete policy, so the publishable
key cannot touch it. What writes is the Worker, with `SUPABASE_SERVICE_KEY` —
the service role, which bypasses RLS entirely and therefore lives only in
`wrangler secret`. That key was never typed: the Supabase CLI was already
authenticated on the machine, so it was piped straight into
`wrangler secret put` and appeared in no screen, log or file.

**`visto_em` is the column that stops the likely lie.** The day the Worker
dies — token expired, cron switched off — the last rows keep saying *ao vivo*
until somebody notices, and the page would announce a stream that ended on
Tuesday. Anything older than twelve minutes, three missed rounds, is treated
as unknown. One wrong badge costs more than the card earns: whoever clicks and
lands on an offline channel stops believing the next one.

**A bulk upsert to PostgREST needs identical keys on every object, and the
one that breaks it is `undefined`.** Offline channels were sent without a
`nome` key — `JSON.stringify` drops undefined — so the moment one channel was
live and another was not, the whole batch came back `PGRST102: All object keys
must match` and **nobody** was written, not even the rows that were fine. With
a single channel it was invisible for a day: one object always matches itself.
The field is always sent now, falling back to the name already stored.

Two of my own checks failed around it, and both are the same mistake. A curl
reproduction with all three channels *offline* answered 200 — identical keys,
so it exercised the case that works instead of the case that fails. And one
channel passing for a day was treated as proof the shape was right.

**A login nobody ever sees live is indistinguishable from a typo**, because
`/helix/streams` only answers for channels that are on air. So the Worker also
calls `/helix/users` for any channel with no name yet: it answers regardless
of live status, the display name gets stored, and a login it does not return
is logged as *"a Twitch não conhece …"*. It costs nothing in steady state —
only the first round after somebody is added.

**A failed Twitch call writes nothing at all.** Marking everybody offline
would turn a network problem into a false statement — absence of an answer is
not absence of a stream.

Twitch permits this in writing, which is worth recording after the month of
tickets with The Classic: the Developer Agreement grants a licence to "use and
reproduce the Program Materials … to operate Your Services", and Section VI
allows the data for "creating compelling benefits that improve the end user
experience". It is revocable at their sole discretion, and the data may not be
sold or licensed on. The Client ID is public by Twitch's own documentation;
the secret is not.

**The card sits below the tools and above the advert, and that placement is
the point.** It started as one grey line above the menu, and the owner opened
the page and could not find it: asked for *discreet*, it came out
**invisible**. Discreet is not shouting; invisible is not doing the job, and
the job is helping the people who stream. It has a heading and a frame now,
and still no thumbnail and no animation beyond a slow swap, because nobody
paid for it and it must not read as bought placement. The stream title is
deliberately dropped — written for Twitch, full of emoji and coupon codes, it
reads as spam pasted onto somebody else's site.

**A foto de perfil enche o card de quem não enviou arte — sete dos dez.**
Pedida a 11/11/2026. O `/helix/users` devolve `profile_image_url` ao lado do
`display_name`, portanto o Worker já a tinha na mão e deitava-a fora: entra
em `batizarOsNovos`, no mesmo pedido, e **custa zero requisição**.

**Avatar e `thumb` são coisas diferentes e é por isso que há duas colunas.**
A `thumb` é a miniatura da transmissão, do `/helix/streams`, e só existe
enquanto alguém está no ar — continua guardada e **continua a não ser
desenhada**, porque um card com preview de live lê-se como anúncio pago. O
avatar é a cara do canal e responde sempre.

**Só desenha avatar quem não tem arte no balde, e os dois nunca aparecem
juntos.** O emblema é uma peça 3:1 desenhada para esta caixa; o avatar é
redondo e pequeno ao lado do nome. Desenhar ambos poria duas imagens da mesma
pessoa a 90 px uma da outra, e a autoral perderia para a redonda só por estar
mais perto do nome.

**Guardado como endereço e não como ficheiro**, ao contrário da arte do balde:
aquela é do streamer e vive connosco, esta é da Twitch e muda quando ele a
trocar lá. Copiá-la seria uma segunda cópia a envelhecer sozinha. Em troca,
**uma foto trocada não é relida** — reler custaria uma chamada por rodada para
sempre, e o conserto, se um dia incomodar, é limpar a coluna daquele canal,
que volta à fila sozinho.

**A condição é *falta o nome **ou** a foto*, e essa é a parte que não é
óbvia.** `batizarOsNovos` filtrava por nome em falta; quando a coluna nasceu,
os dez canais já tinham nome, portanto um filtro só pelo nome nunca lhes
pediria o avatar e o campo ficaria eternamente vazio para todos os que já
existiam. E o lote manda **sempre as duas chaves**, porque mistura quem só
precisa de nome com quem só precisa de foto — o `PGRST102` que já custou um
dia aqui.

**A Twitch devolve `""` para quem nunca pôs foto**, e vazio é guardado como
ausente: um `Image.network('')` desenha a caixa partida que o `errorBuilder`
existe para evitar.

**A streamer's own art lives in a Supabase bucket, not in `assets/`, and it is
found by the login.** `streamers` is public, images only, capped at **512 KB** —
and the cap is the part that matters: the first file offered was 4.87 MB, which
in a repository would have been resized before anyone noticed and here would
have been served to every visitor. It is refused instead.

**No column records the file name, because the login already does.** A column
holding `gsafoot.webp` beside a file called `gsafoot.webp` is one fact written
twice, and the two drift the day somebody renames one. `arteDoStreamer()`
derives the address, the way an item icon is derived from its id, and a channel
with no file draws nothing — the same silent fallback `ItemIcon` makes.

This is the opposite call from `guildas.brasao`, and the reason is who sends
the art. A guild crest is chosen by us and a guild is born rarely, so a commit
is the right frequency. A streamer sends their own, and putting a deploy in the
middle of a courtesy is how the courtesy stops happening. Uploading is a drag
into the dashboard.

**The file must be a wide strip, about 3:1.** The art arrived nearly square and
`BoxFit.cover` cropped the middle out of the shield — unrecognisable. The asset
*is* the plate, so it has to be authored at the plate's shape; 690×230 is what
gsafoot's became, at 45 KB.

**The card only moves its facts to the right once the picture has loaded.**
Right-aligning by default left half a card empty beside nothing for the three
channels that sent no art, so `_temArte` starts false and a frame of the image
is what flips it. A streamer who sent none is never made to look like one whose
art failed.

Three more defects came out of the same afternoon and none would have shown in
a test: the space reserved for the plate was a fixed pixel guess, right at
1400 px and wrong at 350; it was reserved even with no art, which indented
every plain card and cut `7 assistindo` off a phone; and with art on a phone
the line ellipsized away `39 assistindo`, the one part that differs between two
streamers — so `ao vivo na Twitch` is dropped on narrow, where the green dot
and the heading already say it.

Replacing an existing file is not instant: the public URL served the previous
bytes for a couple of minutes after a delete and re-upload, then revalidated on
its own. A **new** name is immediate, which is the case that matters.

#### The registries: the same read-open, write-closed arrangement

`registros (aba, ordem, nome, paginas, sem_dados, + seven attribute columns)`
holds the 126 recipes of the *Registros de Assimilação* NPC, and it is in the
database for the map's reason rather than the counter's: twenty-seven of them
have no bonus recorded, and they will be filled in one at a time over months.
Bundled in the app, each correction would be a commit, a CI run and a deploy
for one number.

**The numbers exist nowhere else.** The chain in the game is
`Página de Registro: Assimilação` → `Registro: <lugar>` → nine or so titles →
the stats, and `pwdatabase.theclassic.games` indexes **items, not titles** —
searching `Mestre Desbravador` there answers *"Nenhum item encontrado"*. So
the source is a spreadsheet somebody typed, and the tool is only ever as
complete as that. `tool/registros/semear.py` is the one-off load and stays
versioned so it is reproducible; after it ran, the spreadsheet is out of the
loop and the table is the source. Editing both is how they diverge in silence.

`sem_dados` is a column and not seven nulls, and the distinction is the whole
honesty of the screen: zero means *does not grant this*, which is true because
the sheet lists what each recipe gives, so an omission is a real nought. A row
of zeros on an unread recipe would have the site **assert** that marriage
grants nothing, which nobody checked. One fact about the recipe, one column.

**The filter is an *and*, and every toggle that would empty the grid is
disabled.** It was an *or* at first and that read backwards — ticking a second
box lit *more* slots. An and is the question somebody building a character
asks, and it only works with the facets: free choice over an and is how a form
walks somebody to zero results with no hint which tick did it. What is already
ticked stays enabled, or the box that emptied the grid becomes the one box
nobody can untick.

**The panel shows the attributes and the page cost, and nothing derived.** A
bare sum and a points-per-page rate were there and both went, on the owner's
call, along with an ordering by that rate. He is right about what they were:
adding Atk F to Esquiva makes a number that is not a quantity of anything, so
the sum said less than the chips already said, and said it with false
precision. The ordering also broke the grid by construction, since anything
that moves a slot stops it being the window. The idea is parked, not refuted.

**It is announced.** `/registros` is one of the tools `Cabecalho`'s own menu
lists, under **Ferramentas**, named *Títulos* — the word players use;
*registro* is what the item is called, and the title is what they are after.
It has no card of its own: `ToolCard` and the front page's tool cards were
retired on 01/10/2026, once `Cabecalho`'s pills reached every screen and made
a second navigation surface for the same set of tools a duplicate. `GavetaItem`
is the one place left a tool is drawn, inside the menu's drawer.

**The menu groups by section, and the *novo* badge carries a date.** Tools and
guides filed together made it say "here are four things"; the headings make it
say what the site does and what it explains. The badge is a `DateTime` rather
than a flag on purpose — a "novo" nobody remembers to remove stops being true
within weeks, and a badge that has lied once is a badge nobody believes again.
It expires by itself, inside `GavetaItem` now, the drawer row that is the one
surface a tool has left.

**The totals are two sums, and both are real.** Pages are one currency, so
they add. Attributes add *within* an attribute — three Atk F plus fifteen is
eighteen Atk F, which is what the character ends up with. What is never added
is one attribute to another; that was the number taken off the panel and it
stays off. Marking spans tabs, because planning does.

The grid is eight slots wide because the game's is, and **`ordem` is the slot
number rather than the nth recipe** — which is not a nicety. The NPC breaks a
row when a group ends: Coletar draws 8, 2 and 6 with slots 11 to 16 empty, and
Avançado skips an entire row. Filled left to right, every icon after the first
row sits where it is not in the game, and nothing on screen says so — it took
a photo of the window beside the page to see it. A gap is a slot number nobody
claims, and the empty frame is drawn, because it is what holds the icons after
it in place. The layouts live in `LINHAS_POR_ABA` in the seeder, counted off
the photos; a tab that is not listed fills in sequence, which is what Casal
does — checked against the window, not assumed.

Moving all 126 into their real slots needed **two passes in one transaction** —
everything to negative first, then to the final number. `unique (aba, ordem)`
collides mid-flight otherwise: putting a recipe in slot 17 hits whoever has
not left it yet. The
filter **dims** rather than removes, because a player is matching the page
against the window on their own screen and removing slots would reflow it.

**Eight columns on a phone too, and dropping to four was the wrong call.** The
reasoning for four was tap size: at 390 px a slot lands near 40 px, under the
44 px a target wants. What it traded away was worth more. At eight the whole
tab — all thirty-two — sits on one screen without scrolling, which is what the
game shows and what makes the grid scannable at a glance; at four it was eight
rows with half below the fold. The name under each slot takes the tap as well,
so the real target is bigger than the icon. What shrinks on a narrow screen is
the gaps and the type, never the number of columns.

`guildas.brasao` holds a **file name**, not an image. The art lives in
`web/guerras/icones/` and ships in the deploy; the row says which file to use.
So changing a guild's crest stays a dashboard edit and only *adding* new art
costs a commit — the right frequency, since a guild is born far less often
than a territory changes hands. A missing file leaves the territory with its
colour and no symbol, never a broken box.

**`comentario` and `resumo` are written in the dashboard and rendered in the
browser, so they are escaped and then given back a three-item vocabulary** —
paragraph, `**bold**`, `[text](url)`. Accepting raw HTML there would hand
anyone who can write to those columns a script tag on the page. Probed with
`<img onerror>` and `<script>` in both: they come out as visible text, the
title stays put, and no element is created.

**That paragraph covered two columns and read as though it covered the page,
and the gap it hid lasted until 29/09/2026.** `nome`, `guilda`, `cor` and
`brasao` went into `innerHTML` raw, and `web/guerras/index.html` carried **no
escape function at all** — the one that existed lived only in
`territorio/index.html`. A `guildas.cor` of `red" onload="…` closes the
attribute early and the rest becomes an event handler; no `<script>` is
needed, which is why escaping only `<` and `>` would not have helped. The
character that does the damage is the quote.

Nobody could reach it: those tables have no insert, update or delete policy,
so the publishable key writes nothing. It was a door with no lock behind a
locked gate, live the moment a write policy was added by mistake or the
service key leaked.

Three things are worth keeping from it. **The same file already did it right
fifty lines away** — `setAttribute` does not parse HTML — so this was a slip
and not a decision. **A colour needs more than escaping**: `url(https://…)`
contains none of the characters an escaper replaces, so `corSegura` validates
the shape instead, the same call `enderecoWeb()` makes for a streamer's link.
And a note that says "this is escaped" about two fields will be read as being
about all of them — so it now says which.

A single newline collapses to a space and only a blank line starts a
paragraph — markdown's rule, and not the obvious `<br>`. Text pasted out of
Discord arrives hard-wrapped at that window's width, and `<br>` reproduced
those breaks as a staircase in a 760 px column.

They are two columns and not one because they are two voices: the owner
talking, and the account of what happened. Merged, a reader cannot tell which
sentence comes from the interested party — which is why the page also quotes
the comment and signs it.

## Calculadora de runas

A fusion window shows a percentage and nothing else. It never says that the
rune in the centre is the twenty-fifth level seven somebody will feed it, nor
that two of the nine rungs cost six runes where their neighbours cost four.
**A level 10 is 648.000 level ones.** Nobody reaches that number by looking at
the window, which is the whole of why `/runas` exists.

**The ladder is irregular and there is no formula.** A same-level fuel gives
50% at the bottom, 20% at level 3, 33.33% at 4 and 5, 20% again at 6, then 25%
to the top — so the steps cost ×3, ×3, **×6**, ×4, ×4, **×6**, ×5, ×5, ×5. The
two expensive rungs are 3→4 and 6→7, and nothing about their neighbours
predicts them.

Every number came from the owner reading the game, and the two cost lists the
window prints for a level 9 and a level 10 are pinned in `runa_test` — the
whole table is reproduced from them, so a wrong rung turns the suite red.

**A tidy pattern was found, predicted correctly twice, and then broke.** The
fuel counts run 2,2,5 · 3,3,5 · 4,4,**4**: the last trio has no expensive rung.
Predicting ×6 there gave 777.600 for a level 10 against the real 648.000. That
prediction was labelled as the single unverified link at the time, and it was
the one that fell — which is the only reason it cost nothing.

**Colour is irrelevant to fusion** and the screen says so twice: in words, and
by cycling the ten level icons through all five families. The art brightens
with the *level* regardless of family, so nothing is lost by mixing, and a page
drawing ten runes of one colour would quietly suggest colour matters.

**Fuel may never be above the centre's level**, and up to five may be fed.
Failing drops the centre a level — which is why the tool only calculates the
guaranteed path.

**Falhar custa as duas coisas, e isso soube-se a 22/10/2026.** Esta nota dizia
que era desconhecido se o combustível também se perde numa falha, e que até se
saber nenhum conselho sobre apostar abaixo de 100% podia ser honesto. O dono
respondeu: **perde-se**. A runa do centro desce um nível *e* o combustível é
consumido na mesma — o que torna a aposta cara e não apenas arriscada, e é a
diferença entre as duas palavras que o conselho precisava.

Daí a regra que a tela e o guia agora dão: **abaixo do nível 7 a aposta
defende-se, de 7 para cima não.** Um nível 8 que desce para 7 custa 25.920
runas nível 1 para refazer, mais o combustível gasto a falhar.

**O que continua recusado é calcular o risco**, e a distinção importa: saber o
custo de falhar não é saber a probabilidade de falhar. As percentagens de
combustível abaixo do nível do centro continuam por guardar — diferem por
centro e não têm padrão — por isso a tela diz o que se perde e não finge saber
as chances.

**The result is one line per level, and the remainder cascades.** A line is
the whole debt written in one currency — they are alternatives, not a list to
add up — and what will not divide is paid in the biggest coin below that fits:
`4 nível 8 + 3 nível 7`, never `4 nível 8 + 15.552 nível 1`. Both are the same
number; only one is an errand.

With an awkward stock a line can run to eight terms — 100 level ones towards a
level 10 gives `4 nv9 + 4 nv8 + 4 nv7 + 5 nv6 + 3 nv5 + 2 nv4 + 2 nv2 + 2 nv1`
— and that was **kept on the owner's call**, against rounding it off: it is
rare, and when it happens the answer is exact. A screen that rounds to look
tidy teaches people not to trust its numbers.

It is exact, and checked: that bag really does fuse up to a level 10 with
nothing stranded. `calculo_test` demands every line add back to the same debt,
because a cascade that lost a rune would be invisible on screen.

The `ou` between lines went when the lines went from three to nine — with
three it carried the meaning, with nine it would be all anyone saw. One line
above says it instead.

**The page answers the same drawer from both ends.** The panel above asks
*what do I still need*; the one below asks *what can I already make*, which is
the question somebody has when they open the bag before choosing a target at
all. Both read the same fields and share the same cascade.

**It counts them, and counting is the correction.** The first version answered
"one level 4" with another whole level 4 sitting in the leftover — true, and
told in the most awkward way available. The drawer makes **two**, and that is
what somebody wants to hear.

A drawer that cannot climb says so: two level ones are two level ones, because
a level 2 wants three. Printing "you can forge 2 runas nível 1" would dress up
what is already in the bag as an achievement.

**Uma runa se funde com runas do próprio nível ou abaixo, e ignorar isso fez a
tela mentir.** Reportado pelo dono em 30/09/2026: escolha o nível 9, marque
runas 8, depois baixe o alvo para 5 — e a página anunciava que a runa já era
possível. `calcular` somava **todo** o estoque sem olhar o nível, então três
runas 8 valiam 43.200 em nível 1 contra as 206 que o alvo 5 custa, a conta dava
negativo e era achatada para zero.

**O pior era a invisibilidade**, e é ela que transforma um erro de conta em
mentira: as caixas de estoque paravam um abaixo do alvo, então as runas que
produziam a resposta **não tinham controle nenhum na tela**. O relato do dono
foi exatamente isso — *"ele diz que já podemos fazer, mas eu não vejo a
quantidade que nós marcamos"*.

As caixas acima do alvo ficam agora, esmaecidas, guardando o que foi digitado
— subir o alvo de novo não pode custar o inventário outra vez — e uma linha diz
por que estão fora. `acimaDoAlvo` existe só para a tela poder dizer isso em voz
alta em vez de ignorar calado.

**Um teste afirmava o contrário e foi trocado, o que é decisão de produto e não
conserto.** `more than enough is still enough` cravava que ter uma runa 5
resolvia querer uma 4. A metade certa dele — nunca imprimir recado negativo —
virou teste próprio; a outra metade era a mentira. O painel *a maior que dá
para forjar* continua usando o estoque inteiro, e deve: ali a pergunta é o que
dá para fazer **subindo**, e aí uma runa alta vale.

**The sub-level percentages are not stored.** They differ per centre with no
pattern — centre 3 and centre 6 both give 20% at the top and then 10% and 8%
respectively — and the cheapest path never needs them, because same-level fuel
alone reproduces the game's own cost lists exactly.

## O organizador de instâncias

A primeira ferramenta deste site que **escreve em vez de ler**. Tudo o resto
parte de uma recolha e responde sobre o jogo; esta não sabe nada — a lista é
de quem está a ler, escrita à mão, e o site nunca a viu nem a pode verificar.
Pedido do dono a 11/11/2026: quem tem seis personagens não sabe em qual é que
ainda há chave.

Uma linha por personagem, quatro números cada — as três **Relíquias
Maravilha** (Artefato `54687`, Arma `50410`, Armadura `70020`) e a **Chave da
Sorte** `56274` — e a soma de todos em baixo, que é a única resposta que
nenhuma linha sozinha dá.

**Não lê o índice do mercado, de propósito.** Seriam 3 MB para saber quatro
ids que não mudam, e tornaria um planeador pessoal refém de uma recolha — que,
no dia em que isto nasceu, estava parada atrás do login deles. Os ids foram
lidos do índice uma vez e estão cravados, como `countedItemIcons` já faz.

**`ocupacaoDaClasse` existe pela mesma razão e não duplica `occupationOf`.**
Aquele mapa diz *que classes apareceram neste índice*, portanto encolhe com o
mercado; este diz *como se chama o ícone do Bardo*, que é verdade com ou sem
mercado. Medido sobre os 2.977 personagens de 11/11: as dezassete casam com
exactamente uma ocupação cada, zero ambiguidades, e `ocupacoes_test` repete a
conferência contra o índice que estiver em `web/` — uma ocupação errada
desenha o ícone de outra classe sem falhar nem avisar, que é a forma que já
custou a arte do Ceifador nas Sagas.

**Ordenar é uma vista e nunca uma mudança na lista.** `PlanoDeInstancias.emOrdem`
ordena; `personagens` guarda a ordem em que o dono os escreveu, e é essa que é
gravada e que viaja no link. Tocar num cabeçalho e recarregar a página não
pode deixar alguém com a lista baralhada para sempre. **Só decrescente**: um
segundo toque volta à ordem de entrada em vez de inverter, porque *quem tem
menos chaves* lê-se no fim da mesma lista. E **empate fica na ordem de
entrada** — dez personagens com zero chaves não podem saltar de sítio.

**A lista vive no `localStorage` e o link é a única rede.** Não há conta, não
há servidor nosso e não guardamos dados de ninguém; o preço é que é por
aparelho. `_OndeFica` diz isso **na tela**, ao lado do botão que resolve —
quem não sabe que é por aparelho descobre-o a perder tudo, e uma ferramenta
sem conta que parece ter conta é uma promessa que o site não fez.

**Um link ganha sempre ao que está gravado.** Quem abre um link está a dizer
*quero esta lista*; respeitar a do aparelho faria o link não funcionar
precisamente na máquina nova, que é o único sítio onde ele serve para alguma
coisa.

**O link leva os grupos primeiro e cada personagem diz a que grupo pertence
pelo índice.** `g=Principal&g=Mula&p=0~Bardo~3~1~2~14~duhit&p=1~Mago~…` — e
aqui um índice de grupo **é** seguro, ao contrário da classe: ele resolve-se
*dentro do próprio link*, contra a lista de `g` que viaja ao lado, não contra
uma recolha que mudou noutro dia. `queryParametersAll` preserva a ordem dentro
de cada chave, portanto a lista de `g` chega ordenada. O nome do personagem vai
no fim — tudo antes dele tem aridade fixa (índice, classe, quatro números),
portanto o que sobra depois da sexta separação *é* o nome, com tis dentro; o
nome do grupo tem o seu próprio parâmetro e nunca precisa de ser separado de
nada. A classe continua a viajar **pelo nome e nunca por índice**, pela razão
oposta à do grupo: ela resolve-se contra o jogo, que é externo ao link.

**Guardado como JSON e não como o link**, apesar de os dois saberem escrever a
mesma coisa: o link é para um humano ver e colar, portanto tem tecto (cem) e
abrevia; o ficheiro não tem tecto e pode ganhar campos sem ter de caber num
endereço. E as contagens são gravadas **pelo nome do valor do enum** — um enum
reordenado trocaria as chaves pelas relíquias de toda a gente, em silêncio, no
ficheiro que já estava gravado.

**Vazio é zero, e aqui isso é o contrário da regra do card.** No mercado uma
ausência significa *não foi lido* e por isso não desenha linha nenhuma; aqui
quem escreve é o dono da conta, e um campo apagado quer dizer que ele tem
zero. Não há terceira hipótese.

**Os campos personalizados são colunas no largo, fichas no estreito — e a
primeira versão invertia isto.** Eu fiz fichas por baixo do nome para não
alargar a tabela; o dono corrigiu a 13/11/2026: *os campos deveriam ser uma
nova coluna*, com um checkbox por personagem, como a da Chave. É o modelo de
planilha que ele tem na cabeça. No largo, a marcação e a escolha viram colunas
à direita da Chave e a tabela **rola na horizontal** quando são muitas (um
`Expanded` não cabe num scroll horizontal, portanto a identidade — pega, ícone,
nome — passa a uma caixa de largura fixa, `_larguraNome`). O subtotal e o total
de uma coluna de marcação contam *quantos marcaram*. A nota continua numa
linha por baixo do nome, porque texto é comprido demais para uma coluna. No
estreito não há colunas: tudo volta a fichas no cartão, porque quatro checkbox
em coluna não cabem a 390 px.

**O nome do campo viaja no link uma vez só** — `cf=id~sigla~nome` — e os
valores usam a id curta, portanto acrescentar campos não incha o link como o
dono receava; o que precisa de ser curto é o cabeçalho da coluna, e o
formulário de criar campo pede *nome curto* por isso. Pedido do dono a 12/11/2026: um botão para
fazer campos, de três tipos — marcação (sim/não), escolha (uma opção entre as
que ele define) e nota (texto livre) — e **vários de cada**. A tabela de
números já é larga; cada campo como coluna estouraria a largura ao segundo ou
terceiro. Vivem como **fichas numa linha por baixo do nome** (`Wrap`, que
quebra), iguais no largo e no cartão: a marcação e a escolha são fichas, a
nota é uma linha própria porque texto é comprido. É o que escala para muitos
campos sem partir nada.

**Os campos são globais ao plano e o valor é por personagem.** Criar *TW?*
uma vez põe-no em todos, para a marcação ser comparável (`marcados(id)` conta
quantos ligaram). A identidade de um campo é a `id` gerada e nunca o nome —
`CampoPersonalizado` — para o valor sobreviver à renomeação, a mesma razão
pela qual um atributo do mercado viaja pela id. Apagar um campo limpa o valor
dele em todos os personagens, senão ficariam órfãos a pesar no link.

**Ausente é não preenchido, e um valor vazio apaga a chave.** `comExtra(id,
'')` remove a entrada em vez de guardar `''`: uma nota apagada tem de voltar a
*não preenchida*, não a uma string vazia que ainda contaria. O diálogo da nota
usa um espaço como sentinela de *limpar*, distinto de `null` que é *cancelar*.

**Tudo isto viaja no link, e é o que o dono pediu: o amigo abre e vê.** Três
famílias de parâmetro, cada uma com a regra do *último é o resto* para o til
não a partir: `cf=id~sigla~nome` define o campo (nome é o resto), `co=id~opção`
dá uma opção (opção é o resto), `x=índiceGlobal~id~valor` dá o valor de um
campo num personagem (valor é o resto, com tis e tudo). O índice global é a
posição do personagem na ordem dos `p`, a mesma de um lado e do outro. Um
valor cujo campo não existe, ou cujo índice caiu num link cortado, é deitado
fora. No ficheiro os campos vivem num objecto `{campos: [...]}` no fim da
lista do topo, e o `extras` de cada personagem só se escreve quando há —
ausente nunca é afirmado.

**Finalizar uma dungeon é três botões por grupo, um por entrada.** Pedido do
dono a 13/11/2026: cada dungeon gasta uma relíquia de um tipo e dá 6 chaves,
portanto a barra tem um botão por entrada — Artefato, Arma, Armadura. Carregar
num deles, para todo o grupo: quem tem aquela entrada gasta uma (−1) e ganha
+6 chaves; quem está a zero dela não pode fazer a dungeon e fica de fora. O
botão conta quantos podem (`podemDungeon`) e apaga-se quando ninguém pode — a
mesma regra da coleta diária, um botão que não faz nada ensina a desconfiar
dos que fazem. `comDungeon` no personagem é idempotente só no sentido de
recusar quem não tem a entrada; não há marca de dia, porque uma dungeon pode
fazer-se várias vezes. Desfazer guarda o plano inteiro de antes, como a
coleta do grupo.

**A coleta diária é um botão por personagem e uma barra por grupo.** Pedido
do dono a 12/11/2026: um botão *pegar as 3 entradas diárias* que soma +1 em
cada Relíquia Maravilha — Artefato, Arma, Armadura — e **não toca na chave**
(a diária dá entradas, não chaves). Há um por personagem *e* uma barra que
pega por todo o grupo, porque, nas palavras dele, *de repente eu posso pegar
em um e não no outro*.

**A marca de *já pegou hoje* é uma data e nunca um booleano.** `coletadoEm`
guarda o dia da última coleta, e `pegouEm(hoje)` compara-o com o dia de hoje.
Um booleano *já pegou* nunca se apagaria sozinho — amanhã continuaria a dizê-lo
— e a data vira *pode pegar* à meia-noite do Brasil sem ninguém lhe tocar, a
mesma razão pela qual o selo *novo* dos guias carrega uma data.

**O dia é o do Brasil e nunca o relógio local**, pela razão do contador de
visitas: o reset diário do jogo é na hora do servidor, e um jogador na Europa
que lesse o seu próprio dia veria *pode pegar* horas antes do jogo abrir. Três
horas atrás de UTC, como `VisitRepository._today`.

**A coleta é idempotente no dia, e é isso que faz a barra do grupo funcionar.**
`comColetaDiaria` devolve o próprio personagem sem somar se ele já pegou hoje
— portanto o botão do grupo passa por quem já pegou sem o somar outra vez, e a
barra conta só quantos faltam (`faltamHoje`) para prometer o que vai mesmo
fazer. Quando `todosPegaramHoje`, a barra vira um recado verde em vez de um
botão: um botão que não faz nada ensina a desconfiar dos que fazem. Um grupo
vazio devolve `false` ali, para não dizer *todos pegaram* sobre ninguém.

**Desfazer guarda o plano inteiro de antes**, porque a coleta do grupo mexe em
vários de uma vez e desfaz-se pelo todo — `restaurar(antes)`. Um clique errado
soma +3 a quem não devia, a mesma rede do tirar.

**A data viaja no link e no ficheiro.** O link ganhou um campo fixo antes do
nome (`g~classe~a~r~m~k~data~nome`) — tem forma sem tis, portanto não estraga
a regra de o nome ser o resto; vazio quando nunca se pegou. O ficheiro só
escreve `coletadoEm` quando há, para não encher de nulos. Ambos recusam uma
data que não case com `AAAA-MM-DD`.

**Os personagens arrumam-se em grupos de nome livre, e arrastam-se entre
eles.** Pedido do dono a 11/11/2026: *grupo é um container* — ele cria «Conta
principal» e «Mulas» e troca personagens de um para outro quando quer. O
modelo passou a ter dois níveis — `GrupoDeInstancias` dentro de
`PlanoDeInstancias` — com **subtotal por grupo e um total geral** no fim; o
total é a única resposta a *quantas chaves tenho ao todo*, e o subtotal a
*quantas tem esta conta*.

**Há sempre pelo menos um grupo.** Um plano sem grupo não teria onde pôr o
primeiro personagem, e uma tela que pede *crie um grupo antes de criar um
personagem* faz o visitante trabalhar para a ferramenta. O primeiro nasce com
a lista (`nomeInicial`), e tirar o último devolve um inicial em vez de zero —
`semOGrupo` nunca deixa a lista sem casa.

**Só a pega arrasta, e isso resolve três coisas.** Um toque longo sobre o
nome era seleção de texto — o campo ganhava o gesto —, portanto o arrasto
nascia no sítio errado; com rato, o toque longo não se adivinha e o dono abriu
a tela e não viu como mudar alguém de grupo; e a linha inteira arrastável
tornava qualquer deslize um começo de arrasto. A pega dedicada (`_PegaArrasto`)
é um `Draggable` **imediato** — não um `LongPressDraggable` — porque é um alvo
pequeno e à esquerda: agarrá-la não rouba o deslize vertical da página como um
arrasto imediato sobre a linha toda roubaria, e com rato começa logo, com o
cursor de agarrar e a dica *arraste para mudar de grupo*. O grupo inteiro é o
`DragTarget` — larga-se na gaveta, não numa linha de 44 px — e
`movendoPersonagem` tira antes de calcular o destino, senão mover dentro do
mesmo grupo erraria por um.

**Na tabela do largo as colunas de número levam recuo interno.** São caixas de
largura fixa encostadas umas às outras, portanto sem um vão o `+` de uma
coluna encostava ao `−` da seguinte e os dois liam-se como um controlo só — o
dono apontou-o duas vezes, no estreito e no largo. O recuo vive dentro do
`_Campo`, não entre as colunas, para o cabeçalho e as somas continuarem
alinhados; e a coluna subiu para 106 px para o campo ainda caber um número de
três dígitos depois de pagar o recuo.

**Cada número ganhou `−` e `+`, e o campo fica.** Tocar é *usei uma chave* /
*ganhei uma entrada*; escrever direto é para saltos grandes. O `−` desliga no
zero — um botão que não faz nada ensina a desconfiar dos que fazem.

**No telemóvel o personagem vira cartão, e isso reverte a regra das colunas.**
A primeira versão insistiu numa linha única também no estreito — a mesma
decisão das oito colunas dos Títulos — e os quatro `− [n] +` ao lado do nome e
do ícone ficaram bicos de agulha. O dono apontou-o: *no celular ficou ruim*.
No estreito cada personagem é agora um cartão — pega, ícone de classe e nome
em cima; os quatro botões numa fila por baixo, cada um com o ícone do item
ao lado. **O ícone do item é o que substitui o cabeçalho de colunas**, que o
estreito deixou de ter: sem ele, cada célula teria de confiar numa legenda
longe. A ordenação, que no largo é um toque no cabeçalho, mora numa fila de
chips — e é lá que os nomes `Artefato`/`Chave` passaram a viver, porque nos
cartões os ícones já estão gastos a identificar as células. O subtotal e o
total geral levam o ícone do item ao lado de cada número, pela mesma razão.
A diferença entre isto e os Títulos é que ali as oito colunas são a *imagem*
que se compara com a janela do jogo; aqui a comparação é dentro da própria
tabela, e um cartão por pessoa não a perde — os quatro números ficam na mesma
posição em todos.

**E dentro do cartão a chave desceu para uma linha só dela**, a pedido do dono
— quatro steppers numa fila a 390 px ainda saíam estreitos. As três entradas
(Relíquia Maravilha) ficam numa fila e a `Chave da Sorte` numa caixa por
baixo, com o nome por extenso. Não é só espaço: uma entrada abre a instância e
a chave abre o baú lá dentro — são coisas diferentes, a chave é a que se conta
mais, e separá-la dá-lhe os botões maiores que ela merece. `EntradaDeInstancia.entradas`
é a lista das três sem a chave, para o cartão não a repetir à mão.

**Os campos não levam o chão que o tema dá a todo o `TextField`.** Ali ele diz
*aqui escreve-se*; numa tabela de quarenta campos são quarenta caixas claras a
desenhar uma grelha por cima da grelha. Só se viu renderizando.

**`BrowserMemory` mudou-se para `core/memoria/`** quando ganhou o terceiro
consumidor. Estava em `features/home/data/` desde que só contava visitas, e o
nome já tinha deixado de ser verdade antes do sítio.

## A moldura do card diz o patamar da arma

Uma grade de quarenta cards é **varrida antes de ser lida**, e até 29/09/2026
todos pesavam igual: um personagem de 25.000 TCC com arma UP5 parecia um de
40, porque o que os separava eram 13 px de texto cinza. A moldura agora carrega
isso, na paleta de raridade do próprio jogo — `PWColors.gradeColors`, que o
jogador já lê nos itens.

**A escada é do mercado e não inventada, e medi-la mostrou a forma dela.**
Sobre 1519 anúncios, `Nível de Ataque` numa arma cai em exatamente quatro
números — 30 (212 personagens), 40 (363), 70 (674) e 80 (13). É a escada do
jogo aparecendo. `Nível de Defesa` tem outro formato: ruído de 1 a 30, **nada
entre 31 e 79**, e 80 em oito pessoas.

Daí as duas correções de 29/09, as duas na mão do dono:

**O 30 não desenhava nada** — e isto foi revertido a 09/11/2026, ver
*A escada remedida* abaixo. O argumento de então: era o pior lugar para gastar
uma cor, 212 personagens no patamar mais barato que o jogo imprime, e o fundo
do mercado não precisa de um selo dizendo que é o fundo. O que o derrubou não
foi o argumento ter envelhecido mal — foi o fundo ter deixado de ser um canto.

**A UP5 defensiva tem cor própria, `PWColors.defenceTier`.** Não é um degrau:
é o mesmo topo comprado na outra moeda, e quem caça arma defensiva não está
procurando uma ofensiva mais barata. Pintá-la de vermelho junto com as de
ataque dizia que eram a mesma compra — e o mercado diz que não são, já que os
dois conjuntos são **disjuntos**.

**Verde e não o azul que se pediu, e a medição é a razão.** Composto no 55% da
borda sobre `surface`, o azul `#56A8F5` fica a **27,9 ΔE** do roxo de 40-69 —
a menor distância de toda a escada, menor que o par vermelho/âmbar que já está
nela, e contra um roxo que ocupa 24% da grade. O verde `#6FCF97` tem 41,8 no
pior caso. É a mesma armadilha que pegou a primeira versão da escada, e desta
vez foi medida antes de renderizar em vez de depois.

A defesa é perguntada **primeiro**, para que as oito nunca caiam na escada de
ataque. São disjuntas hoje; uma ordem que só funciona enquanto isso valer é
uma ordem esperando para quebrar.

E a moldura ganhou o teste que nunca teve. `weapon_tier_test` crava os
degraus, o degrau defensivo, o ruído de defesa até 30, que só a arma fala pela
moldura, e uma coleta que nunca viu o atributo. Oito pessoas em 1519 é um caso
que ninguém encontra rolando a página.

**Os degraus são espalhados pela paleta, não tomados em ordem.** A primeira
versão usou os graus 5 e 4 — laranja e âmbar, vizinhos — e na grade **o UP5 e
o 70 saíram da mesma cor**, justamente a distinção que mais importa aqui. Só
apareceu renderizando. O vermelho encabeça a escada do jogo e ficou com o topo.

### A escada remedida, a 09/11/2026: o âmbar saiu e o fundo ganhou azul

**A escada mudou de forma debaixo de nós.** Sobre os 2.486 anúncios de 23/10,
contra os 1519 de Setembro:

| o que a arma dá | quantos | fatia |
|---|---|---|
| 70 a 79 | 1107 | **44,5%** |
| 40 a 69 | 511 | 20,6% |
| nível de ataque nenhum | 409 | 16,5% |
| 30 | 337 | 13,6% |
| 80 de ataque | 52 | 2,1% |
| 80 de defesa | 40 | 1,6% |

**O 70 é hoje o card mais vulgar da grelha, e perdeu o âmbar por isso.** Dar a
cor mais quente da paleta à coisa mais comum que ali existe é dizer *raro*
sobre o normal, e o dono tinha previsto a mudança: *«cada vez mais, as armas
do 70 serao mais normais»*. Ficou com o roxo que era do 40-69.

**E o âmbar tinha um defeito que só se vê medindo: era a cor do dinheiro.**
`PWColors.accent` é `#FFB454` e `gradeColors` grau 4 é `#FFB454` — **o mesmo
byte**. A moldura de 44,5% da grelha era a mesma cor do preço que ela tinha ao
lado, e isso esteve no ar seis semanas sem ninguém dar por ele, porque nada
compara duas constantes que nunca aparecem na mesma linha.

**O fundo da escada passou a pintar de azul, e os três degraus de baixo
fundiram-se num.** O 30, o 40-69 e a arma que não publica nível nenhum são
agora `PatamarDaArma.baixo`. Isto reverte a decisão de 29/09 e reverte-a
porque o fundo deixou de ser um canto: juntos são **51,8%** da grelha.

**Os 412 sem nível entram no azul por decisão do dono, contra a
recomendação.** Eu propus deixá-los sem cor: a `★★★Geada Tardia` é rank 4 e
não dá nível de ataque, portanto o azul ali afirma *fundo da escada* sobre uma
coisa que ninguém mediu — a regra pela qual um conduíte sem atributo não
desenha zero. O argumento dele ganha e vale guardar: **numa grelha em que
alguma cor é a norma, a ausência de cor lê-se como card partido e não como
reserva.**

**`null` e `baixo` continuam a ser coisas diferentes**, e é isso que salva a
honestidade do resto. `baixo` quer dizer *lemos a arma e ela não chega aos
70*; `null` quer dizer *não há arma, ou esta coleta nem conhece o atributo* —
que é o 1.2.6 inteiro, cujo índice não publica `Nível de Ataque`. Juntá-los
poria borda azul em 1.426 personagens a afirmar um degrau que aquele mercado
nunca mediu.

**Só `baixo` não tinge o fundo.** Um degrau que metade do mercado ocupa não
pode falar tão alto como os 3,7% que são 80: a borda diz *isto foi lido e é o
fundo*, e o fundo liso diz *não há mais nada a acrescentar*. É por isso que o
patamar passou a ser um tipo com dois campos em vez de uma cor solta — e
`Destaque` guarda o degrau, nunca a cor, porque um segundo campo `pinta` ao
lado de `cor` seria o mesmo facto escrito duas vezes.

**O azul é o par mais apertado da paleta, e isso entrou de olhos abertos.** A
medição de 29/09 continua verdadeira: composto a 55% sobre `surface`, o azul
`#56A8F5` fica a **27,9 ΔE** do roxo, a menor distância de toda a escada — e
agora esses dois cobrem 96% da grelha. O que o desmede é a renderização: são
matizes diferentes e num filete de 2 px separam-se bem. **Foi desenhado antes
de ser escolhido**, que é a correção da armadilha que pegou a primeira versão
da escada — e é também a lição ao contrário, de que um ΔE pequeno entre
matizes distintos subestima o que o olho faz num traço fino.

O degradê entra a 10% pelo canto superior esquerdo e morre antes do texto: o
bastante para a grade se organizar de relance, não o bastante para brigar com
os números.

### A UP5 são dois chips, e o chip único foi um comentário mentindo

A moldura acima lê ataque **ou** defesa e está certa: `_weaponTier()` toma o
maior dos dois. No mesmo commit, o chip `Arma UP5` trazia o comentário
*"Ataque **ou** defesa: a UP5 vem nas duas caras"* sobre a linha
`weaponQuery(index, 'Nível de Ataque', 80)` — **e não existe ou nenhum aqui**:
`SearchQuery.criteria` é um e, e nada no commit acrescentou outra coisa. O chip
respondia metade da pergunta, e o chip `Defesa de 80 na arma`, que era a única
porta para a outra metade, saiu no mesmo commit.

Medido em 29/09/2026 sobre 1519 anúncios: **13 pela arma de ataque, 8 pela de
defesa, interseção zero.** Sendo disjuntos, um chip só nunca foi uma fusão —
era uma perda de oito pessoas. São `Atq lvl UP5` e `Def lvl UP5` agora, e não
são a mesma compra: quem procura arma defensiva tem uma build em mente.

**Duas lições, e a segunda é a cara.** Um comentário que descreve a intenção em
vez do código envelhece para mentira no dia em que os dois divergem, e aqui
divergiram no minuto zero — o comentário foi escrito com a frase certa sobre a
linha errada. E `presets_test` roda sobre `web/market_index.json`, o mercado
real, mas `preset_chips_test` roda sobre um índice sintético **onde ninguém
tem arma defensiva**: o caso que falha não era exercido. É a mesma forma do
lote da Twitch, onde a reprodução com todos os canais offline respondeu 200.

### A home trocou o pulso por um Cartaz e uma Vitrine, em 30/09/2026

Por um mês o pulso da home foi `market_pulse.dart`: construía cada figura à
mão — procurava `Nível de Ataque` e montava o próprio `SearchQuery` —
enquanto os chips eram montados em `presets.dart`. As duas telas divergiram
na primeira vez que os chips mudaram: o conjunto ganhou *5 essências* e *Seis
cartas S* e perdeu um patamar, e a primeira dobra não seguiu nada disso,
porque nada as ligava. A correção de então foi fazer `figuresFor(index)`
percorrer `presetsFor` — um chip, uma figura, a mesma pergunta feita uma vez
só — e essa lição sobrevive ao arquivo ter saído: **duas telas que respondem
à mesma pergunta têm que ler da mesma fonte, ou divergem na primeira mudança
que uma das duas não enxergar.**

O arquivo inteiro saiu no branch `cara-nova-paleta`, junto com `figuresFor`,
`figureLabels` e `MarketFigure` — zero referências a qualquer um deles
sobrevive em `lib/` ou `test/`. Não foi corrigido de novo: foi substituído
por duas peças que respondem à pergunta de um jeito diferente.

**O Cartaz** (`ui/widgets/cartaz.dart`) é o herói da página agora: a arte de
uma classe, cheia, com a frase escrita no espaço vazio que ela deixa — não
uma imagem ao lado do conteúdo, o chão em que o conteúdo se apoia. A classe
muda a cada coleta, nunca a cada build: `classeDoCartaz`
(`domain/arte_da_classe.dart`) deriva do `collectedAt` da coleta, nunca de
`Random()` nem do relógio — a mesma coleta tem que desenhar a mesma página, ou
um rebuild lê como caça-níqueis em vez de site. `classesComArte` lista as
dezessete classes que têm arte; `arteVerticalDaClasse` e `acentoDaClasse`
(violeta ou magenta, nunca `PWColors.accent` — essa é a cor do dinheiro) vivem
no mesmo arquivo. Havia uma irmã quadrada, `arteDaClasse`, para o card de meia
largura que a Vitrine usava — apagada em 01/10/2026 junto com
`assets/images/classes/` quando o Cartaz passou a ser a única chamadora e a
irmã ficou viva só pelo próprio teste. O Cartaz e a Vitrine foram medidos e testados a 1200 px, perto do
degrau `large` (1280) da página; entre 680 e 1279 os dois recebem `wide:
large` em vez do `wide: wide` que todo o resto da página usa, porque a
tipografia "wide" de ambos não cabe nessa faixa — a 780 px o título do Cartaz
estourava a própria caixa em 36 px.

**A Vitrine** (`domain/vitrine.dart`, `ui/widgets/vitrine_view.dart`, ambos
apagados em 01/10/2026) foi o argumento antigo do pulso, refeito com pessoas
reais em vez de uma frase: o mais barato e o mais caro do mesmo patamar de
arma e — quando o mercado tinha alguém — o mais raro no patamar defensivo.
`vitrineDe` partia de `strongWeaponQuery`, mas não confiava no mínimo dessa
query: agrupava os portadores pelo nível de ataque exato que cada um
carregava (lido por `bestMatchFor`, o mesmo laço que o card de resultados usa
para dizer qual peça respondeu a um critério) e escolhia o par dentro do
grupo mais numeroso — porque `strongWeaponQuery` pede *pelo menos* 70, e o
mercado tem um patamar 80 acima dele. Sem essa restrição,
`carriers.first`/`.last` da query inteira podiam cair em patamares
diferentes, e caíram: medido no índice real em 30/09/2026, o par era SK_Alya
(Arcano, +70, 45 TCC) contra KING-Von (Mercenário, +80, 20000 TCC) — duas
armas diferentes, duas classes diferentes, impressas sob "a mesma arma" com a
sub-linha ainda dizendo nível de ataque 70. Era a mesma forma do UP5 duas
seções acima: um mínimo tratado como se fosse um valor exato, pela terceira
vez neste arquivo. A revisão do branch pegou isso porque os dois testes de
`Vitrine`, sintéticos, tinham todo mundo em exatamente um patamar — o caso
que falha nunca era exercido; o guard foi `vitrine_real_market_test.dart`,
sobre `web/market_index.json`, confirmado vermelho contra o código anterior
antes do conserto. O título era **"O mesmo patamar"**, sem dígito — Marcellus
desenha algarismos romanos, e mesmo dentro de um patamar exato eram dezessete
armas diferentes, uma por classe, então "a mesma arma" nunca tinha sido
literalmente verdade. Durou dois dias: ela argumentava uma coisa só, e o
dono pediu seis portas de entrada em vez de um argumento — ver *A Vitrine
virou seis Destaques* abaixo.

**O menu de ferramentas e o cabeçalho pararam de duplicar a navegação.**
`Cabecalho` e os cards de ferramenta tinham cada um sua própria cópia de
"abrir esta rota, interna ou externa" — `_abrir` e `_openTool`, byte a byte
iguais. As duas foram substituídas por `abrirTool`
(`ui/widgets/tool_navigation.dart`), que carrega a mesma regra de sempre:
`MaterialApp` é dono da rota, nunca um `Navigator` por baixo dele.

### A Vitrine virou seis Destaques, e a barra ganhou pílulas com gaveta, em 01/10/2026

Depois de quatro rodadas de maquete com o dono, a Vitrine saiu: ela
argumentava uma coisa — "o mesmo patamar, sessenta vezes o preço" — e o que
se queria era seis portas de entrada diferentes para o mercado, cada uma uma
pergunta já respondida por alguém real. `domain/destaques.dart` escolhe seis
personagens, um por categoria, nesta ordem fixa: o mais barato, a arma de 70
mais barata, o Atq lvl UP5 mais barato, o Def lvl UP5 mais barato, o mais
caro e quem mais carrega `Chave da Sorte`. A ordem é fixa porque decide quem
cede numa colisão, e a colisão é real.

**Nenhum card pode repetir a classe de outro, e isso é decisão do dono e não
só estilo.** A arte é o card aqui — cada carta é a arte vertical da classe
sangrando por trás do texto — então duas cartas de uma classe seriam duas
fotos idênticas lado a lado, a mesma armadilha dos ovos de mascote que já
compartilham um sprite. Medido em 30/09/2026: o Arcano era ao mesmo tempo o
portador mais barato de arma de 70 **e** o portador mais barato da UP5
defensiva, então a colisão não é hipotética. Quando o verdadeiro vencedor de
uma categoria já está na tela, a carta cai para o próximo de uma classe
ainda não usada, **e o rótulo amolece** — "o mais barato" vira "dos mais
baratos" — porque deixou de ser o mais barato, e uma carta que ainda
afirmasse isso estaria mentindo com um número de verdade ao lado. Uma
categoria sem classe sobrando é descartada, nunca repetida. Isso rodou contra
o mercado real e amoleceu de verdade: o verdadeiro portador mais barato de
Def lvl UP5 já tinha sido gasto pela arma de 70, e o card 4 leu "Um dos mais
baratos com Def lvl UP5" na primeira coleta testada, não só num índice
sintético.

A moldura de cada carta é exatamente `weaponTierColor(index, personagem)` —
a mesma função que já pinta a grade de resultados, chamada e nunca restatada
numa segunda paleta. A primeira versão do plano pintava a arma de 70 com
`gradeColors[3]`, que é a cor de um **40**; o card teria ensinado a cor errada
à tela em que ele manda clicar. A correção foi apagar a coluna de cor
própria e sempre ler da função — consequência aceita de propósito: um
personagem sem patamar não desenha moldura, e duas cartas podem legitimamente
compartilhar cor, porque a moldura fala do que a pessoa veste, não da
categoria que a trouxe à tela.

`ui/widgets/destaques_view.dart` desenha as seis numa grade 2:3, a arte
preenchendo o card inteiro (`arteVerticalDaClasse`, a pasta
`assets/images/classes-verticais/`, 480×720 — a arte quadrada só mostra o
busto, e uma carta alta cheia dela mostrava um rosto sem corpo). A coluna vem
de `LayoutBuilder`, não do `wide` da página: seis colunas acima de 760 px de
grade disponível, três entre 440 e 760, duas abaixo disso — nunca uma, porque
duas cartas 2:3 a 390 px ainda mostram o corpo e uma coluna só seria seis
telas de rolagem. `wide` só decide o espaçamento entre cartas (14 px / 10 px),
o mesmo papel que a flag já tem em todo o resto da página. Testado dentro da
página montada e não só isolado: a faixa de tablet (680–1279 px) prende o
conteúdo a 780 px de largura pelo mesmo teto que o Cartaz usa, então a grade
nunca vê mais que ~700 px ali e fica nas três colunas o tempo todo — o salto
para seis só acontece exatamente em 1280 px, junto com o degrau `large` do
resto da página.

**A barra de Ferramentas, Guias e Novidades ganhou pílulas, e cada uma abre
gaveta ao toque.** `Cabecalho` usava `PopupMenuButton` com um rótulo de
texto só; a pílula (`_Pill`) é a mesma mecânica com moldura e chão próprios,
e carrega **quantos itens prontos há dentro** — contando só `tool.isReady`,
porque uma ferramenta não publicada entrando na conta faria o rótulo prometer
três e a gaveta entregar duas. O toque, nunca só o rato, já era como o
`PopupMenuButton` sempre funcionou; o que faltava era parecer uma pílula em
vez de texto cinza num canto, e fechar ao tocar fora ou com `Esc` vem de
graça do `PopupRoute` que `showMenu` já usa por baixo — não foi escrito à
mão.

**Cada item da gaveta ganhou uma descrição, e ela já existia.** `Tool.tagline`
é o único texto que descreve a ferramenta — *Títulos* sozinho não diz nada a
quem nunca usou, e a gaveta lê o campo em vez de inventar um segundo texto
para divergir do primeiro. (O card de ferramentas que também mostrava essa
frase saiu da home em 01/10/2026; `GavetaItem` é quem a lê hoje.) E a gaveta
passou a listar também o
que **não** está pronto, esmaecido e dizendo *em breve* — antes ela filtrava
por `isReady` e simplesmente omitia, o que é o próprio defeito que o menu de
ferramentas na página já evita: uma entrada "em breve" ausente é uma promessa
que desapareceu, não uma promessa cumprida. Como a lista real de `tools` não
carrega hoje nenhuma ferramenta não pronta, essa linha é provada por um
widget isolado — `GavetaItem`, público de propósito, para um teste poder
montar um `Tool` sem rota e checar o esmaecido sem inventar um quinto item no
domínio só para um teste ver.

*Novidades* ficou de fora da gaveta — não tem nada para listar, só um painel
mais abaixo nesta mesma página — e virou um link direto que rola a página até
lá (`Scrollable.ensureVisible`), em vez de um menu que abriria para mostrar
uma entrada só.

## A arte das classes: uma cena pintada e um recorte

São **duas ilustrações por classe e não duas cópias da mesma**, e confundi-las
é como alguém as "arruma" apagando uma:

| pasta | o que é | quem a desenha |
|---|---|---|
| `classes-verticais/960/` | a cena pintada, 960×1440 | o `PalcoDeClasse` — o Cartaz e o herói da raiz |
| `classes-recorte/` | a arte do marketplace deles, já sem fundo, 560×~540 | os seis Destaques |

**As verticais não dão recorte, e isso foi medido a 09/11/2026.** Não têm
canal alfa e não têm fundo chapado: os quatro cantos de cada uma discordam
entre si até **209 de 255**. Só o Bárbaro e o Paladino têm fundo liso. E há
pior do que técnica — **em quinze das dezassete o efeito do próprio
personagem *é* o fundo**: o gelo que envolve o Bardo, o fogo em volta da
Feiticeira. Ali «só o personagem» não tem fronteira definida, e qualquer
recorte ou come a magia dele ou traz um pedaço de céu junto.

Os recortes vieram de outro lado: são a arte que o marketplace deles publica
em `marketplace.theclassic.games/assets/img/<ocupacao>.png`, buscada em
Novembro para as páginas da Saga do Herói, com 51% a 81% de transparência. A
casa é `assets/images/classes-recorte/` e `tool/sagas/pagina.py` escreve a
cópia que as páginas estáticas servem; `recorte_da_classe_test` crava que as
duas pastas são byte a byte iguais. Substituir só uma delas deixava a página
da Saga e o card a mostrar artes diferentes da mesma classe, sem erro nenhum
— que é a forma com que a arte do Ceifador já se perdeu uma vez.

**O tamanho de 480 saiu a 10/11/2026.** Havia duas pastas de verticais e um
parâmetro a escolher entre elas, porque só o Cartaz ampliava; quando os
Destaques passaram ao recorte, a de 480 ficou sem chamador — 906 KB que a app
não desenhava. **Não se perdeu arte: era a mesma cena em metade do tamanho.**
Medido antes de apagar, reduzindo cada 960 a 480 e comparando píxel a píxel,
a diferença média é **5,2 em 255**, com o pior caso no espiritualista a 9,5 —
compressão, não desenho diferente. Se um cartão voltar a querer a cena
pintada em pequeno, sai das de 960 com um `cwebp` e sem rede.

**As de 960 são fonte verdadeira e isso também foi medido, não suposto.**
Energia de borda contra as de 480 ampliadas ao mesmo tamanho: **1,94× de
média** sobre as dezassete. Um upscale daria 1,00×.

**Chegaram como `pw-01..17` e o emparelhamento é por ordem alfabética**, o
que foi confirmado por assinatura de 16×16 antes de renomear: distância 1 a 6
contra a classe certa, 45 a 85 contra a segunda melhor. Não se adivinhou.

**Três testes guardam isto, e o segundo é o que não é óbvio.** Que toda a arte
declarada existe em disco — `errorBuilder` engole o 404 de propósito, para
uma classe sem arte desenhar o chão em vez de uma caixa partida, e é isso
mesmo que torna a falta invisível. Que **o ficheiro tem a largura que o nome
da pasta promete**, lida do cabeçalho WebP: um 480 guardado em `960/` serviria
metade dos píxeis sob um nome que promete o dobro, e nada na página diria,
porque `BoxFit.cover` estica o que lhe derem — e isto ficou *mais* importante
depois de o segundo tamanho sair, porque já não há outro a desmentir um
ficheiro trocado. E que a vertical tem **um chamador só**, para um segundo ser
uma decisão e não um descuido: qualquer cartão que a queira está a pedir
quatro vezes os píxeis que mostra, e o que lhe serve é o recorte.

**E o teste do Cartaz cravava o caminho à mão**, portanto quebrou no dia em
que a pasta mudou. Lê da função agora — um caminho escrito num teste é o
mesmo facto em dois sítios, que é a forma que já custou a arte do Ceifador
nas Sagas.

## O combo vale pela pior carta dele

Um combo de seis cartas tem um nível de renascimento, e **é o mínimo entre as
seis** — pedido do dono a 05/11/2026, nos mesmos termos do conjunto de pedras:
*«se o player tem as 6 cartas renascidas 2, aí mostramos em rb2, se tem
algumas rb2 e algumas rb1, mostra rb1, se tem rb1 e normais, normais»*. Quem
tem quatro renascidas 2 e duas renascidas 1 aparece em *1+* e não em *2+*,
porque ali não cumpre o requisito. Como é um mínimo, as seis em 2 também
respondem a *1+*.

**O campo chama-se `Renascimentos` e o parser nunca o tinha lido.** Nem
`Liderança Requerida`, nem `Nv. necessário`, nem os `Ataque físico +270` que a
carta publica. Só o renascimento entrou, **por decisão do dono contra a regra
deste ficheiro** — a de que uma varredura já paga leva o que a página oferece.
O argumento dele é melhor neste caso e vale guardar: o índice é baixado por
todo visitante, e ataque físico e mágico em treze mil cartas pesariam de
verdade para responder pergunta nenhuma. Os outros campos ficam medidos aqui
para a próxima recolha não ter de os redescobrir.

**`maxLevel` não é marcador de renascimento, e foi o primeiro palpite.** É
puramente o tecto da raridade — B 25, A 40, S 80 — e não diz nada sobre
renascer. Confirmado antes de escrever qualquer linha.

**Ausente significa zero, e isso é uma leitura da página e não um valor por
omissão.** `Renascimentos 0` não é impresso em lugar nenhum: o jogo só escreve
a linha quando há algo para escrever. É isso que permite ao nível de um combo
ser um mínimo — sem essa certeza, uma carta sem linha seria desconhecida e o
mínimo seria indefinido.

**Null e zero são coisas diferentes na função, e a distinção é a honestidade
do filtro.** `comboRebirthLevel` dá null para *não tem o combo* e zero para
*tem o combo e nenhuma carta renascida* — que é precisamente quem o filtro
simples procura. Juntá-los faria o chip de renascimento responder a uma
pergunta sobre posse.

**Os três casos existem em páginas reais, o que é sorte e vale dizer.**
`detail_92624` traz o Portal de Nuema com as seis em 2, `detail_2192` o mesmo
combo em `2 2 1 2 2 1`, e `detail_330640` com uma só carta renascida. Os
testes do domínio correm sobre eles em vez de sobre um índice sintético — que
é a forma que já falhou três vezes neste ficheiro, a última no chip da UP5
defensiva.

**O leitor estrito do índice apanhou-me, e estava certo.** `toJson` omite o
campo quando é nought, para não escrever um zero por carta em treze mil
cartas — portanto a ausência passou a ser parte do contrato, e `_int` estoura
em ausência de propósito. `_intOpcional` é a excepção declarada: não escrito é
informação, escrito como texto continua a ser defeito.

**Trocar ou limpar o combo leva o renascimento com ele.** «Renascidas 2» era
uma afirmação sobre o Nuema e não sobre o conjunto seguinte, e um `renasc` no
link sem `carta` é descartado na leitura — o matcher nunca o leria e ele
continuaria a viajar no endereço, invisível. Mesma regra do mínimo de
relíquias, que sai quando o item deixa de estar marcado.

**Os chips nascem todos apagados, e isso é o caso normal e não um defeito.**
Até à recolha de 05/11/2026 nenhum personagem do índice tem renascimento
nenhum, portanto um nível que ninguém tem fica esmaecido em vez de sumir — a
ausência é informação, e um controlo que desaparece quando o escopo muda lê
como erro. É também por isso que *1+* e *2+* são sempre oferecidos: acima
disso, só o que o mercado mostrar, para o controlo crescer sozinho se o jogo
ganhar um terceiro degrau.

**A recolha custou 131 minutos e o carimbo do pw187 subiu de 8 para 9.** O
126 ficou onde estava: não tem cartas de avatar nenhumas, portanto subir-lhe o
número gastaria setenta minutos da rede deles para não aprender nada — é
exactamente o caso para que o carimbo deixou de ser um só. A conta contra o
`timeout` foi refeita no mesmo commit, que é o momento em que ela tem de ser
refeita e não o momento em que falha.

## A camada visual da raiz, e o que ela custou

A arquitectura da raiz foi construída primeiro e o visual depois, e isso foi
uma decisão minha que não ficou dita na altura — o dono apontou-a com uma
frase: *«Tá bem diferente da maquete, nao?»*. Estava: as secções certas
enxertadas no invólucro antigo.

**`PalcoDeClasse` saiu do `Cartaz`.** O dispositivo — arte de classe a sangrar,
duas lavagens por cima, conteúdo no espaço vazio — é o mesmo na home de uma
versão e no herói da raiz; o que muda é a altura e o texto. Era a quinta vez
que uma cópia se ia justificar neste ficheiro.

**A arte encosta-se à direita no herói, e isso veio de renderizar.** A fonte é
um retrato 480×720. No `Cartaz`, de 1040×360, o `cover` ainda mostra figura; no
herói, mais largo, ampliava uma fatia vertical até sobrar cabelo e pano **sem
cara** — a mesma armadilha que o card de largura inteira já pagou na saia do
sacerdote. Encostada, cortava a pique como uma imagem colada, e precisou de
desvanecer à esquerda e nas bordas de cima e de baixo.

**E no telemóvel a arte encostada é errada.** A 390 px o painel 2:3 ocupa quase
a largura toda e a manchete caía em cima da figura. No estreito volta ao
enquadramento que o `Cartaz` já prova a 340 px. **Os três defeitos deste bloco
só apareceram no navegador**, nenhum deles numa suíte verde.

**A classe do herói sai das seis clássicas**, o que fecha uma pergunta que a
spec deixou aberta: elas existem nas três versões, portanto nenhuma promete em
arte um mercado onde não se pode entrar. Deriva da data da coleta, nunca do
relógio.

**A barra assenta sobre a arte** (`extendBodyBehindAppBar`), só na raiz: nas
telas de versão o que fica por baixo dela é a página e não uma imagem.

### Ler o CSS da maquete, em vez de o deduzir

Houve três voltas no herói e duas foram erradas, pela mesma causa: eu
**deduzi** o enquadramento em vez de o ler. A maquete está em disco e o CSS
dela diz tudo em quatro linhas.

```css
.heroi     { min-height: min(86vh, 760px); display:flex; align-items:center }
.arteheroi { inset:0; width:100%; height:100%; object-fit:cover;
             object-position:76% 20% }
.veu       { linear-gradient(100deg, #0B0B1A 4%, rgba(11,11,26,.86) 36%,
                             rgba(11,11,26,.1) 66%, rgba(11,11,26,.5) 100%) }
.veu2      { linear-gradient(to top, #0B0B1A, transparent 34%) }
.heroi h1  { font-size: clamp(38px,5.6vw,68px); line-height:1.08 }
.heroi p   { max-width:46ch; font-size:16.5px }
```

**A arte cobre a largura toda.** Eu tinha experimentado `cover` com o
Arqueiro, visto cabelo e pano sem cara, e concluído que não servia num herói
largo — a conclusão certa teria sido que o **enquadramento** estava mal.
Daí saiu um painel encostado à direita, que o dono viu como errado à primeira.

`object-position: 20%` traduz-se em `Alignment.y = 2 × 0,20 − 1 = −0,6`. A
regra geral vale para qualquer porte futuro.

**A manchete tem tecto e a sub-linha tem o dela.** Com um tecto único a
manchete corria até *«As contas que o»* em vez de *«As contas que»*, e essa
sílaba a mais punha-a em cima da cara da figura — a única parte da dobra que
não pode ter texto por cima.

**E o `--noite` da maquete é `#0B0B1A`, que aqui se chama `background`.**
`PWColors.noite` é `#12102A`, cinco pontos de luminância mais claro. Com o
nome errado o herói saía uniformemente mais claro: **+4 a +12 em todos os
pontos medidos**, que é a assinatura de um desvio constante e não de um
gradiente mal montado.

**A medição que fechou isto, e o erro que ela apanhou primeiro.** Comparar
píxel a píxel deu 32/255 de diferença média — e eram **os meus recortes que
estavam desalinhados**, não as páginas. Pedindo ao DOM a caixa exacta do
herói (`getBoundingClientRect`), a mesma comparação deu 14, e depois da cor
**10,9 de média e 3,3 de mediana** — 1,3%. A lição é a de sempre neste
ficheiro: *uma medição que contradiz o sistema é primeiro suspeita da
medição.*

### O herói usa sempre o Guerreiro, e a rotação saiu

Era rotativo como o `Cartaz`, e o argumento era bom: duas visitas não abrem a
mesma página. O dono pôs a maquete ao lado do que estava no ar e disse **«usa
a mesma imagem»** — e tem razão por uma razão que o argumento antigo não
pesava.

**A porta da frente não ganha nada em mudar de cara.** O `Cartaz` roda dentro
de um mercado, para quem já entrou; a raiz é o primeiro ecrã de quem nunca viu
o site, e a arte é metade do que ele vai lembrar. Cinco das seis classes dariam
uma dobra diferente da que foi desenhada e aprovada — e a arte fria do Arqueiro,
que foi a que calhou ao comparar, dá uma página visivelmente mais pobre do que
a quente do Guerreiro. `classeDe` fica, e é o que mantém a rotação a um
parâmetro de distância.

**O painel da arte é uma fracção da largura e não o formato da fonte.** A
primeira versão prendeu-o a 2:3, o que o deixava com um quarto da dobra e os
outros três quartos vazios — era essa a diferença que o dono viu. A 58% com
`cover`, a figura é cortada pelos pés em vez de espremida, que é o corte certo
para artes com a cara no quinto superior. E a altura foi a 750 px, a da
maquete: a esta altura o herói ocupa a dobra quase inteira, que é o que o torna
um herói em vez de uma faixa.

### A pílula *Guias* voltou à raiz, e a bandeira virou aritmética

`Cabecalho` escondia as duas secções na raiz com `semMercado`, posto à mão a
27/10/2026 porque `rotaDaTool` sem versão cai no 1.8.7 e clicar ali escolhia o
mercado em silêncio. **A bandeira resolvia o defeito e não sabia porque
existia**: no dia em que uma secção deixasse de ter entradas presas a um
mercado, continuaria escondida.

`secaoServeSemMercado` deriva-o agora, e a pergunta é **sobre o destino e não
sobre `Tool.versoes`** — a primeira versão olhou para o campo errado e o
exemplo que a desmente estava à vista: *Todos os guias* declara-se de 1.8.7 e é
literalmente a lista das três versões. `versoes` diz em que menus a entrada
aparece; o que escolhe mercado é uma rota que **nomeia uma versão**, pela marca
`{versao}` ou por um prefixo cravado como `/1.8.7/filtro`. Um `href` nunca
escolhe.

Com isso os *Guias* passam: dois `href` e as multi contas, que perderam o
prefixo no mesmo dia. *Ferramentas* continua fora por causa do filtro, e agora
por aritmética em vez de por bandeira — `cabecalho_versao_test` nomeia-o, para
que tirar aquele prefixo um dia seja decisão visível e não efeito colateral.

### As três portas perderam a arte, de propósito

Cada uma vestia um retrato 2:3 da sua própria classe, e o raciocínio era bom
enquanto esta tela era só o garfo. Com o herói a abrir a página com um retrato
a toda a altura, três retratos logo abaixo punham **quatro** peças de arte de
classe no mesmo ecrã, e a que manda deixava de mandar.

**Filete entre colunas e não moldura à volta de cada.** Três cartas com borda
lêem-se como três coisas separadas a competir; três colunas de uma faixa
lêem-se como uma comparação, que é o que são.

**A descrição do servidor fica nas três, inclusive nas que têm números** — a
maquete só a mostrava na fechada, e aqui o pedido do dono de 28/10 ganha: *a
tela pergunta qual mercado e só respondia com números*.

**`MaterialType.transparency` e não uma cor transparente.** Com o tipo por
omissão o `Material` pinta um chão por baixo da ondulação, e as colunas
clicáveis saíam com uma caixa mais clara que a terceira. Depois disso sobrou
um realce na primeira coluna que parecia defeito e **era hover**: branco a 4%
sobre `noite` dá exactamente (27,25,50), que foi o que a medição de píxeis
mostrou. Mover o ponteiro provou-o — e é a lição de sempre, que uma medição
vale mais do que três hipóteses.

### A etiqueta diz o que difere do escopo da página

Nos guias, numa tela de 1.8.7 escrever `1.8.7` em sete de oito cartas é ruído e
o que vale dizer é qual serve **todas** as versões; na raiz é o contrário — ela
não tem versão nenhuma, portanto a versão de cada guia é a informação que
falta. A mesma regra decide o chip de versão no cartão do streamer: só na raiz.

E o título da secção segue-a: `TODOS OS GUIAS` na raiz, `GUIAS` numa tela de
versão. Chamar *todos* a um recorte afirmaria que o site tem oito guias de
1.2.6 quando tem um.

### As novidades voltaram, e não é a barra que saiu

A barra fechada foi removida da home das versões a 01/10/2026 porque a pílula
do cabeçalho era a mesma porta. Aqui não é o mesmo caso: a pílula é navegação e
**só abre ao toque**; esta secção mostra o texto, que é a única coisa da página
que muda sozinha. **Um só recado, e aberto** — três abertos corriam a mil
píxeis na home antiga, e um fechado não diria nada que a pílula já não diga.

## A raiz deixou de ser torniquete

Até 09/11/2026 `/` eram três cartas e **148 palavras**, e a doc de
`PortasView` dizia que a tela *«responde duas perguntas e nada mais, de
propósito»*, com o argumento de que não há nada para vender a quem já está no
site. **O argumento vale para metade de quem chega.** Quem vem de um link de
`/filtro` já sabe o que isto é; quem escreveu `portalpw.net` às cegas — que é
exactamente quem esta tela recebe — não sabe.

Duas coisas forçaram a mudança, e as duas são medidas. **Foi esta a página que
o AdSense viu como vazia a 31/10.** E o dono apontou a falta nos termos dele:
*«talvez falte a informaçao antes do market para que o pessoal entenda o que
sao aqueles numeros»* — sem premissa, *2.486 personagens à venda* é um número
sem substantivo.

A raiz tem agora abertura, as três portas, os guias das três versões, a banda
do canal e os streamers. A abertura são **204 palavras**; o DOM de
`web/index.html` passou de 145 para **239**.

**A prosa da abertura não publica preço nenhum, e isso é regra.** Um número do
jogo é permanente e um preço de mercado não é — a lição do guia das runas —
portanto os números que se movem ficam nas portas, onde a data da coleta está
ao lado. A primeira versão deste parágrafo dizia *«a de 70 vende por 1000 TCC
e as de 40 por 90»*, copiado da medição de Agosto sobre 770 personagens;
medido outra vez a 09/11 sobre 2.486, o Dilacerador Raivoso (70) vai de 40 a
2500 TCC e o do Vento (40) de 40 a 500 — **as faixas sobrepõem-se**, e a frase
tinha deixado de ser verdade sem ninguém notar. Saiu em vez de ser
actualizada.

**E o 70 já não é o topo**, o que o dono tinha previsto: *«cada vez mais, as
armas do 70 serao mais normais»*. A 09/11 são 1107 de 2486 pessoas, e acima
delas há **52 com 80** — eram 13 a 29/09. A abertura diz *a arma de topo de
cada classe* sem cravar o número, por isso.

O que ficou é durável e medido: **quatro armas chamam-se Dilacerador** —
★★Gelado dá 30, ★★★do Vento dá 40, ★★★Raivoso dá 70, e ★★★de Almas, com as
mesmas três estrelas, não dá nível de ataque nenhum.

**O texto do `#sem-script` e a abertura da app dizem o mesmo e não são a mesma
string, de propósito.** Um é o que um rastreador e um visitante sem
JavaScript recebem; o outro é a premissa de quem vai ler números a seguir.
Ligá-los obrigaria a gerar HTML a partir de Dart para poupar dois parágrafos.
A nota está nos dois ficheiros para a próxima pessoa saber que são um par — e
**é o `#sem-script` que conta para a revisão automática do AdSense**, porque a
app desenha em canvas e não deixa texto no DOM.

### Um ramo de layout a menos

A raiz tinha dois: largo, o rodapé ficava pregado em baixo e as portas
centravam-se no que sobrava; empilhado, o rodapé era o fim da página e rolava
com ela. **O que os separava era haver espaço de sobra no caso largo**, e com
a abertura acima e três secções abaixo não há — a página rola em qualquer
largura. Um ramo só.

O aviso antigo continua a valer para quem pensar em voltar atrás: uma
tentativa de servir os dois casos com um desenho só (`minHeight` +
`IntrinsicHeight`) empurrou o rodapé para fora do ecrã no caso largo. A saída
não é um truque que equilibra os dois — é não ter dois.

**Dois testes mudaram de afirmação e nenhum deles quebrou.** O do rodapé
cravava que ele cabia no ecrã, o que era certo enquanto estava pregado e
passaria a querer dizer *página sem conteúdo*; agora crava que existe, que se
alcança rolando, e que nada transborda pelo caminho. E o do toque na porta
precisou de janela alta: `ensureVisible` alinha o mínimo, e a porta é um
retrato 2:3 mais alto do que o ecrã deixa, portanto o **centro** dela — onde o
toque cai — ficava a 751 px num ecrã de 600.

### A banda do canal, e o cartão que foi extraído

`CanalDoPortal` mostra os vídeos de `videos` com `secao = 'canal'` — dois, a
09/11. **É do site e não de uma versão**, portanto vive na raiz e não se
repete na tela de cada mercado.

**Sem pílula no cabeçalho**: uma entrada de navegação para uma secção da mesma
página, de um canal com dois vídeos, é promessa a mais. *Novidades* tem a sua
porque muda sozinha e tem o ponto a avisar.

**Carrega sozinha e falha calada**, como a faixa dos streamers — é uma secção
a somar, não a razão de alguém ter vindo. Sem vídeos não desenha nada e **nem
o espaço**, que é a mesma razão pela qual `AoVivoStrip.espacoAcima` existe: a
secção desaparece inteira e o vão tem de se ir com ela.

`CartaoDeVideo` e `GrelhaDeVideos` saíram de `tela_de_videos.dart` no mesmo
commit, quando passou a haver um segundo chamador. Copiar o cartão seria a
cópia que este repositório já pagou três vezes — `_abrir` e `_openTool` byte a
byte iguais, duas listas de guias que não se conheciam, dois escritores de
`versoes.json`.

**E a secção monta o repositório ela própria**, como `TelaDeVideos` já faz. Um
`getIt` em falta, engolido por um `unawaited`, foi o que deixou esta mesma
tela a girar para sempre em 02/10/2026.

## Os streamers por versão, lidos do título da transmissão

Pedido do dono a 09/11/2026: no 1.8.7 só quem joga 1.8.7, e assim por diante.

**A versão vem do título e não de uma coluna, e a ideia é dele.** A Twitch só
diz *Perfect World* e não distingue versão; o título é reescrito a cada
transmissão, portanto quem muda de versão muda sozinho. Uma coluna
envelheceria em silêncio — e o site só mostra quem está **ao vivo**, logo o
título existe exactamente quando é preciso.

**A fronteira é o dígito e o ponto, nunca `\b`.** `PW187` é a grafia mais
comum de todas e entre o `W` e o `1` não há fronteira de palavra nenhuma,
portanto um `\b187\b` perderia justamente o caso que mais aparece. O que tem
de ser recusado é o número dentro de outro número: `2187`, `1870`, `187.5`.

**A forma nua recusa também a letra depois, e a com pontos não.** `187k` é
dano ou ouro, e títulos destes estão cheios de números com `k`; `1.8.7` não
tem como ser outra coisa. A assimetria é deliberada — letra **antes** é como
se escreve o jogo (`pw187`), letra **depois** é uma unidade. O preço está
cravado num teste: um `PW187BR` também é recusado.

**Duas versões nomeadas contam como não saber.** Decisão minha e barata de
mudar: quem escreve as duas não disse em qual está, e escolher pela ordem de
aparição seria o site a inventar a resposta. Em tudo isto **falsos positivos
são o único dano real** — não mostrar alguém custa visibilidade, mostrá-lo na
versão errada é o site a afirmar o que não sabe.

**São duas funções e duas perguntas.** `aoVivoAgora` responde *está ao vivo
neste jogo*, que é um facto sobre o canal e o mesmo em todas as telas, e é por
isso que o cubit — único para o site inteiro — a aplica uma vez.
`transmiteAVersao` responde *pertence a esta tela*, que muda de tela para tela
e por isso é decidida onde a tela sabe quem é. A contagem do título conta os
desta versão e não os do site: vinda de antes do filtro, a faixa anunciaria
«4 ao vivo» e mostraria um, e a conta é a única parte que o visitante pode
verificar.

**O título é lido e nunca mostrado.** Está cheio de cupões e emoji, e já tinha
sido deixado de fora do cartão por isso — vale repeti-lo agora que é ele que
decide quem aparece.

### O efeito prático está por medir, e a razão é a própria tabela

`canais_twitch.titulo` é nulo quando o canal está offline, portanto **não há
histórico de títulos** e não há como medir com que frequência um deles traz a
versão. A 09/11/2026, às 21h, os oito canais estavam offline — o Worker são,
vistos há 24 segundos — e a única observação que existe é a do levantamento:
`magraotvv` com *THE CLASSIC PW 1.4.4 BETA ABERTO*.

Essa observação é também o aviso: **ele não apareceria em nenhuma página.** O
1.4.4 não tem tela, e o 1.8.7 e o 1.2.6 recusam-no com razão.

### A faixa na raiz é a rede, e foi construída no mesmo dia

Pedido do dono assim que o problema apareceu: **o 1.4.4 tem de aparecer na
home.** Ele não tem tela própria — *«em breve vamos abrir o market e outras
coisas do 1.4.4»* — e as duas telas que têm faixa recusam-no com razão,
portanto quem escreve `1.4.4` no título não aparecia em sítio nenhum do site.
A faixa é uma cortesia a quem transmite, e uma cortesia que não chega a
ninguém não é discreta, é inútil — a mesma lição do card dos streamers quando
*discreto* saiu **invisível**.

`AoVivoStrip(versao: null)` na tela de escolha. **Nulo não é desleixo**: a raiz
não é de versão nenhuma, logo não afirma nada ao mostrar quem não escreveu a
sua — é o oposto exacto de uma página de versão, onde mostrar alguém sem
versão seria o site a dizer o que não sabe.

**O espaço acima da faixa é desenhado por dentro dela**, e é por isso que
`espacoAcima` existe em vez de um `SizedBox` de fora: a faixa desaparece
inteira quando ninguém está ao vivo, e esse é o caso normal — oito canais
offline foi o que a tabela respondeu a 09/11. Posto por fora, o vão ficava lá
a abrir sobre nada.

**A raiz tem dois ramos de layout e a secção tem de caber nos dois.** Largo, o
rodapé está pregado em baixo e as portas centram-se no que sobra; empilhado, o
rodapé é o fim da página e rola com ela. Já se tentou servir os dois com um
desenho só e isso empurrou o rodapé para fora do ecrã, portanto há um teste
por ramo — e o estreito é o que um teste a 800 px nunca exercita.

Desligar o filtro das telas de versão continua a ser tirar `versao:` da
chamada em `home_view.dart`.

## A porta da versão diz quantos entraram hoje

Até 09/11/2026 as duas portas da raiz diziam o tamanho da loja e a data da
coleta — **dois números que mudam de semana a semana** — portanto escolher
mercado era um clique que não informava. `VersaoResumo.novosHoje` é a única
coisa ali que é diferente amanhã: medido a 09/11, 380 no 1.8.7 e 189 no 1.2.6.

**A regra vive em `PriceHistory.entrouNosUltimos` e tem dois leitores.** O
filtro usa-a para cortar a grelha; o coletor usa-a para contar o número que
escreve na porta. Duas contagens da mesma pergunta é como a porta anuncia um
número e a grelha, ao abrir, mostra outro — a forma que já custou o pulso da
home a 30/09/2026, e `novos_hoje_test` crava que os dois dão o mesmo.

**Conta contra a data da coleta e nunca contra o relógio de quem lê.** O
índice é servido por horas: um `DateTime.now()` ali faria «entrou hoje» mudar
de resposta durante a leitura da mesma página, e à meia-noite o número cairia
para zero sem nada ter acontecido no mercado.

**Nulo e zero são coisas diferentes, e a porta desenha-os diferentes.** Zero
quer dizer *ninguém entrou hoje*, que é notícia num mercado que se move de
meia em meia hora, e sai como `ninguém novo hoje`. Ausente quer dizer *esta
linha é anterior ao campo* — os `versoes.json` já publicados não a têm — e não
desenha linha nenhuma. Escritos iguais, a porta anunciaria um mercado parado
onde o que há é um ficheiro velho; é a mesma razão pela qual um conduíte sem
atributo não desenha zero.

**`VersaoResumo.doIndice` existe porque há dois escritores do ficheiro** — a
coleta de uma versão e o `--escrever-versoes` que o refaz a partir do disco —
e um campo acrescentado à mão nos dois é um campo esquecido num. Foi assim que
o `require_level` morreu na travessia, e o `sexo`, e a `escada`.

**E o número sai no log do coletor.** Ele desenha na porta, portanto um zero
por defeito de contagem apareceria como *ninguém novo hoje* — uma frase
credível — e passaria semanas sem ninguém reparar.

## Os guias têm versão, e a versão não é um pedaço do endereço

Até 09/11/2026 havia **duas listas de guias que não sabiam uma da outra**:
os artigos em `web/guias/index.html`, à mão, e o menu em `tool.dart`. Custou
uma vez — o guia das runas foi publicado e durante dias não havia caminho
nenhum para ele a partir do site. `lib/features/guias/domain/guia.dart` é
agora a fonte das duas: a página é gerada por `tool/guias/pagina.dart` e a
app lê o mesmo objecto.

**`/guias/runas` fica onde está, e essa é a decisão que custaria mais se
fosse errada.** As 24 páginas de guia foram indexadas na semana de 02/11, e é
disso que depende o pedido de revisão do AdSense. Passá-las a
`/1.8.7/guias/runas` moveria 24 endereços recém-indexados no mês em que o
Google está a decidir se o site tem valor — e o GitHub Pages não faz
redirecionamento de servidor. A versão é um campo do guia; *todos os guias* é
simplesmente não filtrar.

**Medido: sete dos oito guias são de 1.8.7 e nenhum o dizia.** Runas,
conduíte, astrolábio e cartas Nuema são conteúdo de 1.8.7; a Saga tem
dezassete classes e o 1.2.6 tem seis. Quem chegava de uma busca não tinha como
saber se o artigo servia a versão que joga.

**As multi contas são o único que serve as três, e saíram de `/1.8.7`.**
Jogar com dois clientes abertos é uma coisa do computador de quem joga, não de
um mercado — a mesma razão pela qual `/novidades` não tem prefixo. Presas
debaixo do 1.8.7, desapareciam da gaveta do 1.2.6: um guia que servia aquela
versão, escondido dela. A forma prefixada continua a abrir, como `/registros`
e `/runas`, porque era o único endereço que o guia já teve.

**O selo *novo* é desenhado pelo browser e não pelo gerador**, e a primeira
versão fez o contrário. Gravado no HTML, o ficheiro em disco passava a
discordar da regeneração no dia em que o primeiro selo expirasse — e o
`--conferir` que o teste usa ficaria vermelho **pelo calendário**, sem defeito
nenhum. É a forma que já congelou este site duas vezes: um gate de publicação
cuja entrada é o mundo. A data vai em `data-publicado` e trinta linhas de
JavaScript decidem; numa página estática o relógio de quem visita é o único
relógio que há.

Antes disso o selo era HTML escrito à mão, **seis cartas com ele e nenhuma com
data**. Nenhuma mentia ainda: a primeira passaria a mentir a 22/11 e nada o
diria. O próprio comentário do CSS admitia o arranjo — *«não há relógio para o
apagar, por isso tirar o selo é parte de publicar o guia seguinte»* — que é uma
regra que depende de alguém se lembrar.

**O tempo de leitura é medido do `<main>`, e só dele.** O cabeçalho, o rodapé
e o bloco de publicidade repetem-se em todas as páginas: contados, davam a um
guia de dois parágrafos o mesmo peso de base que a um de trinta. Os
comentários HTML saem também — este repositório escreve-os longos, e contá-los
mediria a conversa sobre o guia em vez do guia. Dá 2 a 6 minutos nos sete.

**A Saga não mostra minutos.** Somadas, as dezoito páginas davam «81 min de
leitura», que ninguém lê de uma vez e que se lê como avaria. Diz *17 classes,
uma página cada* — um conjunto não tem duração, tem tamanho.

**E a app não mostra minutos nenhuns.** Medir o ficheiro é `dart:io`, que
`lib/` não importa, e guardar os minutos à mão na declaração seria o mesmo
facto em dois sítios a divergir no dia em que alguém acrescentasse um
parágrafo. A medida vive na página `/guias/`, que é onde alguém escolhe o que
ler.

### A secção de guias na home reverte metade da decisão de 01/10

`home_ordem_test` cravava que `FERRAMENTAS` **e** `GUIAS` não aparecem na
página — a decisão do dono de 01/10/2026, *«não acho que valha a pena
duplicar»*, quando as pílulas do cabeçalho tornaram os cards um segundo menu
para o mesmo conjunto.

**`GUIAS` voltou a 09/11, pedido do dono nas palavras dele:** «Guias tem que
estar em todas as paginas, (1.2.6, 1.4.4, 1.8.7) só que cada um terá
(futuramente) seus guias próprios». O que fazia dos cards uma duplicação não
vale aqui: a pílula *Guias* destaca **três** entradas e só abre ao toque, e a
secção lista os **oito** que servem aquela versão, cada um com a linha que diz
o que responde. Duas superfícies para o mesmo conjunto é duplicação; uma
pílula com três nomes e uma secção com oito artigos não é.

`FERRAMENTAS` continua fora, e é a metade da decisão que fica de pé.

**A porta *Todos os guias* fica dentro da secção, mesmo com tudo à vista.** É
ela que separa «os guias desta versão» de «os guias do site» — sem ela, o
1.2.6 mostra uma carta e lê-se como um site que tem um guia.

**A etiqueta de versão desenha-se só quando diz algo.** Numa tela de 1.8.7,
escrever `1.8.7` em sete de oito cartas é ruído; o que vale dizer é qual serve
*todas* as versões, porque essa é a que não é de cá.

## A licença, e por que ela existe

`LICENSE` diz **todos os direitos reservados**, e foi escrita em 29/09/2026
depois de encontrar onze dos nossos quinze nomes de combo no bundle de
`vitrine.neutr0.com` — incluindo `Observador do Mundo` e `Senhor de Todas as
Feras`, que não existem publicados em lugar nenhum e só existem porque
cruzamos cinco fontes e arbitramos pelo mercado. Os três que faltavam lá são
justamente os que entraram depois: a cópia tem data.

**O repositório é público para leitura e isso nunca foi licença de uso.** Sem
arquivo, a lei já reservava os direitos — mas "por padrão" é discussão, e um
arquivo explícito não é.

**O que ela deliberadamente não reivindica** é tão importante quanto o que
reivindica: nomes de itens, atributos, arte e dados do jogo são da The Classic
Games. Reivindicar isso seria falso e enfraqueceria o resto. O que é nosso são
as compilações — os combos, a escada das runas, as 126 receitas dos Registros,
as tabelas levantadas à mão.

**E ela não teria impedido o essencial.** O site em questão é de outra
tecnologia, tem dados mais ricos que os nossos e implementou `firstSeen`, que
é a lacuna que este arquivo registra há semanas. Ideia não se protege por
licença; execução se responde executando.

## O astrolábio, o conduíte e o livro divino são um buraco medido

**O índice tem os três itens e zero atributos deles.** Medido a 20/10/2026
sobre o 1.8.7: 2.193 pessoas trazem astrolábio, 1.998 trazem conduíte, 1.726
trazem livro divino — e nenhum dos 5.917 itens tem um único atributo no
índice, contra 2.193 de 2.193 na armadura. A página publica tudo; o parser é
que não vê.

**E o que não se vê é enorme.** O conduíte do Mulexta, de 20.000 TCC, dá
`Nv. de Ataque +32` e `Nv. de Defesa +32`, mais `Atq Físico +2008`, `Def
+2194`, `DefM +2372` e `HP +2986`. Este site inteiro gira à volta de uma arma
com nível de ataque 70; aquele conduíte acrescenta quase metade disso outra
vez, e a tela não o mostra. O astrolábio dele, no nível 57, traz **nove**
linhas que somam milhares de pontos — contra duas linhas num astrolábio de
nível 1.

**O nível é o tecto e nunca a medida, e isso é a correcção do dono em
20/10/2026 — que a página confirma.** Cada nível dá ao jogador atributos para
subir, um a um, e o nível de ataque sobe 1, 2, 4 … até 32, que é o máximo. Um
conduíte no nível 100 pode portanto valer qualquer coisa. Medido em três
personagens **todos no nível 100**:

| personagem | preço | Nv. Ataque | Nv. Defesa | Atq |
|---|---|---|---|---|
| Mulexta | 20.000 TCC | +32 | +32 | Físico +2008 |
| 3232-8DRA | 600 TCC | +32 | +32 | Físico +672 |
| Meganfox | 130 TCC | **+26** | **+6** | Mágico +198 |

Mesmo nível, dez vezes de diferença no ataque e +6 contra +32 na defesa. Daí
a consequência de desenho: **guardar o nível e inferir a força seria
publicar um número errado com cara de certo** — são os atributos que têm de
ser lidos, e o nível vale só como contexto. Era o erro que esta nota tinha na
primeira versão.

**Três formatos diferentes, e nenhum é o que o parser procura.**
`_attributePattern` exige `➜ Nome +Valor`; nenhum dos três usa seta.

| | como vem |
|---|---|
| Astrolábio | `Nível 57` e linhas `Destino · Atq Físico +890` / `Guia · Def Terra +2088` |
| Conduíte | `Nível do Conduíte 100` e linhas `Nv. de Ataque +32`, sem prefixo |
| Livro divino | `Cosmos +12` e uma escada `(+3) : Atq Físico +50` … `(+15) : Maior Nível +15` |

**Quatro armadilhas, as quatro medidas na página real e não supostas:**

**O nível é o número que importa, e é uma linha à parte.** `Nível 57` no
astrolábio, `Nível do Conduíte 100`. Não é atributo e não está em linha de
atributo nenhuma — e é ele que separa um astrolábio que dá nove bónus de um
que dá dois.

**Os valores são decimais.** `HP +69.60`, `Atq Físico +2.20`, `Intervalo de
Ataque -0.05s`. O padrão actual só aceita inteiros, portanto mesmo corrigindo
a seta leria errado. E há percentagens e negativos: `Canalização -5%`,
`Defesa Física +10%`.

**O livro lista o que o personagem ainda não tem, e só a cor os separa.** A
escada de refino imprime todos os patamares; os ganhos estão a verde
(`#6cff6c`) e os que faltam a cinzento (`#a7a7a7`). Ler a escada toda daria a
um livro +12 os bónus de um +15 — o mesmo erro de somar um principal com uma
rolagem menor que o `attributeRules` existe para evitar, numa porta nova.

**E o site às vezes desiste.** Num conduíte de nível 2 o tooltip diz
literalmente *"Atributos do Conduíte não resolvidos."* — não é a nossa
leitura que falha, é a deles. Isso tem de ser um terceiro estado, distinto de
"não tem atributos", ou o índice afirma um zero que ninguém verificou.

**Custou uma recolha completa**, feita a 20/10/2026 — 1.666 páginas, 83
minutos, automáticos, disparados pelo carimbo do `CollectedPage` a subir de
4 para 6. É o preço certo desta vez — ao contrário dos 79 nomes de pedra,
aqui o que falta é um facto sobre **cada personagem**, que só a página dele
tem.

**Quatro decisões, e todas do dono contra a primeira versão minha:**

**O ramo do astrolábio sai do nome.** Decidido duas vezes: eu juntei
`Destino ·` e `Guia ·`, ele mandou separar, viu os nove nomes compridos que
isso dava num astrolábio de nível 57 e mandou juntar outra vez. Quem tem
`Destino · Espírito +155` e `Guia · Espírito +83` tem 238 de espírito.

**A escada do livro é guardada inteira**, com os degraus por alcançar
marcados — é a diferença entre dizer *este livro dá isto* e *este livro dá
isto e ainda pode dar aquilo*. Os ganhos entram em `attributes`, que é o que
se filtra; os que faltam vivem só na escada, que é o que se mostra.

**O bloco de ouro entra**, com a unidade no nome: `Canalização %`,
`Intervalo de Ataque s`. Eu tinha-o deixado de fora por ser igual em todo
`Cosmos` e por trazer unidades que o modelo não dizia; a unidade resolveu-se
indo para o nome, que é o que já se faz com tudo o que o site não sabe
nomear.

**E nada é arredondado.** `HP +69.60` fica `69,6` e `Intervalo de Ataque
-0.05s` fica `-0,05`. Arredondar custava meio ponto no primeiro e o facto
inteiro no segundo — `-0.05` vira `0`, que na tela diz *não muda*. Tentei
contornar guardando centésimos com a escala no nome e foi recusado, com
razão: um número que precisa de um nome a explicar a escala já não é o
número que a página mostra. `EquippedItem.attributes` é `Map<int, double>`
desde então, e `toJson` escreve inteiro quando o valor é inteiro — `70.0`
onde cabe `70` custaria meio megabyte num ficheiro de quatro.

**Dois defeitos meus saíram daqui, e os dois pela mesma porta.** Os padrões
novos reliam os `<span>` que o leitor antigo já tinha lido, e a arma do
Leandrim saiu com `HP [500, 150, 150, 500, 150, 150]` e o `➜` colado ao
nome. **Nenhum teste apanhou** — eles olhavam para os três itens novos, e a
arma era o controlo que ninguém reimprimia. Apanhou-o uma sonda que imprimiu
tudo. E um teste antigo, `reads an item with no attributes at all`, usava o
astrolábio como exemplo de item vazio: a nossa cegueira registada como
verdade do jogo, e foi por isso que durou meses.

**O carimbo tem uma armadilha, e ela quase mordeu.** `isCurrent` compara só
o número — portanto dois mercados com o mesmo carimbo leriam as páginas um
do outro como actuais. O 187 ia subir de 4 para 5 e o 126 já estava em 5;
daí o salto para 6. O teste que guardava isto afirmava a desigualdade como
se fosse acaso, e era o mecanismo.

## As dezessete Sagas do Herói

`web/guias/saga-do-heroi/` são dezoito páginas geradas por `tool/sagas/`: uma
por classe, com as 645 missões e as coordenadas, mais um índice com as
dezassete lado a lado. **A tabela comparativa não existe em lado nenhum** — o
Trivia tem dezassete páginas separadas, o wikipw quinze, a PWpedia tem tudo
numa só mas em inglês e sem o Paladino.

**Traduzir o nome foi o que abriu a fonte que faltava.** `Perfect World Hero
Saga` levou à PWpedia, a única que diz que **a experiência escala até ao
nível 100 e trava ali**: a saga abre no 80 e o mascote é o mesmo, portanto
fazer no 80 é trocar milhões de experiência por pressa. Nenhuma fonte em
português diz isso, e é o conselho mais útil das dezoito páginas.

A mesma fonte corrigiu um mapeamento que o nome teria estragado: **o herói do
Arcano é Mu Suiliang, que a PWpedia publica como *Seeker*.** Traduzir a
classe teria emparelhado o Seeker com o Paladino. **O que fecha a
correspondência é o herói, nunca o nome traduzido** — e vale para qualquer
cruzamento futuro entre as versões.

**Duas linhas vão escritas como não confirmadas, na própria página.** O
Paladino tem uma fonte só e de teste: as duas páginas em português trazem o
mesmo texto e o mesmo aviso do servidor de testes da Level Up, e a PWpedia
não o tem. E o Ceifador diverge — em português o ovo é o do *Tianshou* e o
título *Outono do Mundo*; em inglês a PWpedia regista *Tevin* e *Undefeated*,
que não são traduções uma da outra. Dizer a dúvida custa menos do que uma
certeza inventada, e é o que traz uma correção de quem jogou.

### A arte vem do mercado deles, e o endereço é a ocupação

As dezassete estão em
`marketplace.theclassic.games/assets/img/<ocupacao>.png`, **já recortadas** —
62% a 76% de cada ficheiro é transparente. `tool/sagas/baixar_arte.py` lê a
correspondência classe→ocupação do próprio `web/market_index.json`, onde
2.486 personagens a confirmam sem uma única mistura, e as dezassete foram
conferidas contra as fichas do site: 17 de 17.

A primeira versão capturava as artes de dois wikis — oito das páginas das
sagas, oito das páginas das classes, e o Ceifador de lado nenhum porque o
wiki não tem página dele. **Procurar num sítio só e concluir que não existe
foi o erro**, e quem o apanhou foi o dono.

`tool/sagas/arte.py` pergunta ao ficheiro se já é um recorte antes de
recortar: `convert('RGB')` deita fora o canal alfa e o que estava por baixo
dos pixéis transparentes passa a visível, portanto recortar o que já está
recortado destrói-o. O caminho do recorte fica para arte que chegue em fundo
branco, e é **um preenchimento a partir dos quatro cantos, nunca um limiar
sobre o branco**: o que faz um pixel ser fundo não é ser branco, é ser branco
*e alcançável de fora da figura*. As bolsas presas dentro da figura vão até
5% da imagem — medido, não arbitrado: a maior real foi 1,86% e a seguinte
0,01%, e o vão é largo porque **arte pintada quase nunca é 240+ nos três
canais numa região inteira e fundo chapado sempre é**.

### O campo que repetia o slug durou uma hora

`Saga.arte` guardava `guerreiro.webp` ao lado de `'slug': 'guerreiro'` — o
mesmo facto em dois sítios. Divergiu na primeira vez que alguém lhe tocou:
uma expressão regular com `(?:.*\n)*?` a preencher os campos **atravessou
registos** e deu ao Ceifador a arte do Guerreiro. O campo saiu; o nome deriva
do slug e `pagina.py` recusa-se a correr se faltar um ficheiro.

`paginas_html_test` ganhou a guarda geral que faltava: **toda a imagem que
uma página pede tem de existir em disco**. Apanhou duas coisas que não
estavam escritas — `/assets/assets/` é o caminho do *build* do Flutter e não
o do repositório, e as páginas de `/guerras/` montam o brasão em JavaScript,
portanto não há ficheiro para conferir.

### A gaveta de Guias destaca uma e a lista guarda todas

A pílula *Guias* lista a Saga do Herói, *Todos os guias* e *Multi contas*. O
*Início rápido* saiu do destaque a pedido do dono a 29/10/2026 e **não saiu
do site**: continua em `web/guias/index.html`. É a divisão que a entrada
*Todos os guias* existe para garantir, e a razão pela qual a correção de
22/10 não foi dar um `Tool` a cada artigo — isso repara o terceiro e deixa o
quarto cair no mesmo buraco.

## A língua da página é um cookie, e sem o fixar ela é sorteada

**`Set-Cookie: mkt_lang=…`** — descoberto a 07/11/2026, a ler os cabeçalhos
de uma resposta. Valores conhecidos: `portuguese`, `brazilian`, `english`,
`spanish`. O `HttpClient` do Dart não reenvia cookies, portanto cada um dos
~2.900 pedidos do coletor é uma primeira visita e recebe a língua que o
servidor decidir — e os runners do Actions vinham a receber **inglês**.

O coletor manda agora `Cookie: mkt_lang=portuguese` em todos os pedidos, e
isso mata a classe inteira de problema: deixa de haver variante para
adivinhar. É a correcção que faltava, e as três rodadas de ontem foram todas
tratamento de sintoma.

**O que a medição separou, e é a parte que vale guardar: só o valor do sexo
é interface. Tudo o resto é dado do jogo.**

| em inglês | |
|---|---|
| rótulo `Sex`, valor **`Male`** | interface ← o único que muda |
| rótulo `Celestial Realm`, valor `Céu Soberano IV` | dado do jogo |
| rótulo `Class`, valor `Andarilho` | dado do jogo |
| listagem: 17 classes, 61 cultivos | **idênticos** nas duas línguas |

É por isso que o reino sobreviveu ao episódio e o sexo não. A leitura por
forma do valor — que a correcção das anedotas trouxe — é imune à língua
**quando o valor é dado do jogo**, e o sexo é a única excepção da ficha.
`_sexoCanonico` normaliza as cinco grafias à portuguesa, à entrada, porque
`character_card.dart` compara com `Masculino` e `Feminino` exactos: guardar
`Male` no índice empurraria a tradução para dentro do browser de toda a
gente.

**O sinal que apontou para aqui foi uma assimetria, e levou quase um dia a
ser lida.** Depois da reparação nocturna o estado tinha `reino: 2881/2881` e
`sexo: 0/2881` — as **mesmas** páginas relidas, dois campos que saem da
**mesma** lista de três linhas. Ou subiam os dois ou nenhum. O que os separa
é o reino ter segunda fonte no painel `Alma Celeste`, e foi essa porta dos
fundos que o salvou enquanto a ficha era lida em inglês.

A lição prática: **quando dois campos da mesma origem divergem, a diferença
não está na origem — está no que os distingue.** E a resposta estava nos
cabeçalhos da resposta, que eu só fui ler ao terceiro dia.

## A ficha lê-se pelo valor, e o que não chega arrasta-se

O site começou a ser traduzido a 06/11/2026 e **oscila**: a mesma página deu
`Clase`/`Progreso total` às 15:00, outra vez às 20:50, e `Classe`/`Progresso
total` às 21:30 — medido, não suposto. `parseSex` e `parseCelestialRealm`
casavam o rótulo da ficha por igualdade exacta, e **duas recolhas completas,
com três horas de intervalo, vieram com zero de 2.879 nos dois campos**,
enquanto anedotas, cartas e caminho saíam inteiros das mesmas páginas.

**A leitura passou a ser pelo valor, não pelo rótulo.** O vocabulário de cada
campo é fechado o bastante para isso: o sexo é um de três — `Masculino`,
`Feminino`, `Femenino`, o último medido numa página real — e um reino começa
pelo céu e acaba em algarismo romano. Nenhuma das dezessete classes colide com
nenhuma das duas formas, e a classe é a outra linha da mesma ficha. É a
correcção que as anedotas levaram no mesmo dia, e nem o rótulo é preciso:
uma quarta língua também não quebra.

**O reino tem segunda fonte e o sexo não.** O painel `Alma Celeste` reimprime
o reino num `pw187-detail-attr-row`, portanto ele sobrevive até ao contentor
da ficha mudar de classe. O sexo é impresso num lugar só — e é por isso que
ele precisa da rede seguinte.

**Não consegui reproduzir a variante que quebrou, e isso fica dito.** Busquei
a página oito vezes nesse dia e as oito leram-se bem. O que está medido é o
resto: duas recolhas a zero, os outros campos inteiros das mesmas páginas, e
a língua a mudar três vezes. Qual era o rótulo naquelas horas, não vi — e a
correcção foi feita para não depender de o saber.

### O arrasto: o que não chega fica como estava

Decisão do dono, nos termos dele: *«se não chega esses campos, deixamos vazio
até que se resolva no site deles»*. `ultima_leitura.dart` faz melhor do que
vazio — reaproveita a última leitura publicada.

**Dois campos e só dois, porque só estes não podem mudar para trás.** O sexo
não muda nunca; o reino só sobe. A leitura de ontem é, no pior caso, um piso
verdadeiro. Preço, nível e fama mudam nos dois sentidos e **não** entram:
arrastá-los seria publicar um número velho com cara de novo, que é a razão
pela qual a data da coleta está sempre na tela.

**Uma leitura fresca ganha sempre**, mesmo discordando da anterior — é ela
que vê o jogo de hoje. O arrasto só preenche ausência, e um personagem novo
numa coleta que não lê o campo fica vazio em vez de ganhar um valor
inventado.

**E o arrasto não pode ser esconderijo.** Com ele o índice sai completo e o
defeito ficaria invisível, portanto o coletor imprime quantos personagens
trazem cada campo **no estado**, antes de qualquer arrasto. Diz *no estado* e
não *nesta coleta* de propósito: num `--resume` quase nada é lido de novo, e
um rótulo que dissesse o contrário seria a mesma classe de mentira que esta
secção existe para registar.

### Reler só quem está sem o campo, com tecto por corrida

**O arrasto salva o índice e não salva o estado**, e o estado é de onde a
recolha seguinte parte. Depois de 06/11 ficaram 115 personagens com o sexo e
o reino vazios no estado — a página deles tem os dois, conferido à mão — e
nada os releria, porque no estado já constam como colhidos.

Subir o carimbo resolveria, e é a ferramenta errada aqui: deita fora o
estado inteiro e obriga a ~150 minutos numa corrida só, que não grava cache
se estourar o tecto e tranca o site. `aReler` faz o contrário — tira do
`done` até **200** entradas sem nem sexo nem reino, e o laço de recolha
fetcha-as como se fossem novas. São ~11 minutos por corrida, cabem na meia
hora entre duas, e o site publica em todas.

**Faltar um dos dois já basta, desde 07/11.** Enquanto a causa era
desconhecida, exigir os dois vazios era a assinatura prudente de uma leitura
falhada. Com a língua fixa a ficha lê-se inteira, portanto faltar um é
motivo — e era exactamente o caso que escapava ao critério antigo: o reino
vinha do painel `Alma Celeste` e o sexo ficava vazio, e esses nunca entravam
na fila.

**E a memória tem de poder ser esquecida.** `relidos` guarda quem já foi
relido **por um motivo**; quando o motivo muda, ela passa a responder a outra
pergunta. Aconteceu logo à primeira: a reparação releu o mercado inteiro por
faltarem os campos, e no dia seguinte descobriu-se o cookie da língua. As
mesmas 2.881 páginas precisavam de voltar à fila e `relidos` dizia que não.
`motivoDaReleitura` é um número no estado — o carimbo do `CollectedPage` em
pequeno, e pela mesma razão: um número é uma decisão explícita, e «falta esta
chave?» não é.

**E cada um é relido uma vez, o que é o ponto todo.** `relidos` fica no
estado precisamente porque este ficheiro já recusou a pergunta «falta esta
chave?» como critério de recolha — sem memória, um personagem cuja ficha
genuinamente não imprime os dois campos voltaria à fila em cada corrida para
sempre. Com ela, o conjunto esgota-se sozinho e a reparação é temporária em
vez de um imposto permanente. `relidos` é podado em `pruneTo` junto com o
resto, ou o ficheiro guardaria ids de quem já saiu do mercado — e quem
voltar a anunciar merece releitura nova, porque a página dele pode ter
mudado entretanto.

### O teste que faltava, e a sorte que o substituía

**Cada campo do índice tem de ter ao menos um portador** —
`campos_do_indice_test`, nas duas versões. A 06/11 dois testes apanharam dois
campos — `counted_items_test` as anedotas, `poda_126_test` o reino — e **o
sexo passou calado**, porque nenhum teste afirmava que alguém o tinha. Só o
vimos porque estava ao lado do reino no mesmo artefacto. Isso é sorte, não
cobertura.

Ele não pergunta se o parser funciona, que é trabalho do `sheet_test` contra
páginas guardadas: pergunta se o campo **chegou ao outro lado do disco** — a
travessia onde este ficheiro já perdeu o `require_level`, o `sexo`, o
`nivel`, a `escada` e os `bonusNaoResolvidos`. A fronteira é **zero** e é
dura: um campo que o site publica e nós não lemos nunca é uma opinião. Uma
contagem baixa só se imprime, porque aí a entrada é um mercado que muda
sozinho.

**Os campos que uma versão não publica são omitidos, nunca afirmados.** O
1.2.6 não tem reino, caminho, anedotas, cartas nem runas, e exigi-los seria
reprovar por não existirem. Sexo e cultivo são exigidos lá também, porque
medidos: 1426 de 1426.

### Uma armadilha de relógio que inventou uma avaria

**Esta secção dizia que a API do Actions respondia estados velhos, e era
mentira minha.** A corrida arrancou `11:42:22Z` e terminou `14:10:37Z` — 148
minutos. Eu li `date +%H:%M`, hora local, CET, `UTC+1`, vi `15:01` e concluí
199 minutos, logo tecto estourado. Eram 14:01 UTC e **139** minutos, e o job
corria com razão.

Em cima disso construí um diagnóstico inteiro e falso: 4,12 s por página em
vez dos 3,07 reais, suspeita de bloqueio do site deles, e a acusação à API —
que estendi ao nível do passo, pela mesma causa. **A API esteve certa o tempo
todo.**

Três coisas a guardar. **Carimbos do GitHub acabam em `Z` e são UTC**, logo a
conta faz-se em UTC dos dois lados e nunca com `date +%H:%M`. **Uma medição
que contradiz o sistema é primeiro suspeita da medição** — e esta
contradizia-o por uma quantia exactamente igual ao desvio do fuso, que era o
sinal. E **uma nota inventada neste ficheiro é pior do que nota nenhuma**:
mandaria a próxima pessoa desconfiar de uma API sã.

## O site passou um painel a espanhol, e custou 148 minutos

A 06/11/2026 os rótulos do painel das anedotas mudaram de língua: `Progresso
total` virou **`Progreso total`** e `Linhas` virou `Líneas`. O conteúdo
continua português — *«Radiante como Sol»*, *«Céu Real»* — só os rótulos do
painel vazaram. `parseAnecdotes` comparava `label == 'Progresso total'` por
igualdade exacta, portanto devolveu null para **os 2.898 personagens de uma
vez**, e a recolha completa de 148 minutos saiu sem anedotas.

**Dois testes sobre o índice real recusaram publicá-la, e é esse o trabalho
deles.** `counted_items_test` e `poda_126_test` falharam pela mesma causa
única, quatro corridas seguidas, e o site continuou a servir o índice de
23/10 — velho e correcto, em vez de novo e mutilado. É a distinção que a
regra do gate já fazia: **um defeito nosso põe a suíte vermelha; um facto
sobre um mercado que muda sozinho não congela o site.** Um campo que deixa de
ser lido é a primeira coisa, não a segunda.

**A correcção lê a forma do valor e não a língua do rótulo.** O painel traz
duas linhas: o progresso como `N/M` e a contagem como um inteiro só, e essas
duas formas bastam para os separar. É a lição dos reinos celestiais — casar
pela parte distintiva e nunca pela frase inteira — levada um passo além,
porque aqui nem a parte distintiva do rótulo é precisa e uma terceira língua
também não quebra. `anecdote_summary_es.html` são 220 bytes de excerto
verbatim da página, guardados porque este caso não se encontra rolando a
grelha.

**E o estado não salva.** Ele guarda `ParsedAnecdotes`, não o HTML, portanto
o nulo está gravado para os 2.898 e um `--rebuild` reconstrói o mesmo nada.
Carimbo de 9 para 10, outra recolha completa. **É a recolha mais cara deste
ficheiro: 148 minutos de rede deles para corrigir uma linha nossa** — e o que
a tornou caríssima foi escolher a igualdade exacta sobre um rótulo que nunca
foi nosso.

**Um rótulo em língua estrangeira não é um sintoma visível.** Vale verificar
os outros de uma vez quando um aparece: a 06/11 todos os restantes
continuavam portugueses — `Sexo`, `Masculino`, `Reino Celestial`, `Erupção`,
`Nível de Ataque`, `Renascimentos` — portanto o vazamento era de um painel e
não do site. Uma página na mão responde isso em segundos e evita corrigir
sete parsers por causa de um.

### O tecto subiu para 330, e o erro da estimativa foi meu

A recolha de 06/11 levou **148 minutos**: 2.899 páginas a **3,07 s**, o que
confirma a constante de 3,2 s pela terceira vez. São 82% do tecto de 180, e o
mercado cresceu **17% em duas semanas** — 2.486 a 23/10 para 2.898 a 06/11.
Ao mesmo ritmo, 180 estoura dentro de um mês, e o que estoura não é só a
corrida: uma que passa do tecto **não grava cache**, e a seguinte repete tudo.

**Eu estimei 131 minutos e errei, e o erro tem uma forma a reconhecer:**
contei as páginas a partir da contagem de personagens do índice
**publicado**, de 23/10, em vez de pedir a listagem e contar os anúncios de
agora. A listagem é **um** pedido e dá o número certo; a conta a partir do
índice velho dá sempre um número optimista, porque o mercado só cresce entre
recolhas.

## Gotchas

Each of these already cost something — measured on the live site, not guessed.

- **Três campos nasceram no parser e nunca chegaram ao índice, e a recolha
  de duas horas publicou-os a zero.** `nivel`, `escada` e
  `bonusNaoResolvidos` entraram em `ParsedItem` a 20/10/2026 com o
  astrolábio, o conduíte e o livro divino. O codec de `CollectedPage` não os
  conhecia; `EquippedItem` também não. O coletor lia-os de cada página e
  deitava-os fora na mesma corrida.

  **Os testes passaram todos.** Eles exercitavam `parseEquippedItems`
  directamente — chamada, resposta, asserção — e nunca a travessia
  `parser → estado → índice → tela`. `collected_page_test` existe exactamente
  para essa travessia e não os cobria.

  É a terceira vez que esta forma custa alguma coisa aqui, depois do
  `require_level`, que morreu assim, e do `sexo`, que foi colhido em Agosto e
  só apareceu na tela em Outubro. A frase já estava escrita — **um codec sem
  teste é onde um campo vai morrer** — e o que faltava era aplicá-la a campos
  novos em vez de só aos antigos.

  A regra prática: **um campo novo não está feito quando o parser o lê; está
  feito quando um teste o vê do outro lado do disco.** `collected_page_test`
  ganhou três que fazem o `jsonEncode`/`jsonDecode` e verificam o que sai.

- **Um apóstrofo no nick de quem forjou a peça apagava as pedras dela, e
  apagava-as calado.** O `data-item` do 1.2.6 é delimitado por **aspas
  simples** e a página não escapa apóstrofos no conteúdo, portanto um criador
  chamado `Antonio'` fecha o atributo a meio do JSON:

  ```
  data-item='{… "creator":"king[D]oug'"}'><img …
                                      ↑ o atributo acaba aqui
  ```

  O leitor de HTML faz o que deve — lê até ao delimitador — e entrega 999
  caracteres de JSON cortado. O `jsonDecode` falha, o `catch` devolve nulo, e
  a peça fica **sem atributos e sem pedras**, sem erro nenhum.

  Medido a 21/10/2026: **854 itens em 337 dos 1.425 personagens**. Nem todos
  por esta causa — há peças que de facto não dão nada — mas é o tecto, e um
  em cada quatro personagens trazia pelo menos um. Relatado pelo dono sobre o
  Baekchu, cujas calças e botas mostravam quatro `Pedra Amarela Nv.9 HP +62`
  na página e nenhuma no site.

  `_fecharDataItem` fecha o atributo **pela chave que fecha o JSON** em vez de
  pelo apóstrofo. Um nick com `{` derrotaria a contagem, mas esse derrota a
  página deles primeiro.

  **É a terceira vez que um valor contendo o carácter que o delimita custa
  alguma coisa aqui**, depois da cor de guilda que escapava para um `onload` e
  do `~` que o `Uri` escapava num link. A forma a reconhecer: quem escreve um
  contentor delimitado tem de escapar o delimitador, e quem lê não pode contar
  com isso.

  `test/fixtures/detail_pw126_359665.html` é a página do Baekchu, guardada
  porque este caso não se encontra a rolar a grelha: precisa de alguém cujo
  equipamento tenha sido forjado por um nick com apóstrofo.

- **The site blocks, and the block outlives the run.** Fifteen detail pages
  fetched sequentially took 30 s and all succeeded. Ninety-one pages with four
  concurrent workers got 31 through, failed 60, and left the IP refused
  (`Errno 61 Connection refused`) for **more than twenty minutes afterwards** —
  a single `curl` could not get through either. So: **one request at a time,
  ~3 s apart**, exponential backoff on error, and a long pause when
  `Connection refused` shows up, because that is the block's face and retrying
  through it only extends it. There is no fast mode to add later; a full pass
  is 779 pages and ~40 min, and that is the design.
- **`schedule` is best effort, and on 2026-08-29 it was hours late, not
  minutes.** The workflow asked for `*/20` and never once got twenty minutes:
  measured over 26–29/08, the gap between scheduled runs grew from ~45 minutes
  to two hours to ten, with one stretch of **12h15 without a run**. Nothing
  failed and nothing was cancelled — GitHub simply did not fire it, and the
  site sat five hours stale before anyone noticed.

  What it is **not**: the repository is public, so Actions minutes are
  unlimited; the workflow is `active`; the concurrency group cancels nothing
  (a cancelled run would show as cancelled, and none did). It is GitHub
  shedding load, and a busier cron is the first thing it sheds.

  The cron now asks for thirty minutes at `:07` and `:37`, off the top of the
  hour that GitHub names as its worst window. **Neither change is a
  guarantee.** If the gaps stay in hours, the fix is not in that file — it is
  an external cron calling `workflow_dispatch`, and the natural home is a
  Cloudflare Worker, since the site is already behind Cloudflare and the token
  would stay in the same hands as the domain.

  **The clock is Cloudflare's now**, and the measurement settles it. Deployed
  on 2026-08-29, the Worker in `tool/cron/` fired at `08:07:49` and `08:37:49`
  — thirty minutes apart to the second, the same 49 s of lag both times, which
  is what a real scheduler looks like. Against GitHub's own median of 49 min
  and worst case of 12h14 that morning.

  Two things that only showed up on the way in, both in `tool/cron/LEIA-ME.md`:
  the account needs a `workers.dev` subdomain to exist before Cloudflare will
  accept **any** trigger, cron included and `workers_dev = false`
  notwithstanding (error `10063`, fixable by one API call and no dashboard);
  and the fine-grained token expires, after which the Worker takes a 401 and
  the site stops updating **silently** — the same symptom, a different cause,
  and the first place to look.

  GitHub's `schedule` stays in the workflow as a slow fallback, and
  `gh workflow run publish.yml` is still the manual push.
- **A failed collection is re-dispatched by the Worker, and the clock is
  fifteen minutes.** The retry inside the step covers a crash; a run that dies
  outright used to wait for the next tick, which was the hour that started
  this. The Worker's five-minute Twitch beat now also looks at the last
  completed run and fires a fresh one if it failed — so the wait after a
  broken run is five minutes, not thirty.

  **Only after an isolated failure, never after two.** Firing on every failure
  would turn a persistent breakage into twelve runs an hour hammering their
  marketplace, which is precisely what the collector's pacing exists to
  prevent. Two in a row is not a hiccup, and insisting makes it worse: the
  clock takes over, and the collection date on the page is what tells anyone.
  Nothing can double-fire for one failure — the moment the new run exists, the
  most recent is no longer the broken one.

  The clock went 30 → 15 on the owner's call, taken against the
  recommendation and recorded as his. It costs twice the runs on every day
  nothing fails, which is nearly all of them, and buys half the worst case.
  The extra load on their site is small, and worth knowing why: the listing is
  one request either way, and the detail pages are the same characters fetched
  sooner rather than more often.

  **`CRON_DA_COLETA` in `worker.js` has to match `wrangler.toml` character for
  character**, because the handler compares the strings. Let them drift and
  the collect branch never fires — it falls through to the Supabase keep-alive
  and nothing says so.

- **The collect step retries once, and what it absorbs is not our bug.** On
  2026-09-23 the Dart VM 3.12.2 took a **segmentation fault inside the SDK's
  own `_HttpParser`**, four seconds into a run — exit 134, core dumped. Dart
  does not let user code segfault, so nothing in `tool/` could have caused it
  and nothing there can prevent it.

  The cost was out of proportion to the cause: one failed run means no
  collect and no deploy, so the site sat on the 19:08 index until 20:07 — **an
  hour stale from a four-second crash**. A retry is nearly free, because the
  state file is saved after every character and `--resume` continues rather
  than restarting.

  **Twice in a row still fails the run**, and that is the point of stopping at
  one: twice is not luck. The step also prints a `::warning::` on the retry,
  deliberately — a retry hides frequency, and the day this starts happening
  every run it has to be visible in the run summary instead of silently
  absorbed.

  The shape matters under `bash -e`, which is the shell Actions uses:
  `dart … && exit 0` does **not** abort on failure, because a non-final
  command in an `&&` list is exempt from errexit. Verified before shipping,
  both paths — first-fails-then-succeeds exits 0, both-fail exits 1.

- **Mudar a lista de caminhos de um passo de cache invalida todas as caches
  que existem, e o site parou dez horas por causa disso.** `actions/cache`
  deriva a identidade de uma cache da **lista de caminhos**, não só da chave.
  Em 01/10/2026 acrescentei `tool/.collect_state_126.json` ao lado do estado do
  1.8.7, num passo só — e as 841 caches existentes ficaram **inalcançáveis**:
  chave a casar, conteúdo lá, e invisíveis.

  O que se seguiu foi um laço fechado, e é a parte que vale guardar. Sem cache
  o `--resume` não tem de onde continuar e faz **coleta completa**. Uma coleta
  completa do pw187 são 1.666 páginas a 3 s = **83 minutos**, e
  `timeout-minutes` era **75** — ou seja, **nunca podia terminar**. E uma
  corrida que não termina **não grava cache**, portanto a seguinte repetia
  tudo. Trinta e duas corridas seguidas, dez horas sem deploy, e nada disso
  saía sozinho.

  **A conta contra o `timeout` é obrigatória** sempre que a coleta ou o
  mercado crescerem — e o número a usar é **~3,2 s por página**, medido e não
  estimado. A recolha completa de 21/10/2026 leu 2.226 páginas do pw187 em
  **1h57**, enquanto o próprio coletor anunciou 93 minutos e eu tinha dito 42.
  Os dois erros são o mesmo: contar só a pausa de 1,5 s entre pedidos e
  esquecer o tempo de resposta de cada página, que é da mesma ordem.

  Hoje: 2.226 → **119 min**, contra um tecto de 120. **Isto deixou de ter
  folga.** O pw126, com 1.370, está em 73 min. Se o 1.8.7 passar dos ~2.250
  anúncios, o tecto tem de subir antes da próxima mudança de carimbo — e uma
  corrida que estoura o tecto **não grava cache**, portanto a seguinte repete
  tudo, que é o laço de 01/10.

  **A cache é por versão, um caminho por passo**, para que cada lista fique
  estável para sempre — acrescentar uma terceira versão não pode invalidar as
  outras duas.

  **E o sintoma mente.** As corridas apareciam como **canceladas**, que é a
  palavra que a nota abaixo manda ler como "não é problema do repositório".
  Aqui era: com `cancel-in-progress: false` o GitHub guarda **uma** pendente
  só, então cada disparo novo matava a que esperava. O teste que separa os
  dois casos é `gh api .../runs/<id>/jobs --jq '.jobs|length'` — **zero jobs
  significa que a corrida nunca arrancou**, e aí o problema é fila, não
  código.

  A cadência também era minha e piorava tudo: quatro disparos espaçados de 15
  minutos para corridas de 20 a 45. Agora é **um por versão por hora**, `:07`
  e `:37`.

- **Um teste que mede o mercado não pode travar o deploy, e `presets_test`
  travou-o duas vezes seguidas.** A regra era que cada chip cortasse o mercado
  **pelo menos a metade**, e nasceu de um caso real: dois chips devolviam 72%
  e ensinavam nada. O que ninguém pesou é que `Arma de 70 ou mais` vive em
  **49,7%** — cinco anúncios abaixo da linha — e o mercado move-se sozinho de
  vinte em vinte minutos. A 10/10/2026 duas corridas seguidas falharam com
  `974` contra `lessThan(974)`, **sem uma linha de código ter mudado**, e o
  site ficou sem publicar.

  **O gate saiu a 09/11/2026, e a terceira vez foi a última.** O `Até 100
  TCC` chegou a **60,1%** — quatro personagens acima da linha — e travou
  catorze corridas seguidas, seis horas sem publicar, sem uma linha de código
  ter mudado. Subir o limiar outra vez só adiaria: o `Arma de 70` vive em
  47% e vai bater lá pelo mesmo motivo.

  **O que decidiu foi perguntar o que o gate conserta.** Se aquele chip passa
  dos 60%, a correcção é mudá-lo para `Até 50 TCC` — decisão de produto do
  dono, à vista dos números. Não é código partido. E **um gate de publicação
  só deve disparar por coisa que se conserta mexendo no código**; este
  disparava pelo mercado a mexer-se e deixava o site parado enquanto alguém
  decidia.

  A medição ficou, e mais alta: as fatias saem ordenadas da maior para a
  menor, com aviso acima de 50%. Chips entram à mão e raramente, portanto
  quem acrescentar um mau vê-o na saída da suíte. A protecção continua; o
  cadeado é que saiu.

  O limiar duro passou a 60%, que continua a apanhar os 72% para que o teste
  nasceu, e a fatia de cada chip passou a ser **impressa sem reprovar**. A
  escolha é a que `confirmedCountedItems` já tinha feito: um defeito nosso põe
  a suíte vermelha, um facto sobre um mercado que muda sozinho não congela o
  site.

  A forma a reconhecer: **um teste cuja entrada é o mundo e cuja saída é um
  gate de publicação.** Ou a entrada deixa de ser o mundo, ou o gate deixa de
  ser duro — e qual dos dois depende de o número medir uma decisão nossa ou o
  estado deles.

- **Mais corridas por hora deram mais atraso, não menos — e a aritmética é a
  explicação inteira.** A 05/10/2026 a cadência passou de uma por versão por
  hora para duas, a pedido do dono, com o argumento de que o `timeout` que
  causara o bloqueio de 01/10 já estava corrigido. O argumento estava certo;
  a conclusão não.

  **Duas por versão são quatro corridas por hora, ou seja uma de quinze em
  quinze minutos.** Uma coleta normal demora 3 a 5 minutos, mas pode demorar
  **18** — medido no pw126 a 06/10, das 19:22 às 19:40. Quando uma passa dos
  quinze, a seguinte fica em fila e a terceira mata-a, porque o Pages guarda
  **uma** pendente só. Nesse dia foram três cancelamentos seguidos, dois com
  **zero jobs**, e o índice do 1.8.7 ficou **hora e meia** sem actualizar —
  pior do que a hora que a cadência esparsa garante.

  Quem perde é sempre a versão cujo horário vem **logo a seguir** ao da
  outra, e isso não é azar: é quem herda o atraso.

  A regra que fica: **o espaçamento entre corridas tem de caber a mais lenta
  já medida, com margem.** Trinta minutos cabem 18 com folga; quinze não. E
  qualquer esquema com três ou mais corridas por hora tem, por aritmética, um
  intervalo de vinte minutos ou menos — portanto a pergunta "de quanto em
  quanto tempo?" é, na verdade, "quantas por hora?".

  **Repôs-se a meia hora a 11/10/2026, e a diferença é a matriz.** O número
  de corridas por hora caiu de quatro para duas quando uma corrida passou a
  colher todas as versões: 30 minutos de espaçamento em vez de 15, e a
  corrida inteira leva 3 a 4 minutos. A coleta mais lenta medida, 18 minutos,
  cabe com folga. **O que impedia os 30 minutos não era a frequência, era
  haver duas coletas a competir pela mesma fila** — e é essa a distinção que
  vale guardar: a pergunta não é "de quanto em quanto tempo?", é "quantas
  corridas se cruzam?".

- **O artefato existe e a API diz que não, e a janela é de menos de meio
  segundo.** Duas vezes em 05/10/2026 o `upload-pages-artifact` terminou com
  sucesso — ID e tamanho impressos — e o `deploy-pages` perguntou pelo mesmo
  artefato logo a seguir e recebeu **`Found 0 artifact(s)`**: 387 ms de
  intervalo às 15:18, 464 ms às 19:10. Cada uma custou a execução inteira,
  coleta de quarenta minutos incluída.

  **A mensagem do próprio action engana por omissão.** Ela manda olhar o
  `githubstatus.com` e tentar mais tarde — o que acerta em de quem é o
  problema e erra no remédio: o que resolve é esperar que a API admita o que
  acabou de aceitar. Há agora um passo entre os dois que faz exactamente
  isso, por no máximo um minuto, e que **não falha** se o tempo acabar — deixa
  o `deploy-pages` falhar com a mensagem dele, porque aí o problema é outro.

  O que distingue este caso do 503 da nota abaixo é onde se olha: ali o
  deploy nunca arranca e o `githubstatus` confirma; aqui o log do passo
  anterior diz `successfully finalized` com um ID, e é a diferença de
  milissegundos entre as duas linhas que conta a história.

  **E esperar não chega, o que só se soube a 13/10/2026.** O passo de espera
  viu o artefato às `12:41:59.74`, à primeira tentativa — e meio segundo
  depois o `deploy-pages` recebeu **`Found 2 artifact(s)`**, os dois índices
  das coletas e nenhum `github-pages`. Ou seja: **a API responde de réplicas
  diferentes, e ver uma vez prova apenas que uma réplica já tem.**

  Duas mudanças saíram daí, e nenhuma é um conserto — a consistência não é
  nossa para garantir. A espera passou a exigir **três leituras seguidas**,
  reiniciando a contagem a cada ausência, porque o que se quer é estabilidade
  e não um acerto isolado. E o `deploy-pages` ganhou **uma segunda tentativa
  trinta segundos depois**, que é o que apanha o caso que escapar.

  Repetir o deploy **dentro da mesma corrida** não tem nada a ver com o
  `gh run rerun --failed` que esta nota proíbe mais abaixo: aquele reexecuta
  o job e carrega um **segundo** artefato com o mesmo nome, que é o que
  produz `Multiple artifacts named "github-pages"`. Aqui não se carrega nada
  de novo — pede-se outra vez o mesmo.

- **A failed deploy is usually GitHub, and `gh run rerun --failed` makes it
  worse.** On 2026-08-17 the collect, analyze, test and build steps all passed
  and `actions/deploy-pages` answered **503 — "No server is currently available"**;
  `githubstatus.com` was reporting a major outage on Actions and API Requests.
  Re-running only the failed jobs uploaded a *second* artifact named
  `github-pages`, and the next attempt died on
  `Multiple artifacts named "github-pages" were unexpectedly found`. The clean
  move is a fresh run — `gh workflow run publish.yml` — which starts with an
  empty artifact slate. Check the status page before assuming the repository
  broke something.

- **A deploy can land and the site still serve the old bundle for ten
  minutes.** Cloudflare's *edge* cache is separate from the browser TTL that
  "Respect existing headers" governs: after a successful deploy the asset the
  build just added answered 200 while `main.dart.js` still came back
  `cf-cache-status: HIT` with an `age` under 600 and the previous
  `last-modified`. It expires on its own. The way to tell "still propagating"
  from "actually broken" is to compare `md5` of the served bundle against
  `build/web/main.dart.js`, not to look at the page.

  **E a medição tem de ser do endereço canónico, sem query — o contrário da
  regra da página, e a 29/10/2026 quase publiquei um verde falso por causa
  disso.** Para não ler do cache pedi `main.dart.js?cb=1`, e a query **é**
  chave de cache: a Cloudflare foi buscar fresco à origem só para mim. O
  grep encontrou a string nova e eu ia anunciar que estava no ar, enquanto
  `main.dart.js` sem query continuava a devolver `HIT` com o bundle
  anterior — md5 diferente entre as duas respostas na mesma máquina, no
  mesmo segundo.

  É a mesma armadilha da nota acima vista pelo outro lado: ali o
  cache-buster **não chega** ao recurso que interessa, aqui **chega demais**
  e mede um recurso que nenhum visitante pede. `flutter_bootstrap.js` pede
  `"main.dart.js"` exactamente assim, sem versão, e é esse o único endereço
  que diz o que o visitante recebe. O que separa propagação de avaria é ver
  `cf-cache-status` passar de `HIT` a `EXPIRED` **no endereço canónico** —
  mediu-se a virar aos 562 segundos de idade, com a string nova a aparecer
  no mesmo pedido.

- **Um teste que não percorre o caminho do utilizador não é uma rede, é um
  enfeite — e em 02/10/2026 três defeitos bloqueantes chegaram a um build
  verificado no navegador com 699 testes verdes.** Os três têm a mesma forma,
  e é a forma que vale guardar: o teste cobria um caminho que ninguém toma.

  **A tela de escolha nunca carregava.** `getIt<VersoesRepository>()` não
  estava registado, a exceção era engolida por um `unawaited`, e `/` girava
  para sempre. O teste passava porque **injetava sempre** a função de
  carregar: o único percurso que um visitante faz era o único que nenhum teste
  fazia. Um `fake` injetado prova a lógica e nada diz sobre a montagem — e é a
  montagem que quebra.

  **O filtro do 1.2.6 reescrevia o endereço para o 1.8.7.** O trabalho de
  tornar a app escritora da URL canónica cravou uma versão. Há **uma escritora
  canónica por versão**, não uma escritora canónica. Ninguém viu porque nenhum
  teste escrevia URL do lado do 1.2.6.

  **E as notas cortavam nas duas cartas do 1.2.6** — 162 px contra 153 — com
  um teste escrito nesse mesmo dia **para medir exatamente isso**, que só
  carregava o índice do 1.8.7. O próximo rótulo longo vem sempre da versão que
  o teste não cobre.

  A mesma forma apareceu mais duas vezes no mesmo dia: `preset_chips_test`
  corria sobre uma fixture sem carta e sem item contado, portanto testava
  "não há coleta" em vez de "há uma coleta real"; e a primeira versão do teste
  de largura mediu a **fonte falsa** do harness, onde todo glifo é um quadrado,
  dando 226 px a um rótulo de 115.

  **O que fazer com isto, em três linhas:**

  - **Monte como `main.dart` monta.** Um teste que injeta o que a produção
    resolve está a testar outra app.
  - **Rode a suíte com os índices reais em `web/`**, não só com fixtures
    sintéticas. Três vezes num dia uma fixture escondeu o caso que falha — a
    última foi um card que passou local e falhou no CI porque o índice da
    máquina não tinha colisão de classe.
  - **Com duas versões, todo teste que leia um índice tem de correr nas
    duas.** Os vocabulários não são disjuntos: `HP` é atributo real do 1.8.7 e
    é também o nosso rótulo para `hp_enhance` no 1.2.6, e um atributo é
    referenciado pela **posição** na lista.

  E a verificação que apanhou os três foi abrir o site construído num
  navegador. Nenhum deles apareceu na suíte.

- **Never write a test that hits the live site.** It fails for reasons that have
  nothing to do with the code, and it earns the block above. The fixtures in
  `test/fixtures/` are the site, as far as the suite is concerned.
- **The same trap catches the cards, and it caught them.** The inventory has a
  `cards` panel holding the whole collection — 35 on one character, 60 on
  another. `<h4>Cartas equipadas</h4>` holds the six that are worn, one per
  type (Destruidor, Batalha, Durabilidade, Alma Primordial, Vida Primordial,
  Longevidade). Only the six matter; a combo is those six belonging to one set.
- **A card's combo is not on the page, and the tooltip pretends otherwise.**
  Proven to the end on 2026-08-28: **Hokka**, whose set the player names as
  *Senhor de Todas as Feras*, prints `Seis Soberanos da Chama da Vela (6)` —
  the same line every S, A and B card prints, 1142 times across fourteen
  pages. The `(6)` is not that card's set size; it is part of a fixed string.
  The game client shows the set in each card's description; this site does not,
  and the item database has no card category to ask.

  Every S card prints `Seis Soberanos da Chama da Vela (6)`, including on a
  character wearing thirty-four distinct S cards — a six-card set cannot hold
  thirty-four, so the line identifies nothing. The item database has no card
  category either. `lib/market/card_combos.dart` is hand-written, and
  `test/combo_test.dart` pins every id in it against the collected market
  because an invented id yields a filter that matches nobody, and "nobody has
  this combo" is a believable answer.
- **A combo is two, four or six cards — six was our sample, not the game.**
  The six slots hold one six, or a four and a two, or three twos. The table
  demanded six until 2026-08-28 purely because the only two known combos had
  six; `isComplete` now accepts the three real sizes. The wiki also kills the
  companion assumption: *"é normal existir combos com cartas de diferentes
  Ranks"*, so nothing may depend on a combo being of one rarity, however true
  that happens to be of all eleven.

  With eleven entries a new mistake became possible that two could not make —
  a card in two combos — so `combo_test` now forbids it.
- **Naming the combos took five sources, and the market arbitrated between
  them.** PWpedia's card list is the only published source that names the sets
  and gives their members; a Trivia PW article lists which cards pair up
  without naming the pairs; the player supplied the Portuguese; frequency
  confirmed membership; and id blocks framed the search.

  Two traps came out of it. **Type cannot be the join key with PWpedia** — it
  is PWI data and this is a 1.8.7 build: Tsen is Vida Primordial here and
  *Soulprime* there, Fen is Longevidade here and *Lifeprime* there. Match by
  name. And **where the article and the market disagreed, the market won**: the
  article pairs *Cidade das Espadas* with *Cidade do Dragão*, and no character
  in the market wears those two together, while Cidade Universal with Cidade do
  Dragão is the commonest pair there is — and is the player's *Observador do
  Mundo*.

  Card art does not help here either: `41801` and `41826` serve the same file
  byte for byte, so a dropdown of combos has to carry the weight in the name.
- **Frequency finds combos; it cannot name them.** Of 146 distinct six-card
  sets in the market, two are worn by 48 and 455 characters and the other 144
  appear once or twice — those are assemblies, not sets. What *named* the big
  S one was the sellers: 17% of its wearers put NUEMA in the character's
  nickname against 0% of everyone else. When the data will not say, look at
  what people called things.
- **Card icons are not item icons, and `index.items` holds only equipment.**
  Cards share the icon host and the id space but live in `character.cards`.
  Fetching icons from `items` alone left every card blank with a 404 per card
  in the console — silent on screen, because `ItemIcon` falls back to an empty
  box.
- **A character page has eighteen item panels, and a count spans all of
  them.** Not two. `data-pw187-subpanel` names them: `bag`, `quest`, `bank`,
  `cards`, `warehouse`, `material`, `runes`, `celestial`, `pangu`, `meridian`,
  `eternal`, `alma-celeste`, `fashion`, `petinv`, `flight`, `ornamental`,
  `lottery`, `transmute`. `parseInventory` reads every `data-item` on the
  page, so a count is **what the character owns, wherever it sits** — which is
  the right answer to "how many does he have" and was never written down.

  **It is also the trap that makes a correct number look wrong.** The owner
  checked a card reading `carrega 8` against the page, found nothing in
  *Inventário* or *Banco*, and reported it as a bug. The eight were in
  **Guarda-roupa** — `warehouse`, the third sub-tab, which nobody thinks to
  open. The visible sub-tabs under *Inventário* are **Inventário · Banco ·
  Cartas · Guarda-roupa**, and only the first is open by default.

  So when a count is disputed, fetch the page and grep the `data-item`
  attributes rather than looking at the rendered tabs: the JSON is in the HTML
  whichever tab is showing. Verified on Twins (`77728`) on 2026-09-23 —
  `50264` × 5 and `50265` × 3, summing to the 8 the card printed.

- **The inventory JSON is the wrong source for equipment and the right one for
  counting, and the difference is not a matter of taste.** The same
  `data-item` attributes that must never say what is *worn* — no slot number,
  31 entries where 14 are worn, spares included — are the only place that says
  what a character *owns*, with a `count` per stack. `parseInventory` reads
  every one of them on the page: 311 stacks over 292 distinct ids on the
  fixture, because a stack in the bag and another in the bank are the same
  item and have to be summed. The paper doll stays the only source for the
  fourteen worn pieces.

  Two things came off the same JSON while it was open. `require_level` is
  60/80/100/105 and joins by item id — and the fixture's weapon requires
  **100, not 105**, which is worth knowing before writing that expectation
  from memory. `weapon_level` is 17 for every common endgame weapon including
  one that gives no attack level, so it is a crafting tier, not a rank; it is
  stored raw and nothing filters on it.
- **The celestial realm's order came from the player, and the page's own order
  is a trap.** `Reino Celestial` sits on the character sheet beside `Classe`
  and `Sexo` — the same three-row list `parseSex` reads — and prints
  `Céu Ápice VIII`. The ten realms also appear as anecdote chapters, listed in
  a **completely different sequence**, and deriving the scale from that would
  have ordered the market wrongly with nothing on screen to say so. The true
  order is `celestialTiers`; each realm has ten steps, so the scale is a
  hundred rungs and `CelestialRealm.ordinal` flattens it to one number.

  Matching is by the distinctive word — `Miragem`, `Astral` — never the whole
  phrase: eight of the ten have never been seen on a real sheet, so
  `Céu da Miragem` against `Céu de Miragem` would drop a realm out of every
  ordering in silence. The collector prints any realm the scale cannot place,
  so an unforeseen spelling is reported on the first run.
- **God and Evil are not a field; they are a skill's name.** The sheet has no
  row for the path — `Sagrado` and `Demoníaco` appear only as item names — but
  **Evil has `Erupção Demoníaca` and God has `Erupção Celestial`**, which is
  the player's own test and the one the parser uses. The page carries a second
  signal that agrees: path skills are prefixed `●`/`Φ` for God and `○`/`Ω` for
  Evil, the God ones also carrying the CSS class `--sage`. Across fifteen
  pages the two agreed every time, and the eruption is what is pinned, because
  a name the game shows outlives a class name a redesign can rewrite.

  Nobody mixes: fourteen of fifteen were wholly one or the other, and the
  fifteenth was mid-conversion with the path already decided. A character with
  neither eruption is **unknown**, never God by omission.

  Read it through the parser, not over the source: the page writes
  `Erup&ccedil;&atilde;o`, so `contains` on the raw HTML finds nothing and
  reports the whole market as pathless.
- **A rune is identified by its label and drawn by its id, and both matter.**
  Six slots is common, nine exists, and each slot pairs a rune with the skill
  it empowers. The level comes in two spellings on the same page — `Nv. 6` and
  `Nível 8` — and reading only the first drops every level 8, which is the
  band anyone filtering on runes cares about.

  The same rune has two item ids: `Áurea 5` is both `52179` and `200359`,
  serving byte-identical art. So `MarketIndex.runes` maps id to kind, and every
  comparison goes through it — matching on ids would count one rune as two.
  The art is worth fetching: unlike the pet eggs, each colour **and each level**
  draws differently, so the strip on the card is read before it is counted.

  *At least one rune of level 7+* took 93% of the market's dearest characters —
  a filter that leaves the market on screen teaches nothing. Three of them
  halves it, which is why the control asks for a quantity and offers no level
  below 7.
- **A pet is found by its id, because its name belongs to its owner — the
  exact reverse of the counted items, in the same table.** `38587` prints as
  *Ovo de Harpia* on three characters and as *GabirÚ* on a fourth, and
  `item_name`, `name` and `title` in the JSON all carry the nickname. Filtering
  by name would therefore miss precisely the people who own one, since naming
  the pet is what you do when you have it. The species does survive, on a line
  of the tooltip the JSON does not have — `Espécie: Ovo de Harpia` — but the id
  says the same thing and is already in the state, so the id is what
  `countedItemIds` holds.

  `Hércules` is the community's word; the game calls the species *Ovo Mascote
  Gigante Celestial*, and the Feiticeira's own Hero Saga names the pet "Gigante
  Celestial Hércules", which is what ties them together. Neither id was
  guessed — both were read off pages of characters on sale, and
  `test/fixtures/detail_330640.html` is a Feiticeira carrying **both, both
  renamed**, kept for exactly that reason.
- **Every pet egg shares one picture, so art beside a pet name lies.** `37905`
  and `38587` serve the same 32 px file, byte for byte — in the game the art
  belongs to the creature and the item is the egg it comes out of, and none of
  the two hosts publishes the creature (`/item/`, `/items/`, `/mob/`, `/pet/`
  and `pw_pets/` all answer 404). Two identical eggs beside two different names
  promise a difference that is not there, which is the same defect as naming an
  item without its number. The egg sits on the section header, where it means
  *mascotes* and is true; the rows carry names alone.
- **Presence filters; quantity marks.** The pets are a plain checklist that
  narrows the market, and not the counted items' *mark to show, type to
  filter*, because a pet is a yes or a no: there is no number to compare across
  characters, so a "show it" mark would add nothing that passing the filter
  does not already say. Two controls of the same shape mean different things
  one section apart, and that is the reason — quantity is worth showing, mere
  presence is not.

  It also needs no rule about classes: only the Feiticeira has combat pets, so
  asking for one narrows to her by itself.
- **A group's picture is named, never `ids.first`.** `MarketIndex.countedItems`
  holds the ids in the order the crawl met them, so two collections a week
  apart can disagree about which item a label's art shows, with nothing on
  screen saying it moved — the attribute-id hazard arriving through the
  sprite. `countedItemIcons` names it, and a test demands every grouped label
  have one.

  The same round added `countedItemNotes`, which says under the name what the
  number is made of. A total nobody can decompose is a total nobody can check:
  *Essência Dracônica* reads as a count of the essence unless the line says the
  raw one and the chest are in there.

  **And the art on the item host is not trustworthy for these.** `50264` (the
  essence) and `200325` (the chest) serve **byte-identical** files, which a
  chest and a consumable cannot both be. The names, though, are solid: read off
  MALZZIN's own page, `50264` is *Essência Dracônica* (11 of them) and `50265`
  is *Essência Dracônica Bruta* (2). Name from the market, and treat a shared
  sprite as the host having nothing rather than as two things being one.

- **`highestFame` was removed on 2026-09-22, and `fame` stayed in the index.**
  The order went; the field costs nothing, arrives free with the listing page,
  and taking it out of the contract would make putting it back a full
  collection. A retired order name in a month-old link falls through to
  `cheapest` in `_decodeOrder` — which is not politeness, since a
  `DropdownButton` whose value is absent from its own items throws.

- **A slider's track ends at the most anybody carries, and it reads the
  scope.** It was the 95th percentile of the whole market until 2026-09-22,
  for a measured reason — the relics top near 130 with a median of 16 to 22.
  The cure cost more than the disease: it made the top of the market
  **unaskable**, and the man with 290 relics is exactly who somebody is
  hunting. The Essência Dracônica made it obvious — a real maximum of 13 and a
  track that stopped at 4.

  Reading from `scope` rather than the whole index was the other half, and the
  old note's worry about the track resizing mid-drag does not apply: the
  slider reads `facetsFor(FacetDimension.owned)`, whose scope already excludes
  every owned filter, so this slider cannot move its own ceiling. A class can,
  and should — the essence tops at 13 across the market, 9 for Arcano, 8 for
  Guerreiro.

  **The `Chave da Sorte` pays for it, knowingly.** 875 carry one, the median
  carrier has 3, the top has 3977, so 655 of the 875 sit in the first 1.3% of
  its track. A log scale was offered and turned down on the owner's call:
  every millimetre being worth the same number is worth more than fine control
  on the one item shaped like that, and the chosen number is written out
  beside the track regardless.

  `IndexFacets.mostOwned(int)` was deleted in the same change. It answered the
  same question by id, and nothing called it — two readings of one number is
  how a slider and a card come to disagree.

- **The front page's news is a closed bar whose header is the latest entry.**
  It started open, and three entries ran to a thousand pixels: `FERRAMENTAS`
  began at y≈1740 on a 1400-wide page, two screens below the fold, so the site
  led with a newspaper instead of with what it does. Closed it is ~90 px and
  the tools start at y≈797. Nothing was dropped — tapping gives back exactly
  what was there.

  The header carries the latest entry's **own title and date**, which says more
  than the `3 recados` a closed panel used to show: a returning visitor can
  tell whether the thing inside is the one they already read. It is the only
  part of the page that changes by itself, which is what makes it worth a
  glance. The property that matters is that ninety pixels is ninety pixels at
  twenty entries — the Worker reads a twenty-message window and the open
  version had no ceiling at all.

  **It says `NOVIDADES DO PORTAL`, not `NOVIDADES`.** A bare word a few hundred
  pixels under the Perfect World mark reads as the game's own patch notes, and
  this site speaks for nobody but itself — the same line the permission to
  exist is drawn on.

  **The dot is the reason it earns a second look, and it must go out.** It
  lights while this browser has not opened the panel since the latest entry was
  published, and is marked on the way **open** — somebody who opens and shuts
  it has seen the title either way. The marker is read **once** per load, not
  per build: re-reading would clear the dot in the same frame that revealed
  what it was announcing. A dot still lit after it has been read teaches the
  reader to stop seeing dots, which is the failure the `novo` badge's expiry
  date exists to avoid.

  No art behind it, and that was decided by rendering four versions rather than
  by arguing. The logo repeats what the page header already shows 600 px above;
  the Destaques cards just above already carry a class portrait each, and the
  streamer strip just below carries the streamer's own art when there is one.
  The page is already full of art, and this bar is the one flat thing on it —
  which is why the eye finds it. Art here would compete with cards that do it
  better and say something by doing it.

  Its date sits **beside the label, not at the right edge**. It was on the
  right in the first version and landed on top of the art, unreadable — the
  same reason every card with both a picture and text on this page keeps the
  text on the half the picture does not own.

- **`VisitMemory` is `BrowserMemory` and takes its key.** It held one
  hard-coded `localStorage` key while the visit counter was its only user; the
  news dot needs a second, and a second copy of the same guarded three lines is
  how two stores drift apart. The rename came with the parameter because the
  old name stopped being true the moment it stored more than a visit.

- **A section is named for what its members have in common, never by listing
  them.** It was `Relíquias e chaves` until the Essência Dracônica joined it,
  and the owner then opened the panel hunting for a control that was already
  inside. A title that enumerates stops describing its contents the day one is
  added, and nothing on screen says so. It is `Itens da mochila` now.

  The same round answered a second question nobody had written down: **the
  checkbox never said what it did.** Ticking prints a number on every card and
  narrows nothing — the opposite of what a checkbox in a filter panel
  promises — and the minimum only exists afterwards. The anecdotes carry a
  `Mostrar no card` label beside theirs; these carried none at all.

- **A counted label can be several names and several ids, and binding it to
  the first one met loses the rest in silence.** `MarketIndex.countedItems`
  maps a label to **every** id the collection found under it, and
  `MarketIndex.countOf` is the only place the arithmetic lives — the card and
  the matcher both call it, for the reason `bestMatchFor` exists.

  Two different things forced it, and they are one correction. *Essência
  Dracônica* is **two items** in the game's database (`50264` and `63051`)
  wearing one name; and it is asked about as one number that the game spreads
  over three names — the essence, the raw essence (`50265`) and the chest
  (`200325`). `countedItemGroups` is label → the page names that feed it, and
  a plain relic is simply a group of one.

  The chest is counted on the player's call, taken against the
  recommendation: a chest is a container and not the thing, so it flatters
  whoever has not opened theirs. It is his market, and the reason is written
  next to the entry.

  **The comment that said `counted_items_test.dart` guarded this was wrong** —
  no test in that file ever detected two ids under one name, and the hazard
  was live the whole time. The guard is now `index_builder_test`, which pins
  both halves: two ids under one name are both counted, and a group adds up
  every name that feeds it.

  Two traps met on the way. The analyzer does **not** catch this widening:
  `Map<int, int>[]` takes an `Object?`, so `character.counts[listOfIds]`
  compiles and quietly answers `null` for everybody — the matcher was broken
  and `flutter analyze` was clean. And an id is still fine for **art**: a row
  needs one sprite and the label's items are one thing to a reader, so the
  sections draw `ids.first` and count through `countOf`. Naming a number off
  one id is the bug; drawing a picture from it is not.

  It cost no collection. The state file keeps the whole inventory by id, with
  the names in a shared table, so a new counted name is `--rebuild` — seconds,
  no network. `CollectedPage.version` is untouched on purpose: nothing about a
  stored page became unreadable.

- **A counted item is found by name, and the name is the identity — which does
  not contradict "the item name lies".** That rule is about worn equipment,
  where three weapons share the word *Dilacerador* and give 30, 40 and 70. For
  a consumable being counted there is no such ambiguity, and a name is the
  only thing that can find an item whose id nobody knows: the `Chave da
  Sorte`'s id was unavailable — no character in the fixture carries one and the
  item database wants a game-context cookie before it will search — so a table
  of ids would have had to guess, and a guessed id yields a filter that
  matches nobody while looking like an answer.

  `countedItemNames` is the list and `confirmedCountedItems` is the half a real
  page has been seen to print. The split is the deploy: a confirmed name that
  stops resolving is a bug and turns the suite red, while an unconfirmed one
  finding nothing is a fact about a market that changes every twenty minutes,
  and freezing the site for a sale would be the wrong trade. The collector
  prints one line per counted name at the end of a run, and that is where the
  question "does the Chave exist?" gets answered.
- **The relics lost their free-text minimum, and the slider below is a second
  life for the same idea, not its absence.** *pelo menos N* as a typed field
  went away on the player's call: a relic count is a number to compare, not a
  bar to clear, and *Mais relíquias* already sorts by exactly what is marked.
  What stayed is `minimumOwned` itself — query field, `tem=` link parameter,
  view-model setter and matcher branch are all still live, reached now through
  the slider under a marked item (`_slider` in `counted_items_section.dart`)
  rather than a typed box. Marking alone still narrows nothing — the slider
  starts at zero, which asks nothing — so a passage that once said the whole
  concept "went with it" would be describing a feature this repository rebuilt
  without updating the sentence.

- **Marking is not filtering, and they were one control until they had to be
  two.** A counted item answers two different questions: *how many does each of
  these carry* and *only show me who carries five*. While the number field was
  the only control, the first question could not be asked — seeing anybody's
  relic count meant demanding at least one and losing everyone else from the
  results. So the item is marked first (`SearchQuery.shownOwned`, a checkbox,
  prints the number on every card) and the minimum appears only after that.

  `shownOwned` is deliberately outside `isEmpty` and outside the count of
  filters in force, for the same reason `order` is: it is how the list is read,
  not something asked of the market. A minimum implies its own item is marked —
  a card that will not say why a character passed is worse than one that says
  nothing — and unmarking takes the minimum with it, because a filter in force
  on an item the card no longer names is a result nobody can explain.
- **The anecdotes have the same checkbox, and unmarking has to undo whatever
  was forcing the line.** Three things put the number on a card — the mark, a
  minimum, and ordering by it — so the box is ticked by `showsAnecdotes` rather
  than by its own field, and unticking it clears the minimum and drops the
  order back to cheapest. Without that the box comes unticked with the number
  still on screen, which is a control that visibly does not control what it
  names.

  In a link it rides in `mostra`, whose value `anedotas` is reserved for it —
  `mostra` means "what the card prints", and a second parameter for the same
  idea would be worse. Nothing can collide: every counted item is named
  `Relíquia …` or `Chave …`.
- **Ordering by something counts as asking for it.** The card's rule is that
  it states what answered the question, and a sort is a question: with the list
  ordered by anecdotes, the count is *why* a card sits where it does, so the
  line is drawn without any minimum being set. Requiring a filter as well —
  only to see the number — would throw away every result below the cut. That is
  `SearchQuery.showsAnecdotes`, and the grid that sizes the cards reads the
  same getter, because a card taller than its tile is clipped and one shorter
  floats in a hole.

  The line carries the share as well as the pair: `1265 de 2756 · 46%`. The
  total is the same number for everybody, so the fraction is the only part that
  separates one character from another, and nobody divides in their head while
  scanning forty cards.
- **The two new orders read the character's page, and one of them needs the
  marks to mean anything.** *Mais anedotas* is straightforward. *Mais
  relíquias* adds up the counted items that are **marked** — the market has
  three of them and an order that picked one on the visitor's behalf would be
  ordering by a question nobody asked. So it is offered only while something is
  marked, and unmarking the last one puts the order back to cheapest rather
  than leaving the list sorted by a number that is the same for everybody.

  Both tie constantly — hundreds of characters carry none — so both fall back
  to the price, which is the question the default order exists to answer.

  `_OrderPicker` always offers whatever is in force, even when it makes no
  sense here: a `DropdownButton` throws when its value is absent from its own
  items, and `ordem=mostOwned` in a month-old link with nothing marked is
  exactly how that happens. Same trap the class and item dropdowns already
  guard against, arriving by a different door.
- **`counts` carries an explicit zero, and that costs a second pass in
  `IndexBuilder.build`.** "Carries none of them" and "the page was never read"
  have to be different on screen: the first prints `carrega 0` and the second
  prints no line at all. They were the same empty map until the zeros were
  filled in, and they cannot be filled on the way in — a counted name is
  resolved the first time the crawl meets it, so a character read before anyone
  was seen carrying the relic does not yet know the id to write a zero under.
  `_readCounts` holds the same map objects the characters hold, so finishing
  them there finishes theirs.
- **The collector's state file is stamped, and an unstamped entry is refetched
  rather than adapted.** `CollectedPage.version` is what makes a re-collection
  happen by itself: an entry written before the anecdotes existed cannot be
  patched into one that has them, so it is dropped on load and its page is
  fetched again. The stamp is deliberate rather than "is the anecdotes key
  missing?" — a page may legitimately have no anecdote panel, and that
  character would then be re-fetched on every run for ever.

  It has one consequence worth guarding, and it is guarded: right after such a
  change `--rebuild` has nothing left to build from, and writing the index
  anyway would replace a good market with an empty one — which reads exactly
  like everybody having left. It refuses and says to run `--resume` instead.
- **Names in the state file live in one table, not in every character.** The
  same three hundred item names repeat across 950 inventories; written out per
  character they would be most of the file and none of the information.
  `itemNamesOf` builds the table on save and `CollectedPage.fromJson` takes it
  back on load — so the two halves have to be written together, and the round
  trip is pinned by `collected_page_test`.
- **Equipment lives in the page twice, and the richer copy is the wrong one.**
  The inventory panel's `<h4>Equipamento</h4>` section holds real JSON per item
  in a `data-item` attribute — and it is a trap. It carries **no slot number**,
  and it lists 31 items where 14 are worn, spares included. The paper doll
  (`ul.character-equip--list`) is the only place that says what is on the
  character, so `detail_parser.dart` reads it and ignores the JSON entirely.
- **Do not try to zip the tooltip onto the JSON addons. It does not line up.**
  It is the obvious idea — the JSON gives `{"id": 2974, "effect": 70}` with no
  name, the tooltip gives `➜ Nível de Ataque +70` with no id, and the first
  eight pairs match perfectly. Then it breaks: the weapon in the fixture has
  **14 JSON addons and 11 tooltip lines**, because the JSON also counts the
  refine bonus (`id 1745, effectBonus 12`) and each socket stone (`id 478`,
  twice) as addons, while the tooltip renders those elsewhere. The three extras
  sit at positions 8, 9 and 10 — in the middle — so the zip does not fail, it
  quietly renames every attribute after the eighth to its neighbour.

  The tooltip alone has everything: name and refine in the `<strong>` title,
  stones as the 16 px images, bonuses as `➜ Name +Value`. One source, no join.
  Attributes are therefore keyed by **name**, and that is deliberate.
- **The item name lies; the attribute does not.** Three weapons share the word
  *Dilacerador* and carry Attack Level 30, 40 and 70 — the 70 one sells for
  1000 TCC and the 40 ones for 90. That is the whole reason this project
  exists, and it is a warning against any feature that filters or groups by
  name.

  The cure in the UI is not to hide names but to **never show one without its
  number**: the weapon dropdown labels every entry `name · +70`, and spells out
  `+70 nível de ataque · 3 personagens` on a second line. Anything that lists
  items has to carry the attribute along, or it hands back the same confusion
  the tool was built to remove. Because of that, the terse label is what the
  closed field shows — the number is the one part that must never be the piece
  that gets ellipsized.
- **Every class has its own weapons, and its own best one among them.** There
  is no single "+70 weapon": there are seventeen, one per class. So an item
  dropdown that ignores the chosen class is wrong twice over — the entry you
  want is buried among sixteen you can never equip, and nothing stops you
  pairing Guerreiro with a Mago weapon, which returns zero results and explains
  nothing. `IndexFacets.itemsIn` takes a `characterClass` and its cache is
  keyed by slot **and** class; `SearchViewModel.setClass` drops any chosen item
  the new class never wears. Any future dropdown over items inherits both
  duties — and any prose that reasons from the *Dilacerador* alone is reasoning
  about one class out of seventeen.
- **An attribute the site cannot name is printed as its number.** The real page
  contains `➜ Atributo #3818 +13`. Do not invent a label and do not drop the
  row — carry `3818` through and show what the site shows.
- **`Movimento m/seg. +1036831949` is a float wearing an integer's clothes.**
  `1036831949` is `0x3DCCCCCD`, the 32-bit float `0.1`. The site prints the raw
  bits for that attribute, so a `≥` filter on it compares nonsense to nonsense.
  It is left as the site shows it; if it ever needs fixing, the fix is
  reinterpreting the bits, not clamping the number.
- **Rank is the stars in the item's name, and the site publishes it nowhere
  else.** No field in the HTML, none in the item JSON, and the word "Rank"
  appears exactly once on a whole character page — as flavour text on a bag
  item. The rule (no stars is rank 1, `★★★` is rank 4) came from the player,
  and `rankFromName` applies it. Checked across all 538 collected items: stars
  are always a prefix, never elsewhere, never more than three.

  Two dead ends worth not repeating: `weapon_level` in the item JSON is 17 for
  every common endgame weapon including one that gives **zero** attack level,
  so it is a crafting tier and not a quality rank; and `require_level` is
  60/80/100/105, which is not the scale either.

  Rank is **independent of attack level** — ★★★Dilacerador Raivoso gives 70 and
  ★★★Geada Tardia gives none, both rank 4 — so a rank filter is not an
  attack-level filter in disguise, and neither substitutes for the other.

  It needed no collection: the stars were already in the index, spelled
  differently. When a new attribute of an item is asked for, look for it in
  what is already stored before reaching for the crawler.
- **An attribute's id is a position, and the position is not stable.**
  `IndexBuilder` numbers attributes with `putIfAbsent(name, () => length)` — in
  the order the crawl happens to meet them — so two collections a week apart
  disagree about what attribute `0` is. Nothing inside one index notices;
  everything is consistent with itself. What it breaks is anything that outlives
  a collection, and the first such thing was the **shared link**: `c=10~0~70`
  opened filtering `Feitiço da Purificação` where it had meant `Nível de Ataque`,
  with the right count on screen and no error anywhere.

  So `search_query_url.dart` writes the attribute **by name** and resolves it
  against the index on arrival, and a name this collection no longer has drops
  its criterion rather than falling back to attribute zero. Everything else in a
  query was already stable — class names, cultivations, combo names, game item
  ids. The attribute was the one hole, and any future store of a query outside
  the app inherits the same duty.

  The link's separator is `~` and not `:` for a reason worth keeping: `Uri`
  escapes a colon and escapes the percent signs of a hand-encoded name, so
  `Nível de Ataque` came out `%3AN%25C3%25ADvel%2520de%2520Ataque%3A` — correct,
  and gibberish to the person deciding whether to click.

- **The 70 weapon is almost always rank 4 and refined to +10 — 204 of 205.**
  Which kills the obvious preset: `refino +10` returns 597 of 830 and
  `rank 4 na arma` 594, because they ask "do you refine?", which nearly everyone
  does, rather than "do you have the weapon", which is the question. A chip that
  leaves three quarters of the market on screen teaches nothing. `presets_test`
  therefore demands each preset cut the market **at least in half**; the first
  bar, "narrows at all", passed both bad ones.

- **In `flutter_test` every glyph is a square of the font size.** So a chip
  reading `Arma de 70 até 500 TCC` measures 286 px in a test and about 150 in a
  browser. Two consequences, both met the hard way: a horizontally scrolling row
  builds fewer items than it will in the app, so `find.text` misses one that is
  plainly on screen in real life; and a `Row` that fits everywhere overflows in
  a test. Widen `tester.view.physicalSize` or assert on something else — but
  check which of the two it is before "fixing" a layout that was never broken.

- **Marcellus draws Roman figures, so no number may use it.** Its `1` has no
  flag and its `0` is barely an `O`: `150 TCC` reads `I5O TCC`. The display face
  is for the headline and tool names only, and `PWTheme.display` says so. Every
  price, count and attribute stays on Roboto — they are numbers somebody is
  deciding money on.

  **A regra valia no app e não nos guias, e o primeiro título com um algarismo
  pagou por isso.** `web/guias/estilo.css` põe Marcellus em `h1`, `h2` e `h3`,
  portanto *Quanto custa uma runa nível 10* saiu **nível IO** — apanhado a
  olhar para a página renderizada, nunca por teste. A folha tem agora
  `.algarismos`, que devolve o número à pilha do sistema dentro de qualquer
  título. Nenhum título anterior tinha tido um dígito, que é porque a falta
  nunca se notou.

  E o diagnóstico custou mais do que a correcção: a folha corrigida já estava
  servida e o browser continuava a aplicar a antiga, porque um cache-buster no
  endereço da *página* não toca no `estilo.css`. O que separou os dois casos
  foi ler o CSSOM — `document.styleSheets` não tinha a regra enquanto um
  `fetch` do mesmo ficheiro já a trazia.

  Accented capitals were checked against the file before
  adopting it (Á À Â Ã É Ê Í Ó Ô Õ Ú Ü Ç all draw).

- **Icons come from two hosts, neither of which is the marketplace.** Class art
  is `theclassic.games/assets/img/pw_roles/occu_<occupation>.png` (100×100) and
  item art is
  `pwdatabase.theclassic.games/assets/img/vtheclassicpw187/<itemId>.png`
  (32×32). Both are named by numbers the index already holds, so
  `fetch_icons.dart` needs no crawling to know what to ask for, and it skips
  files already on disk — a re-run after a collection costs only what is new.
  `ItemIcon` and `ClassIcon` fall back to an empty box of the same size: an
  item that entered the market since the last fetch leaves a gap, never a
  broken layout.
- **The number must never be the part that gets ellipsized.** In a 340 px
  panel an item name eats the line, and the attack level is exactly what the
  name cannot be trusted to tell you. The closed item field lays out icon,
  name (ellipsizing) and the attack level pinned right — not one string. Same
  rule anywhere an item is named next to its number.
- **Routing belongs to `MaterialApp`, never to a `Navigator` under it.** A
  nested Navigator moves between screens perfectly and never touches the
  address bar: the filter had no link of its own and the browser's back button
  left the site instead of going home. Both looked fine in a screenshot. Check
  a navigation change by reading `location.href`, not by looking at the page.

  Flutter web's default strategy writes the route after a `#`, and that is
  wanted here — GitHub Pages serves files, so `/filtro` would 404 while
  `/#/filtro` is the same `index.html`. Do not call `usePathUrlStrategy`
  without adding a 404 fallback first.
- **`<use>` renders into a shadow tree, so your CSS never reaches inside it.**
  The war marker on the map is a circle and two strokes; `.selo-guerra circle
  { fill: var(--guerra) }` was in the stylesheet and the circle still came out
  black, because a `<use>` of a `<symbol>` clones its content into a shadow
  tree that outside selectors cannot cross. Only inherited properties get in,
  and `fill` alone would have painted the strokes too. The fix is a plain `<g>`
  template plus `cloneNode(true)` — real nodes in the document, where the
  selector applies — positioned with `transform: translate() scale()`.

- **The top of a shape's bounding box is usually not inside the shape.**
  Anchoring a crest at `ymin` put a third of them in the neighbour's territory:
  the 52 outlines are irregular and several start in a spike. `ancoras.py`
  scans by scanline instead, and it needed two more corrections that are worth
  knowing before writing anything similar. Stopping at the *first* height that
  fits is too early — territory 7 only has width in its left tip at y=65 and
  opens up two pixels lower, so the search collects the candidates in the top
  band and takes the one nearest the territory's centre. And the number is
  already there: at 23 px, **34 of the 52** crests landed on top of their own
  number, so the crest is sized by the band *above* the number, and in the
  eight tightest territories the number yields 1–9 px. That position was never
  sacred — it came from "deepest point of the shape", not from the game.

- **What scrolls must be the full width, and the width cap goes inside it.**
  The home had a 1040-wide `ListView` centred in the window, and a wheel event
  lands on whatever sits under the pointer: out in the margins that was the
  background, so **the page did not scroll at all** with the mouse on the
  right. It reads as a broken site, not as a layout choice, and that is how it
  was reported.

  The scrollbar hugging the column instead of the window's edge was the same
  fact wearing a different face — Flutter draws its own bar at the edge of the
  *scrollable*, not of the window, because the `<body>` never scrolls here.
  One change fixes both.

  Two things it drags along: a `ListView` stretches its children across and a
  `Column` centres them, so the inner column needs
  `crossAxisAlignment: stretch` or every full-width child shrinks to its own
  content; and the `shrinkWrap` that used to sit there stops being needed once
  the list fills the viewport.

  `first_fold_test` pins it by sending a `PointerScrollEvent` at 40 px from
  the right edge and asserting the offset moved — the only shape of test that
  would have caught it, since every gesture a test normally makes lands in the
  middle.

- **A largura que acende um breakpoint não é a largura que o widget recebe, e
  a barra do topo partiu-se nessa diferença.** `Cabecalho.larguraMinima` é 772
  px de **janela**, mas entre 680 e 1279 a home prende o conteúdo a 780 px e
  ainda lhe tira as margens — portanto a barra passa a desenhar-se "larga" com
  bastante menos de 772 px disponíveis. Três pílulas cabiam nessa folga por
  sorte; a quarta, *Guerras*, transbordou 62 px, e o `Spacer` que as empurrava
  para a direita era metade da causa, por ser um `Expanded` que reclama todo o
  espaço livre e nunca deixa a fila encolher. É `spaceBetween` mais um
  `Flexible` com rolagem horizontal agora, para que nenhuma secção futura possa
  voltar a partir a barra.

  **O primeiro teste que escrevi para isto deu verde e não valia nada**, e a
  forma é a de sempre: media a *janela*, montando o `Cabecalho` sozinho num
  `AppBar` a 772 px, portanto media o único número que não é o que a barra
  recebe. Um teste de largura tem de varrer a largura **disponível** — e ir
  abaixo do limiar, não parar nele.

- **Judge layout on the published site, not on `localhost`.** On this machine
  every page served from `localhost` renders shifted right, with a band of
  empty space on the left. The same build on GitHub Pages, in the same Chrome,
  is correct. It is environmental and none of it is the app's: a forty-line
  static HTML page with a CSS-centred box, no Flutter at all, is shifted too.
  Six different ports made no difference, and page zoom was 100%.

  So: iterate locally for behaviour, and push before judging anything visual.
  The CI round trip is about three minutes.

  **The technique that ended a long wrong hunt is worth keeping.** Screenshots
  arrive resized, which silently invalidates every pixel measurement taken from
  them — three conclusions were drawn and discarded that way. Instead, draw a
  line at `MediaQuery.width / 2` inside the app and screenshot that. It lives
  in the same coordinate system as everything else, so it scales with the image
  and survives any rescaling. It ran through the middle of the logo, which
  proved Flutter was centring correctly and moved the search off the layout in
  one step. Reach for it first.

  **A link can be correct on the published site and 404 on this machine, and
  the direction that matters is the inverse one.** The guides are linked
  extensionless — `/guias/inicio-rapido` — because GitHub Pages resolves that
  path to `inicio-rapido.html` on its own. `python3 -m http.server` does
  nothing of the kind and answers 404 for the same href, which reads exactly
  like a broken link while editing locally. The dangerous move is "fixing" the
  href to silence that local 404: the fix would be guided by a server nobody
  visits the site through, and it would break the one that matters.

  **`tool/servir.py` existe para o engano não chegar a acontecer**, e foi
  escrito a 10/11/2026 depois de o dono perguntar se as URLs dos guias tinham
  ficado por ligar — tinham sido ligadas, e o que respondia 404 era o módulo
  do Python. Ele copia as três resoluções do Pages — o ficheiro exacto,
  `caminho.html`, `caminho/index.html` — e serve sem cache, que é a outra
  razão para não usar o módulo simples. Medido no dia: **dezassete endereços,
  zero diferenças** entre ele e `portalpw.net`, contra sete 404 do
  `http.server` nos mesmos guias.
- **A rebuilt Flutter web app keeps serving the previous bundle, and it looks
  exactly like a change that did not compile.** The file on disk is new, the
  md5 served matches the md5 on disk, and the browser still runs yesterday's
  code. An hour went into a responsive layout that had been correct the whole
  time. **Serve the build on a port you have not used before**, and when a
  change refuses to appear, prove it with a loud temporary marker (an app bar
  in `PWColors.danger`) before touching the code again.

  **It is not the service worker.** That was the first diagnosis here and it
  was wrong. Since Flutter 3.35 the default `--pwa-strategy` emits a 784-byte
  worker whose entire body unregisters itself and re-navigates every client; it
  has no `fetch` handler and caches nothing. Verified on 3.44.8 and against the
  published site. So do not reach for `--pwa-strategy=none` — it emits an empty
  file, which is strictly worse, because it drops the cleanup that evicts a
  legacy worker from a returning visitor's browser.

  What actually goes stale is the plain HTTP cache — and **it is four hours,
  not ten minutes.** GitHub Pages sends `cache-control: max-age=600` on every
  file and gives no way to change a header, but that is only what the origin
  says. Measured on the live site on 2026-08-17, right after a deploy:
  `index.html` comes back `max-age=600`, and `flutter_bootstrap.js` and
  `main.dart.js` come back **`max-age=14400`**. Cloudflare's Browser Cache TTL
  defaults to four hours and overrides the origin unless it is set to "Respect
  existing headers".

  It matters more than it looks, because `flutter_bootstrap.js` asks for
  `"main.dart.js"` with **no version query** — checked in the served file. So
  the URL never changes between builds, and a visitor who opened the site in
  the last four hours runs the old app with the new data: the index is fetched
  with `?t=<millis>` and is always fresh, so the page shows today's numbers in
  yesterday's interface, which looks like a deploy that half worked. It is how
  a shipped change was first judged missing on 2026-08-17; the bundle on the
  server was already correct, byte for byte.

  **Fixed on 2026-08-17**, and the fix is one setting: Cloudflare → Caching →
  Configuration → Browser Cache TTL → *Respect existing headers*. Measured
  afterwards, `index.html`, `flutter_bootstrap.js`, `main.dart.js`, the assets
  and the guides' CSS all come back `max-age=600`. If a deploy ever seems not
  to arrive again, measure that header first — if it is back at 14400, the
  setting was changed, and nothing in this repository can cause that.

  **The md5 comparison does not work on a page that contains a `mailto:`.**
  Cloudflare's email obfuscation rewrites the address into
  `/cdn-cgi/l/email-protection#<token>` and injects a decoder script — and the
  token differs on every response, so the served bytes never match the build
  and two consecutive requests do not match each other. On `/guerras/` that
  read as "the deploy did not arrive" while the page was already correct.
  Diff the two files instead of hashing them, or grep for the specific thing
  the deploy was supposed to add.

  To check a deploy, clear the browser cache rather than reloading: a
  cache-buster on the page URL does not touch the scripts, which is what made
  the bundle look stale while it was already correct on the server. The index JSON
  escapes this because `IndexRepository` appends `?t=<millis>`; that
  cache-buster is why the data is never the stale part, and it is why it must
  stay.

  **That trick does not transfer to Supabase, and it fails loudly.** PostgREST
  reads every query parameter it does not recognise as a filter on a column of
  that name, so `?select=...&t=1755...` answers `PGRST100`,
  *"failed to parse filter"* — no rows, no map. The equivalent there is
  `fetch(url, {cache: 'no-store'})`, which is what `web/guerras/index.html`
  uses. Supabase sends no `cache-control` at all on a REST read, so something
  has to say it.

  Since the site moved behind Cloudflare this is fixable after all — a cache
  rule can override the browser TTL that GitHub sends. If the ten minutes ever
  becomes a real complaint, that is where the fix lives, not in the Flutter
  build.
- **The custom domain and `--base-href` are one change, not two, and between
  them the site is broken.** `portalpw.net` serves from the root, so the build
  takes the default `/`; on `duhfadel.github.io/pw-market-filter/` it needed
  `--base-href "/pw-market-filter/"`. Deploy either half alone and every asset
  404s while `index.html` still loads, which looks like a broken build rather
  than a misconfigured path. Order: DNS first, then the domain in the Pages
  settings, then the flag — and if the custom domain is ever dropped, the flag
  has to come back in the same breath.

  **Cloudflare's proxy has to be off while the certificate is issued, and on
  afterwards.** Orange cloud and GitHub cannot validate the domain, so it never
  issues one and the site answers with an HTTPS error that says nothing about
  DNS. Grey cloud — "DNS only" — until the padlock works, then orange.

  It is orange now, with SSL/TLS on **Full**. Not Flexible, which redirects in
  a loop forever; and deliberately not Full (strict), which would validate
  GitHub's origin certificate and so would take the site down if a renewal ever
  failed behind the proxy — the one failure mode this arrangement is known to
  have. On Full, visitors keep Cloudflare's edge certificate either way.

  What the proxy bought, beyond the padlock: the site is served from Brazil
  instead of `x-github-edge-region: fra`, the browser cache TTL becomes
  changeable, and Web Analytics is injected at the edge, which is why there is
  no beacon script in `web/index.html` and should not be one.
- **When the app looks the wrong size, measure `flutter-view`, not the
  screenshot.** Everything is drawn into a canvas, so the DOM has nothing to
  inspect and the eye has nothing to check against — and screenshots arrive
  resized, which is the trap recorded above. The one number that settles it is

  ```js
  document.querySelector('flutter-view').getBoundingClientRect().width
  ```

  against `window.innerWidth`. A ratio of 1 means the layout is right and the
  problem is elsewhere; anything else is the engine sizing its view wrong, and
  no amount of layout code will fix it.

  It earned its place immediately. The filter looked broken at 390 px — text at
  twice its size, cards running off the right edge — and the ratio said 2.00:
  a 780 px view inside a 390 px window. But the layout was never wrong.
  **Nudging the viewport by one pixel, 390 to 391, takes the ratio straight
  back to 1.00**, and no layout bug is fixed by one pixel. It is the engine
  losing a resize race in Playwright's emulation, where the viewport shrinks to
  phone size while the real window stays 1422 wide.

  So the doubling is a property of the harness, not of the app, and the test
  for it is the nudge. What it cannot tell you is how a real phone behaves,
  which loads once at its own size and is never resized — that still needs a
  real phone.
- **A `catch` that exists to keep a feature quiet will also keep its bugs
  quiet.** `VisitRepository` swallows exceptions on purpose: a counter must
  never take the page down. `shared_preferences` was storing the "already
  counted today" flag, and on the web build it wrote to neither `localStorage`
  nor IndexedDB — it threw `MissingPluginException`, which is an `Exception`,
  which the catch absorbed. The counter silently counted every reload and the
  test suite was green, because the tests used the package's own in-memory
  mock, which works perfectly.

  Two things came out of it. `localStorage` is now reached directly through
  `package:web`, behind the same conditional-import split the collector uses
  for `dart:io` (`visit_memory_stub.dart` for the VM, `visit_memory_web.dart`
  for the browser) — fourteen transitive packages to reach a one-line browser
  API was a bad trade even while it worked. And **a storage layer is not proved
  by a passing test**: open the built page and read `localStorage` in the
  console, or query the table and reload twice.
- **The card was made calmer by taking things away, and the one thing added
  back was the art.** It had gold on the price, red or blue on the path, red on
  the item name, teal on the attribute and six saturated rune icons — nothing
  led, so everything competed. What fixed it: the rune strip lost its heading
  and its row of numbers (the level rides the corner of each icon); the item's
  grade became a dot instead of colouring the whole name; the numbers moved
  into one right-hand column; and the class portrait went from 38 px to 52,
  because it is the best art the game gives and it was a thumbnail.

  Two of those had to be corrected against a mockup before they shipped.
  Putting the realm under the portrait broke `Céu Majestoso V` into three tiny
  lines — worse than the line it replaced — so the realm stayed in the right
  column. And the path badge beside the nickname stole enough width to
  ellipsize every name in the grid; it lives on the stat line now, where it
  sits with the other facts about the person instead of competing with the two
  the card exists for.

  **A `Spacer` beside a `Flexible` splits the free space with it.** That is how
  the badge crushed the nicknames to `NI…` — the name needs `Expanded` and no
  Spacer at all.

  The rune strip is a `FittedBox`, not a `Row` that hopes: ten runes overflow
  the card, and wrapping to a second line would make one card taller than its
  tile, which a single grid height cannot express.
- **The three class arts have their faces about a fifth of the way down, not
  at the centre.** `Alignment.center` looked right for a year of half-width
  cards, because their art box is tall enough that the crop reaches the face
  anyway. The first full-width card turned the box into a 600×110 letterbox and
  the band landed on the priest's skirt. `Alignment(0, -0.6)` matches where the
  faces actually are. Replacing an image means checking this again — and
  checking it on the *widest* card, which is where a bad crop shows first.
- **At zero results the faceted form forgets what it is asking, and that was a
  dead end.** The exclusion rule below is right, and it has one failure mode:
  when nothing passes, *every* control's scope is empty, so the option lists
  are empty, sections that hide on an empty list disappear, and the price hints
  collapse to `0 — 0`. A weapon could be filtering the market with no weapon
  dropdown anywhere on screen, and the only way out was *limpar tudo*, which
  throws away the parts you wanted to keep.

  **The chips are the fix**, not a decoration: `activeFilters` builds them from
  the query and never from the market, so a filter in force always has a way
  out, one at a time. Marking a relic or the anecdotes gets no chip — it prints
  a number and narrows nothing, the same reason it stays out of `isEmpty`.

  The same emptiness **crashed the panel**, and the path there is ordinary:
  choose a weapon, set a price nobody meets, change class. The class list has
  no items while the value is `Guerreiro`, and `DropdownButton` asserts on a
  value absent from its own items. Every list must therefore carry whatever is
  chosen, whatever the scope says — the guard the order picker already had,
  arriving through a different door.
- **"Does this class wear this piece?" is a question about the game, not about
  the current results.** `setClass` asked it of the filtered scope, so a price
  range narrow enough to exclude every Guerreiro wearing the weapon made the
  empty answer read as *Guerreiro does not wear it* — and the weapon was
  dropped without a word. It asks `allFacets` now. The behaviour it exists for
  is unchanged: changing class still drops what the new class cannot wear.
- **Every control reads its options from the characters that pass every filter
  but its own.** Choose Portal de Nuema and the class list drops from
  seventeen to sixteen — no Paladino wears it — the level range collapses to
  105–105, and the cheapest price becomes 450. A form of independent dropdowns
  offers combinations that return nothing and gives no hint which choice
  emptied the result.

  The exclusion is not an optimisation, it is what makes a choice reversible:
  include a control's own dimension and picking Guerreiro leaves the class list
  offering Guerreiro alone. `SearchQuery.without(FacetDimension)` and
  `SearchReady.facetsFor` are the whole mechanism, and `faceted_test.dart`
  pins both halves — that a choice narrows the others, and that it never
  narrows itself.

  The item slots share one dimension rather than owning fourteen. Narrowing the
  helm list by the chosen weapon is right; letting the helm narrow the weapon
  list too would have each control hiding options because of its siblings.

  One exception: the attribute vocabulary comes from `allFacets`, the whole
  market. An attribute list that shrinks while a minimum is being typed removes
  the very entry that says the attribute exists.
- **A collapsed filter section must show what it is hiding.** The slot groups
  start closed except the weapon, and the header carries a count of the slots
  being filtered inside. Without that count, a closed section can hold a
  condition in force with nothing on screen saying so, and the results look
  wrong for no visible reason.
- **A criterion may name no attribute, and that is the point.** "Any attribute
  above 70" mixes attack level with HP and means nothing, so the *minimum*
  needs an attribute. But "a rank 4 weapon at +11" is about the piece itself,
  and while every criterion was forced to name an attribute it could not be
  asked at all. `ItemCriterion.attributeId` is nullable for that reason.
- **The card and the filter must read one rule.** `bestMatchFor` in
  `matcher.dart` is what the results card calls to say *which* piece answered a
  criterion, and it shares `_satisfies` with the filter itself. The card
  originally reimplemented the test inline; a card naming an item the filter
  did not accept is worse than a card naming nothing.
- **Slots have no names in the HTML.** The paper doll gives
  `data-item-type="slot-10"` and nothing else — no `aria-label`, no title, no
  CSS rule naming it. `lib/market/slot_names.dart` names the seven that the
  data makes unambiguous; the rest fall back to `Slot N` plus the commonest
  item found there, which is derived from the index and therefore always right.
  Do not guess the missing ones from PW conventions — slot numbering here does
  not match the standard client's.
- **A `GridView` tile cannot size itself, so the card's height follows the
  criteria.** `mainAxisExtent` is one number for every tile. Fixed at the
  tallest case, a card with no matched items sits in three times its own height
  of empty space — which is exactly how it first shipped. See `_Grid`.
- **`TextFormField(initialValue:)` reads its argument once and then ignores
  it.** A field written that way keeps whatever was typed after "limpar tudo"
  empties the query, so the screen shows a filter that is no longer in force,
  with nothing to warn you. `NumberField` holds a controller and re-syncs only
  when the incoming value stops agreeing with the text — comparing parsed
  values, not strings, so typing `07` does not jump the caret.
- **Changing a criterion's slot can orphan its attribute.** The attribute list
  is rebuilt per slot, and a `DropdownButtonFormField` whose value is absent
  from its own items throws. `CriterionRow` falls back to the new slot's
  commonest attribute on the way through.
- **A repeated attribute reduces differently depending on which attribute it
  is, and the parser must not decide.** One item can list `HP +500`, `+150`,
  `+150` — one pool, 800 HP, so it totals. The same item can list
  `Nível de Ataque +70` and then `+1` — a principal and a minor roll, and the
  weapon is a **70**, not a 71. Summing there is not a rounding error: it sorts
  that weapon above every genuine 70 in the dropdown and labels it with a
  number no other copy has.

  So `ParsedItem.attributes` is a `Map<String, List<int>>` holding **every
  occurrence in tooltip order**, and `IndexBuilder.attributeRules` reduces —
  `principal` (the largest line) for Nível de Ataque, Defesa and Guarda,
  `total` for everything else, which is the safe default for an attribute
  nobody has classified yet.

  The reason the split matters is cost, not tidiness: the collector's state
  file keeps the occurrences, so changing a rule is
  `dart run tool/collect.dart --rebuild` — seconds, no network. Reducing inside
  the parser made the first correction cost a fresh crawl of all 771 pages,
  which is how this rule was learned.
- **The app is web, so `lib/` must never import `dart:io`.** The parsers are
  pure Dart precisely so the tests can call them and the app can share the
  model; every socket and file lives in `tool/`. A stray `dart:io` import in
  `lib/` does not fail `flutter test` — it fails only when you build for web,
  far from where the mistake was made.
- **The site's own item filter is a shell with nothing behind it, and it fails
  in the way that looks like success.** `/pw187/advanced_item_list` returns
  `[]` and `/pw187/item_filter` returns zero roleids — those are obvious. The
  trap is `/pw187/advanced_filter?item_ids=50206`, which answers **200 with a
  long list of roleids** and looks exactly like a working bulk item search.

  It is not. It **ignores the parameter**: measured on 2026-08-10, three
  different weapons each returned the identical set of **842** roleids, which
  is also what the endpoint returns with no filter at all — and 842 is more
  than the 770 the listing page had, so it is not even the live market. Believe
  the comparison, not the status code. `advanced_filter` does work for level,
  price and class.
- **There is no bulk source for equipment. One page per character is the
  method, and it is not for lack of looking.** Probed and 404: `api/characters`,
  `characters.json`, `export`, `api/marketplace/pw187`. No `robots.txt`, no
  sitemap. What makes this affordable is not a shortcut but never repeating
  work — the listing is one request for everybody, and the state file means a
  refresh fetches only role ids never seen.
- **The listing page is the cheap half.** One request returns all 779 cards,
  server-rendered, with `data-roleid`, `data-price`, `data-level`,
  `data-occupation`, name, class, cultivation and fame. Only the per-character
  gear needs the slow walk. Never re-fetch the listing per character.
- **Fetch `/pw187/details/<roleid>`, never `/details/pw187/<roleid>`.** The
  listing's own links use the second form and it answers **302**, redirecting
  to the first. Following it doubles the request count for the whole
  collection — and a rate limiter counts redirects, so the wasted half also
  buys you half the budget's worth of block risk. Copying the href off the page
  is the natural mistake; the canonical URL is the one to use.
- **The server gzips, and you have to ask.** A detail page is 1.13 MB plain and
  **116 KB** compressed, arriving in two thirds of the time. Dart's
  `HttpClient` sets `autoUncompress`, so the only thing needed is the
  `Accept-Encoding: gzip` header and the bytes stay transparent.
- **A refresh is not a collection.** What changes minute to minute is *who is
  on the list*, and the whole list — with price, level, class, fame and
  cultivation — arrives in one request. A character's gear does not change
  while he is on sale. So `--resume` against an existing state is the refresh:
  one listing request, detail pages only for role ids never seen, and
  `pruneTo` forgets whoever left. Forty minutes is the price of the first pass
  only; after that an update is seconds. Anything that re-fetches all 770 to
  pick up a handful of new listings is doing forty minutes of work for ten
  seconds of news.

  What this deliberately does not catch is a seller re-gearing a character that
  stays listed. If that turns out to matter, the fix is an age per entry and a
  slow re-check of the oldest — not a full crawl.
- **A loose assertion in the parser passes with the parser reading half the
  page.** `isNotEmpty` on the item list is green when 14 items come back as 1.
  Assert exact numbers against the fixture: 779 cards in the listing; 14
  equipped items on Leandrim; weapon `50206`, refine `12`, stones
  `[51112, 51112]`, addon `2974 = 70`.
- **Zero results is an answer, not an error.** "Nobody has a +70 weapon under
  500 TCC" is the most valuable thing this tool can say. It gets its own state
  and its own test, and it is never styled as a failure.
- **A stale index looks exactly like a fresh one.** Prices move; a perfect
  filter over last month's data is worse than no filter because it reads as
  correct. The collection date is always on screen, and past a week it is
  highlighted.
- **"Nothing reads `MarketIndex`" and "nothing imports it" are two different
  claims, and only the first is true of `/novidades`.** `NovidadesView`
  reaches `getIt<NovidadeRepository>()` through the single `core/di/injection.dart`
  container, and that same container registers `IndexRepository` — so the
  import chain runs `novidades_view.dart` → `injection.dart` →
  `index_repository.dart` → `market_index.dart` even though no line in the
  screen looks at a market fact. The property worth relying on is the
  narrower one: a future marketplace that reuses this screen inherits the
  whole DI container, index included, which is almost certainly harmless but
  is not "never reaches it".
- **Repositories return `Result<T>`,** never throw. Failures are typed, never
  strings.
- **State is Bloc.** `setState` only for state that is purely visual and local
  to the widget.
- **No inline colors.** Every color lives in `PWColors` as a `static const`.
  The one exception is `Colors.transparent`, which is the absence of a color.
- **No new dependency without asking the user.**
- **The UI is Portuguese only** — the game data is Portuguese and there is one
  user. No ARB, no localization machinery. Comments, docstrings and test names
  are written in **English**, as is the conversation's output into the
  repository; the conversation with the user stays in Portuguese.

## Task Workflow

1. Read the spec before writing code
2. TDD on the parser and the filter — Red → Green → Refactor. The screen gets
   tests where they earn their keep, with no coverage target
3. `flutter analyze` has to end with `No issues found!`
