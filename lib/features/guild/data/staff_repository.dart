import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/result/result.dart';
import '../../../core/supabase/cliente.dart';
import '../domain/staff_membro.dart';

/// Talks to the Worker's admin endpoints on behalf of the signed-in admin. The
/// browser never holds admin power: every call carries the admin's own session
/// JWT, which the Worker validates (and checks `papel='admin'`) before acting
/// with the service key. The publishable key alone can do none of this.
class StaffRepository {
  static const _worker = 'https://portalpw-cron.duhpicheth.workers.dev';

  String? get _token => supa.auth.currentSession?.accessToken;

  Future<Result<List<StaffMembro>>> lista() async {
    final t = _token;
    if (t == null) return const Failure(GuildFailure(GuildErro.carregar));
    try {
      final r = await http.get(
        Uri.parse('$_worker/staff/lista'),
        headers: {'Authorization': 'Bearer $t'},
      );
      if (r.statusCode != 200) {
        return const Failure(GuildFailure(GuildErro.carregar));
      }
      final lista = (jsonDecode(r.body) as List)
          .map((e) => StaffMembro.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      return Success(lista);
    } catch (_) {
      return const Failure(GuildFailure(GuildErro.carregar));
    }
  }

  Future<Result<void>> mudarPapel(String id, String papel) =>
      _acao('staff/papel', {'id': id, 'papel': papel});

  Future<Result<void>> trocarSenha(String id, String senha) =>
      _acao('staff/senha', {'id': id, 'senha': senha});

  Future<Result<void>> mudarAtivo(String id, bool ativo) =>
      _acao('staff/ativo', {'id': id, 'ativo': ativo});

  Future<Result<void>> _acao(String caminho, Map<String, dynamic> corpo) async {
    final t = _token;
    if (t == null) return const Failure(GuildFailure(GuildErro.salvar));
    try {
      final r = await http.post(
        Uri.parse('$_worker/$caminho'),
        headers: {
          'Authorization': 'Bearer $t',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(corpo),
      );
      if (r.statusCode != 200) {
        return const Failure(GuildFailure(GuildErro.salvar));
      }
      return const Success(null);
    } catch (_) {
      return const Failure(GuildFailure(GuildErro.salvar));
    }
  }
}
