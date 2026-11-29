import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pw_market_filter/core/result/result.dart';
import 'package:pw_market_filter/features/guild/data/fichas_repository.dart';
import 'package:pw_market_filter/features/guild/data/jogadores_repository.dart';
import 'package:pw_market_filter/features/guild/domain/ficha.dart';
import 'package:pw_market_filter/features/guild/domain/jogador.dart';
import 'package:pw_market_filter/features/guild/domain/papel.dart';
import 'package:pw_market_filter/features/guild/ui/roster_view_model.dart';
import 'package:pw_market_filter/features/guild/ui/widgets/jogador_form.dart';

class _FakeFichasRepo implements FichasRepository {
  @override
  Future<Result<List<Ficha>>> historico(String jogadorId) async =>
      const Success([]);

  @override
  Future<Result<void>> corrigirUltima(
    String jogadorId,
    Map<String, dynamic> camposDados,
  ) async => const Success<void>(null);
}

class _FakeRepo implements JogadoresRepository {
  _FakeRepo(this._lista);
  final List<Jogador> _lista;

  @override
  Future<Result<List<Jogador>>> lista() async => Success(_lista);

  @override
  Future<Result<void>> criar(Jogador j) async => const Success<void>(null);

  @override
  Future<Result<String>> subirPrint(
    Uint8List bytes,
    String nomeArquivo,
  ) async => Success(nomeArquivo);

  Map<String, dynamic>? editouCampos;

  @override
  Future<Result<void>> editar(String id, Map<String, dynamic> campos) async {
    editouCampos = campos;
    return const Success<void>(null);
  }
}

/// Edit mode preloads the name from the player being edited and now lets it
/// be corrected — a typo fix like `mozaum` → `Mozaum`. It never re-targets the
/// player to another character, because the id, not the name, is the identity.
void main() {
  testWidgets('edit mode shows the current name preset and editable', (
    tester,
  ) async {
    final vm = RosterViewModel(_FakeRepo([]), _FakeFichasRepo(), Papel.admin);
    final jogador = Jogador(id: '42', nome: 'mozaum', classe: 'Místico');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: JogadorForm(vm: vm, inicial: jogador),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The name arrives already filled in from the player being edited.
    expect(find.text('mozaum'), findsOneWidget);
    expect(find.text('Editar jogador'), findsOneWidget);

    // And it can be corrected — the field is editable, so a typo fix sticks.
    await tester.enterText(find.byKey(const Key('campo_nome')), 'Mozaum');
    await tester.pump();

    expect(find.text('Mozaum'), findsOneWidget);
    expect(find.text('mozaum'), findsNothing);
  });

  testWidgets('edit mode preloads the profile fields and lets them change', (
    tester,
  ) async {
    final vm = RosterViewModel(_FakeRepo([]), _FakeFichasRepo(), Papel.admin);
    final jogador = Jogador(
      id: '42',
      nome: 'mozaum',
      classe: 'Retalhador',
      cla: 'VelhoCla',
      cultivo: 'Alma Celestial',
    );

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: JogadorForm(vm: vm, inicial: jogador))),
    );
    await tester.pumpAndSettle();

    expect(find.text('VelhoCla'), findsOneWidget);
    expect(find.text('Alma Celestial'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Clã'),
      'NovoCla',
    );
    await tester.pump();
    expect(find.text('NovoCla'), findsOneWidget);
    expect(find.text('VelhoCla'), findsNothing);
  });

  testWidgets('add mode (no inicial) still shows the empty, editable form', (
    tester,
  ) async {
    final vm = RosterViewModel(_FakeRepo([]), _FakeFichasRepo(), Papel.admin);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: JogadorForm(vm: vm)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Adicionar jogador'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('campo_nome')), 'novato');
    await tester.pump();

    expect(find.text('novato'), findsOneWidget);
  });

  testWidgets('edit mode does not overflow on a narrow phone', (tester) async {
    final vm = RosterViewModel(_FakeRepo([]), _FakeFichasRepo(), Papel.admin);
    final jogador = Jogador(
      id: '42',
      nome: 'umnomebembemlongoparaestourar',
      classe: 'Místico',
      limite: 'Alma Suprema',
      nivel: 105,
      nivelAtaque: 70,
      hp: 55000,
      critico: '32%',
    );

    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: JogadorForm(vm: vm, inicial: jogador),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
