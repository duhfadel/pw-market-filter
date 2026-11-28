import 'package:flutter_test/flutter_test.dart';
import 'package:pw_market_filter/features/guild/domain/guerra/mapa_guerra.dart';

void main() {
  test('paraJsonb/deJsonb round-trips positions and arrows', () {
    final m = MapaGuerra()
        .comPeca('a', 0.1, 0.9)
        .comSeta(const SetaMapa(x1: 0, y1: 0, x2: 1, y2: 1, rotulo: 'ataca'));
    final back = MapaGuerra.deJsonb(m.paraJsonb());
    expect(back.pecas.single.jogadorId, 'a');
    expect(back.pecas.single.x, 0.1);
    expect(back.setas.single.rotulo, 'ataca');
  });
}
