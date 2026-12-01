import '../domain/delta.dart';
import '../domain/ficha.dart';
import '../domain/jogador.dart';

/// The player detail screen, as a sealed state.
sealed class DetalheEstado {
  const DetalheEstado();
}

class DetalheCarregando extends DetalheEstado {
  const DetalheCarregando();
}

/// The player has never had a sheet transcribed — a state of its own and
/// not `DetalheFalha`, the same distinction `GuildSemAcesso` draws from
/// `GuildDeslogado`: an empty history is a fact about the roster, not an
/// error reading it.
class DetalheSemFicha extends DetalheEstado {
  const DetalheSemFicha(this.jogador);
  final Jogador jogador;
}

class DetalhePronto extends DetalheEstado {
  const DetalhePronto(this.jogador, this.atual, this.delta, this.historico);
  final Jogador jogador;
  final Ficha atual;

  /// Per-field change against the ficha before [atual] — empty when this is
  /// the only ficha on record, since there is nothing to compare against.
  final Map<String, DeltaCampo> delta;

  /// Every transcribed sheet on record, newest first — [atual] is its first
  /// entry. The timeline reads the whole stack; the rest of the page needs
  /// only [atual] and [delta], kept as their own fields so a consumer after
  /// the current sheet does not reach past the list head to find it.
  final List<Ficha> historico;
}

class DetalheFalha extends DetalheEstado {
  const DetalheFalha();
}
