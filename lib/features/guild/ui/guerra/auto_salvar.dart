import 'dart:async';

/// Where a shared board stands with the server, for an honest status line.
/// `salvando` also covers the brief debounce window before the write starts —
/// the change is on its way, which is what the user needs to know.
enum Sincronizacao { ocioso, salvando, erro }

/// Debounced autosave for the one shared board. Call [agendar] after every
/// change that must persist; it writes once, a beat after the edits stop, so a
/// burst of drags is a single write rather than one per drag. A failure is
/// retried after a pause and surfaced through [aoMudarStatus], never swallowed —
/// a silent failure would let someone trust a plan the server never received.
class AutoSalvar {
  AutoSalvar({
    required this.salvar,
    required this.aoMudarStatus,
    this.espera = const Duration(milliseconds: 1500),
    this.esperaAposErro = const Duration(seconds: 5),
  });

  /// Persists the current board. Returns true on success. Must read the live
  /// state itself — the timer fires after the edits, so whatever it saves is
  /// already the latest.
  final Future<bool> Function() salvar;
  final void Function(Sincronizacao) aoMudarStatus;
  final Duration espera;
  final Duration esperaAposErro;

  Timer? _timer;
  bool _emVoo = false;

  /// A change happened: mark it pending and (re)start the debounce.
  void agendar() {
    aoMudarStatus(Sincronizacao.salvando);
    _timer?.cancel();
    _timer = Timer(espera, _executar);
  }

  Future<void> _executar() async {
    // A write is already in flight — wait and try again so the newest edits
    // are the ones that land, never a half-stale snapshot racing the fresh one.
    if (_emVoo) {
      _timer = Timer(espera, _executar);
      return;
    }
    _emVoo = true;
    final ok = await salvar();
    _emVoo = false;
    if (ok) {
      aoMudarStatus(Sincronizacao.ocioso);
    } else {
      aoMudarStatus(Sincronizacao.erro);
      _timer?.cancel();
      _timer = Timer(esperaAposErro, _executar);
    }
  }

  /// Fires the pending write now, if any — for a manual "try again" after an
  /// error, so the user is not left waiting on the retry timer.
  void agora() {
    _timer?.cancel();
    unawaited(_executar());
  }

  void dispose() => _timer?.cancel();
}
