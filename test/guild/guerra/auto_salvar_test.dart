import 'package:flutter_test/flutter_test.dart';
import 'package:pw_market_filter/features/guild/ui/guerra/auto_salvar.dart';

void main() {
  test('debounces: many changes collapse into one save', () async {
    var saves = 0;
    final statuses = <Sincronizacao>[];
    final auto = AutoSalvar(
      salvar: () async {
        saves++;
        return true;
      },
      aoMudarStatus: statuses.add,
      espera: const Duration(milliseconds: 10),
    );
    auto
      ..agendar()
      ..agendar()
      ..agendar();
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(saves, 1);
    expect(statuses.first, Sincronizacao.salvando);
    expect(statuses.last, Sincronizacao.ocioso);
    auto.dispose();
  });

  test('a failure shows erro and retries until it succeeds', () async {
    var tentativas = 0;
    final statuses = <Sincronizacao>[];
    final auto = AutoSalvar(
      salvar: () async {
        tentativas++;
        return tentativas >= 2; // first fails, second succeeds
      },
      aoMudarStatus: statuses.add,
      espera: const Duration(milliseconds: 10),
      esperaAposErro: const Duration(milliseconds: 10),
    );
    auto.agendar();
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(tentativas, greaterThanOrEqualTo(2));
    expect(statuses, contains(Sincronizacao.erro));
    expect(statuses.last, Sincronizacao.ocioso);
    auto.dispose();
  });
}
