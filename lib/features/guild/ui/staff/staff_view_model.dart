import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';

import '../../data/staff_repository.dart';
import 'staff_estado.dart';

/// The admin Staff screen's view model. Each mutation returns whether it
/// succeeded (the view flashes the outcome) and, on success, reloads the list
/// so the screen always shows what the server now holds.
class StaffViewModel extends Cubit<StaffEstado> {
  StaffViewModel(this._repo) : super(const StaffCarregando());

  final StaffRepository _repo;

  Future<void> carregar() async {
    emit(const StaffCarregando());
    final r = await _repo.lista();
    emit(r.fold(StaffPronto.new, (_) => const StaffFalha()));
  }

  Future<bool> mudarPapel(String id, String papel) =>
      _agir(() => _repo.mudarPapel(id, papel));

  Future<bool> trocarSenha(String id, String senha) =>
      _agir(() => _repo.trocarSenha(id, senha));

  Future<bool> mudarAtivo(String id, bool ativo) =>
      _agir(() => _repo.mudarAtivo(id, ativo));

  Future<bool> _agir(Future<Result<void>> Function() acao) async {
    final r = await acao();
    final ok = r.fold((_) => true, (_) => false);
    if (ok) await carregar();
    return ok;
  }
}
