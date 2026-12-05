import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pw_market_filter/collector/detail_parser_126.dart';
import 'package:pw_market_filter/collector/listing_parser.dart';
import 'package:pw_market_filter/collector/servidor.dart';

/// O 1.4.4 abriu a 05/12/2026 e, medido sobre as páginas reais, tem
/// **exactamente** a forma do 1.2.6 — o mesmo `data-item` JSON de aspas
/// simples, os mesmos slots 0–10, o mesmo `li.classname`. Por isso o perfil
/// `pw144` reusa os parsers do 1.2.6 tal e qual. Estes testes cravam que a
/// reutilização continua a ler as duas páginas guardadas.
void main() {
  final detalhe = File(
    'test/fixtures/detail_pw144_338256.html',
  ).readAsStringSync();
  final listagem = File('test/fixtures/listing_pw144.html').readAsStringSync();

  test('o perfil pw144 usa a máquina do 1.2.6', () {
    final s = Servidor.de('pw144');
    expect(s.itensEquipados, parseEquippedItems126);
    expect(s.sexo, parseSex126);
  });

  test('o detalhe lê os 11 slots, com nome, grau, pedras e atributos', () {
    final itens = parseEquippedItems126(detalhe);
    expect(itens.length, 11, reason: 'slots 0–10');

    // A arma: nome, grau e os atributos nomeados do JSON do 1.2.6.
    final arma = itens.firstWhere((i) => i.slot == 10);
    expect(arma.name, '☆Lâmina Desajeitada');
    expect(arma.grade, 3);
    expect(arma.attributes['Dano máximo'], [620.0]);
    expect(arma.attributes['Dano mínimo'], [334.0]);

    // Uma peça com pedra encaixada — o `set` que o dono quer ver.
    final comPedra = itens.firstWhere((i) => i.stones.isNotEmpty);
    expect(comPedra.stones, isNotEmpty);
  });

  test('a classe e o sexo saem do cabeçalho', () {
    expect(parseClasse126(detalhe), 'Arcano');
    expect(parseSex126(detalhe), 'Feminino');
  });

  test('a listagem lê os cards, com classe e cultivo', () {
    final cards = parseListing(listagem);
    expect(cards.length, greaterThan(200));
    final rasta = cards.firstWhere((c) => c.roleId == 4368);
    expect(rasta.name, 'Rasta');
    expect(rasta.characterClass, 'Espiritualista');
    expect(rasta.level, 100);
    expect(rasta.fame, greaterThan(0));
  });
}
