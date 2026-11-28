import 'package:flutter/material.dart';

import '../../../../../core/theme/pw_colors.dart';
import '../../../../../core/widgets/game_icon.dart';
import '../../../../../market/ocupacoes.dart';
import '../../../domain/jogador.dart';

/// One player as a map piece: the small class icon with the name beneath it,
/// framed in the pt's colour. The colour is passed in (the view resolves it
/// live from the formation) — this widget never stores or derives it.
class PecaMapa extends StatelessWidget {
  const PecaMapa({required this.jogador, required this.cor, super.key});

  final Jogador jogador;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    final classe = jogador.classe;
    final occu = classe == null ? null : ocupacaoDaClasse[classe];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: PWColors.surface,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: cor, width: 2),
            boxShadow: [
              BoxShadow(
                color: PWColors.sombra.withValues(alpha: 0.54),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: occu == null ? const SizedBox.shrink() : ClassIcon(occu, size: 34),
        ),
        const SizedBox(height: 2),
        // The name, never in the display face — it rides with the icon and
        // must stay legible over the map, so it carries a shadow.
        Text(
          jogador.nome,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: PWColors.papel,
            fontSize: 10,
            shadows: [
              Shadow(
                color: PWColors.sombra,
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
