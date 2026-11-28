import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/pw_colors.dart';
import '../../../../core/theme/pw_theme.dart';
import '../../domain/guerra/grupo_guerra.dart';
import '../../domain/guerra/mapa_guerra.dart';
import '../../domain/jogador.dart';
import 'mapa_estado.dart';
import 'mapa_view_model.dart';
import 'rotulos_guerra.dart';
import 'widgets/peca_mapa.dart';
import 'widgets/setas_painter.dart';

const _corNeutra = '#9A93B8';

/// The war map: reads the Sala de Guerras formation and lets staff drag a
/// per-player token (class icon + name, framed in the pt's colour) anywhere
/// over the fixed TW map, and draw attack arrows. The formation owns WHO is
/// in each pt; this screen owns WHERE each sits and the arrows.
class MapaGuerraView extends StatelessWidget {
  const MapaGuerraView({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<MapaGuerraViewModel>()..carregar(),
    child: const _Tela(),
  );
}

class _Tela extends StatelessWidget {
  const _Tela();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: PWColors.surface,
    appBar: AppBar(
      backgroundColor: PWColors.surface,
      title: const Text(
        'Mapa de guerra',
        style: TextStyle(fontFamily: PWTheme.display, color: PWColors.papel),
      ),
    ),
    body: BlocBuilder<MapaGuerraViewModel, MapaEstado>(
      builder: (context, estado) => switch (estado) {
        MapaCarregando() => const Center(
          child: CircularProgressIndicator(color: PWColors.accent),
        ),
        MapaFalha() => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Não deu para carregar o mapa.',
                style: TextStyle(color: PWColors.textMuted),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => context.read<MapaGuerraViewModel>().carregar(),
                child: const Text('Tentar de novo'),
              ),
            ],
          ),
        ),
        MapaPronto() => _Corpo(state: estado),
      },
    ),
  );
}

class _Corpo extends StatelessWidget {
  const _Corpo({required this.state});

  final MapaPronto state;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<MapaGuerraViewModel>();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: _BarraTopo(state: state, vm: vm),
        ),
        const Divider(height: 1),
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) {
              final largo = c.maxWidth >= 760;
              final paleta = _Paleta(state: state);
              final mapa = Center(child: _CaixaMapa(state: state));
              if (largo) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 214,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(12),
                        child: paleta,
                      ),
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            Expanded(child: mapa),
                            const _Dica(),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              }
              return SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [paleta, const SizedBox(height: 12), mapa, const _Dica()],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The mode toggle, the audit line and Salvar — the same audit the Sala shows,
/// read from the one shared row.
class _BarraTopo extends StatelessWidget {
  const _BarraTopo({required this.state, required this.vm});

  final MapaPronto state;
  final MapaGuerraViewModel vm;

  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    alignment: WrapAlignment.spaceBetween,
    spacing: 12,
    runSpacing: 8,
    children: [
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        runSpacing: 8,
        children: [
          SegmentedButton<ModoMapa>(
            segments: const [
              ButtonSegment(
                value: ModoMapa.mover,
                icon: Icon(Icons.open_with, size: 18),
                label: Text('Mover'),
              ),
              ButtonSegment(
                value: ModoMapa.seta,
                icon: Icon(Icons.arrow_outward, size: 18),
                label: Text('Seta'),
              ),
            ],
            selected: {state.modo},
            onSelectionChanged: (s) => vm.trocarModo(s.first),
          ),
          // Disabled when there is nothing to act on — a button that does
          // nothing teaches distrust of the ones that do.
          TextButton.icon(
            onPressed: state.podeDesfazer ? vm.desfazer : null,
            icon: const Icon(Icons.undo, size: 18),
            label: const Text('Desfazer'),
          ),
          TextButton.icon(
            onPressed: state.mapa.setas.isEmpty ? null : vm.apagarSetas,
            icon: const Icon(Icons.clear_all, size: 18),
            label: const Text('Apagar setas'),
          ),
          TextButton.icon(
            onPressed: state.mapa.vazio ? null : () => _confirmarReset(context),
            icon: const Icon(Icons.restart_alt, size: 18),
            label: const Text('Resetar'),
            style: TextButton.styleFrom(foregroundColor: PWColors.danger),
          ),
        ],
      ),
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 240),
            child: Text(
              rotuloSalvo(state.salvoEm, state.salvoPorEmail),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: const TextStyle(color: PWColors.apagado, fontSize: 12),
            ),
          ),
          FilledButton.icon(
            onPressed: state.salvando ? null : vm.salvar,
            icon: state.salvando
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined, size: 18),
            label: const Text('Salvar'),
          ),
        ],
      ),
    ],
  );

  /// Reset wipes every piece and arrow, so it asks first — though Desfazer
  /// can still bring it all back afterwards.
  Future<void> _confirmarReset(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: PWColors.painel,
        title: const Text(
          'Resetar o mapa?',
          style: TextStyle(color: PWColors.papel),
        ),
        content: const Text(
          'Apaga todas as peças e setas. Dá para desfazer.',
          style: TextStyle(color: PWColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: PWColors.danger),
            child: const Text('Resetar'),
          ),
        ],
      ),
    );
    if (ok ?? false) vm.resetar();
  }
}

/// The "Fora do mapa" pool: placed players with no position yet, grouped by
/// their pt and draggable onto the map.
class _Paleta extends StatelessWidget {
  const _Paleta({required this.state});

  final MapaPronto state;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<MapaGuerraViewModel>();
    final fora = state.mapa.foraDoMapa(state.colocados);
    final grupos = [
      for (final g in state.formacao.grupos)
        if (_idsForaDoGrupo(g, fora).isNotEmpty) g,
    ];
    // A DragTarget so a token dragged off the map and onto this column is
    // sent back to the pool, the spec's second way to unplace a piece
    // besides the ✕. A 1px border (transparent → accent) marks it while a
    // drag hovers, without shifting the layout.
    return DragTarget<String>(
      onAcceptWithDetails: (d) => vm.tirarDoMapa(d.data),
      builder: (context, cand, rej) => Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: cand.isEmpty ? Colors.transparent : PWColors.accent,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'FORA DO MAPA',
              style: TextStyle(
                color: PWColors.apagado,
                fontSize: 11,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            if (grupos.isEmpty)
              const Text(
                'Todos no mapa.',
                style: TextStyle(color: PWColors.apagado, fontSize: 12),
              ),
            for (final g in grupos)
              _GrupoPaleta(grupo: g, fora: fora, porId: state.porId),
          ],
        ),
      ),
    );
  }

  List<String> _idsForaDoGrupo(GrupoGuerra g, Set<String> fora) => [
    for (final m in g.membros)
      if (fora.contains(m.jogadorId)) m.jogadorId,
  ];
}

class _GrupoPaleta extends StatelessWidget {
  const _GrupoPaleta({
    required this.grupo,
    required this.fora,
    required this.porId,
  });

  final GrupoGuerra grupo;
  final Set<String> fora;
  final Map<String, Jogador> porId;

  @override
  Widget build(BuildContext context) {
    final cor = corDaPtDeHex(grupo.cor);
    final jogadores = [
      for (final m in grupo.membros)
        if (fora.contains(m.jogadorId) && porId[m.jogadorId] != null)
          porId[m.jogadorId]!,
    ];
    if (jogadores.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            grupo.nome,
            style: TextStyle(color: cor, fontSize: 11, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final j in jogadores) _PecaArrastavel(jogador: j, cor: cor),
            ],
          ),
        ],
      ),
    );
  }
}

/// The map box: the fixed image with the positioned tokens over it. Drops
/// (from the pool or a token being repositioned) land on the whole-box
/// `DragTarget`, which converts the pointer to fractions and calls
/// `moverPeca` (an upsert, so repositioning never duplicates).
class _CaixaMapa extends StatefulWidget {
  const _CaixaMapa({required this.state});

  final MapaPronto state;

  @override
  State<_CaixaMapa> createState() => _CaixaMapaState();
}

class _CaixaMapaState extends State<_CaixaMapa> {
  final _boxKey = GlobalKey();

  // The arrow being dragged right now, in fractions — null outside a drag.
  Offset? _setaInicio;
  Offset? _setaFim;

  RenderBox get _box => _boxKey.currentContext!.findRenderObject() as RenderBox;

  Offset _fracDaGlobal(Offset global) {
    final local = _box.globalToLocal(global);
    final s = _box.size;
    return Offset(
      (local.dx / s.width).clamp(0.0, 1.0),
      (local.dy / s.height).clamp(0.0, 1.0),
    );
  }

  void _terminarSeta(MapaGuerraViewModel vm) {
    final a = _setaInicio;
    final b = _setaFim;
    setState(() {
      _setaInicio = null;
      _setaFim = null;
    });
    if (a == null || b == null) return;
    final s = _box.size;
    final dx = (a.dx - b.dx) * s.width;
    final dy = (a.dy - b.dy) * s.height;
    // Ignore a tap-sized drag — that is a delete, not an arrow.
    if (dx * dx + dy * dy < 12 * 12) return;
    vm.adicionarSeta(SetaMapa(x1: a.dx, y1: a.dy, x2: b.dx, y2: b.dy));
  }

  void _apagarPerto(Offset global, MapaGuerraViewModel vm, MapaGuerra mapa) {
    final p = _box.globalToLocal(global);
    final s = _box.size;
    int? alvo;
    var melhor = 14.0;
    for (var i = 0; i < mapa.setas.length; i++) {
      final a = Offset(mapa.setas[i].x1 * s.width, mapa.setas[i].y1 * s.height);
      final b = Offset(mapa.setas[i].x2 * s.width, mapa.setas[i].y2 * s.height);
      final d = _distPontoSegmento(p, a, b);
      if (d < melhor) {
        melhor = d;
        alvo = i;
      }
    }
    if (alvo != null) vm.apagarSeta(alvo);
  }

  double _distPontoSegmento(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final t = ab.distanceSquared == 0
        ? 0.0
        : (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / ab.distanceSquared)
              .clamp(0.0, 1.0);
    final proj = a + ab * t;
    return (p - proj).distance;
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final vm = context.read<MapaGuerraViewModel>();
    final modoSeta = state.modo == ModoMapa.seta;
    return AspectRatio(
      aspectRatio: 1024 / 770,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: DragTarget<String>(
          onAcceptWithDetails: (d) {
            final f = _fracDaGlobal(d.offset);
            vm.moverPeca(d.data, f.dx, f.dy);
          },
          builder: (context, cand, rej) => LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth;
              final h = c.maxHeight;
              return Stack(
                key: _boxKey,
                fit: StackFit.expand,
                children: [
                  Image.asset('assets/images/mapa_tw.webp', fit: BoxFit.cover),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: SetasPainter(
                          state.mapa.setas,
                          previewA: _setaInicio,
                          previewB: _setaFim,
                        ),
                      ),
                    ),
                  ),
                  for (final p in state.mapa.posicionados(state.colocados))
                    if (state.porId[p.jogadorId] != null)
                      Positioned(
                        left: p.x * w - 24,
                        top: p.y * h - 19,
                        width: 48,
                        child: _PecaArrastavel(
                          jogador: state.porId[p.jogadorId]!,
                          cor: corDaPtDeHex(
                            state.corDaPeca(p.jogadorId) ?? _corNeutra,
                          ),
                          mostrarRemover: state.modo == ModoMapa.mover,
                          onRemover: () => vm.tirarDoMapa(p.jogadorId),
                          arrastavel: state.modo == ModoMapa.mover,
                        ),
                      ),
                  // The seta-mode gesture layer sits above everything: a pan
                  // draws an arrow, a tap near one deletes it. Absent in move
                  // mode, so tokens drag normally.
                  if (modoSeta)
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onPanStart: (d) => setState(() {
                          final f = _fracDaGlobal(d.globalPosition);
                          _setaInicio = f;
                          _setaFim = f;
                        }),
                        onPanUpdate: (d) => setState(
                          () => _setaFim = _fracDaGlobal(d.globalPosition),
                        ),
                        onPanEnd: (_) => _terminarSeta(vm),
                        onTapUp: (d) =>
                            _apagarPerto(d.globalPosition, vm, state.mapa),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// A player token that can be dragged onto (or around) the map. With
/// [mostrarRemover] it carries a small ✕ that sends the player back to the
/// pool — shown only in move mode, where a tap cannot be mistaken for the
/// start of an arrow.
class _PecaArrastavel extends StatelessWidget {
  const _PecaArrastavel({
    required this.jogador,
    required this.cor,
    this.mostrarRemover = false,
    this.onRemover,
    this.arrastavel = true,
  });

  final Jogador jogador;
  final Color cor;
  final bool mostrarRemover;
  final VoidCallback? onRemover;

  /// False in Seta mode for the on-map tokens: a non-draggable token lets the
  /// arrow-drawing gesture layer win a pointer-down that starts on a piece,
  /// instead of the token's own `Draggable` stealing it and moving the piece.
  final bool arrastavel;

  @override
  Widget build(BuildContext context) {
    final peca = PecaMapa(jogador: jogador, cor: cor);
    final child = mostrarRemover
        ? Stack(
            clipBehavior: Clip.none,
            children: [
              peca,
              Positioned(
                right: 0,
                top: -6,
                child: GestureDetector(
                  onTap: onRemover,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: const BoxDecoration(
                      color: PWColors.surface,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      '✕',
                      style: TextStyle(color: PWColors.apagado, fontSize: 11),
                    ),
                  ),
                ),
              ),
            ],
          )
        : peca;
    if (!arrastavel) return child;
    return MouseRegion(
      cursor: SystemMouseCursors.grab,
      child: Draggable<String>(
        data: jogador.id,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: Material(color: Colors.transparent, child: peca),
        childWhenDragging: Opacity(opacity: 0.25, child: peca),
        child: child,
      ),
    );
  }
}

class _Dica extends StatelessWidget {
  const _Dica();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(top: 8),
    child: Text(
      'Mover: arraste cada jogador pelo mapa (o ✕ devolve à coluna). '
      'Seta: troque o modo e arraste de um ponto a outro para marcar um ataque.',
      style: TextStyle(color: PWColors.apagado, fontSize: 11.5),
    ),
  );
}
