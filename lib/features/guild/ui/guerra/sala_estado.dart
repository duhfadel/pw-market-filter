import '../../domain/guerra/formacao_guerra.dart';
import 'auto_salvar.dart';
import '../../domain/guerra/grupo_guerra.dart';
import '../../domain/jogador.dart';
import 'filtro_disponiveis.dart';
import 'sala_view_model.dart';

/// The war-room board, as a sealed state.
sealed class SalaEstado {
  const SalaEstado();
}

class SalaCarregando extends SalaEstado {
  const SalaCarregando();
}

/// The board plus the transcribed roster it was pruned against.
///
/// [salvoEm] marks the moment the board on screen last matched the one on
/// the server. It is seeded from the row's own `salvo_em` on `carregar()` —
/// so a staff member who opens the sala sees a teammate's save, not only
/// one made in this session — and set to now right after a successful
/// `salvar()`. [salvoPorEmail] is the same row's `salvo_por_email`, carried
/// alongside so the "salvo há X" label can say who, not only when.
///
/// [abaAtiva] is which tab the screen is showing — a group's own `aba`
/// lives on the model, but which one is on screen right now is a fact
/// about this session alone, never persisted. It defaults to the
/// formation's first effective tab, and can also hold the
/// [SalaGuerrasViewModel.todas] sentinel, which means "every tab at once".
///
/// [classe], [atkMin] and [defMin] are the drawer's own filter over the
/// disponiveis pool — see [disponiveisFiltrados] for how they combine.
class SalaPronta extends SalaEstado {
  SalaPronta(
    this.formacao,
    this.jogadores, {
    this.salvoEm,
    this.salvoPorEmail,
    String? abaAtiva,
    this.classe,
    this.atkMin,
    this.defMin,
    this.sincronizacao = Sincronizacao.ocioso,
  }) : abaAtiva = abaAtiva ?? formacao.abasEfetivas.first;

  final FormacaoGuerra formacao;
  final List<Jogador> jogadores;
  final DateTime? salvoEm;
  final String? salvoPorEmail;
  final String abaAtiva;
  final String? classe;
  final int? atkMin;
  final int? defMin;
  final Sincronizacao sincronizacao;

  /// Transcribed roster ids not yet placed in any group — the pool a staff
  /// member still has to drag from. Global across every tab, same as
  /// `FormacaoGuerra.disponiveis` itself: a player placed under one tab is
  /// unavailable under every other.
  List<String> get disponiveis =>
      formacao.disponiveis([for (final j in jogadores) j.id]);

  /// The groups on screen right now: every group filed under [abaAtiva],
  /// or every group in the formation when [abaAtiva] is the
  /// [SalaGuerrasViewModel.todas] sentinel.
  List<GrupoGuerra> get ptsVisiveis => abaAtiva == SalaGuerrasViewModel.todas
      ? formacao.grupos
      : formacao.ptsDaAba(abaAtiva);

  /// The disponiveis pool, narrowed by [classe], [atkMin] and [defMin] —
  /// what the drawer actually lists, as opposed to the full pool
  /// [disponiveis] names by id alone.
  List<Jogador> get disponiveisVisiveis {
    final idsDisponiveis = disponiveis.toSet();
    final jogadoresDisponiveis = jogadores.where(
      (j) => idsDisponiveis.contains(j.id),
    );
    return disponiveisFiltrados(
      jogadoresDisponiveis.toList(),
      classe: classe,
      atkMin: atkMin,
      defMin: defMin,
    );
  }
}

class SalaFalha extends SalaEstado {
  const SalaFalha();
}
