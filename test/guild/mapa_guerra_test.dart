import 'package:flutter_test/flutter_test.dart';
import 'package:pw_market_filter/features/guild/domain/guerra/mapa_guerra.dart';

void main() {
  group('MapaGuerra', () {
    test('comPeca upserts by jogadorId, never duplicates', () {
      final m = MapaGuerra().comPeca('a', 0.1, 0.2).comPeca('a', 0.5, 0.6);
      expect(m.pecas, hasLength(1));
      expect(m.pecas.single.x, 0.5);
      expect(m.pecas.single.y, 0.6);
    });

    test('semPeca removes one position', () {
      final m = MapaGuerra().comPeca('a', 0, 0).comPeca('b', 1, 1).semPeca('a');
      expect(m.pecas.map((p) => p.jogadorId), ['b']);
    });

    test('comSeta appends, semSeta removes by index', () {
      final m = MapaGuerra()
          .comSeta(const SetaMapa(x1: 0, y1: 0, x2: 1, y2: 1))
          .comSeta(const SetaMapa(x1: 0.2, y1: 0.2, x2: 0.3, y2: 0.3, rotulo: 'x'));
      expect(m.setas, hasLength(2));
      final m2 = m.semSeta(0);
      expect(m2.setas, hasLength(1));
      expect(m2.setas.single.rotulo, 'x');
    });

    test('posicionados keeps only players still placed; foraDoMapa is the rest', () {
      final m = MapaGuerra().comPeca('a', 0, 0).comPeca('gone', 0, 0);
      final colocados = {'a', 'b'};
      expect(m.posicionados(colocados).map((p) => p.jogadorId), ['a']);
      expect(m.foraDoMapa(colocados), {'b'});
    });

    test('podado drops positions for players no longer placed', () {
      final m = MapaGuerra().comPeca('a', 0, 0).comPeca('gone', 0, 0);
      expect(m.podado({'a'}).pecas.map((p) => p.jogadorId), ['a']);
    });

    test('semSetas drops arrows but keeps pieces; vazio reports empty', () {
      final m = MapaGuerra()
          .comPeca('a', 0.1, 0.1)
          .comSeta(const SetaMapa(x1: 0, y1: 0, x2: 1, y2: 1));
      final semSetas = m.semSetas();
      expect(semSetas.setas, isEmpty);
      expect(semSetas.pecas, hasLength(1));
      expect(semSetas.vazio, isFalse);
      expect(const MapaGuerra().vazio, isTrue);
      expect(semSetas.semPeca('a').vazio, isTrue);
    });

    test('annotations: add, move, edit, remove, and vazio', () {
      final m = MapaGuerra().comAnotacao(
        const AnotacaoMapa(
          id: 'n1',
          tipo: TipoAnotacao.texto,
          x: 0.2,
          y: 0.3,
          valor: 'entrar aqui',
        ),
      );
      expect(m.anotacoes, hasLength(1));
      expect(m.vazio, isFalse);
      final movida = m.moverAnotacao('n1', 0.8, 0.9);
      expect(movida.anotacoes.single.x, 0.8);
      final editada = movida.editarAnotacao('n1', 'esperar');
      expect(editada.anotacoes.single.valor, 'esperar');
      expect(editada.semAnotacao('n1').anotacoes, isEmpty);
      expect(editada.semAnotacao('n1').vazio, isTrue);
    });

    test('annotations round-trip through json', () {
      final m = MapaGuerra()
          .comAnotacao(const AnotacaoMapa(
            id: 'n1',
            tipo: TipoAnotacao.icone,
            x: 0.1,
            y: 0.1,
            valor: 'bandeira',
          ))
          .comAnotacao(const AnotacaoMapa(
            id: 'n2',
            tipo: TipoAnotacao.texto,
            x: 0.5,
            y: 0.5,
            valor: 'foco',
          ));
      final back = MapaGuerra.deJsonb(m.paraJsonb());
      expect(back.anotacoes, hasLength(2));
      expect(back.anotacoes.first.tipo, TipoAnotacao.icone);
      expect(back.anotacoes.first.valor, 'bandeira');
      expect(back.anotacoes.last.valor, 'foco');
    });

    test('round-trips through json', () {
      final m = MapaGuerra()
          .comPeca('a', 0.25, 0.75)
          .comSeta(const SetaMapa(x1: 0.1, y1: 0.1, x2: 0.9, y2: 0.9, rotulo: 'ataca'));
      final back = MapaGuerra.fromJson(m.toJson());
      expect(back.pecas.single.jogadorId, 'a');
      expect(back.pecas.single.x, 0.25);
      expect(back.setas.single.rotulo, 'ataca');
    });

    test('rotulo is omitted from json when empty', () {
      final s = const SetaMapa(x1: 0, y1: 0, x2: 1, y2: 1).toJson();
      expect(s.containsKey('rotulo'), isFalse);
    });

    test('deJsonb reads an empty or null state into an empty map', () {
      expect(MapaGuerra.deJsonb(null).pecas, isEmpty);
      expect(MapaGuerra.deJsonb(<String, dynamic>{}).setas, isEmpty);
      expect(MapaGuerra.deJsonb({'pecas': [], 'setas': []}).pecas, isEmpty);
    });
  });
}
