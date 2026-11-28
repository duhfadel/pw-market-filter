import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/result/result.dart';
import '../../../../core/theme/pw_colors.dart';
import '../../../../core/theme/pw_theme.dart';
import '../../../../core/widgets/game_icon.dart';
import '../../../../market/ocupacoes.dart';
import '../../domain/guerra/formacao_guerra.dart';
import '../../domain/jogador.dart';
import '../mensagens.dart';
import 'sala_estado.dart';
import 'sala_view_model.dart';
import 'widgets/cartao_pt.dart';
import 'widgets/chip_jogador.dart';

/// Below this width the two columns stack — the available pool on top, the
/// pts below — the same breakpoint shape `RosterView` already uses for its
/// table-versus-cards switch, chosen the same way: by what fits, not by a
/// device category.
const double _larguraDuasColunas = 760;

/// The pt column's width — both the pool column on the left and every pt
/// card on the right in the wide layout, which is why `_Pronta` reads this
/// constant for the left column instead of its own literal `300`: the two
/// sides of the board are meant to line up, and a resize that touched only
/// one would quietly break that. On the right it also doubles as the
/// minimum before a card gives up and matches the available width instead,
/// the guard that keeps a 300px card from overflowing a phone narrower than
/// that.
const double _larguraCartaoPt = 300;

/// "salvo há N min · quem" from [SalaPronta.salvoEm] and
/// [SalaPronta.salvoPorEmail] — a finer grain than `rotuloAtualizado` in
/// `tempo.dart` on purpose: that one tracks a sheet correction, read in
/// days, while a board save happens minute to minute during a single
/// editing session. The author is appended only when known — both a save
/// made before this column existed and one read back anonymously still owe
/// nobody a name — and the label is what the author rides in on, since
/// [salvoEm] is read from the server now and not only from this session's
/// own save, so a teammate's save shows up here too.
String _rotuloSalvo(DateTime? salvoEm, String? salvoPorEmail) {
  if (salvoEm == null) return 'ainda não salvo';
  final diff = DateTime.now().difference(salvoEm);
  final quando = diff.inMinutes < 1
      ? 'salvo agora'
      : diff.inMinutes < 60
      ? 'salvo há ${diff.inMinutes} min'
      : 'salvo há ${diff.inHours} h';
  if (salvoPorEmail == null || salvoPorEmail.isEmpty) return quando;
  return '$quando · $salvoPorEmail';
}

/// The war room: the roster not yet placed on one side, the pts on the
/// other. A chip moves between the two by its grab handle
/// (`ChipJogador`'s `_Pega`): dragged onto a pt it calls `vm.mover(id, i)`,
/// dragged onto the pool it calls `vm.mover(id, null)`.
class SalaGuerrasView extends StatelessWidget {
  const SalaGuerrasView({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<SalaGuerrasViewModel>()..carregar(),
    child: const _Tela(),
  );
}

class _Tela extends StatefulWidget {
  const _Tela();

  @override
  State<_Tela> createState() => _TelaState();
}

class _TelaState extends State<_Tela> {
  final _buscaController = TextEditingController();
  String _busca = '';
  StreamSubscription<GuildFailure>? _sub;

  @override
  void initState() {
    super.initState();
    // Listened to here, once, rather than re-subscribed on every rebuild —
    // `falhasSalvar` is a one-shot channel the view model never replays, so
    // a subscription created inside `build` would miss whatever fired
    // between two builds.
    _sub = context.read<SalaGuerrasViewModel>().falhasSalvar.listen((falha) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mensagemDoGuildErro(falha.erro))));
    });
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    _buscaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: PWColors.surface,
    appBar: AppBar(
      backgroundColor: PWColors.surface,
      title: const Text(
        'Sala de guerras',
        style: TextStyle(fontFamily: PWTheme.display, color: PWColors.papel),
      ),
    ),
    body: Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Divider(height: 1),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: BlocBuilder<SalaGuerrasViewModel, SalaEstado>(
            builder: (context, state) => _BarraSalvar(state: state),
          ),
        ),
        Expanded(
          child: BlocBuilder<SalaGuerrasViewModel, SalaEstado>(
            builder: (context, state) => switch (state) {
              SalaCarregando() => const Center(
                child: CircularProgressIndicator(color: PWColors.accent),
              ),
              SalaFalha() => const Center(
                child: Text(
                  'Não deu para carregar a sala de guerras.',
                  style: TextStyle(color: PWColors.textMuted),
                ),
              ),
              SalaPronta() => _Pronta(
                state: state,
                busca: _busca,
                controller: _buscaController,
                onBuscaChange: (v) => setState(() => _busca = v),
              ),
            },
          ),
        ),
      ],
    ),
  );
}

/// The save button and its "last saved" label. A [Wrap] rather than a [Row]
/// — this bar sits above everything else and, on a narrow screen, a row
/// that does not fit would overflow exactly the way the sibling iteration's
/// AppBar once did; wrapping to a second line costs nothing a board this
/// small cannot spare.
class _BarraSalvar extends StatelessWidget {
  const _BarraSalvar({required this.state});

  final SalaEstado state;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<SalaGuerrasViewModel>();
    final pronta = state is SalaPronta ? state as SalaPronta : null;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      spacing: 12,
      runSpacing: 8,
      children: [
        // Bounded so a long institutional email ellipsizes instead of
        // pushing the save button off a narrow screen — a `Wrap` gives each
        // child its own intrinsic width, which for a bare `Text` is however
        // long the string is.
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 240),
          child: Text(
            _rotuloSalvo(pronta?.salvoEm, pronta?.salvoPorEmail),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: const TextStyle(color: PWColors.apagado, fontSize: 12),
          ),
        ),
        FilledButton.icon(
          onPressed: pronta == null ? null : vm.salvar,
          icon: const Icon(Icons.save_outlined, size: 18),
          label: const Text('Salvar formação'),
        ),
      ],
    );
  }
}

class _Pronta extends StatelessWidget {
  const _Pronta({
    required this.state,
    required this.busca,
    required this.controller,
    required this.onBuscaChange,
  });

  final SalaPronta state;
  final String busca;
  final TextEditingController controller;
  final ValueChanged<String> onBuscaChange;

  @override
  Widget build(BuildContext context) {
    final jogadoresPorId = {for (final j in state.jogadores) j.id: j};

    // `state.disponiveisVisiveis` is the pool already narrowed by the
    // drawer's own classe/atk/def filter — resolved and alphabetised here,
    // on the screen, which is where "how the pool looks" belongs rather
    // than in the model. `state.disponiveis` (the raw id list) would skip
    // that filter entirely.
    final disponiveis = [...state.disponiveisVisiveis]
      ..sort((a, b) => a.nome.compareTo(b.nome));

    final filtro = busca.trim().toLowerCase();
    final filtrados = filtro.isEmpty
        ? disponiveis
        : disponiveis
              .where((j) => j.nome.toLowerCase().contains(filtro))
              .toList();

    final esquerda = _Disponiveis(
      state: state,
      jogadores: filtrados,
      total: disponiveis.length,
      controller: controller,
      onBuscaChange: onBuscaChange,
    );
    final direita = _GradePts(state: state, jogadoresPorId: jogadoresPorId);

    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth > _larguraDuasColunas) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: _larguraCartaoPt, child: esquerda),
                const SizedBox(width: 16),
                Expanded(child: direita),
              ],
            ),
          );
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [esquerda, const SizedBox(height: 16), direita],
          ),
        );
      },
    );
  }
}

/// The left column: search plus the unplaced roster, as chips with no leader
/// crown and no remove cross — there is nothing to toggle or send back from
/// the pool itself. The whole column is a `DragTarget<String>`: dropping a
/// dragged `jogadorId` here calls `vm.mover(id, null)`, which is simply
/// "remove from every group" — there is no destination of its own to
/// refuse, unlike a pt, which can be full.
class _Disponiveis extends StatelessWidget {
  const _Disponiveis({
    required this.state,
    required this.jogadores,
    required this.total,
    required this.controller,
    required this.onBuscaChange,
  });

  final SalaPronta state;
  final List<Jogador> jogadores;
  final int total;
  final TextEditingController controller;
  final ValueChanged<String> onBuscaChange;

  /// The classes actually present in the transcribed roster, in the
  /// game's own order (`classesDoJogo`), with anything that order does not
  /// know about — there should be none, but `classe` is free text typed by
  /// hand — tacked on alphabetically at the end. The same derivation
  /// `RosterView._classesPresentes` uses, so the class filter here never
  /// offers a class nobody in this guild plays.
  List<String> _classesPresentes() {
    final presentes = <String>{
      for (final j in state.jogadores)
        if (j.classe != null) j.classe!,
    };
    final conhecidas = [
      for (final c in classesDoJogo)
        if (presentes.contains(c)) c,
    ];
    final desconhecidas = presentes.difference(conhecidas.toSet()).toList()
      ..sort();
    return [...conhecidas, ...desconhecidas];
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.read<SalaGuerrasViewModel>();
    return DragTarget<String>(
      onAcceptWithDetails: (details) => vm.mover(details.data, null),
      builder: (context, candidatos, rejeitados) {
        final recebendo = candidatos.isNotEmpty;
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: recebendo ? PWColors.surfaceRaised : PWColors.painel,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: recebendo ? PWColors.accent : PWColors.filete,
              width: recebendo ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Disponíveis ($total)',
                style: const TextStyle(
                  color: PWColors.papel,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('busca_disponiveis'),
                controller: controller,
                onChanged: onBuscaChange,
                style: const TextStyle(color: PWColors.papel),
                decoration: const InputDecoration(
                  hintText: 'Buscar jogador…',
                  prefixIcon: Icon(Icons.search, color: PWColors.apagado),
                ),
              ),
              const SizedBox(height: 10),
              _FiltrosDisponiveis(
                state: state,
                classes: _classesPresentes(),
              ),
              const SizedBox(height: 10),
              if (jogadores.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'Nenhum jogador disponível.',
                    style: TextStyle(color: PWColors.apagado, fontSize: 12),
                  ),
                )
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final j in jogadores)
                      ChipJogador(key: ValueKey('disp_${j.id}'), jogador: j),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Classe / Atq ≥ / Def ≥ over the pool. [SalaGuerrasViewModel.setFiltro]
/// replaces its whole filter on every call rather than patching one field,
/// so each control here passes the *other two*'s current value straight
/// off [state] — never `null` by omission — alongside the one it just
/// changed. `Wrap` for the classe chips and a `Row` of two `Expanded`
/// fields for the numbers: neither can overflow a narrow phone, where this
/// whole column stacks at full window width.
class _FiltrosDisponiveis extends StatelessWidget {
  const _FiltrosDisponiveis({required this.state, required this.classes});

  final SalaPronta state;
  final List<String> classes;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<SalaGuerrasViewModel>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _ChipClasseFiltro(
              key: const Key('filtro_classe_todas'),
              label: 'Todas',
              selecionada: state.classe == null,
              onTap: () => vm.setFiltro(
                classe: null,
                atkMin: state.atkMin,
                defMin: state.defMin,
              ),
            ),
            for (final classe in classes)
              _ChipClasseFiltro(
                key: ValueKey('filtro_classe_$classe'),
                label: classe,
                ocupacao: ocupacaoDaClasse[classe],
                selecionada: state.classe == classe,
                onTap: () => vm.setFiltro(
                  classe: classe,
                  atkMin: state.atkMin,
                  defMin: state.defMin,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _CampoMinimo(
                key: const Key('filtro_atk_min'),
                label: 'Atq ≥',
                value: state.atkMin,
                onChanged: (v) => vm.setFiltro(
                  classe: state.classe,
                  atkMin: v,
                  defMin: state.defMin,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _CampoMinimo(
                key: const Key('filtro_def_min'),
                label: 'Def ≥',
                value: state.defMin,
                onChanged: (v) => vm.setFiltro(
                  classe: state.classe,
                  atkMin: state.atkMin,
                  defMin: v,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// One classe filter chip — a toggle with no local state of its own; the
/// filter it represents lives in [SalaPronta.classe].
class _ChipClasseFiltro extends StatelessWidget {
  const _ChipClasseFiltro({
    required this.label,
    required this.selecionada,
    required this.onTap,
    this.ocupacao,
    super.key,
  });

  final String label;
  final bool selecionada;
  final VoidCallback onTap;
  final int? ocupacao;

  @override
  Widget build(BuildContext context) => FilterChip(
    label: Text(label),
    avatar: ocupacao != null ? ClassIcon(ocupacao!, size: 16) : null,
    selected: selecionada,
    onSelected: (_) => onTap(),
    selectedColor: PWColors.violeta,
    backgroundColor: PWColors.elevado,
    labelStyle: TextStyle(
      color: selecionada ? PWColors.papel : PWColors.textMuted,
    ),
  );
}

/// `Atq ≥` / `Def ≥` — a numeric field that survives a `BlocBuilder`
/// rebuild without losing the caret. The same trap `NumberField` (the
/// search feature's own version of this) documents: a controller built
/// fresh from `value` on every rebuild would forget what the user just
/// typed. Kept local here, rather than importing across features, since
/// `guild` has no other reason to depend on `search`.
class _CampoMinimo extends StatefulWidget {
  const _CampoMinimo({
    required this.label,
    required this.value,
    required this.onChanged,
    super.key,
  });

  /// `null` means "no minimum" — not the same as zero.
  final int? value;
  final ValueChanged<int?> onChanged;
  final String label;

  @override
  State<_CampoMinimo> createState() => _CampoMinimoState();
}

class _CampoMinimoState extends State<_CampoMinimo> {
  late final _controller = TextEditingController(
    text: _textoPara(widget.value),
  );

  static String _textoPara(int? v) => v?.toString() ?? '';

  @override
  void didUpdateWidget(_CampoMinimo oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Compared against the parsed text, not the old widget, so the caret
    // stays put while typing: `07` and `7` are the same value, and
    // rewriting the field on every keystroke would jump it to the end.
    final esperado = _textoPara(widget.value);
    final naTela = _controller.text.isEmpty
        ? null
        : int.tryParse(_controller.text);
    if (naTela != widget.value) _controller.text = esperado;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    style: const TextStyle(color: PWColors.papel),
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    decoration: InputDecoration(labelText: widget.label),
    onChanged: (raw) =>
        widget.onChanged(raw.isEmpty ? null : int.tryParse(raw)),
  );
}

/// The right column: the tab bar, every pt visible under the active tab,
/// plus the "+ nova pt" card — the pts the same fixed-ish width so they
/// flow in a [Wrap] rather than a [GridView] — a pt's height depends on
/// how many members it holds, and a `GridView`'s single `mainAxisExtent`
/// cannot follow that, the exact trap this repository's own notes warn
/// against.
class _GradePts extends StatelessWidget {
  const _GradePts({required this.state, required this.jogadoresPorId});

  final SalaPronta state;
  final Map<String, Jogador> jogadoresPorId;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<SalaGuerrasViewModel>();
    final formacao = state.formacao;
    final abas = formacao.abasEfetivas;
    final visiveis = state.ptsVisiveis;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _BarraAbas(abas: abas, abaAtiva: state.abaAtiva),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, c) {
            final largura = c.maxWidth < _larguraCartaoPt
                ? c.maxWidth
                : _larguraCartaoPt;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final grupo in visiveis)
                  SizedBox(
                    width: largura,
                    // `grupo`'s position in `formacao.grupos` — not its
                    // position in `visiveis` — is what every call back
                    // into the view model is keyed on. `visiveis` is
                    // either `formacao.grupos` itself or a `where()` over
                    // it, so the same `GrupoGuerra` instances are shared
                    // between the two lists and `indexOf` (identity —
                    // `GrupoGuerra` has no `==` override) finds the real
                    // slot reliably.
                    child: CartaoPt(
                      key: ValueKey('pt_${formacao.grupos.indexOf(grupo)}'),
                      grupoIndex: formacao.grupos.indexOf(grupo),
                      grupo: grupo,
                      jogadoresPorId: jogadoresPorId,
                      abasEfetivas: abas,
                    ),
                  ),
                if (formacao.grupos.length < FormacaoGuerra.maxGrupos)
                  SizedBox(
                    width: largura,
                    child: _CartaoNovaPt(onTap: vm.novaPt),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// A real aba's tab key — distinct by construction from the `Todas`
/// sentinel's fixed `ValueKey('__sentinel_todas__')` no matter what the
/// staff member names the tab, including literally "todas" or "Todas": the
/// `'aba:'` prefix is never produced by the sentinel's own key, so the two
/// can never collide. `FormacaoGuerra.novaAba`/`renomearAba` already refuse
/// that name going in — this is the second half of the guard, for data
/// that predates the refusal.
String _chaveAba(String aba) => 'aba:$aba';

/// The tab bar: `Todas` plus one tab per [FormacaoGuerra.abasEfetivas] plus
/// "+ nova aba". Wrapped in a horizontal [SingleChildScrollView] rather
/// than a [Wrap] or a plain [Row] — a staff member can create up to twenty
/// tabs (one per pt, in the degenerate case), and a `Row` that does not fit
/// would overflow exactly the way the sibling iteration's layouts already
/// have more than once.
class _BarraAbas extends StatelessWidget {
  const _BarraAbas({required this.abas, required this.abaAtiva});

  final List<String> abas;
  final String abaAtiva;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<SalaGuerrasViewModel>();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _Aba(
            // A fixed string with no real aba name feeding into it, on
            // purpose: `abasEfetivas` entries are keyed `'aba:$aba'` below,
            // and a staff member can — however `novaAba`/`renomearAba` try
            // to stop them — end up with an aba literally spelled "Todas"
            // via old data this validation predates. No dynamic substring
            // of this key can ever equal `_chaveAba`'s output, which is the
            // whole point: two tabs sharing a `ValueKey` is a hard Flutter
            // crash, not a cosmetic duplicate.
            key: const ValueKey('__sentinel_todas__'),
            label: 'Todas',
            selecionada: abaAtiva == SalaGuerrasViewModel.todas,
            onTap: () => vm.trocarAba(SalaGuerrasViewModel.todas),
          ),
          for (final aba in abas) ...[
            const SizedBox(width: 6),
            _Aba(
              key: ValueKey(_chaveAba(aba)),
              label: aba,
              selecionada: abaAtiva == aba,
              onTap: () => vm.trocarAba(aba),
              onRenomear: () => showDialog<void>(
                context: context,
                builder: (_) => _DialogoNomeAba(
                  titulo: 'Renomear aba',
                  labelBotao: 'Salvar',
                  nomeInicial: aba,
                  onConfirmar: (novo) => vm.renomearAba(aba, novo),
                ),
              ),
              onApagar: () => _abrirApagarAba(context, vm, aba),
            ),
          ],
          const SizedBox(width: 6),
          _BotaoNovaAba(
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => _DialogoNomeAba(
                titulo: 'Nova aba',
                labelBotao: 'Criar',
                onConfirmar: vm.novaAba,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _abrirApagarAba(
    BuildContext context,
    SalaGuerrasViewModel vm,
    String aba,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: PWColors.surface,
        title: const Text(
          'Apagar aba',
          style: TextStyle(color: PWColors.papel),
        ),
        content: Text(
          'Apagar "$aba"? As pts dela passam para a primeira aba restante.',
          style: const TextStyle(color: PWColors.apagado),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              vm.apagarAba(aba);
              Navigator.of(dialogContext).pop();
            },
            child: const Text('Apagar'),
          ),
        ],
      ),
    );
  }
}

/// One tab: its label, highlighted while active, with rename/delete icons
/// that only the active, real tab carries — `Todas` is a sentinel with
/// nothing to rename or delete, and showing the icons on every tab would
/// bury the one that matters under nineteen that do not.
class _Aba extends StatelessWidget {
  const _Aba({
    required this.label,
    required this.selecionada,
    required this.onTap,
    this.onRenomear,
    this.onApagar,
    super.key,
  });

  final String label;
  final bool selecionada;
  final VoidCallback onTap;
  final VoidCallback? onRenomear;
  final VoidCallback? onApagar;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: selecionada ? PWColors.elevado : PWColors.painel,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: selecionada ? PWColors.accent : PWColors.filete,
          width: selecionada ? 2 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: selecionada ? PWColors.papel : PWColors.apagado,
              fontWeight: selecionada ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          if (selecionada && onRenomear != null) ...[
            const SizedBox(width: 2),
            _IconeAba(
              icon: Icons.edit_outlined,
              cor: PWColors.apagado,
              tooltip: 'Renomear aba',
              onTap: onRenomear!,
            ),
          ],
          if (selecionada && onApagar != null)
            _IconeAba(
              icon: Icons.delete_outline,
              cor: PWColors.danger,
              tooltip: 'Apagar aba',
              onTap: onApagar!,
            ),
        ],
      ),
    ),
  );
}

class _IconeAba extends StatelessWidget {
  const _IconeAba({
    required this.icon,
    required this.cor,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final Color cor;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    icon: Icon(icon, size: 14, color: cor),
    tooltip: tooltip,
    onPressed: onTap,
    visualDensity: VisualDensity.compact,
    constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
    padding: EdgeInsets.zero,
  );
}

class _BotaoNovaAba extends StatelessWidget {
  const _BotaoNovaAba({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    key: const Key('nova_aba_botao'),
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: PWColors.elevado.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: PWColors.filete),
      ),
      child: const Text(
        '+ nova aba',
        style: TextStyle(color: PWColors.apagado, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

/// The nova-aba / renomear-aba dialog — a plain [AlertDialog] with one
/// [TextField], shared by both because the two differ only in title,
/// button label and whether a name is already there to edit.
class _DialogoNomeAba extends StatefulWidget {
  const _DialogoNomeAba({
    required this.titulo,
    required this.labelBotao,
    required this.onConfirmar,
    this.nomeInicial,
  });

  final String titulo;
  final String labelBotao;
  final String? nomeInicial;
  final ValueChanged<String> onConfirmar;

  @override
  State<_DialogoNomeAba> createState() => _DialogoNomeAbaState();
}

class _DialogoNomeAbaState extends State<_DialogoNomeAba> {
  late final _controller = TextEditingController(
    text: widget.nomeInicial ?? '',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirmar() {
    final nome = _controller.text.trim();
    if (nome.isEmpty) return;
    widget.onConfirmar(nome);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: PWColors.surface,
    title: Text(widget.titulo, style: const TextStyle(color: PWColors.papel)),
    content: TextField(
      key: const Key('campo_nome_aba'),
      controller: _controller,
      autofocus: true,
      style: const TextStyle(color: PWColors.papel),
      decoration: const InputDecoration(labelText: 'Nome da aba'),
      onSubmitted: (_) => _confirmar(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _confirmar, child: Text(widget.labelBotao)),
    ],
  );
}

class _CartaoNovaPt extends StatelessWidget {
  const _CartaoNovaPt({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    key: const Key('nova_pt'),
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: Container(
      height: 96,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: PWColors.elevado.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: PWColors.filete),
      ),
      child: const Text(
        '+ nova pt',
        style: TextStyle(color: PWColors.apagado, fontWeight: FontWeight.w600),
      ),
    ),
  );
}
