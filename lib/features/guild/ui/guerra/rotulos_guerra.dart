import 'package:flutter/material.dart';

import '../../../../core/theme/pw_colors.dart';
import 'auto_salvar.dart';

/// "salvo há N min · email" — the audit line shared by the Sala and the Mapa,
/// both of which show who saved the one shared row and when. A second copy of
/// this body is how the two screens would drift the day only one is edited.
String rotuloSalvo(
  DateTime? salvoEm,
  String? salvoPorEmail, [
  Sincronizacao sinc = Sincronizacao.ocioso,
]) {
  if (sinc == Sincronizacao.salvando) return 'salvando…';
  if (sinc == Sincronizacao.erro) return 'erro ao salvar — toque para repetir';
  if (salvoEm == null) return 'ainda não salvo';
  final diff = DateTime.now().difference(salvoEm);
  final quando = diff.inMinutes < 1
      ? 'salvo agora'
      : diff.inMinutes < 60
      ? 'salvo há ${diff.inMinutes} min'
      : 'salvo há ${diff.inHours} h';
  if (salvoPorEmail == null || salvoPorEmail.isEmpty) return quando;
  return '$quando · $salvoPorEmail';
}

/// Parses a pt's stored hex (`#56A8F5`) into a [Color]. A string that fails to
/// parse — nothing writes one — falls back to [PWColors.apagado] rather than
/// crashing. Shared by the pt card and the map piece, which both tint from a
/// group's stored colour.
Color corDaPtDeHex(String hex) {
  final limpo = hex.replaceFirst('#', '');
  final valor = int.tryParse(limpo, radix: 16);
  return valor == null ? PWColors.apagado : Color(0xFF000000 | valor);
}
