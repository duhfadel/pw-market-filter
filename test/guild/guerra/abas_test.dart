import 'package:flutter_test/flutter_test.dart';
import 'package:pw_market_filter/features/guild/domain/guerra/formacao_guerra.dart';
import 'package:pw_market_filter/features/guild/domain/guerra/grupo_guerra.dart';
import 'package:pw_market_filter/features/guild/domain/guerra/membro_guerra.dart';

void main() {
  test('old jsonb (a bare list of grupos, no abas) loads into one aba', () {
    final velho = [
      {'nome': 'Pt 1', 'cor': '#fff', 'membros': []},
    ];
    final f = FormacaoGuerra.deJsonb(velho);
    expect(f.abasEfetivas, ['Principal']);
    expect(f.grupos.single.aba, 'Principal');
  });
  test('new jsonb round-trips abas and each grupo aba', () {
    final f = FormacaoGuerra(
      grupos: [
        GrupoGuerra(
          nome: 'Frente',
          cor: '#E8707C',
          aba: 'Ataque',
          membros: const [],
        ),
      ],
      abas: ['Ataque', 'Defesa'],
    );
    final back = FormacaoGuerra.deJsonb(f.paraJsonb());
    expect(back.abasEfetivas, ['Ataque', 'Defesa']);
    expect(back.grupos.single.aba, 'Ataque');
  });
  test(
    'apagarAba moves its pts to the first remaining aba and never leaves zero abas',
    () {
      var f = FormacaoGuerra(
        grupos: [
          GrupoGuerra(nome: 'A', cor: '#fff', aba: 'Ataque', membros: const []),
          GrupoGuerra(nome: 'D', cor: '#fff', aba: 'Defesa', membros: const []),
        ],
        abas: ['Ataque', 'Defesa'],
      );
      f = f.apagarAba('Ataque');
      expect(f.abasEfetivas, ['Defesa']);
      expect(f.grupos.every((g) => g.aba == 'Defesa'), isTrue);
    },
  );
  test('novaAba is a no-op on a blank name, a case-insensitive duplicate, '
      'or the reserved "Todas" label', () {
    final f = FormacaoGuerra(
      grupos: [
        GrupoGuerra(nome: 'A', cor: '#fff', aba: 'Ataque', membros: const []),
      ],
      abas: ['Ataque', 'Defesa'],
    );

    expect(f.novaAba('   '), same(f));
    expect(f.novaAba('ataque'), same(f)); // case-insensitive duplicate
    expect(f.novaAba('DEFESA'), same(f)); // case-insensitive duplicate
    expect(f.novaAba('todas'), same(f)); // reserved sentinel label
    expect(f.novaAba('TODAS'), same(f)); // reserved, any case

    final comNova = f.novaAba('  Flanco  ');
    expect(comNova.abasEfetivas, ['Ataque', 'Defesa', 'Flanco']);
  });
  test('renomearAba is a no-op on a blank name, the reserved "Todas" label, '
      'or a different existing aba — but renaming to the same name goes '
      'through', () {
    final f = FormacaoGuerra(
      grupos: [
        GrupoGuerra(nome: 'A', cor: '#fff', aba: 'Ataque', membros: const []),
        GrupoGuerra(nome: 'D', cor: '#fff', aba: 'Defesa', membros: const []),
      ],
      abas: ['Ataque', 'Defesa'],
    );

    expect(f.renomearAba('Ataque', '   '), same(f));
    expect(f.renomearAba('Ataque', 'todas'), same(f));
    expect(f.renomearAba('Ataque', 'TODAS'), same(f));
    // "Defesa" already exists under a different name — rejected.
    expect(f.renomearAba('Ataque', 'defesa'), same(f));

    // Renaming to the same name (even with different case/whitespace)
    // is not a collision and must go through.
    final mesmoNome = f.renomearAba('Ataque', '  Ataque  ');
    expect(mesmoNome.abasEfetivas, ['Ataque', 'Defesa']);

    final renomeada = f.renomearAba('Ataque', 'Linha de frente');
    expect(renomeada.abasEfetivas, ['Linha de frente', 'Defesa']);
    expect(
      renomeada.grupos.firstWhere((g) => g.nome == 'A').aba,
      'Linha de frente',
    );
  });
  test('ptsDaAba filters; disponiveis stays GLOBAL across abas', () {
    final f = FormacaoGuerra(
      grupos: [
        GrupoGuerra(
          nome: 'A',
          cor: '#fff',
          aba: 'Ataque',
          membros: [MembroGuerra(jogadorId: 'x')],
        ),
        GrupoGuerra(nome: 'D', cor: '#fff', aba: 'Defesa', membros: const []),
      ],
      abas: ['Ataque', 'Defesa'],
    );
    expect(f.ptsDaAba('Ataque').single.nome, 'A');
    expect(f.disponiveis(['x', 'y']), [
      'y',
    ]); // 'x' placed in Ataque, gone from the global list
  });
}
