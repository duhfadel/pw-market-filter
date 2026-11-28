import 'package:flutter_test/flutter_test.dart';
import 'package:pw_market_filter/features/guild/domain/jogador.dart';
import 'package:pw_market_filter/features/guild/ui/guerra/filtro_disponiveis.dart';

void main() {
  final guerreiro = Jogador(
    id: '1',
    nome: 'Leandrim',
    classe: 'Guerreiro',
    nivelAtaque: 70,
    nivelDefesa: 30,
  );
  final mago = Jogador(
    id: '2',
    nome: 'LeRato',
    classe: 'Feiticeira',
    nivelAtaque: 40,
    nivelDefesa: 80,
  );
  // No nivelAtaque informed: must be excluded whenever atkMin is set,
  // never treated as zero.
  final semAtaque = Jogador(
    id: '3',
    nome: 'Tmzin',
    classe: 'Guerreiro',
    nivelAtaque: null,
    nivelDefesa: 10,
  );

  final jogadores = [guerreiro, mago, semAtaque];

  test('no filter returns all jogadores', () {
    final result = disponiveisFiltrados(jogadores);
    expect(result, jogadores);
  });

  test('filters by classe alone', () {
    final result = disponiveisFiltrados(jogadores, classe: 'Guerreiro');
    expect(result, [guerreiro, semAtaque]);
  });

  test('filters by atkMin alone', () {
    final result = disponiveisFiltrados(jogadores, atkMin: 50);
    expect(result, [guerreiro]);
  });

  test('combines classe and atkMin as an and', () {
    final result = disponiveisFiltrados(
      jogadores,
      classe: 'Guerreiro',
      atkMin: 50,
    );
    expect(result, [guerreiro]);
  });

  test('excludes a jogador with null nivelAtaque when atkMin is set', () {
    final result = disponiveisFiltrados(
      [semAtaque],
      atkMin: 1,
    );
    expect(result, isEmpty);
  });

  test('filters by defMin alone', () {
    final result = disponiveisFiltrados(jogadores, defMin: 50);
    expect(result, [mago]);
  });
}
