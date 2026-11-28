import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pw_market_filter/core/di/injection.dart';
import 'package:pw_market_filter/core/result/result.dart';
import 'package:pw_market_filter/features/guild/data/formacao_repository.dart';
import 'package:pw_market_filter/features/guild/data/jogadores_repository.dart';
import 'package:pw_market_filter/features/guild/data/mapa_repository.dart';
import 'package:pw_market_filter/features/guild/domain/guerra/formacao_guerra.dart';
import 'package:pw_market_filter/features/guild/domain/guerra/grupo_guerra.dart';
import 'package:pw_market_filter/features/guild/domain/guerra/mapa_guerra.dart';
import 'package:pw_market_filter/features/guild/domain/guerra/membro_guerra.dart';
import 'package:pw_market_filter/features/guild/domain/jogador.dart';
import 'package:pw_market_filter/features/guild/ui/guerra/mapa_estado.dart';
import 'package:pw_market_filter/features/guild/ui/guerra/mapa_guerra_view.dart';
import 'package:pw_market_filter/features/guild/ui/guerra/mapa_view_model.dart';

import '../../support/load_fonts.dart';

class _FakeFormacaoRepository implements FormacaoRepository {
  _FakeFormacaoRepository(this._formacao);
  final FormacaoGuerra _formacao;

  @override
  Future<Result<FormacaoCarregada>> carregar() async =>
      Success(FormacaoCarregada(_formacao));

  @override
  Future<Result<String?>> salvar(FormacaoGuerra f) async => const Success(null);
}

class _FakeJogadoresRepository implements JogadoresRepository {
  _FakeJogadoresRepository(this._jogadores);
  final List<Jogador> _jogadores;

  @override
  Future<Result<List<Jogador>>> lista() async => Success(_jogadores);

  @override
  Future<Result<void>> criar(Jogador j) async => const Success<void>(null);

  @override
  Future<Result<String>> subirPrint(Uint8List bytes, String nomeArquivo) async =>
      Success(nomeArquivo);

  @override
  Future<Result<void>> editar(String id, Map<String, dynamic> campos) async =>
      const Success<void>(null);
}

class _FakeMapaRepository implements MapaRepository {
  _FakeMapaRepository(this._mapa);
  final MapaGuerra _mapa;

  @override
  Future<Result<MapaCarregado>> carregar() async => Success(MapaCarregado(_mapa));

  @override
  Future<Result<String?>> salvar(MapaGuerra m) async => const Success(null);
}

Jogador _j(String id, String nome, String classe) =>
    Jogador(id: id, nome: nome, classe: classe, status: 'transcrito');

MapaGuerraViewModel? _vmCriado;

void _registrar(MapaGuerra mapa) {
  getIt.registerFactory<MapaGuerraViewModel>(
    () => _vmCriado = MapaGuerraViewModel(
      _FakeFormacaoRepository(
        FormacaoGuerra(
          grupos: [
            GrupoGuerra(
              nome: 'Frente',
              cor: '#E8707C',
              membros: [
                MembroGuerra(jogadorId: 'a'),
                MembroGuerra(jogadorId: 'b'),
              ],
            ),
          ],
        ),
      ),
      _FakeJogadoresRepository([
        _j('a', 'Aaron', 'Guerreiro'),
        _j('b', 'Bruno', 'Mago'),
      ]),
      _FakeMapaRepository(mapa),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  tearDown(() {
    _vmCriado = null;
    if (getIt.isRegistered<MapaGuerraViewModel>()) {
      getIt.unregister<MapaGuerraViewModel>();
    }
  });

  testWidgets('a positioned player is a token; an unplaced one is in the pool', (
    tester,
  ) async {
    _registrar(MapaGuerra().comPeca('a', 0.5, 0.5));

    await tester.pumpWidget(const MaterialApp(home: MapaGuerraView()));
    await tester.pumpAndSettle();

    // Aaron is placed on the map; Bruno is still in "Fora do mapa".
    expect(find.text('Aaron'), findsOneWidget);
    expect(find.text('FORA DO MAPA'), findsOneWidget);
    expect(find.text('Frente'), findsOneWidget);
    expect(find.text('Bruno'), findsOneWidget);
  });

  testWidgets('the action buttons reflect what can be done', (tester) async {
    _registrar(
      MapaGuerra()
          .comPeca('a', 0.5, 0.5)
          .comSeta(const SetaMapa(x1: 0, y1: 0, x2: 1, y2: 1)),
    );
    await tester.pumpWidget(const MaterialApp(home: MapaGuerraView()));
    await tester.pumpAndSettle();

    TextButton botao(String t) =>
        tester.widget<TextButton>(find.widgetWithText(TextButton, t));
    // Nothing done yet this session, so Desfazer is off; the seed has an
    // arrow and a piece, so the other two are on.
    expect(botao('Desfazer').onPressed, isNull);
    expect(botao('Apagar setas').onPressed, isNotNull);
    expect(botao('Resetar').onPressed, isNotNull);
  });

  testWidgets('Resetar asks first, then clears and becomes undoable', (
    tester,
  ) async {
    _registrar(
      MapaGuerra()
          .comPeca('a', 0.5, 0.5)
          .comSeta(const SetaMapa(x1: 0, y1: 0, x2: 1, y2: 1)),
    );
    await tester.pumpWidget(const MaterialApp(home: MapaGuerraView()));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextButton, 'Resetar'));
    await tester.pumpAndSettle();
    expect(find.text('Resetar o mapa?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Resetar'));
    await tester.pumpAndSettle();

    TextButton botao(String t) =>
        tester.widget<TextButton>(find.widgetWithText(TextButton, t));
    // Empty now: no arrows to clear, and the reset itself can be undone.
    expect(botao('Apagar setas').onPressed, isNull);
    expect(botao('Desfazer').onPressed, isNotNull);
  });

  testWidgets('adding a text annotation places it on the map', (tester) async {
    _registrar(const MapaGuerra());
    await tester.pumpWidget(const MaterialApp(home: MapaGuerraView()));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextButton, 'Texto'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'foco');
    await tester.tap(find.widgetWithText(FilledButton, 'OK'));
    await tester.pumpAndSettle();

    expect(find.text('foco'), findsOneWidget);
  });

  testWidgets('adding an icon annotation places it on the map', (tester) async {
    _registrar(const MapaGuerra());
    await tester.pumpWidget(const MaterialApp(home: MapaGuerraView()));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextButton, 'Ícone'));
    await tester.pumpAndSettle();
    expect(find.text('Escolher ícone'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.flag));
    await tester.pumpAndSettle();

    // The dialog closed and the flag now lives on the map.
    expect(find.byIcon(Icons.flag), findsOneWidget);
  });

  testWidgets('dragging a text annotation actually moves it', (tester) async {
    _registrar(const MapaGuerra());
    await tester.pumpWidget(const MaterialApp(home: MapaGuerraView()));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextButton, 'Texto'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'foco');
    await tester.tap(find.widgetWithText(FilledButton, 'OK'));
    await tester.pumpAndSettle();

    final antes = (_vmCriado!.state as MapaPronto).mapa.anotacoes.single;
    expect(antes.x, 0.5);

    await tester.drag(find.text('foco'), const Offset(60, -40));
    await tester.pumpAndSettle();

    final depois = (_vmCriado!.state as MapaPronto).mapa.anotacoes.single;
    // Same annotation, new position — not a snap-back no-op (the bug where the
    // drag payload carried a literal string instead of the real id).
    expect(depois.id, antes.id);
    expect(
      depois.x == antes.x && depois.y == antes.y,
      isFalse,
      reason: 'the drag must change the position',
    );
  });

  testWidgets('with everyone placed the pool says all are on the map', (
    tester,
  ) async {
    _registrar(MapaGuerra().comPeca('a', 0.3, 0.3).comPeca('b', 0.6, 0.6));

    await tester.pumpWidget(const MaterialApp(home: MapaGuerraView()));
    await tester.pumpAndSettle();

    expect(find.text('Todos no mapa.'), findsOneWidget);
  });
}
