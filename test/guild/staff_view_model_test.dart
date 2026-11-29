import 'package:flutter_test/flutter_test.dart';
import 'package:pw_market_filter/core/result/result.dart';
import 'package:pw_market_filter/features/guild/data/staff_repository.dart';
import 'package:pw_market_filter/features/guild/domain/staff_membro.dart';
import 'package:pw_market_filter/features/guild/ui/staff/staff_estado.dart';
import 'package:pw_market_filter/features/guild/ui/staff/staff_view_model.dart';

class _FakeStaffRepository implements StaffRepository {
  _FakeStaffRepository(this._lista, {this.falhaAcao = false});
  final List<StaffMembro> _lista;
  final bool falhaAcao;
  final acoes = <String>[];

  @override
  Future<Result<List<StaffMembro>>> lista() async => Success(_lista);

  @override
  Future<Result<void>> mudarPapel(String id, String papel) {
    acoes.add('papel:$id:$papel');
    return _resp();
  }

  @override
  Future<Result<void>> trocarSenha(String id, String senha) {
    acoes.add('senha:$id');
    return _resp();
  }

  @override
  Future<Result<void>> mudarAtivo(String id, bool ativo) {
    acoes.add('ativo:$id:$ativo');
    return _resp();
  }

  Future<Result<void>> _resp() async => falhaAcao
      ? const Failure(GuildFailure(GuildErro.salvar))
      : const Success(null);
}

StaffMembro _m(String id, String login, String papel, {bool eu = false}) =>
    StaffMembro(id: id, login: login, papel: papel, desativado: false, eu: eu);

void main() {
  group('StaffViewModel', () {
    test('carregar emits the list', () async {
      final vm = StaffViewModel(
        _FakeStaffRepository([_m('a', 'a@x', 'admin', eu: true)]),
      );
      await vm.carregar();
      expect(vm.state, isA<StaffPronto>());
      expect((vm.state as StaffPronto).membros, hasLength(1));
    });

    test('a successful action returns true and reloads', () async {
      final repo = _FakeStaffRepository([_m('b', 'b@x', 'staff_basico')]);
      final vm = StaffViewModel(repo);
      await vm.carregar();
      final ok = await vm.mudarPapel('b', 'sala_guerras');
      expect(ok, isTrue);
      expect(repo.acoes, contains('papel:b:sala_guerras'));
      expect(vm.state, isA<StaffPronto>());
    });

    test('a failed action returns false', () async {
      final repo = _FakeStaffRepository(
        [_m('b', 'b@x', 'staff_basico')],
        falhaAcao: true,
      );
      final vm = StaffViewModel(repo);
      await vm.carregar();
      expect(await vm.mudarAtivo('b', false), isFalse);
      expect(await vm.trocarSenha('b', 'segredo123'), isFalse);
    });
  });
}
