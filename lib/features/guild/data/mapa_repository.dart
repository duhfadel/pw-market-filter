import '../../../core/result/result.dart';
import '../../../core/supabase/cliente.dart';
import '../domain/guerra/mapa_guerra.dart';

/// What [MapaRepository.carregar] returns: the map plus the same
/// `salvo_em`/`salvo_por_email` audit the Sala shows, so a staff member who
/// opens the map after a teammate saved sees who did and when.
class MapaCarregado {
  const MapaCarregado(this.mapa, {this.salvoEm, this.salvoPorEmail});

  final MapaGuerra mapa;
  final DateTime? salvoEm;
  final String? salvoPorEmail;
}

/// Reads and writes the single war map — one row, `id = 'atual'`, holding the
/// positions and arrows under `estado`. No history: a save replaces it, the
/// same way the formation's own row is replaced.
class MapaRepository {
  Future<Result<MapaCarregado>> carregar() async {
    try {
      final row = await supa
          .from('mapa_guerra')
          .select('estado, salvo_em, salvo_por_email')
          .eq('id', 'atual')
          .maybeSingle();
      final salvoEmRaw = row?['salvo_em'] as String?;
      return Success(
        MapaCarregado(
          MapaGuerra.deJsonb(row?['estado']),
          salvoEm: salvoEmRaw == null ? null : DateTime.parse(salvoEmRaw),
          salvoPorEmail: row?['salvo_por_email'] as String?,
        ),
      );
    } catch (_) {
      return const Failure(GuildFailure(GuildErro.carregar));
    }
  }

  /// Saves the map as given — the caller prunes departed players first (the
  /// view model has the formation to know who is still placed), keeping this
  /// repository as dumb as `FormacaoRepository.salvar`.
  Future<Result<String?>> salvar(MapaGuerra m) async {
    try {
      final u = supa.auth.currentUser;
      await supa.from('mapa_guerra').upsert({
        'id': 'atual',
        'estado': m.paraJsonb(),
        'salvo_em': DateTime.now().toUtc().toIso8601String(),
        'salvo_por': u?.id,
        'salvo_por_email': u?.email,
      });
      return Success(u?.email);
    } catch (_) {
      return const Failure(GuildFailure(GuildErro.salvar));
    }
  }
}
