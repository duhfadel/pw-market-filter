import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../core/theme/pw_colors.dart';
import '../../../domain/guerra/mapa_guerra.dart';

/// Paints the attack arrows over the map, each from `(x1,y1)` to `(x2,y2)` in
/// fractions of the box, plus the one being dragged right now ([previewA] →
/// [previewB]). The arrows are an [IgnorePointer] layer in the view, so this
/// never steals a token's drag; the seta-mode gesture layer sits above it.
class SetasPainter extends CustomPainter {
  SetasPainter(this.setas, {this.previewA, this.previewB});

  final List<SetaMapa> setas;
  final Offset? previewA;
  final Offset? previewB;

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in setas) {
      _seta(
        canvas,
        size,
        Offset(s.x1 * size.width, s.y1 * size.height),
        Offset(s.x2 * size.width, s.y2 * size.height),
        s.rotulo,
      );
    }
    if (previewA != null && previewB != null) {
      _seta(
        canvas,
        size,
        Offset(previewA!.dx * size.width, previewA!.dy * size.height),
        Offset(previewB!.dx * size.width, previewB!.dy * size.height),
        null,
        preview: true,
      );
    }
  }

  void _seta(Canvas canvas, Size size, Offset a, Offset b, String? rotulo,
      {bool preview = false}) {
    final cor = preview ? PWColors.danger.withValues(alpha: 0.6) : PWColors.danger;
    final linha = Paint()
      ..color = cor
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(a, b, linha);
    final ang = math.atan2(b.dy - a.dy, b.dx - a.dx);
    const h = 13.0;
    final p1 = b - Offset(math.cos(ang - 0.45) * h, math.sin(ang - 0.45) * h);
    final p2 = b - Offset(math.cos(ang + 0.45) * h, math.sin(ang + 0.45) * h);
    canvas.drawPath(
      Path()
        ..moveTo(b.dx, b.dy)
        ..lineTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy)
        ..close(),
      Paint()..color = cor,
    );
    if (rotulo != null && rotulo.isNotEmpty) {
      final tp = TextPainter(
        text: TextSpan(
          text: rotulo,
          style: const TextStyle(color: PWColors.papel, fontSize: 11),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
      final r = Rect.fromCenter(
        center: mid,
        width: tp.width + 10,
        height: tp.height + 4,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(5)),
        Paint()..color = PWColors.danger.withValues(alpha: 0.9),
      );
      tp.paint(canvas, Offset(r.left + 5, r.top + 2));
    }
  }

  @override
  bool shouldRepaint(SetasPainter old) =>
      !identical(old.setas, setas) ||
      old.previewA != previewA ||
      old.previewB != previewB;
}
