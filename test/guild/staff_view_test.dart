import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pw_market_filter/core/di/injection.dart';
import 'package:pw_market_filter/core/result/result.dart';
import 'package:pw_market_filter/features/guild/data/staff_repository.dart';
import 'package:pw_market_filter/features/guild/domain/staff_membro.dart';
import 'package:pw_market_filter/features/guild/ui/staff/staff_view.dart';
import 'package:pw_market_filter/features/guild/ui/staff/staff_view_model.dart';

import '../support/load_fonts.dart';

class _FakeStaffRepository implements StaffRepository {
  _FakeStaffRepository(this._lista);
  final List<StaffMembro> _lista;

  @override
  Future<Result<List<StaffMembro>>> lista() async => Success(_lista);

  @override
  Future<Result<void>> mudarPapel(String id, String papel) async =>
      const Success(null);

  @override
  Future<Result<void>> trocarSenha(String id, String senha) async =>
      const Success(null);

  @override
  Future<Result<void>> mudarAtivo(String id, bool ativo) async =>
      const Success(null);
}

void _registrar(List<StaffMembro> lista) {
  getIt.registerFactory<StaffViewModel>(
    () => StaffViewModel(_FakeStaffRepository(lista)),
  );
}

void main() {
  setUpAll(loadAppFonts);

  tearDown(() {
    if (getIt.isRegistered<StaffViewModel>()) {
      getIt.unregister<StaffViewModel>();
    }
  });

  testWidgets('lists logins and greys the own-row controls', (tester) async {
    _registrar(const [
      StaffMembro(
        id: 'a',
        login: 'duhit.marechal@newage',
        papel: 'admin',
        desativado: false,
        eu: true,
      ),
      StaffMembro(
        id: 'b',
        login: 'mozaum.major@newage',
        papel: 'staff_basico',
        desativado: false,
        eu: false,
      ),
    ]);

    await tester.pumpWidget(const MaterialApp(home: StaffView()));
    await tester.pumpAndSettle();

    expect(find.text('duhit.marechal@newage'), findsOneWidget);
    expect(find.text('mozaum.major@newage'), findsOneWidget);
    expect(find.text('você'), findsOneWidget);

    // The caller's own row (eu) must have its destructive controls disabled —
    // exactly one disabled Desativar and one disabled role dropdown.
    final desativar = tester
        .widgetList<TextButton>(find.widgetWithText(TextButton, 'Desativar'))
        .toList();
    expect(desativar.where((b) => b.onPressed == null).length, 1);

    final drops = tester
        .widgetList<DropdownButton<String>>(
          find.byType(DropdownButton<String>),
        )
        .toList();
    expect(drops.where((d) => d.onChanged == null).length, 1);
  });
}
