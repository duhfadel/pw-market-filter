import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pw_market_filter/features/search/ui/search_state.dart';
import 'package:pw_market_filter/features/search/ui/search_view_model.dart';
import 'package:pw_market_filter/features/search/ui/widgets/filter_panel.dart';
import 'package:pw_market_filter/market/index_repository.dart';
import 'package:pw_market_filter/market/market_index.dart';
import 'package:pw_market_filter/market/slot_names.dart';

/// O Livro divino tem secção própria e sai de dentro de *Acessórios*: são
/// livros com nome (Cosmos, Três Estudiosos…) e o dono quer filtrar por qual
/// se tem, à vista. Ver [livroDivinoSlot] e `LivroDivinoSection`.

EquippedItem _livro(int itemId) => EquippedItem(
  slot: livroDivinoSlot,
  itemId: itemId,
  refine: 6,
  stones: const [],
  attributes: const {},
);

MarketCharacter _character(
  String name,
  List<EquippedItem> equipped,
) => MarketCharacter(
  roleId: name.hashCode,
  name: name,
  characterClass: 'Bardo',
  occupation: 1,
  level: 105,
  price: 100,
  fame: 1,
  cultivation: 'Leal',
  equipped: equipped,
);

MarketIndex _index({required bool comLivros}) => MarketIndex(
  server: 'pw187',
  collectedAt: DateTime.utc(2026, 10, 23),
  attributes: const [],
  items: const {
    72573: MarketItem(name: 'Cosmos', grade: 6),
    72574: MarketItem(name: 'Três Estudiosos', grade: 6),
  },
  characters: comLivros
      ? [
          _character('ComCosmos', [_livro(72573)]),
          _character('ComEstudiosos', [_livro(72574)]),
        ]
      : [
          _character('SemLivro', const []),
        ],
);

Future<SearchViewModel> _pump(
  WidgetTester tester, {
  required bool comLivros,
}) async {
  tester.view.physicalSize = const Size(1400, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final client = MockClient(
    (_) async => http.Response.bytes(
      utf8.encode(jsonEncode(_index(comLivros: comLivros).toJson())),
      200,
    ),
  );
  final viewModel = SearchViewModel(IndexRepository(client));
  await viewModel.load();

  await tester.pumpWidget(
    BlocProvider.value(
      value: viewModel,
      child: MaterialApp(
        home: Scaffold(
          body: BlocBuilder<SearchViewModel, SearchState>(
            builder: (context, state) =>
                FilterPanel(state: state as SearchReady, viewModel: viewModel),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  return viewModel;
}

void main() {
  test('o slot 11 saiu de Acessórios e tem o seu próprio nome', () {
    expect(livroDivinoSlot, 11);
    for (final g in slotGroups) {
      expect(
        g.slots.contains(livroDivinoSlot),
        isFalse,
        reason: 'nenhum grupo de slots pode conter o Livro divino',
      );
    }
  });

  testWidgets('escolher um livro estreita o mercado a quem o tem', (
    tester,
  ) async {
    final viewModel = await _pump(tester, comLivros: true);

    // A secção está à vista, com o seu dropdown.
    expect(find.text('Qualquer Livro divino'), findsOneWidget);

    await tester.tap(find.text('Qualquer Livro divino'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cosmos').last);
    await tester.pumpAndSettle();

    final state = viewModel.state as SearchReady;
    expect(state.query.itemBySlot[livroDivinoSlot], 72573);
    expect(state.results.map((c) => c.name), ['ComCosmos']);
  });

  testWidgets('um mercado sem livro divino não desenha a secção', (
    tester,
  ) async {
    await _pump(tester, comLivros: false);
    expect(find.text('Qualquer Livro divino'), findsNothing);
  });
}
