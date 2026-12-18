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

/// Nível e Cultivo são do 1.2.6 e do 1.4.4, nunca do 1.8.7.
///
/// **O painel é o mesmo nas três versões**, portanto o que separa as duas
/// primeiras do 1.8.7 é `isFormato126` — a pedido do dono a 18/12/2026. O
/// *backend* (query, matcher, facetas) já servia todas; só a porta é nova, e
/// ela abre no formato 126. Este teste crava a porta pelos dois lados: ela
/// aparece no 126/144 e não aparece no 187 — o caso que falha é justamente o
/// que um índice de uma versão só nunca exercita.

MarketCharacter _personagem(
  int roleId,
  String classe, {
  required int level,
  required String cultivation,
}) => MarketCharacter(
  roleId: roleId,
  name: 'n$roleId',
  characterClass: classe,
  occupation: 1,
  level: level,
  price: 100 * roleId,
  fame: 0,
  cultivation: cultivation,
  equipped: const [],
);

MarketIndex _index(String server) => MarketIndex(
  server: server,
  collectedAt: DateTime.utc(2026, 12, 18),
  attributes: const [],
  items: const {},
  countedItems: const {},
  characters: [
    _personagem(1, 'Feiticeira', level: 90, cultivation: 'Leal'),
    _personagem(2, 'Guerreiro', level: 105, cultivation: 'Puro'),
  ],
);

Future<SearchViewModel> _pump(WidgetTester tester, String server) async {
  tester.view.physicalSize = const Size(1400, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final client = MockClient(
    (_) async => http.Response.bytes(
      utf8.encode(jsonEncode(_index(server).toJson())),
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
  for (final server in const ['pw126', 'pw144']) {
    testWidgets('$server mostra Cultivo e Nível', (tester) async {
      await _pump(tester, server);
      expect(find.text('Cultivo'), findsOneWidget);
      expect(find.text('Nível'), findsOneWidget);
    });
  }

  testWidgets('o 1.8.7 não mostra nenhum dos dois', (tester) async {
    await _pump(tester, 'pw187');
    expect(find.text('Cultivo'), findsNothing);
    expect(find.text('Nível'), findsNothing);
    // O Preço continua lá nas três — é o controle vizinho, e a sua ausência
    // provaria que o painel nem montou em vez de que o gate funcionou.
    expect(find.text('Preço (TCC)'), findsOneWidget);
  });

  testWidgets('escolher um cultivo estreita o mercado no 1.4.4', (
    tester,
  ) async {
    final viewModel = await _pump(tester, 'pw144');

    await tester.tap(find.text('Cultivo'));
    await tester.pumpAndSettle();
    // 'Puro' é o cultivo do Guerreiro (roleId 2).
    await tester.tap(find.text('Puro').last);
    await tester.pumpAndSettle();

    final state = viewModel.state as SearchReady;
    expect(state.query.cultivation, 'Puro');
    expect(state.results.map((c) => c.name), ['n2']);
  });

  testWidgets('um cultivo só não desenha o dropdown', (tester) async {
    // A mesma regra do Caminho: um controle que só oferece uma opção não é
    // escolha nenhuma. Gate por presença de dado, dentro do 126.
    tester.view.physicalSize = const Size(1400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final index = MarketIndex(
      server: 'pw126',
      collectedAt: DateTime.utc(2026, 12, 18),
      attributes: const [],
      items: const {},
      countedItems: const {},
      characters: [
        _personagem(1, 'Feiticeira', level: 90, cultivation: 'Leal'),
        _personagem(2, 'Guerreiro', level: 105, cultivation: 'Leal'),
      ],
    );
    final client = MockClient(
      (_) async =>
          http.Response.bytes(utf8.encode(jsonEncode(index.toJson())), 200),
    );
    final viewModel = SearchViewModel(IndexRepository(client));
    await viewModel.load();
    await tester.pumpWidget(
      BlocProvider.value(
        value: viewModel,
        child: MaterialApp(
          home: Scaffold(
            body: BlocBuilder<SearchViewModel, SearchState>(
              builder: (context, state) => FilterPanel(
                state: state as SearchReady,
                viewModel: viewModel,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cultivo'), findsNothing);
    // Mas o Nível, que tem faixa (90 e 105), continua a aparecer.
    expect(find.text('Nível'), findsOneWidget);
  });
}
