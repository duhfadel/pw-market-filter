import '../../domain/jogador.dart';

/// Filters the pool of available jogadores for a tab's drawer.
///
/// `classe`, `atkMin` and `defMin` combine as an *and* — a `null` filter
/// never narrows anything. A jogador missing the attribute a minimum asks
/// for is excluded rather than treated as zero: a `nivelAtaque` nobody has
/// read is not known to fail the bar, but it is not known to clear it
/// either, and this list only ever shows who is confirmed to qualify.
List<Jogador> disponiveisFiltrados(
  List<Jogador> jogadores, {
  String? classe,
  int? atkMin,
  int? defMin,
}) {
  return jogadores.where((j) {
    if (classe != null && j.classe != classe) return false;
    if (atkMin != null && (j.nivelAtaque == null || j.nivelAtaque! < atkMin)) {
      return false;
    }
    if (defMin != null && (j.nivelDefesa == null || j.nivelDefesa! < defMin)) {
      return false;
    }
    return true;
  }).toList();
}
