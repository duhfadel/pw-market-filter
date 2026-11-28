import 'package:flutter/material.dart';

/// The small, curated set of tactical markers an icon annotation can be —
/// keyed by a stable string that is what gets stored in the map, never the
/// [IconData]. A renamed or reordered set therefore never repoints a saved
/// annotation, the same reason a game attribute travels by id. A key the set
/// no longer knows draws nothing rather than a broken box.
const iconesAnotacao = <String, IconData>{
  'bandeira': Icons.flag,
  'alvo': Icons.gps_fixed,
  'perigo': Icons.warning_amber,
  'escudo': Icons.shield,
  'estrela': Icons.star,
  'pin': Icons.place,
};
