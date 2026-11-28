/// One player's position on the war map, as fractions (0..1) of the map box,
/// so a saved layout survives any screen size. Identified by [jogadorId] —
/// the player's colour and pt are NOT stored here; they are read live from
/// the formation, so a player who changes pt recolours on the map by itself.
class PosicaoPeca {
  const PosicaoPeca({required this.jogadorId, required this.x, required this.y});

  final String jogadorId;
  final double x;
  final double y;

  factory PosicaoPeca.fromJson(Map<String, dynamic> j) => PosicaoPeca(
    jogadorId: j['jogador_id'] as String,
    x: (j['x'] as num).toDouble(),
    y: (j['y'] as num).toDouble(),
  );

  Map<String, dynamic> toJson() => {'jogador_id': jogadorId, 'x': x, 'y': y};
}

/// An attack arrow: two free points (fractions of the map box) and an
/// optional short label. The arrow is not tied to a token — moving a piece
/// does not move it. [rotulo] is written only when present, the same way the
/// index omits an absent optional field rather than writing an empty string.
class SetaMapa {
  const SetaMapa({
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
    this.rotulo,
  });

  final double x1;
  final double y1;
  final double x2;
  final double y2;
  final String? rotulo;

  factory SetaMapa.fromJson(Map<String, dynamic> j) => SetaMapa(
    x1: (j['x1'] as num).toDouble(),
    y1: (j['y1'] as num).toDouble(),
    x2: (j['x2'] as num).toDouble(),
    y2: (j['y2'] as num).toDouble(),
    rotulo: j['rotulo'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'x1': x1,
    'y1': y1,
    'x2': x2,
    'y2': y2,
    if (rotulo != null && rotulo!.isNotEmpty) 'rotulo': rotulo,
  };
}

/// The war map's own state: where each placed player sits, and the arrows
/// drawn. Pure and immutable, mirroring `FormacaoGuerra` — every mutator
/// returns a new map. The formation remains the source of WHO exists and
/// which pt (colour) they are in; this holds only WHERE and the arrows.
class MapaGuerra {
  const MapaGuerra({this.pecas = const [], this.setas = const []});

  final List<PosicaoPeca> pecas;
  final List<SetaMapa> setas;

  /// Upsert by jogadorId — repositioning a piece replaces its position, it
  /// never adds a second token for the same player.
  MapaGuerra comPeca(String jogadorId, double x, double y) => MapaGuerra(
    pecas: [
      for (final p in pecas)
        if (p.jogadorId != jogadorId) p,
      PosicaoPeca(jogadorId: jogadorId, x: x, y: y),
    ],
    setas: setas,
  );

  MapaGuerra semPeca(String jogadorId) => MapaGuerra(
    pecas: [
      for (final p in pecas)
        if (p.jogadorId != jogadorId) p,
    ],
    setas: setas,
  );

  MapaGuerra comSeta(SetaMapa s) =>
      MapaGuerra(pecas: pecas, setas: [...setas, s]);

  MapaGuerra semSeta(int indice) => MapaGuerra(
    pecas: pecas,
    setas: [
      for (var i = 0; i < setas.length; i++)
        if (i != indice) setas[i],
    ],
  );

  /// Drops every arrow, keeping the pieces where they are.
  MapaGuerra semSetas() => MapaGuerra(pecas: pecas);

  /// Nothing placed and no arrows — the state a fresh reset leaves behind.
  bool get vazio => pecas.isEmpty && setas.isEmpty;

  /// The positions whose player is still placed in some pt — the only ones
  /// ever drawn. A position for a player who left the formation is ignored.
  List<PosicaoPeca> posicionados(Set<String> colocados) =>
      [for (final p in pecas) if (colocados.contains(p.jogadorId)) p];

  /// Placed players who have no position yet — the "Fora do mapa" pool.
  Set<String> foraDoMapa(Set<String> colocados) {
    final comPosicao = {for (final p in pecas) p.jogadorId};
    return colocados.difference(comPosicao);
  }

  /// Drops positions for players no longer placed. Called before saving so a
  /// departed player's stale position never lingers in the row.
  MapaGuerra podado(Set<String> colocados) =>
      MapaGuerra(pecas: posicionados(colocados), setas: setas);

  factory MapaGuerra.fromJson(Map<String, dynamic> j) => MapaGuerra(
    pecas: [
      for (final p in (j['pecas'] as List? ?? const []))
        PosicaoPeca.fromJson(p as Map<String, dynamic>),
    ],
    setas: [
      for (final s in (j['setas'] as List? ?? const []))
        SetaMapa.fromJson(s as Map<String, dynamic>),
    ],
  );

  Map<String, dynamic> toJson() => {
    'pecas': [for (final p in pecas) p.toJson()],
    'setas': [for (final s in setas) s.toJson()],
  };

  /// The jsonb shape stored in Supabase — same as [toJson].
  Map<String, dynamic> paraJsonb() => toJson();

  /// Reads the jsonb `estado` back. An empty `{}` or null loads into an
  /// empty map, exactly as the formation loads an old row.
  static MapaGuerra deJsonb(Object? estado) =>
      MapaGuerra.fromJson(Map<String, dynamic>.from((estado as Map?) ?? const {}));
}
