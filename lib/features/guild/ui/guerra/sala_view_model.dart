import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/pw_colors.dart';
import '../../data/formacao_repository.dart';
import '../../data/jogadores_repository.dart';
import '../../domain/guerra/formacao_guerra.dart';
import '../../domain/guerra/grupo_guerra.dart';
import 'auto_salvar.dart';
import 'sala_estado.dart';

/// The war room's view model: loads the board together with the roster it
/// is pruned against, keeps every mutation as a model-level rebuild (never
/// a mutation in place — `FormacaoGuerra` and `GrupoGuerra` are both
/// immutable), and **saves itself** a beat after each change (see
/// [AutoSalvar]).
///
/// A failed save is surfaced, never swallowed: [SalaPronta.sincronizacao]
/// goes to [Sincronizacao.erro] and the status line says so and offers a
/// retry. The board on screen is still correct; it simply has not reached
/// the server yet.
class SalaGuerrasViewModel extends Cubit<SalaEstado> {
  SalaGuerrasViewModel(
    this._formacaoRepo,
    this._jogadoresRepo, {
    Duration? debounce,
  }) : super(const SalaCarregando()) {
    _auto = AutoSalvar(
      salvar: _persistir,
      aoMudarStatus: _emitirSinc,
      espera: debounce ?? const Duration(milliseconds: 1500),
    );
  }

  final FormacaoRepository _formacaoRepo;
  final JogadoresRepository _jogadoresRepo;

  late final AutoSalvar _auto;

  /// The sentinel [SalaPronta.abaAtiva] holds for "every tab at once" —
  /// never a real tab name, since a staff member names tabs freely and
  /// this has to stay distinguishable from any of them.
  static const todas = '__todas__';

  @override
  Future<void> close() {
    _auto.dispose();
    return super.close();
  }

  /// Loads the board and the roster together. Only `transcrito` players
  /// count as the roster here — a `pendente` entry has no stats to show
  /// beside a name in a group. The board is pruned against that roster on
  /// arrival (`FormacaoGuerra.podada`), dropping anyone who left the guild
  /// or was never transcribed — a ghost member nobody could identify on
  /// screen otherwise.
  Future<void> carregar() async {
    emit(const SalaCarregando());
    final rFormacao = await _formacaoRepo.carregar();
    final rJogadores = await _jogadoresRepo.lista();

    final carregada = rFormacao.fold((c) => c, (_) => null);
    final jogadores = rJogadores.fold((js) => js, (_) => null);
    if (carregada == null || jogadores == null) {
      emit(const SalaFalha());
      return;
    }

    final transcritos = jogadores.where((j) => j.transcrito).toList();
    final podada = carregada.formacao.podada({
      for (final j in transcritos) j.id,
    });
    emit(
      SalaPronta(
        podada,
        transcritos,
        salvoEm: carregada.salvoEm,
        salvoPorEmail: carregada.salvoPorEmail,
      ),
    );
  }

  void mover(String jogadorId, int? destino) =>
      _atualizarFormacao((f) => f.moverMembro(jogadorId, destino));

  void alternarLider(int grupo, String jogadorId) =>
      _atualizarGrupo(grupo, (g) => g.alternarLider(jogadorId));

  void renomear(int grupo, String nome) =>
      _atualizarGrupo(grupo, (g) => g.renomear(nome));

  void recolorir(int grupo, String cor) =>
      _atualizarGrupo(grupo, (g) => g.recolorir(cor));

  /// Adds an empty group with a default name and colour — the staff member
  /// renames and recolours afterwards, the same two-step the roster's own
  /// "add player then correct" already follows. `FormacaoGuerra.comGrupo`
  /// is what enforces the twenty-group cap; past it this is a no-op. The
  /// group lands on whichever tab is active, or on the first tab when the
  /// active one is [todas] — [todas] is not a real tab a group can belong
  /// to.
  void novaPt() {
    final s = state;
    if (s is! SalaPronta) return;
    final aba = s.abaAtiva == todas
        ? s.formacao.abasEfetivas.first
        : s.abaAtiva;
    _atualizarFormacao(
      (f) => f.comGrupo(
        'Pt ${f.grupos.length + 1}',
        _coresPadrao[f.grupos.length % _coresPadrao.length],
        aba: aba,
      ),
    );
  }

  void removerPt(int grupo) => _atualizarFormacao((f) => f.semGrupo(grupo));

  /// Moves a single group to a different tab, rebuilding the group list in
  /// place rather than appending — the group keeps its position among its
  /// siblings, only its `aba` changes.
  void moverPtParaAba(int grupo, String aba) =>
      _atualizarGrupo(grupo, (g) => g.comAba(aba));

  /// Switches which tab is on screen. Accepts [todas] as well as any real
  /// tab name — the picker that calls this does not need to special-case
  /// the sentinel.
  void trocarAba(String aba) => _comEstado((s) => _pronta(s, abaAtiva: aba));

  /// Appends a new, empty tab and switches to it — a tab somebody just
  /// created is the one they meant to look at next.
  ///
  /// [FormacaoGuerra.novaAba] no-ops (returns the identical formation) on
  /// a blank, duplicate or reserved name, and that has to be read here:
  /// jumping [SalaPronta.abaAtiva] to `nome` regardless would point the
  /// screen at a tab that was never actually created — not a crash, since
  /// nothing renders a key for it, but every pt would vanish from the
  /// grid with no tab on screen explaining why.
  void novaAba(String nome) => _comEstado((s) {
    final novaFormacao = s.formacao.novaAba(nome);
    if (novaFormacao == s.formacao) return s;
    return _pronta(s, formacao: novaFormacao, abaAtiva: nome.trim());
  });

  /// Renames a tab. [SalaPronta.abaAtiva] follows the rename when it was
  /// pointed at the tab being renamed, so the screen does not silently
  /// jump away from what is on it — but only when the rename actually
  /// happened. The same no-op hazard [novaAba] guards against applies
  /// here: a rejected rename (blank, reserved or a duplicate of a
  /// *different* tab) must leave [SalaPronta.abaAtiva] exactly where it
  /// was, not pointed at a name `FormacaoGuerra` never adopted.
  void renomearAba(String antigo, String novo) => _comEstado((s) {
    final novaFormacao = s.formacao.renomearAba(antigo, novo);
    if (novaFormacao == s.formacao) return s;
    return _pronta(
      s,
      formacao: novaFormacao,
      abaAtiva: s.abaAtiva == antigo ? novo.trim() : s.abaAtiva,
    );
  });

  /// Drops a tab. [SalaPronta.abaAtiva] falls back to the formation's new
  /// first tab when the deleted one was active — never left pointing at a
  /// tab that no longer exists.
  void apagarAba(String aba) => _comEstado((s) {
    final novaFormacao = s.formacao.apagarAba(aba);
    return _pronta(
      s,
      formacao: novaFormacao,
      abaAtiva: s.abaAtiva == aba
          ? novaFormacao.abasEfetivas.first
          : s.abaAtiva,
    );
  });

  /// Replaces the drawer's whole filter — the three arguments are the
  /// filter's complete new state, not independent patches, so an omitted
  /// argument clears that filter rather than leaving a stale one behind.
  /// A panel with "classe", "atk mínimo" and "def mínimo" fields reads
  /// naturally this way: it always sends its own full state.
  void setFiltro({String? classe, int? atkMin, int? defMin}) => _comEstado(
    (s) => _pronta(
      s,
      classe: classe,
      definirClasse: true,
      atkMin: atkMin,
      definirAtkMin: true,
      defMin: defMin,
      definirDefMin: true,
    ),
  );

  /// A rotation of [PWColors.gradeHexes], cycled by the group's position —
  /// a new party is never born the same colour as its immediate neighbour.
  /// A *subset* and not the whole seven: every default here must also be a
  /// swatch the colour picker in `cartao_pt.dart` can select, which the
  /// grey at rung 0 and the red at rung 6 are kept out to leave as
  /// deliberately-chosen rather than default colours. Both read the same
  /// list, so a palette change can never give a pt a colour its own picker
  /// cannot show as selected. The staff member can always recolour
  /// afterwards.
  static final _coresPadrao = PWColors.gradeHexes.sublist(1, 6);

  /// Manual save — the status line's "try again" after an error. The auto
  /// saver calls [_persistir] directly on its own debounce.
  Future<void> salvar() async {
    // Drop any armed retry so this manual write is the only one in flight.
    _auto.cancelar();
    _emitirSinc(Sincronizacao.salvando);
    final ok = await _persistir();
    _emitirSinc(ok ? Sincronizacao.ocioso : Sincronizacao.erro);
  }

  /// Writes the board and, on success, stamps the audit onto the *live*
  /// state — an edit made during the round-trip is kept, never reverted.
  Future<bool> _persistir() async {
    final s = state;
    if (s is! SalaPronta) return false;
    final r = await _formacaoRepo.salvar(s.formacao);
    final atual = state;
    if (atual is! SalaPronta) return r.fold((_) => true, (_) => false);
    final ok = r.fold((_) => true, (_) => false);
    // A closed Cubit throws on emit — the screen may have been popped while
    // the write was in flight, so stamp the audit only if still open.
    if (ok && !isClosed) {
      final email = r.fold((e) => e, (_) => atual.salvoPorEmail);
      emit(
        SalaPronta(
          atual.formacao,
          atual.jogadores,
          salvoEm: DateTime.now(),
          salvoPorEmail: email,
          abaAtiva: atual.abaAtiva,
          classe: atual.classe,
          atkMin: atual.atkMin,
          defMin: atual.defMin,
          sincronizacao: atual.sincronizacao,
        ),
      );
    }
    return ok;
  }

  void _emitirSinc(Sincronizacao sinc) {
    if (isClosed) return;
    final s = state;
    if (s is! SalaPronta) return;
    emit(_pronta(s, sincronizacao: sinc));
  }

  void _atualizarFormacao(FormacaoGuerra Function(FormacaoGuerra) mudar) =>
      _comEstado((s) => _pronta(s, formacao: mudar(s.formacao)));

  void _atualizarGrupo(int grupo, GrupoGuerra Function(GrupoGuerra) mudar) {
    _atualizarFormacao((f) {
      if (grupo < 0 || grupo >= f.grupos.length) return f;
      return FormacaoGuerra(
        grupos: [
          for (var i = 0; i < f.grupos.length; i++)
            if (i == grupo) mudar(f.grupos[i]) else f.grupos[i],
        ],
        // The explicit tab list must survive a group-level edit — dropping
        // it here would fall back to tabs derived from the groups
        // themselves, silently losing an empty tab nobody has put a group
        // on yet.
        abas: f.abas,
      );
    });
  }

  /// Reads the current state as [SalaPronta], applies `mudar` and emits the
  /// result — a no-op while the board has not loaded. Every setter below
  /// that is not a plain formation rebuild goes through this, so none of
  /// them has to repeat the `state is! SalaPronta` guard.
  void _comEstado(SalaPronta Function(SalaPronta) mudar) {
    final s = state;
    if (s is! SalaPronta) return;
    final novo = mudar(s);
    emit(novo);
    // Only a real formation change is persisted — switching the active tab
    // or the drawer filter rebuilds the state with the *same* formation
    // instance, so identity tells the two apart and the filter never
    // triggers a redundant write.
    if (!identical(novo.formacao, s.formacao)) _auto.agendar();
  }

  /// Rebuilds a [SalaPronta] from an existing one, carrying over every
  /// field the caller does not name. `classe`, `atkMin` and `defMin` are
  /// true nullable filters — passing `null` for one of them has to be able
  /// to *clear* it rather than read as "leave it alone" — so each needs
  /// its own `definir*` flag to say whether that argument is in play at
  /// all. `formacao` and `abaAtiva` need no such flag: nothing ever wants
  /// to set either of them to absent.
  SalaPronta _pronta(
    SalaPronta s, {
    FormacaoGuerra? formacao,
    String? abaAtiva,
    String? classe,
    bool definirClasse = false,
    int? atkMin,
    bool definirAtkMin = false,
    int? defMin,
    bool definirDefMin = false,
    Sincronizacao? sincronizacao,
  }) => SalaPronta(
    formacao ?? s.formacao,
    s.jogadores,
    salvoEm: s.salvoEm,
    salvoPorEmail: s.salvoPorEmail,
    abaAtiva: abaAtiva ?? s.abaAtiva,
    classe: definirClasse ? classe : s.classe,
    atkMin: definirAtkMin ? atkMin : s.atkMin,
    defMin: definirDefMin ? defMin : s.defMin,
    sincronizacao: sincronizacao ?? s.sincronizacao,
  );
}
