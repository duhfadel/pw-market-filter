# Mapa de Guerra — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax.

**Goal:** A tactical map screen in `/newageguild` that reads the Sala de Guerras formation and lets staff drag per-player tokens freely over the fixed TW map and draw attack arrows, saved shared in Supabase.

**Architecture:** A pure domain model (`MapaGuerra` = positions by jogadorId + arrows) mirroring `FormacaoGuerra`; a `MapaRepository` mirroring `FormacaoRepository` (one `atual` row); a Cubit view-model joining formation + roster + map; and a screen with a mode toggle (move / arrow), a "Fora do mapa" palette, and a map box with positioned tokens and a `CustomPainter` for arrows. The formation is the source of WHO/pt-colour; the map stores only WHERE/arrows.

**Tech Stack:** Flutter web, flutter_bloc (Cubit), GetIt, supabase_flutter.

**Spec:** `docs/superpowers/specs/2026-11-28-mapa-de-guerra-design.md`

## Global Constraints

- Flutter web + Bloc/Cubit; `setState` only for purely local visual state.
- Colours only from `PWColors` — **the pt colour (per-group hex) is the one dynamic exception**, as in the Sala.
- UI in Portuguese; comments, docstrings and test names in English.
- `Result<T>` typed, never a thrown exception across a repository boundary. Repos return `Success`/`Failure(GuildFailure(GuildErro.*))`.
- `lib/` must never import `dart:io`.
- Numbers never in the display face.
- Routing by `Navigator.push` under the `MaterialApp` (the `MenuView` pattern), never a nested `Navigator`.
- `flutter analyze` ends with "No issues found!".
- No invented data: a token exists only if its player is placed in some pt.
- Migration lives as a file in `supabase/migracoes/` AND is applied to the real DB by the controller (implementer has no DB access).
- The map image is the committed asset `assets/images/mapa_tw.webp` (already in the worktree; `assets/images/` is already in `pubspec.yaml`, so no pubspec change).

---

### Task 1: Domain model — `MapaGuerra`, `PosicaoPeca`, `SetaMapa`

**Files:**
- Create: `lib/features/guild/domain/guerra/mapa_guerra.dart`
- Test: `test/guild/mapa_guerra_test.dart`

**Interfaces:**
- Produces: `PosicaoPeca({required String jogadorId, required double x, required double y})` with `fromJson`/`toJson` (`{jogador_id, x, y}`); `SetaMapa({required double x1,y1,x2,y2, String? rotulo})` with `fromJson`/`toJson` (`{x1,y1,x2,y2, rotulo?}`); `MapaGuerra({List<PosicaoPeca> pecas, List<SetaMapa> setas})` with `comPeca(String,double,double)`, `semPeca(String)`, `comSeta(SetaMapa)`, `semSeta(int)`, `posicionados(Set<String>)`, `foraDoMapa(Set<String>)`, `podado(Set<String>)`, `fromJson`/`toJson`, `paraJsonb()`/`deJsonb(Object?)`.

- [ ] **Step 1: Write the failing tests**

```dart
// test/guild/mapa_guerra_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:pw_market_filter/features/guild/domain/guerra/mapa_guerra.dart';

void main() {
  group('MapaGuerra', () {
    test('comPeca upserts by jogadorId, never duplicates', () {
      final m = MapaGuerra().comPeca('a', 0.1, 0.2).comPeca('a', 0.5, 0.6);
      expect(m.pecas, hasLength(1));
      expect(m.pecas.single.x, 0.5);
      expect(m.pecas.single.y, 0.6);
    });

    test('semPeca removes one position', () {
      final m = MapaGuerra().comPeca('a', 0, 0).comPeca('b', 1, 1).semPeca('a');
      expect(m.pecas.map((p) => p.jogadorId), ['b']);
    });

    test('comSeta appends, semSeta removes by index', () {
      final m = MapaGuerra()
          .comSeta(const SetaMapa(x1: 0, y1: 0, x2: 1, y2: 1))
          .comSeta(const SetaMapa(x1: 0.2, y1: 0.2, x2: 0.3, y2: 0.3, rotulo: 'x'));
      expect(m.setas, hasLength(2));
      final m2 = m.semSeta(0);
      expect(m2.setas, hasLength(1));
      expect(m2.setas.single.rotulo, 'x');
    });

    test('posicionados keeps only players still placed; foraDoMapa is the rest', () {
      final m = MapaGuerra().comPeca('a', 0, 0).comPeca('gone', 0, 0);
      final colocados = {'a', 'b'};
      expect(m.posicionados(colocados).map((p) => p.jogadorId), ['a']);
      expect(m.foraDoMapa(colocados), {'b'});
    });

    test('podado drops positions for players no longer placed', () {
      final m = MapaGuerra().comPeca('a', 0, 0).comPeca('gone', 0, 0);
      expect(m.podado({'a'}).pecas.map((p) => p.jogadorId), ['a']);
    });

    test('round-trips through json', () {
      final m = MapaGuerra()
          .comPeca('a', 0.25, 0.75)
          .comSeta(const SetaMapa(x1: 0.1, y1: 0.1, x2: 0.9, y2: 0.9, rotulo: 'ataca'));
      final back = MapaGuerra.fromJson(m.toJson());
      expect(back.pecas.single.jogadorId, 'a');
      expect(back.pecas.single.x, 0.25);
      expect(back.setas.single.rotulo, 'ataca');
    });

    test('rotulo is omitted from json when empty', () {
      final s = const SetaMapa(x1: 0, y1: 0, x2: 1, y2: 1).toJson();
      expect(s.containsKey('rotulo'), isFalse);
    });

    test('deJsonb reads an empty or null state into an empty map', () {
      expect(MapaGuerra.deJsonb(null).pecas, isEmpty);
      expect(MapaGuerra.deJsonb(<String, dynamic>{}).setas, isEmpty);
      expect(MapaGuerra.deJsonb({'pecas': [], 'setas': []}).pecas, isEmpty);
    });
  });
}
```

- [ ] **Step 2: Run to verify they fail** — `flutter test test/guild/mapa_guerra_test.dart` → FAIL (no file).

- [ ] **Step 3: Write the model**

```dart
// lib/features/guild/domain/guerra/mapa_guerra.dart

/// One player's position on the war map, as fractions (0..1) of the map box,
/// so a saved layout survives any screen size. Identified by [jogadorId] —
/// the player's colour and pt are NOT stored here; they are read live from
/// the formation, so a player who changes pt recolours on the map by itself.
class PosicaoPeca {
  const PosicaoPeca({required this.jogadorId, required this.x, required this.y});

  final String jogadorId;
  final double x;
  final double y;

  factory PosicaoPeca.fromJson(Map<String, dynamic> j) => PosicaoPeca(
    jogadorId: j['jogador_id'] as String,
    x: (j['x'] as num).toDouble(),
    y: (j['y'] as num).toDouble(),
  );

  Map<String, dynamic> toJson() => {'jogador_id': jogadorId, 'x': x, 'y': y};
}

/// An attack arrow: two free points (fractions of the map box) and an
/// optional short label. The arrow is not tied to a token — moving a piece
/// does not move it. [rotulo] is written only when present, the same way the
/// index omits an absent optional field rather than writing an empty string.
class SetaMapa {
  const SetaMapa({
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
    this.rotulo,
  });

  final double x1;
  final double y1;
  final double x2;
  final double y2;
  final String? rotulo;

  factory SetaMapa.fromJson(Map<String, dynamic> j) => SetaMapa(
    x1: (j['x1'] as num).toDouble(),
    y1: (j['y1'] as num).toDouble(),
    x2: (j['x2'] as num).toDouble(),
    y2: (j['y2'] as num).toDouble(),
    rotulo: j['rotulo'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'x1': x1,
    'y1': y1,
    'x2': x2,
    'y2': y2,
    if (rotulo != null && rotulo!.isNotEmpty) 'rotulo': rotulo,
  };
}

/// The war map's own state: where each placed player sits, and the arrows
/// drawn. Pure and immutable, mirroring `FormacaoGuerra` — every mutator
/// returns a new map. The formation remains the source of WHO exists and
/// which pt (colour) they are in; this holds only WHERE and the arrows.
class MapaGuerra {
  const MapaGuerra({this.pecas = const [], this.setas = const []});

  final List<PosicaoPeca> pecas;
  final List<SetaMapa> setas;

  /// Upsert by jogadorId — repositioning a piece replaces its position, it
  /// never adds a second token for the same player.
  MapaGuerra comPeca(String jogadorId, double x, double y) => MapaGuerra(
    pecas: [
      for (final p in pecas)
        if (p.jogadorId != jogadorId) p,
      PosicaoPeca(jogadorId: jogadorId, x: x, y: y),
    ],
    setas: setas,
  );

  MapaGuerra semPeca(String jogadorId) => MapaGuerra(
    pecas: [
      for (final p in pecas)
        if (p.jogadorId != jogadorId) p,
    ],
    setas: setas,
  );

  MapaGuerra comSeta(SetaMapa s) =>
      MapaGuerra(pecas: pecas, setas: [...setas, s]);

  MapaGuerra semSeta(int indice) => MapaGuerra(
    pecas: pecas,
    setas: [
      for (var i = 0; i < setas.length; i++)
        if (i != indice) setas[i],
    ],
  );

  /// The positions whose player is still placed in some pt — the only ones
  /// ever drawn. A position for a player who left the formation is ignored.
  List<PosicaoPeca> posicionados(Set<String> colocados) =>
      [for (final p in pecas) if (colocados.contains(p.jogadorId)) p];

  /// Placed players who have no position yet — the "Fora do mapa" pool.
  Set<String> foraDoMapa(Set<String> colocados) {
    final comPosicao = {for (final p in pecas) p.jogadorId};
    return colocados.difference(comPosicao);
  }

  /// Drops positions for players no longer placed. Called before saving so a
  /// departed player's stale position never lingers in the row.
  MapaGuerra podado(Set<String> colocados) =>
      MapaGuerra(pecas: posicionados(colocados), setas: setas);

  factory MapaGuerra.fromJson(Map<String, dynamic> j) => MapaGuerra(
    pecas: [
      for (final p in (j['pecas'] as List? ?? const []))
        PosicaoPeca.fromJson(p as Map<String, dynamic>),
    ],
    setas: [
      for (final s in (j['setas'] as List? ?? const []))
        SetaMapa.fromJson(s as Map<String, dynamic>),
    ],
  );

  Map<String, dynamic> toJson() => {
    'pecas': [for (final p in pecas) p.toJson()],
    'setas': [for (final s in setas) s.toJson()],
  };

  /// The jsonb shape stored in Supabase — same as [toJson].
  Map<String, dynamic> paraJsonb() => toJson();

  /// Reads the jsonb `estado` back. An empty `{}` or null loads into an
  /// empty map, exactly as the formation loads an old row.
  static MapaGuerra deJsonb(Object? estado) =>
      MapaGuerra.fromJson(Map<String, dynamic>.from((estado as Map?) ?? const {}));
}
```

- [ ] **Step 4: Run tests** — `flutter test test/guild/mapa_guerra_test.dart` → PASS.
- [ ] **Step 5: `flutter analyze`** → clean.
- [ ] **Step 6: Commit** — `git add -A && git commit -m "feat(mapa-guerra): modelo MapaGuerra (posicoes + setas), puro e testado"`

---

### Task 2: Migration + `MapaRepository` + DI

**Files:**
- Create: `supabase/migracoes/2026-11-28_mapa_guerra.sql`
- Create: `lib/features/guild/data/mapa_repository.dart`
- Modify: `lib/core/di/injection.dart` (register `MapaRepository`)
- Test: `test/guild/mapa_repository_json_test.dart` (pure jsonb round-trip only — no live DB)

**Interfaces:**
- Consumes: `MapaGuerra` (Task 1); `Result`, `Success`, `Failure`, `GuildFailure`, `GuildErro` from `core/result/result.dart`; `supa` from `core/supabase/cliente.dart`.
- Produces: `MapaCarregado(MapaGuerra mapa, {DateTime? salvoEm, String? salvoPorEmail})`; `MapaRepository` with `Future<Result<MapaCarregado>> carregar()` and `Future<Result<String?>> salvar(MapaGuerra m)`.

- [ ] **Step 1: Write the migration** (mirrors `2026-11-27_formacao_guerra.sql`)

```sql
-- supabase/migracoes/2026-11-28_mapa_guerra.sql
create table if not exists public.mapa_guerra (
  id text primary key,
  estado jsonb not null default '{}'::jsonb,
  salvo_em timestamptz,
  salvo_por uuid references auth.users(id),
  salvo_por_email text
);
-- o mapa é um só: semeia a linha única.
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

- [ ] **Step 2: Write the repository** (mirrors `formacao_repository.dart`)

```dart
// lib/features/guild/data/mapa_repository.dart
import '../../../core/result/result.dart';
import '../../../core/supabase/cliente.dart';
import '../domain/guerra/mapa_guerra.dart';

/// What [MapaRepository.carregar] returns: the map plus the same
/// `salvo_em`/`salvo_por_email` audit the Sala shows, so a staff member who
/// opens the map after a teammate saved sees who did and when.
class MapaCarregado {
  const MapaCarregado(this.mapa, {this.salvoEm, this.salvoPorEmail});

  final MapaGuerra mapa;
  final DateTime? salvoEm;
  final String? salvoPorEmail;
}

/// Reads and writes the single war map — one row, `id = 'atual'`, holding the
/// positions and arrows under `estado`. No history: a save replaces it, the
/// same way the formation's own row is replaced.
class MapaRepository {
  Future<Result<MapaCarregado>> carregar() async {
    try {
      final row = await supa
          .from('mapa_guerra')
          .select('estado, salvo_em, salvo_por_email')
          .eq('id', 'atual')
          .maybeSingle();
      final salvoEmRaw = row?['salvo_em'] as String?;
      return Success(
        MapaCarregado(
          MapaGuerra.deJsonb(row?['estado']),
          salvoEm: salvoEmRaw == null ? null : DateTime.parse(salvoEmRaw),
          salvoPorEmail: row?['salvo_por_email'] as String?,
        ),
      );
    } catch (_) {
      return const Failure(GuildFailure(GuildErro.carregar));
    }
  }

  /// Saves the map as given — the caller prunes departed players first (the
  /// view model has the formation to know who is still placed), keeping this
  /// repository as dumb as `FormacaoRepository.salvar`.
  Future<Result<String?>> salvar(MapaGuerra m) async {
    try {
      final u = supa.auth.currentUser;
      await supa.from('mapa_guerra').upsert({
        'id': 'atual',
        'estado': m.paraJsonb(),
        'salvo_em': DateTime.now().toUtc().toIso8601String(),
        'salvo_por': u?.id,
        'salvo_por_email': u?.email,
      });
      return Success(u?.email);
    } catch (_) {
      return const Failure(GuildFailure(GuildErro.salvar));
    }
  }
}
```

- [ ] **Step 3: Register in DI** — in `lib/core/di/injection.dart`, next to `..registerLazySingleton<FormacaoRepository>(FormacaoRepository.new)`, add:

```dart
    ..registerLazySingleton<MapaRepository>(MapaRepository.new)
```

Add the import at the top with the other guild data imports:
```dart
import '../../features/guild/data/mapa_repository.dart';
```

- [ ] **Step 4: Write the jsonb round-trip test** (proves the contract across the disk boundary, like `collected_page_test`)

```dart
// test/guild/mapa_repository_json_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:pw_market_filter/features/guild/domain/guerra/mapa_guerra.dart';

void main() {
  test('paraJsonb/deJsonb round-trips positions and arrows', () {
    final m = MapaGuerra()
        .comPeca('a', 0.1, 0.9)
        .comSeta(const SetaMapa(x1: 0, y1: 0, x2: 1, y2: 1, rotulo: 'ataca'));
    final back = MapaGuerra.deJsonb(m.paraJsonb());
    expect(back.pecas.single.jogadorId, 'a');
    expect(back.pecas.single.x, 0.1);
    expect(back.setas.single.rotulo, 'ataca');
  });
}
```

- [ ] **Step 5: `flutter test test/guild/` and `flutter analyze`** → PASS, clean.
- [ ] **Step 6: Commit** — `git commit -m "feat(mapa-guerra): tabela mapa_guerra, MapaRepository e DI"`

> Controller note: apply the migration to the real DB via MCP after this task (idempotent, create-if-not-exists). The implementer cannot reach the DB.

---

### Task 3: Menu — `SecaoGuild.mapaGuerra` + `MenuView` wiring

**Files:**
- Modify: `lib/features/guild/domain/secao_guild.dart`
- Modify: `lib/features/guild/ui/menu_view.dart`
- Test: `test/guild/secao_guild_test.dart` (add a case if the file exists; else assert the new section's labels/visibility inline)

**Interfaces:**
- Consumes: nothing new.
- Produces: `SecaoGuild.mapaGuerra`.

- [ ] **Step 1:** Add `mapaGuerra` to the enum (after `salaGuerras`) and to each `switch`:
  - `rotulo` → `'Mapa de Guerra'`
  - `subtitulo` → `'Posiciona as pts no mapa e planeja os ataques'`
  - `icone` → `Icons.map`
  - `pronta` getter already returns `true` for all — keep it covering the new value (it is a plain `=> true;`, so nothing to change; verify it still compiles exhaustively).
  - `visivelPara` → `SecaoGuild.mapaGuerra => true,` (same audience as `salaGuerras`; the server gates writes).

- [ ] **Step 2:** In `menu_view.dart`, add the import for the new screen and a `case` in `_abrir`:

```dart
import 'guerra/mapa_guerra_view.dart'; // added in Task 5
...
      case SecaoGuild.mapaGuerra:
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const MapaGuerraView()));
```

> Interface note: `MapaGuerraView` is created in Task 5. If Task 3 runs first, add a minimal `const MapaGuerraView({super.key})` placeholder `StatelessWidget` returning a `Scaffold` so the switch compiles; Task 5 replaces it. (Controller decides order; recommended order is 1→2→3→4→5→6, with Task 3's placeholder.)

- [ ] **Step 3:** If `test/guild/secao_guild_test.dart` exists, extend it to assert `SecaoGuild.mapaGuerra.rotulo == 'Mapa de Guerra'` and `visivelPara` is true for every role. Run `flutter test test/guild/`.
- [ ] **Step 4: `flutter analyze`** → clean.
- [ ] **Step 5: Commit** — `git commit -m "feat(mapa-guerra): secao no menu do painel"`

---

### Task 4: States + `MapaGuerraViewModel` + DI(vm)

**Files:**
- Create: `lib/features/guild/ui/guerra/mapa_estado.dart`
- Create: `lib/features/guild/ui/guerra/mapa_view_model.dart`
- Modify: `lib/core/di/injection.dart` (register the view model as a factory)
- Test: `test/guild/mapa_view_model_test.dart`

**Interfaces:**
- Consumes: `FormacaoRepository`, `JogadoresRepository`, `MapaRepository`, `FormacaoGuerra` (has `grupos`, each `GrupoGuerra` has `cor` and `membros` of `MembroGuerra` with `jogadorId`; `podada(Set<String>)`), `Jogador` (`id`, `transcrito`, `nome`, `classe`), `MapaGuerra`, `SetaMapa`.
- Produces: `ModoMapa { mover, seta }`; `MapaEstado` sealed (`MapaCarregando`, `MapaFalha`, `MapaPronto`); `MapaGuerraViewModel extends Cubit<MapaEstado>` with `carregar()`, `moverPeca(String,double,double)`, `tirarDoMapa(String)`, `adicionarSeta(SetaMapa)`, `apagarSeta(int)`, `trocarModo(ModoMapa)`, `salvar()`.

- [ ] **Step 1: States** (`mapa_estado.dart`)

```dart
import '../../domain/guerra/formacao_guerra.dart';
import '../../domain/guerra/mapa_guerra.dart';
import '../../domain/jogador.dart';

enum ModoMapa { mover, seta }

sealed class MapaEstado {
  const MapaEstado();
}

class MapaCarregando extends MapaEstado {
  const MapaCarregando();
}

class MapaFalha extends MapaEstado {
  const MapaFalha();
}

/// The map is ready: the formation (who/pt-colour), the roster (id → name,
/// class), the map's own positions and arrows, the audit, and the current
/// edit mode.
class MapaPronto extends MapaEstado {
  const MapaPronto({
    required this.formacao,
    required this.jogadores,
    required this.mapa,
    this.salvoEm,
    this.salvoPorEmail,
    this.modo = ModoMapa.mover,
    this.salvando = false,
  });

  final FormacaoGuerra formacao;
  final List<Jogador> jogadores;
  final MapaGuerra mapa;
  final DateTime? salvoEm;
  final String? salvoPorEmail;
  final ModoMapa modo;
  final bool salvando;

  /// Every jogador_id placed in some pt — the map's universe of pieces.
  Set<String> get colocados => {
    for (final g in formacao.grupos)
      for (final m in g.membros) m.jogadorId,
  };

  Map<String, Jogador> get porId => {for (final j in jogadores) j.id: j};

  /// The pt colour of a placed player, read live from the formation; null if
  /// the player is not in any pt.
  String? corDaPeca(String jogadorId) {
    for (final g in formacao.grupos) {
      if (g.membros.any((m) => m.jogadorId == jogadorId)) return g.cor;
    }
    return null;
  }

  MapaPronto copyWith({
    MapaGuerra? mapa,
    DateTime? salvoEm,
    String? salvoPorEmail,
    ModoMapa? modo,
    bool? salvando,
  }) => MapaPronto(
    formacao: formacao,
    jogadores: jogadores,
    mapa: mapa ?? this.mapa,
    salvoEm: salvoEm ?? this.salvoEm,
    salvoPorEmail: salvoPorEmail ?? this.salvoPorEmail,
    modo: modo ?? this.modo,
    salvando: salvando ?? this.salvando,
  );
}
```

- [ ] **Step 2: View model** (`mapa_view_model.dart`)

```dart
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/formacao_repository.dart';
import '../../data/jogadores_repository.dart';
import '../../data/mapa_repository.dart';
import '../../domain/guerra/mapa_guerra.dart';
import 'mapa_estado.dart';

/// Joins the formation (who/pt-colour), the roster (id → name/class) and the
/// map's own positions/arrows into one ready state, and edits the map. The
/// formation and roster are read-only here — the Sala owns them; this screen
/// only moves pieces and draws arrows.
class MapaGuerraViewModel extends Cubit<MapaEstado> {
  MapaGuerraViewModel(this._formacaoRepo, this._jogadoresRepo, this._mapaRepo)
    : super(const MapaCarregando());

  final FormacaoRepository _formacaoRepo;
  final JogadoresRepository _jogadoresRepo;
  final MapaRepository _mapaRepo;

  Future<void> carregar() async {
    emit(const MapaCarregando());
    final rFormacao = await _formacaoRepo.carregar();
    final rJogadores = await _jogadoresRepo.lista();
    final rMapa = await _mapaRepo.carregar();

    final carregada = rFormacao.fold((c) => c, (_) => null);
    final jogadores = rJogadores.fold((js) => js, (_) => null);
    final mapaC = rMapa.fold((m) => m, (_) => null);
    if (carregada == null || jogadores == null || mapaC == null) {
      emit(const MapaFalha());
      return;
    }

    // Mirror the Sala: only transcribed players, and prune ghost members
    // from the formation so a placed id always resolves to a real player.
    final transcritos = jogadores.where((j) => j.transcrito).toList();
    final podada = carregada.formacao.podada({for (final j in transcritos) j.id});
    emit(
      MapaPronto(
        formacao: podada,
        jogadores: transcritos,
        mapa: mapaC.mapa,
        salvoEm: mapaC.salvoEm,
        salvoPorEmail: mapaC.salvoPorEmail,
      ),
    );
  }

  void moverPeca(String jogadorId, double x, double y) =>
      _mudarMapa((m) => m.comPeca(jogadorId, x, y));

  void tirarDoMapa(String jogadorId) =>
      _mudarMapa((m) => m.semPeca(jogadorId));

  void adicionarSeta(SetaMapa seta) => _mudarMapa((m) => m.comSeta(seta));

  void apagarSeta(int indice) => _mudarMapa((m) => m.semSeta(indice));

  void trocarModo(ModoMapa modo) {
    final s = state;
    if (s is! MapaPronto) return;
    emit(s.copyWith(modo: modo));
  }

  Future<void> salvar() async {
    final s = state;
    if (s is! MapaPronto) return;
    emit(s.copyWith(salvando: true));
    final podado = s.mapa.podado(s.colocados);
    final r = await _mapaRepo.salvar(podado);
    final email = r.fold((e) => e, (_) => s.salvoPorEmail);
    final ok = r.fold((_) => true, (_) => false);
    emit(
      s.copyWith(
        mapa: podado,
        salvando: false,
        salvoEm: ok ? DateTime.now().toUtc() : null,
        salvoPorEmail: email,
      ),
    );
  }

  void _mudarMapa(MapaGuerra Function(MapaGuerra) mudar) {
    final s = state;
    if (s is! MapaPronto) return;
    emit(s.copyWith(mapa: mudar(s.mapa)));
  }
}
```

> Note on `copyWith` + null `salvoEm`: on a failed save `salvoEm: null` means "keep the previous" because `copyWith` uses `?? this.salvoEm`. That is the intended behaviour (a failed save must not clear the audit). Do not change `copyWith` to force-null.

- [ ] **Step 3: Register the view model** — in `injection.dart`, mirroring `SalaGuerrasViewModel`:

```dart
    ..registerFactory<MapaGuerraViewModel>(
      () => MapaGuerraViewModel(
        getIt<FormacaoRepository>(),
        getIt<JogadoresRepository>(),
        getIt<MapaRepository>(),
      ),
    )
```
Add the import: `import '../../features/guild/ui/guerra/mapa_view_model.dart';`

- [ ] **Step 4: Tests** (`mapa_view_model_test.dart`) — fake the three repositories (follow the existing `sala_view_model_test.dart` fakes if present; otherwise hand-roll minimal fakes returning `Success`). Assert:
  - `carregar` with a formation placing `a` in pt "Frente" (cor `#E8707C`) and a saved map positioning `a` emits `MapaPronto` where `colocados` contains `a` and `corDaPeca('a') == '#E8707C'`.
  - `moverPeca('a', .3, .4)` then `salvar()` prunes a stale piece: seed the map with a position for `gone` (not in any pt); after `salvar`, state's `mapa.pecas` has no `gone`.
  - `trocarModo(ModoMapa.seta)` flips `modo`.
  - `adicionarSeta` / `apagarSeta` change `mapa.setas` length.

Look at `test/guild/sala_view_model_test.dart` for the fake-repo style and reuse it.

- [ ] **Step 5: `flutter test test/guild/` and `flutter analyze`** → PASS, clean.
- [ ] **Step 6: Commit** — `git commit -m "feat(mapa-guerra): estados e MapaGuerraViewModel"`

---

### Task 5: The screen — `MapaGuerraView` (mover mode)

**Files:**
- Create: `lib/features/guild/ui/guerra/mapa_guerra_view.dart`
- Create: `lib/features/guild/ui/guerra/widgets/peca_mapa.dart`
- (Task 3 placeholder `MapaGuerraView`, if added, is replaced here.)

**Interfaces:**
- Consumes: `MapaGuerraViewModel`, `MapaEstado`/`MapaPronto`/`ModoMapa`, `PosicaoPeca`, `Jogador`, `ocupacaoDaClasse` (`market/ocupacoes.dart`), `ClassIcon` (`core/widgets/game_icon.dart`), `PWColors`, `getIt`.
- Produces: `MapaGuerraView` (`const MapaGuerraView({super.key})`); `PecaMapa` widget (class icon + name + pt-colour border).

Scope of this task: the Scaffold, the top bar (mode toggle + Salvar + audit line), the "Fora do mapa" palette, the map box with background image and positioned tokens, and **drag-to-place / drag-to-move in `ModoMapa.mover`**. Arrows come in Task 6 (leave the map box's gesture layer with a `TODO(task6)` and draw no arrows yet).

- [ ] **Step 1: The token widget** (`peca_mapa.dart`)

```dart
import 'package:flutter/material.dart';

import '../../../../../core/theme/pw_colors.dart';
import '../../../../../core/widgets/game_icon.dart';
import '../../../../../market/ocupacoes.dart';
import '../../../domain/jogador.dart';

/// One player as a map piece: the small class icon with the name beneath it,
/// framed in the pt's colour. The colour is passed in (the view resolves it
/// live from the formation) — this widget never stores or derives it.
class PecaMapa extends StatelessWidget {
  const PecaMapa({required this.jogador, required this.cor, super.key});

  final Jogador jogador;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    final classe = jogador.classe;
    final occu = classe == null ? null : ocupacaoDaClasse[classe];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: PWColors.surface,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: cor, width: 2),
            boxShadow: const [
              BoxShadow(color: Colors.black54, blurRadius: 4, offset: Offset(0, 1)),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: occu == null
              ? const SizedBox.shrink()
              : ClassIcon(occu, size: 34),
        ),
        const SizedBox(height: 2),
        // The name, never in the display face — it rides with the icon and
        // must stay legible over the map, so it carries a shadow.
        Text(
          jogador.nome,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: PWColors.papel,
            fontSize: 10,
            shadows: [Shadow(color: Colors.black, blurRadius: 2, offset: Offset(0, 1))],
          ),
        ),
      ],
    );
  }
}
```

- [ ] **Step 2: The screen.** Build `MapaGuerraView` as a `StatelessWidget` providing the cubit (mirror `SalaGuerrasView`: `BlocProvider(create: (_) => getIt<MapaGuerraViewModel>()..carregar())`), with a `BlocBuilder<MapaGuerraViewModel, MapaEstado>` switching on the three states (loading spinner, failure message with retry, and the ready body). Scaffold `backgroundColor: PWColors.surface`, an `AppBar` titled `'Mapa de Guerra'`.

  The ready body is a `Column`:
  1. A top bar `Row` (wrap on narrow): a segmented mode toggle (two `ChoiceChip`/`ToggleButtons`-style buttons: `✋ Mover peças` / `✏ Desenhar seta`, calling `vm.trocarModo`), a `Spacer`/gap, the audit text (`salvo por {email} · {tempo}` using the existing `tempo.dart` helper if one formats a `DateTime`; otherwise show the date plainly — numbers on Roboto), and a `FilledButton` **Salvar** (disabled while `state.salvando`, showing a small spinner then).
  2. An `Expanded` with a responsive split: wide (`constraints.maxWidth >= 760`) → a `Row` of the palette (fixed ~210 px) and the map box (`Expanded`); narrow → a `Column` with the palette as a horizontal strip above the map. Use `LayoutBuilder`.

- [ ] **Step 3: The palette ("Fora do mapa").** From `state.mapa.foraDoMapa(state.colocados)` resolve each id via `state.porId`; skip any id without a `Jogador` (defensive). Group by pt (iterate `state.formacao.grupos`, list each group's members whose id is in `foraDoMapa`), drawing a small header in the group's colour and, under it, each player as a `Draggable<String>` (data = jogadorId) whose `feedback` is a `PecaMapa`. Mirror `ChipJogador._Pega`: `dragAnchorStrategy: pointerDragAnchorStrategy`. An empty palette shows a muted "todos no mapa".

- [ ] **Step 4: The map box.** A `LayoutBuilder` inside an `AspectRatio(aspectRatio: 1024 / 770)` (the asset's ratio), wrapping a `Stack`:
  - bottom: `Image.asset('assets/images/mapa_tw.webp', fit: BoxFit.cover)` filling the box.
  - a `DragTarget<String>` covering the whole box: `onAcceptWithDetails` converts the global drop offset to box-local fractions and calls `vm.moverPeca(id, fx, fy)`.

    ```dart
    onAcceptWithDetails: (d) {
      final box = context.findRenderObject() as RenderBox; // the Stack's box
      final local = box.globalToLocal(d.offset);
      final fx = (local.dx / box.size.width).clamp(0.0, 1.0);
      final fy = (local.dy / box.size.height).clamp(0.0, 1.0);
      vm.moverPeca(d.data, fx, fy);
    },
    ```
    Use a `Builder`/`GlobalKey` so the `RenderBox` is the map box, not an ancestor. A clean approach: give the `Stack` a `LayoutBuilder` and compute `local` from a `GlobalKey` attached to the box.
  - positioned tokens: for each `p in state.mapa.posicionados(state.colocados)` with a resolvable `Jogador`, a `Positioned` whose `left = p.x * w - 19`, `top = p.y * h - 19` (centre the 38 px icon), child a `Draggable<String>` (data = id) with `feedback: PecaMapa(...)`, `childWhenDragging: SizedBox.shrink()`, child `PecaMapa(jogador, cor: parse(state.corDaPeca(id)))`. Dragging a positioned token re-drops onto the same `DragTarget`, so `moverPeca` repositions it (upsert). A long-press or a small ✕ on the token (shown only in `ModoMapa.mover`) calls `vm.tirarDoMapa(id)` to send it back to the palette.
  - Parse the pt colour hex (`#RRGGBB`) to `Color` with a small helper (mirror whatever the Sala uses to turn `grupo.cor` into a `Color`; search `recolorir`/`cor` usage in `cartao_pt.dart` and reuse the same parser — do not invent a second one). If none exists, add `Color corDoHex(String)` in a shared spot and use it here and let the Sala keep its own; prefer reuse.

- [ ] **Step 5: Manual check + any widget test that earns its keep.** A widget test can pump `MapaGuerraView` with a fake cubit in `MapaPronto` and assert the palette lists an unplaced player and a positioned token renders. Drag itself is hard to unit-test — rely on the model tests and manual verification. Keep `flutter analyze` clean and watch overflow at 390 px (the lesson the Sala paid).

- [ ] **Step 6: Commit** — `git commit -m "feat(mapa-guerra): tela com paleta e posicionamento das pecas (modo mover)"`

---

### Task 6: Arrow mode — gesture capture, painter, delete

**Files:**
- Create: `lib/features/guild/ui/guerra/widgets/setas_painter.dart`
- Modify: `lib/features/guild/ui/guerra/mapa_guerra_view.dart`

**Interfaces:**
- Consumes: `SetaMapa`, `MapaGuerra.setas`, `MapaGuerraViewModel.adicionarSeta`/`apagarSeta`, `ModoMapa`, `PWColors`.
- Produces: `SetasPainter extends CustomPainter`.

- [ ] **Step 1: The painter** — draws each `SetaMapa` as a line from `(x1*w, y1*h)` to `(x2*w, y2*h)` in `PWColors.danger` (the attack colour), with an arrowhead at the end and, if `rotulo != null`, the label near the midpoint (a `TextPainter`, on Roboto). `shouldRepaint` returns true when the `setas` list identity changes.

```dart
import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../../../core/theme/pw_colors.dart';
import '../../../domain/guerra/mapa_guerra.dart';

class SetasPainter extends CustomPainter {
  SetasPainter(this.setas);
  final List<SetaMapa> setas;

  @override
  void paint(Canvas canvas, Size size) {
    final linha = Paint()
      ..color = PWColors.danger
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (final s in setas) {
      final a = Offset(s.x1 * size.width, s.y1 * size.height);
      final b = Offset(s.x2 * size.width, s.y2 * size.height);
      canvas.drawLine(a, b, linha);
      // arrowhead
      final ang = math.atan2(b.dy - a.dy, b.dx - a.dx);
      const h = 12.0;
      final p1 = b - Offset(math.cos(ang - 0.4) * h, math.sin(ang - 0.4) * h);
      final p2 = b - Offset(math.cos(ang + 0.4) * h, math.sin(ang + 0.4) * h);
      canvas.drawPath(
        Path()..moveTo(b.dx, b.dy)..lineTo(p1.dx, p1.dy)..lineTo(p2.dx, p2.dy)..close(),
        Paint()..color = PWColors.danger,
      );
      if (s.rotulo != null && s.rotulo!.isNotEmpty) {
        final tp = TextPainter(
          text: TextSpan(
            text: s.rotulo,
            style: const TextStyle(color: Colors.white, fontSize: 11),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
        final r = Rect.fromCenter(
          center: mid,
          width: tp.width + 10,
          height: tp.height + 4,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(5)),
          Paint()..color = PWColors.danger.withValues(alpha: 0.9),
        );
        tp.paint(canvas, Offset(r.left + 5, r.top + 2));
      }
    }
  }

  @override
  bool shouldRepaint(SetasPainter old) => !identical(old.setas, setas);
}
```

- [ ] **Step 2: Draw it** — in the map box `Stack`, above the image and tokens, add `Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: SetasPainter(state.mapa.setas))))`. `IgnorePointer` so it never steals a token drag; in `ModoMapa.seta` the gesture layer sits above it (next step).

- [ ] **Step 3: The gesture layer (seta mode only).** When `state.modo == ModoMapa.seta`, overlay a `Positioned.fill` `GestureDetector` over the box that:
  - `onPanStart`/`onPanUpdate`/`onPanEnd`: track a local start and current point (as fractions via the box `RenderBox`); keep them in local `setState` of a small `StatefulWidget` wrapper (purely visual, allowed) to draw a live preview line; on `onPanEnd`, call `vm.adicionarSeta(SetaMapa(x1,y1,x2,y2))` (ignore a zero-length drag).
  - `onTapUp`: hit-test the existing arrows — if the tap is within ~12 px of a segment, call `vm.apagarSeta(index)`. A simple point-to-segment distance over `state.mapa.setas` picks the nearest within threshold.
  - In `ModoMapa.mover` this layer is absent, so tokens drag normally.
  - Optional label: after `adicionarSeta`, do not prompt (keep it simple); a label can be added later. (Spec lists label as optional; leave a `TODO` for an edit dialog, but shipping without the prompt is acceptable — arrows carry no label by default.)

- [ ] **Step 4: A hint line** under the map restating the two modes (the mockup's text), so a first-time user knows to switch modes. One `Text` in `PWColors.textMuted`.

- [ ] **Step 5: `flutter analyze` + manual check** on web (drag a token, switch to seta, drag an arrow, tap to delete, Salvar, reload → positions and arrows persist). Watch overflow at 390 px.
- [ ] **Step 6: Commit** — `git commit -m "feat(mapa-guerra): setas de ataque (desenhar, pintar, apagar)"`

---

## Self-review notes

- Spec coverage: Task 1 (model) · Task 2 (table+repo) · Task 3 (menu) · Task 4 (vm) · Task 5 (tokens/palette/place) · Task 6 (arrows). All spec sections map to a task.
- Type consistency: `comPeca/semPeca/comSeta/semSeta/posicionados/foraDoMapa/podado/paraJsonb/deJsonb` are used identically in Tasks 1, 2, 4. `corDaPeca` returns `String?` (hex) resolved to `Color` in Task 5 via the Sala's existing parser.
- The map asset is already committed in the worktree; `assets/images/` is already declared in `pubspec.yaml`.
