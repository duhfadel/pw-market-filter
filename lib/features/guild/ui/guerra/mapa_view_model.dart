import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/formacao_repository.dart';
import '../../data/jogadores_repository.dart';
import '../../data/mapa_repository.dart';
import '../../domain/guerra/mapa_guerra.dart';
import 'auto_salvar.dart';
import 'mapa_estado.dart';

/// Joins the formation (who / pt-colour), the roster (id → name/class) and the
/// map's own positions/arrows into one ready state, and edits the map. The
/// formation and roster are read-only here — the Sala owns them; this screen
/// only moves pieces and draws arrows.
class MapaGuerraViewModel extends Cubit<MapaEstado> {
  MapaGuerraViewModel(
    this._formacaoRepo,
    this._jogadoresRepo,
    this._mapaRepo, {
    Duration? debounce,
  }) : super(const MapaCarregando()) {
    _auto = AutoSalvar(
      salvar: _persistir,
      aoMudarStatus: _emitirSinc,
      espera: debounce ?? const Duration(milliseconds: 1500),
    );
  }

  late final AutoSalvar _auto;

  final FormacaoRepository _formacaoRepo;
  final JogadoresRepository _jogadoresRepo;
  final MapaRepository _mapaRepo;

  /// The undo stack: a snapshot of the map before each change. Transient —
  /// not saved and not carried in any link, so a reload starts it empty. A
  /// cap keeps a long session from growing it without bound.
  final List<MapaGuerra> _historico = [];
  static const _maxHistorico = 80;

  // Monotonic source for annotation ids — unique within a session, which is
  // all an id needs to be to address an annotation for move/edit/remove.
  int _seqAnotacao = 0;
  String _novaIdAnotacao() =>
      'a${DateTime.now().microsecondsSinceEpoch}_${_seqAnotacao++}';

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

    // Mirror the Sala: only transcribed players, and prune ghost members from
    // the formation so a placed id always resolves to a real player.
    final transcritos = jogadores.where((j) => j.transcrito).toList();
    final podada = carregada.formacao.podada({
      for (final j in transcritos) j.id,
    });
    _historico.clear();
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

  /// Reverts the last change of any kind — a move, a placement, a removal, an
  /// arrow drawn or deleted, even a clear or reset. One step per press.
  void desfazer() {
    final s = state;
    if (s is! MapaPronto || _historico.isEmpty) return;
    final anterior = _historico.removeLast();
    emit(s.copyWith(mapa: anterior, podeDesfazer: _historico.isNotEmpty));
    _auto.agendar();
  }

  /// Clears every arrow, keeping the pieces. Undoable.
  void apagarSetas() => _mudarMapa((m) => m.semSetas());

  /// Clears everything — pieces, arrows and annotations. Undoable, so a
  /// misfire is one Desfazer away; the screen still confirms before calling it.
  void resetar() => _mudarMapa((_) => const MapaGuerra());

  /// Adds a text annotation at the centre, for the user to drag into place.
  void adicionarTexto(String texto) =>
      _novaAnotacao(TipoAnotacao.texto, texto);

  /// Adds an icon-marker annotation at the centre (see `anotacao_icones.dart`).
  void adicionarIcone(String chave) =>
      _novaAnotacao(TipoAnotacao.icone, chave);

  void _novaAnotacao(TipoAnotacao tipo, String valor) => _mudarMapa(
    (m) => m.comAnotacao(
      AnotacaoMapa(
        id: _novaIdAnotacao(),
        tipo: tipo,
        x: 0.5,
        y: 0.5,
        valor: valor,
      ),
    ),
  );

  void moverAnotacao(String id, double x, double y) =>
      _mudarMapa((m) => m.moverAnotacao(id, x, y));

  void editarAnotacao(String id, String valor) =>
      _mudarMapa((m) => m.editarAnotacao(id, valor));

  void removerAnotacao(String id) => _mudarMapa((m) => m.semAnotacao(id));

  void moverPeca(String jogadorId, double x, double y) =>
      _mudarMapa((m) => m.comPeca(jogadorId, x, y));

  void tirarDoMapa(String jogadorId) => _mudarMapa((m) => m.semPeca(jogadorId));

  void adicionarSeta(SetaMapa seta) => _mudarMapa((m) => m.comSeta(seta));

  void apagarSeta(int indice) => _mudarMapa((m) => m.semSeta(indice));

  void trocarModo(ModoMapa modo) {
    final s = state;
    if (s is! MapaPronto) return;
    emit(s.copyWith(modo: modo));
  }

  /// Manual save — the status line's "try again" after an error. The auto
  /// saver (see [AutoSalvar]) calls [_persistir] directly on its own debounce.
  Future<void> salvar() async {
    // Drop any armed retry so this manual write is the only one in flight.
    _auto.cancelar();
    _emitirSinc(Sincronizacao.salvando);
    final ok = await _persistir();
    _emitirSinc(ok ? Sincronizacao.ocioso : Sincronizacao.erro);
  }

  /// Writes the board and, on success, stamps the audit onto the *live* state
  /// — an edit made during the round-trip is kept, never reverted (the stale
  /// positions are pruned the same way the payload was).
  Future<bool> _persistir() async {
    final s = state;
    if (s is! MapaPronto) return false;
    final podado = s.mapa.podado(s.colocados);
    final r = await _mapaRepo.salvar(podado);
    final atual = state;
    if (atual is! MapaPronto) return r.fold((_) => true, (_) => false);
    final ok = r.fold((_) => true, (_) => false);
    // The screen may have been popped while the write was in flight — a
    // closed Cubit throws on emit, so stamp the audit only if still open.
    if (ok && !isClosed) {
      final email = r.fold((e) => e, (_) => atual.salvoPorEmail);
      emit(
        atual.copyWith(
          mapa: atual.mapa.podado(atual.colocados),
          salvoEm: DateTime.now().toUtc(),
          salvoPorEmail: email,
        ),
      );
    }
    return ok;
  }

  void _emitirSinc(Sincronizacao sinc) {
    if (isClosed) return;
    final s = state;
    if (s is! MapaPronto) return;
    emit(s.copyWith(sincronizacao: sinc));
  }

  @override
  Future<void> close() {
    _auto.dispose();
    return super.close();
  }

  void _mudarMapa(MapaGuerra Function(MapaGuerra) mudar) {
    final s = state;
    if (s is! MapaPronto) return;
    _historico.add(s.mapa);
    if (_historico.length > _maxHistorico) _historico.removeAt(0);
    emit(s.copyWith(mapa: mudar(s.mapa), podeDesfazer: true));
    _auto.agendar();
  }
}
