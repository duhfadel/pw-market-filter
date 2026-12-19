import 'package:flutter/material.dart';

import '../../../../core/theme/pw_colors.dart';
import '../../../../core/widgets/game_icon.dart';
import '../../../../market/market_index.dart';
import '../../../../market/slot_names.dart';
import '../../domain/index_facets.dart';
import '../../domain/search_query.dart';
import '../search_state.dart';
import '../search_view_model.dart';
import 'active_filter_chips.dart';
import 'card_section.dart';
import 'anecdote_section.dart';
import 'counted_items_section.dart';
import 'founder_section.dart';
import 'name_field.dart';
import 'number_field.dart';
import 'forja_section.dart';
import 'pet_section.dart';
import 'realm_section.dart';
import 'rune_section.dart';
import 'slot_section.dart';
import 'stone_set_section.dart';

class FilterPanel extends StatelessWidget {
  const FilterPanel({required this.state, required this.viewModel, super.key});

  final SearchReady state;
  final SearchViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final query = state.query;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ActiveFilterChips(state: state, viewModel: viewModel),
        // Above the first group header on purpose. It is the one control that
        // does not ask about a kind of character but about a particular one,
        // and somebody who arrives knowing the nickname should not have to
        // read past Classe and Caminho to find where to type it.
        NameField(value: query.name, onChanged: viewModel.setName),
        const SizedBox(height: 4),
        _grupo('Personagem', primeiro: true),
        _classDropdown(
          state.facetsFor(FacetDimension.characterClass),
          query.characterClass,
        ),
        const SizedBox(height: 10),
        if (_mostraCultivo(state)) ...[
          _cultivationDropdown(
            state.facetsFor(FacetDimension.cultivation),
            query.cultivation,
          ),
          const SizedBox(height: 10),
        ],
        if (_hasPath(state.index)) ...[
          _pathDropdown(query.path),
          const SizedBox(height: 10),
        ],
        if (_mostraNivel(state)) ...[
          _range(
            label: 'Nível',
            min: query.minLevel,
            max: query.maxLevel,
            hintMin: state.facetsFor(FacetDimension.level).lowestLevel,
            hintMax: state.facetsFor(FacetDimension.level).highestLevel,
            onChanged: viewModel.setLevelRange,
          ),
          const SizedBox(height: 12),
        ],
        _range(
          label: 'Preço (TCC)',
          min: query.minPrice,
          max: query.maxPrice,
          hintMin: state.facetsFor(FacetDimension.price).lowestPrice,
          hintMax: state.facetsFor(FacetDimension.price).highestPrice,
          onChanged: viewModel.setPriceRange,
        ),
        const SizedBox(height: 12),
        RealmSection(state: state, viewModel: viewModel),
        AnecdoteSection(state: state, viewModel: viewModel),
        _grupo('Equipamento'),
        for (var i = 0; i < slotGroupsFor(state.index).length; i++) ...[
          SlotSection(
            group: slotGroupsFor(state.index)[i],
            state: state,
            viewModel: viewModel,
            // Only the weapon opens by itself. It is the slot that decides a
            // character's price, and fourteen dropdowns open at once is a wall.
            startsOpen: i == 0,
          ),
          // **Entre a Arma e o Set, a pedido do dono.** O conjunto de pedras
          // não é um slot e por isso não cabe em `slotGroups`; mas pertence a
          // este sítio porque é sobre as mesmas peças que os grupos à volta.
          if (i == 0) StoneSetSection(state: state, viewModel: viewModel),
        ],
        // O Livro divino, fora de *Acessórios* e à vista — 35 livros com nome,
        // filtra-se por qual se tem. Ver `LivroDivinoSection`.
        LivroDivinoSection(state: state, viewModel: viewModel),
        CardSection(state: state, viewModel: viewModel),
        RuneSection(state: state, viewModel: viewModel),
        // A heading with nothing under it is the same mistake the sections
        // below it already refuse to make on their own — `PetSection` and
        // `CountedItemsSection` both draw `SizedBox.shrink()` with nothing to
        // show, but the signpost above them used to draw regardless. 1.2.6
        // has collected neither pets nor counted items yet, so `INVENTÁRIO`
        // sat over empty space below the equipment groups.
        if (_hasInventario(state.index)) _grupo('Inventário'),
        PetSection(state: state, viewModel: viewModel),
        ForjaSection(state: state, viewModel: viewModel),
        CountedItemsSection(state: state, viewModel: viewModel),
        // O construtor de critérios livres (*Avançado*) saiu a pedido do dono,
        // 03/12/2026: *muito difícil*. Com ele foi-se o filtro por refino,
        // rank e atributo arbitrário por peça — e o bug do «defesa +3» que o
        // apanhou um critério sem slot a casar pela arma em vez da capa. O que
        // se filtrava por peça continua nos dropdowns de Equipamento; o que se
        // queria do livro ganhou secção própria acima. `query.criteria` e o
        // `matcher` ficam, para um link antigo com `c=` ainda abrir e sair
        // pelo chip — só a porta de os criar é que fechou.
        // Below where the advanced block was. It draws nothing
        // at all until a collection has found a founder, so on an index older
        // than 2026-10-02 this is the end of the panel exactly as it was.
        FounderSection(state: state, viewModel: viewModel),
      ],
    );
  }

  /// The rule above a run of sections.
  ///
  /// Twelve collapsed headers of the same weight are a wall — you cannot tell
  /// from the outside which of them is worth opening. Three names sort them
  /// into what the character *is*, what he *wears*, and what he *carries*.
  ///
  /// Quieter than a `SectionHeader` on purpose: it is a signpost, not a
  /// control, and it must not read as one more thing to click.
  Widget _grupo(String nome, {bool primeiro = false}) => Padding(
    // Ten at the bottom, not two: the first control under a heading is a
    // dropdown, and its floating label sits above its own box — at two they
    // printed on top of each other.
    padding: EdgeInsets.only(top: primeiro ? 0 : 18, bottom: 10),
    child: Text(
      nome.toUpperCase(),
      // `.gtit { font-size:10.5px; letter-spacing:.16em; color:#6B6690 }`.
      // Era `accentDim` e negrito — uma cor de acento apagada que puxava a
      // vista para o letreiro em vez de para o controlo por baixo dele.
      style: const TextStyle(
        color: Color(0xFF6B6690),
        fontSize: 10.5,
        letterSpacing: 1.7,
      ),
    ),
  );

  /// The class picker, with each class's portrait beside its name. It is the
  /// first thing anybody sets, and it is what narrows every item list below —
  /// every class has its own weapons and its own best one among them.
  Widget _classDropdown(IndexFacets facets, String? value) {
    // Whatever is chosen is always on the list, even when the scope that feeds
    // the list is empty. A `DropdownButton` asserts when its value is absent
    // from its own items, and the way there is ordinary: choose a weapon, set
    // a price nobody meets, then change class — the panel used to throw.
    final classes = {...facets.classes, ?value}.toList()..sort();

    return DropdownButtonFormField<String?>(
      initialValue: value,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Classe'),
      dropdownColor: PWColors.surfaceRaised,
      items: [
        const DropdownMenuItem(value: null, child: Text('Todas as classes')),
        for (final name in classes)
          DropdownMenuItem(
            value: name,
            child: Row(
              children: [
                ClassIcon(facets.occupationOf[name] ?? -1, size: 22),
                const SizedBox(width: 8),
                Expanded(child: Text(name, overflow: TextOverflow.ellipsis)),
              ],
            ),
          ),
      ],
      onChanged: viewModel.setClass,
    );
  }

  /// Cultivo e Nível só no 1.2.6 e no 1.4.4, por decisão do dono a
  /// 18/12/2026. O painel é o mesmo nas três versões, portanto o que os separa
  /// é `isFormato126` — que é exactamente *1.2.6 ou 1.4.4*. O *backend* (query,
  /// matcher, facetas, URL, chips) já servia as três; só faltava a porta, e ela
  /// abre nestas duas.
  ///
  /// Cada um esconde-se também por falta de dado, como o `_hasPath`: um cultivo
  /// só não é escolha nenhuma, e um nível sem faixa não tem o que filtrar.
  bool _mostraCultivo(SearchReady state) =>
      isFormato126(state.index) &&
      state.facetsFor(FacetDimension.cultivation).cultivations.length > 1;

  bool _mostraNivel(SearchReady state) =>
      isFormato126(state.index) &&
      state.facetsFor(FacetDimension.level).highestLevel >
          state.facetsFor(FacetDimension.level).lowestLevel;

  /// The cultivation picker, offered only on 1.2.6/1.4.4. A plain dropdown —
  /// no portrait, because a cultivation has no art — mirroring the class one:
  /// whatever is chosen stays on the list even when the scope that feeds it is
  /// empty, or a `DropdownButton` asserts on a value absent from its own items.
  Widget _cultivationDropdown(IndexFacets facets, String? value) {
    final cultivos = {...facets.cultivations, ?value}.toList()..sort();

    return DropdownButtonFormField<String?>(
      initialValue: value,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Cultivo'),
      dropdownColor: PWColors.surfaceRaised,
      items: [
        const DropdownMenuItem(value: null, child: Text('Todos os cultivos')),
        for (final nome in cultivos)
          DropdownMenuItem(
            value: nome,
            child: Text(nome, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: viewModel.setCultivation,
    );
  }

  /// Whether this collection can tell God from Evil at all.
  ///
  /// 1.2.6's collector does not store skills yet, so every character's `path`
  /// is empty — the same signal every other pruned family here reads before
  /// drawing itself. The path is pending rather than cancelled: the owner
  /// decided on 01/10/2026 it stays once the collector gains it, and the
  /// signal is already known (path skills in 1.2.6 come in even/odd pairs,
  /// anchored against two level-101 Magos). Nothing here guesses it in the
  /// meantime — the dropdown simply does not draw until a real `path` shows
  /// up on at least one character.
  bool _hasPath(MarketIndex index) =>
      index.characters.any((c) => c.path.isNotEmpty);

  /// Whether `PetSection` or `CountedItemsSection` can draw anything at all.
  ///
  /// Both already read `index.countedItems` to decide whether to shrink to
  /// nothing — a pet or a counted relic that this collection never met gets
  /// no row, the same `sem_dados` idea the Registros table uses. Mirroring
  /// that one field here, rather than asking each section, is what keeps the
  /// heading and its sections from being able to disagree.
  bool _hasInventario(MarketIndex index) => index.countedItems.isNotEmpty;

  /// Beside the class, because that is what it is: a property of the
  /// character, chosen once and never mixed. Nobody in the market was found
  /// holding skills of both paths.
  Widget _pathDropdown(String? value) => DropdownButtonFormField<String?>(
    initialValue: value,
    isExpanded: true,
    decoration: const InputDecoration(labelText: 'Caminho'),
    dropdownColor: PWColors.surfaceRaised,
    items: const [
      DropdownMenuItem(value: null, child: Text('God e Evil')),
      DropdownMenuItem(value: 'God', child: Text('God')),
      DropdownMenuItem(value: 'Evil', child: Text('Evil')),
    ],
    onChanged: viewModel.setPath,
  );

  Widget _range({
    required String label,
    required int? min,
    required int? max,
    required int hintMin,
    required int hintMax,
    required void Function(int?, int?) onChanged,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(color: PWColors.textMuted, fontSize: 12),
      ),
      const SizedBox(height: 6),
      Row(
        children: [
          Expanded(
            child: _number(
              value: min,
              hint: hintMin.toString(),
              onChanged: (v) => onChanged(v, max),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Text('—', style: TextStyle(color: PWColors.textMuted)),
          ),
          Expanded(
            child: _number(
              value: max,
              hint: hintMax.toString(),
              onChanged: (v) => onChanged(min, v),
            ),
          ),
        ],
      ),
    ],
  );

  /// An empty field means "no limit" — not zero. Reading blank as zero would
  /// silently exclude everything below it.
  Widget _number({
    required int? value,
    required String hint,
    required ValueChanged<int?> onChanged,
  }) => NumberField(value: value, hint: hint, onChanged: onChanged);
}
