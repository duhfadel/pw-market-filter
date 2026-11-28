import '../../domain/guerra/formacao_guerra.dart';
import 'auto_salvar.dart';
import '../../domain/guerra/mapa_guerra.dart';
import '../../domain/jogador.dart';

enum ModoMapa { mover, seta }

sealed class MapaEstado {
  const MapaEstado();
}

class MapaCarregando extends MapaEstado {
  const MapaCarregando();
}

class MapaFalha extends MapaEstado {
  const MapaFalha();
}

/// The map is ready: the formation (who / pt-colour), the roster (id → name,
/// class), the map's own positions and arrows, the audit, and the current
/// edit mode.
class MapaPronto extends MapaEstado {
  const MapaPronto({
    required this.formacao,
    required this.jogadores,
    required this.mapa,
    this.salvoEm,
    this.salvoPorEmail,
    this.modo = ModoMapa.mover,
    this.sincronizacao = Sincronizacao.ocioso,
    this.podeDesfazer = false,
  });

  final FormacaoGuerra formacao;
  final List<Jogador> jogadores;
  final MapaGuerra mapa;
  final DateTime? salvoEm;
  final String? salvoPorEmail;
  final ModoMapa modo;
  final Sincronizacao sincronizacao;

  /// Whether the undo stack has anything to pop — the Desfazer button's
  /// enabled state. The stack itself lives in the view model (transient, not
  /// saved); the state only carries this flag so the button can read it.
  final bool podeDesfazer;

  /// Every jogador_id placed in some pt — the map's universe of pieces.
  Set<String> get colocados => {
    for (final g in formacao.grupos)
      for (final m in g.membros) m.jogadorId,
  };

  Map<String, Jogador> get porId => {for (final j in jogadores) j.id: j};

  /// The pt colour of a placed player, read live from the formation; null if
  /// the player is not in any pt.
  String? corDaPeca(String jogadorId) {
    for (final g in formacao.grupos) {
      if (g.membros.any((m) => m.jogadorId == jogadorId)) return g.cor;
    }
    return null;
  }

  MapaPronto copyWith({
    MapaGuerra? mapa,
    DateTime? salvoEm,
    String? salvoPorEmail,
    ModoMapa? modo,
    Sincronizacao? sincronizacao,
    bool? podeDesfazer,
  }) => MapaPronto(
    formacao: formacao,
    jogadores: jogadores,
    mapa: mapa ?? this.mapa,
    salvoEm: salvoEm ?? this.salvoEm,
    salvoPorEmail: salvoPorEmail ?? this.salvoPorEmail,
    modo: modo ?? this.modo,
    sincronizacao: sincronizacao ?? this.sincronizacao,
    podeDesfazer: podeDesfazer ?? this.podeDesfazer,
  );
}
