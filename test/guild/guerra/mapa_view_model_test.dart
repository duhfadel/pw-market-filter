import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pw_market_filter/core/result/result.dart';
import 'package:pw_market_filter/features/guild/data/formacao_repository.dart';
import 'package:pw_market_filter/features/guild/data/jogadores_repository.dart';
import 'package:pw_market_filter/features/guild/data/mapa_repository.dart';
import 'package:pw_market_filter/features/guild/domain/guerra/formacao_guerra.dart';
import 'package:pw_market_filter/features/guild/domain/guerra/grupo_guerra.dart';
import 'package:pw_market_filter/features/guild/domain/guerra/mapa_guerra.dart';
import 'package:pw_market_filter/features/guild/domain/guerra/membro_guerra.dart';
import 'package:pw_market_filter/features/guild/domain/jogador.dart';
import 'package:pw_market_filter/features/guild/ui/guerra/auto_salvar.dart';
import 'package:pw_market_filter/features/guild/ui/guerra/mapa_estado.dart';
import 'package:pw_market_filter/features/guild/ui/guerra/mapa_view_model.dart';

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
  MapaGuerra? salvo;

  @override
  Future<Result<MapaCarregado>> carregar() async =>
      Success(MapaCarregado(_mapa));

  @override
  Future<Result<String?>> salvar(MapaGuerra m) async {
    salvo = m;
    return const Success('quemsalvou@guilda.com');
  }
}

class _LentoMapaRepository implements MapaRepository {
  _LentoMapaRepository(this._mapa);
  final MapaGuerra _mapa;
  final _completar = Completer<Result<String?>>();

  void concluir(String? email) => _completar.complete(Success(email));

  @override
  Future<Result<MapaCarregado>> carregar() async => Success(MapaCarregado(_mapa));

  @override
  Future<Result<String?>> salvar(MapaGuerra m) => _completar.future;
}

Jogador _j(String id) => Jogador(id: id, nome: 'Jogador $id', status: 'transcrito');

FormacaoGuerra _formacaoCom(String grupoCor, List<String> ids) => FormacaoGuerra(
  grupos: [
    GrupoGuerra(
      nome: 'Frente',
      cor: grupoCor,
      membros: [for (final id in ids) MembroGuerra(jogadorId: id)],
    ),
  ],
);

void main() {
  group('MapaGuerraViewModel', () {
    test('carregar joins formation, roster and map; colour comes from the pt', () async {
      final vm = MapaGuerraViewModel(
        _FakeFormacaoRepository(_formacaoCom('#E8707C', ['a'])),
        _FakeJogadoresRepository([_j('a')]),
        _FakeMapaRepository(MapaGuerra().comPeca('a', 0.3, 0.4)),
      );
      await vm.carregar();
      final s = vm.state;
      expect(s, isA<MapaPronto>());
      s as MapaPronto;
      expect(s.colocados, {'a'});
      expect(s.corDaPeca('a'), '#E8707C');
      expect(s.mapa.pecas.single.x, 0.3);
    });

    test('carregar fails when any repository fails', () async {
      final vm = MapaGuerraViewModel(
        _FakeFormacaoRepository(_formacaoCom('#E8707C', ['a'])),
        _FakeJogadoresRepository([_j('a')]),
        _FailingMapaRepository(),
      );
      await vm.carregar();
      expect(vm.state, isA<MapaFalha>());
    });

    test('salvar prunes positions for players no longer placed', () async {
      final fakeMapa = _FakeMapaRepository(
        MapaGuerra().comPeca('a', 0, 0).comPeca('gone', 0.9, 0.9),
      );
      final vm = MapaGuerraViewModel(
        _FakeFormacaoRepository(_formacaoCom('#E8707C', ['a'])),
        _FakeJogadoresRepository([_j('a')]),
        fakeMapa,
      );
      await vm.carregar();
      await vm.salvar();
      expect(fakeMapa.salvo!.pecas.map((p) => p.jogadorId), ['a']);
      expect((vm.state as MapaPronto).mapa.pecas.map((p) => p.jogadorId), ['a']);
    });

    test('salvar keeps an edit made while the save is in flight', () async {
      final lento = _LentoMapaRepository(MapaGuerra().comPeca('a', 0.1, 0.1));
      final vm = MapaGuerraViewModel(
        _FakeFormacaoRepository(_formacaoCom('#E8707C', ['a'])),
        _FakeJogadoresRepository([_j('a')]),
        lento,
      );
      await vm.carregar();
      final futuro = vm.salvar();
      // The user drags 'a' while the network call is still pending.
      vm.moverPeca('a', 0.9, 0.9);
      lento.concluir('quemsalvou@guilda.com');
      await futuro;
      // The in-flight edit survives — not reverted to the pre-save snapshot.
      expect((vm.state as MapaPronto).mapa.pecas.single.x, 0.9);
      expect((vm.state as MapaPronto).salvoPorEmail, 'quemsalvou@guilda.com');
    });

    test('trocarModo flips the edit mode', () async {
      final vm = MapaGuerraViewModel(
        _FakeFormacaoRepository(_formacaoCom('#E8707C', ['a'])),
        _FakeJogadoresRepository([_j('a')]),
        _FakeMapaRepository(const MapaGuerra()),
      );
      await vm.carregar();
      expect((vm.state as MapaPronto).modo, ModoMapa.mover);
      vm.trocarModo(ModoMapa.seta);
      expect((vm.state as MapaPronto).modo, ModoMapa.seta);
    });

    test('adicionarSeta and apagarSeta change the arrow list', () async {
      final vm = MapaGuerraViewModel(
        _FakeFormacaoRepository(_formacaoCom('#E8707C', ['a'])),
        _FakeJogadoresRepository([_j('a')]),
        _FakeMapaRepository(const MapaGuerra()),
      );
      await vm.carregar();
      vm.adicionarSeta(const SetaMapa(x1: 0, y1: 0, x2: 1, y2: 1));
      expect((vm.state as MapaPronto).mapa.setas, hasLength(1));
      vm.apagarSeta(0);
      expect((vm.state as MapaPronto).mapa.setas, isEmpty);
    });

    MapaGuerraViewModel comUmJogador() => MapaGuerraViewModel(
      _FakeFormacaoRepository(_formacaoCom('#E8707C', ['a'])),
      _FakeJogadoresRepository([_j('a')]),
      _FakeMapaRepository(const MapaGuerra()),
    );

    test('podeDesfazer is false until a change, true after, false once undone',
        () async {
      final vm = comUmJogador();
      await vm.carregar();
      expect((vm.state as MapaPronto).podeDesfazer, isFalse);
      vm.moverPeca('a', 0.2, 0.2);
      expect((vm.state as MapaPronto).podeDesfazer, isTrue);
      vm.desfazer();
      expect((vm.state as MapaPronto).podeDesfazer, isFalse);
      expect((vm.state as MapaPronto).mapa.pecas, isEmpty);
    });

    test('desfazer reverts the last action across different kinds', () async {
      final vm = comUmJogador();
      await vm.carregar();
      vm.moverPeca('a', 0.2, 0.2); // place a
      vm.adicionarSeta(const SetaMapa(x1: 0, y1: 0, x2: 1, y2: 1)); // add arrow
      vm.moverPeca('a', 0.8, 0.8); // move a
      expect((vm.state as MapaPronto).mapa.pecas.single.x, 0.8);
      vm.desfazer(); // undo move
      expect((vm.state as MapaPronto).mapa.pecas.single.x, 0.2);
      expect((vm.state as MapaPronto).mapa.setas, hasLength(1));
      vm.desfazer(); // undo arrow
      expect((vm.state as MapaPronto).mapa.setas, isEmpty);
      expect((vm.state as MapaPronto).mapa.pecas.single.x, 0.2);
    });

    test('apagarSetas clears arrows, keeps pieces, and is undoable', () async {
      final vm = comUmJogador();
      await vm.carregar();
      vm.moverPeca('a', 0.5, 0.5);
      vm.adicionarSeta(const SetaMapa(x1: 0, y1: 0, x2: 1, y2: 1));
      vm.apagarSetas();
      expect((vm.state as MapaPronto).mapa.setas, isEmpty);
      expect((vm.state as MapaPronto).mapa.pecas, hasLength(1));
      vm.desfazer();
      expect((vm.state as MapaPronto).mapa.setas, hasLength(1));
    });

    test('resetar clears everything and is undoable', () async {
      final vm = comUmJogador();
      await vm.carregar();
      vm.moverPeca('a', 0.5, 0.5);
      vm.adicionarSeta(const SetaMapa(x1: 0, y1: 0, x2: 1, y2: 1));
      vm.resetar();
      expect((vm.state as MapaPronto).mapa.vazio, isTrue);
      vm.desfazer();
      expect((vm.state as MapaPronto).mapa.pecas, hasLength(1));
      expect((vm.state as MapaPronto).mapa.setas, hasLength(1));
    });

    test('annotations: add text/icon, move, edit, remove — all undoable', () async {
      final vm = comUmJogador();
      await vm.carregar();
      vm.adicionarTexto('entrar aqui');
      vm.adicionarIcone('bandeira');
      var mapa = (vm.state as MapaPronto).mapa;
      expect(mapa.anotacoes, hasLength(2));
      expect(mapa.anotacoes[0].tipo, TipoAnotacao.texto);
      expect(mapa.anotacoes[1].tipo, TipoAnotacao.icone);

      final idTexto = mapa.anotacoes[0].id;
      vm.moverAnotacao(idTexto, 0.9, 0.9);
      expect(
        (vm.state as MapaPronto).mapa.anotacoes
            .firstWhere((a) => a.id == idTexto)
            .x,
        0.9,
      );
      vm.editarAnotacao(idTexto, 'esperar');
      expect(
        (vm.state as MapaPronto).mapa.anotacoes
            .firstWhere((a) => a.id == idTexto)
            .valor,
        'esperar',
      );
      vm.removerAnotacao(idTexto);
      expect((vm.state as MapaPronto).mapa.anotacoes, hasLength(1));

      // Each step was undoable: undo the removal.
      vm.desfazer();
      expect((vm.state as MapaPronto).mapa.anotacoes, hasLength(2));
    });

    test('resetar also clears annotations', () async {
      final vm = comUmJogador();
      await vm.carregar();
      vm.adicionarTexto('x');
      vm.resetar();
      expect((vm.state as MapaPronto).mapa.anotacoes, isEmpty);
      expect((vm.state as MapaPronto).mapa.vazio, isTrue);
    });

    test('a change auto-saves after the debounce', () async {
      final fakeMapa = _FakeMapaRepository(const MapaGuerra());
      final vm = MapaGuerraViewModel(
        _FakeFormacaoRepository(_formacaoCom('#E8707C', ['a'])),
        _FakeJogadoresRepository([_j('a')]),
        fakeMapa,
        debounce: const Duration(milliseconds: 10),
      );
      await vm.carregar();
      expect((vm.state as MapaPronto).sincronizacao, Sincronizacao.ocioso);

      vm.moverPeca('a', 0.3, 0.3);
      expect((vm.state as MapaPronto).sincronizacao, Sincronizacao.salvando);

      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(fakeMapa.salvo, isNotNull);
      expect(fakeMapa.salvo!.pecas.single.x, 0.3);
      expect((vm.state as MapaPronto).sincronizacao, Sincronizacao.ocioso);
      await vm.close();
    });

    test('closing during an in-flight save does not emit after close', () async {
      final lento = _LentoMapaRepository(const MapaGuerra());
      final vm = MapaGuerraViewModel(
        _FakeFormacaoRepository(_formacaoCom('#E8707C', ['a'])),
        _FakeJogadoresRepository([_j('a')]),
        lento,
        debounce: const Duration(milliseconds: 5),
      );
      await vm.carregar();
      vm.moverPeca('a', 0.1, 0.1);
      await Future<void>.delayed(const Duration(milliseconds: 15)); // save in flight
      await vm.close();
      lento.concluir('x@y.com'); // resolves after close
      await Future<void>.delayed(const Duration(milliseconds: 10));
      // Reaching here without an unhandled "emit after close" is the assertion.
      expect(true, isTrue);
    });

    test('carregar clears the undo history', () async {
      final vm = comUmJogador();
      await vm.carregar();
      vm.moverPeca('a', 0.5, 0.5);
      expect((vm.state as MapaPronto).podeDesfazer, isTrue);
      await vm.carregar();
      expect((vm.state as MapaPronto).podeDesfazer, isFalse);
    });
  });
}

class _FailingMapaRepository implements MapaRepository {
  @override
  Future<Result<MapaCarregado>> carregar() async =>
      const Failure(GuildFailure(GuildErro.carregar));

  @override
  Future<Result<String?>> salvar(MapaGuerra m) async =>
      const Failure(GuildFailure(GuildErro.salvar));
}
