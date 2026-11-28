import 'grupo_guerra.dart';
import 'membro_guerra.dart';

/// The whole war-room board: an ordered list of groups a staff member drags
/// players between. Every operation returns a new formation — nothing here
/// mutates in place, so a screen can diff old against new to animate a move.
class FormacaoGuerra {
  FormacaoGuerra({required this.grupos, this.abas});

  final List<GrupoGuerra> grupos;

  /// The declared order of tabs, or `null` when nothing has ever set one —
  /// in that case `abasEfetivas` derives it from the groups themselves.
  final List<String>? abas;

  static const maxGrupos = 20;
  static const maxMembros = 10;

  /// The tabs this formation actually has: `abas` when it was set and is
  /// non-empty; otherwise the distinct `aba` of each group, in the order
  /// they are first seen; otherwise a single `'Principal'` tab for a
  /// formation with no groups at all.
  List<String> get abasEfetivas {
    if (abas != null && abas!.isNotEmpty) return abas!;
    final vistas = <String>{};
    final derivadas = <String>[];
    for (final g in grupos) {
      if (vistas.add(g.aba)) derivadas.add(g.aba);
    }
    return derivadas.isEmpty ? const ['Principal'] : derivadas;
  }

  /// Moves a player to `destino` (a group index), removing them from
  /// wherever they currently sit first. `destino == null` just removes
  /// them from the formation. A full destination group refuses the move
  /// outright — the formation comes back exactly as it was, member still
  /// wherever they were before the call.
  ///
  /// A member that lands in a new group always arrives as a non-leader:
  /// leadership is a fact about a group, not about the player, and does
  /// not travel with a move.
  FormacaoGuerra moverMembro(String jogadorId, int? destino) {
    if (destino != null) {
      if (destino < 0 || destino >= grupos.length || grupos[destino].cheio) {
        return this;
      }
    }

    final semOrigem = [for (final g in grupos) g.semMembro(jogadorId)];

    if (destino == null) {
      return FormacaoGuerra(grupos: semOrigem, abas: abas);
    }

    final comDestino = [
      for (var i = 0; i < semOrigem.length; i++)
        if (i == destino)
          semOrigem[i].comMembro(MembroGuerra(jogadorId: jogadorId))
        else
          semOrigem[i],
    ];
    return FormacaoGuerra(grupos: comDestino, abas: abas);
  }

  /// Adds a new empty group, up to the twenty-group cap. Past the cap the
  /// formation comes back unchanged — a board with no more room for
  /// another party rather than a silent error. With no `aba` given, the
  /// group lands on the first tab.
  FormacaoGuerra comGrupo(String nome, String cor, {String? aba}) {
    if (grupos.length >= maxGrupos) return this;
    return FormacaoGuerra(
      grupos: [
        ...grupos,
        GrupoGuerra(nome: nome, cor: cor, aba: aba ?? abasEfetivas.first),
      ],
      abas: abas,
    );
  }

  /// Drops the group at `indice` entirely, along with whoever was in it.
  FormacaoGuerra semGrupo(int indice) => FormacaoGuerra(
    grupos: [
      for (var i = 0; i < grupos.length; i++)
        if (i != indice) grupos[i],
    ],
    abas: abas,
  );

  /// Every player id placed in any group, regardless of which.
  Set<String> colocados() => {
    for (final g in grupos)
      for (final m in g.membros) m.jogadorId,
  };

  /// Roster ids that are not currently placed in any group — the pool a
  /// staff member still has to drag from. Global across every tab: a
  /// player placed under one tab is unavailable under every other.
  List<String> disponiveis(List<String> rosterIds) {
    final colocadosIds = colocados();
    return [
      for (final id in rosterIds)
        if (!colocadosIds.contains(id)) id,
    ];
  }

  /// A formation with every member outside `rosterIds` dropped — someone
  /// who left the guild stops holding a slot in a group they can no
  /// longer be part of.
  FormacaoGuerra podada(Set<String> rosterIds) => FormacaoGuerra(
    grupos: [
      for (final g in grupos)
        GrupoGuerra(
          nome: g.nome,
          cor: g.cor,
          aba: g.aba,
          membros: [
            for (final m in g.membros)
              if (rosterIds.contains(m.jogadorId)) m,
          ],
        ),
    ],
    abas: abas,
  );

  /// Every group filed under `aba`.
  List<GrupoGuerra> ptsDaAba(String aba) =>
      grupos.where((g) => g.aba == aba).toList();

  /// Appends a new, empty tab. A name already present is left alone rather
  /// than duplicated.
  FormacaoGuerra novaAba(String nome) {
    final atuais = abasEfetivas;
    if (atuais.contains(nome)) {
      return FormacaoGuerra(grupos: grupos, abas: atuais);
    }
    return FormacaoGuerra(grupos: grupos, abas: [...atuais, nome]);
  }

  /// Renames a tab, rewriting both the tab list and every group filed
  /// under the old name.
  FormacaoGuerra renomearAba(String antigo, String novo) {
    final novasAbas = [
      for (final a in abasEfetivas)
        if (a == antigo) novo else a,
    ];
    final novosGrupos = [
      for (final g in grupos) g.aba == antigo ? g.comAba(novo) : g,
    ];
    return FormacaoGuerra(grupos: novosGrupos, abas: novasAbas);
  }

  /// Drops a tab, moving whatever groups were filed under it to the first
  /// tab that remains. A formation never ends up with zero tabs — deleting
  /// the last one leaves a fresh `'Principal'` in its place.
  FormacaoGuerra apagarAba(String aba) {
    final restantes = [
      for (final a in abasEfetivas)
        if (a != aba) a,
    ];
    final novasAbas = restantes.isEmpty ? const ['Principal'] : restantes;
    final destino = novasAbas.first;
    final novosGrupos = [
      for (final g in grupos) g.aba == aba ? g.comAba(destino) : g,
    ];
    return FormacaoGuerra(grupos: novosGrupos, abas: novasAbas);
  }

  factory FormacaoGuerra.fromJson(Map<String, dynamic> json) => FormacaoGuerra(
    grupos: [
      for (final g in (json['grupos'] as List? ?? const []))
        GrupoGuerra.fromJson(g as Map<String, dynamic>),
    ],
    abas: (json['abas'] as List?)?.cast<String>(),
  );

  Map<String, dynamic> toJson() => {
    'grupos': [for (final g in grupos) g.toJson()],
    'abas': abas,
  };

  /// The jsonb shape stored in Supabase: `{abas, grupos}`. Unlike
  /// [toJson], this always writes the effective tab list rather than the
  /// raw (possibly null) field, so a formation that never explicitly
  /// named a tab still round-trips its derived one.
  Map<String, dynamic> paraJsonb() => {
    'abas': abasEfetivas,
    'grupos': [for (final g in grupos) g.toJson()],
  };

  /// Reads the jsonb shape back. Accepts the current `{abas, grupos}` map
  /// and also the format every row had before tabs existed — a bare list
  /// of groups, with no `abas` key at all — so an old row loads into one
  /// derived tab instead of failing to parse.
  static FormacaoGuerra deJsonb(Object? pts) {
    final Map<String, dynamic> mapa = pts is List
        ? {'grupos': pts}
        : Map<String, dynamic>.from((pts as Map?) ?? const {});
    return FormacaoGuerra.fromJson(mapa);
  }
}
