import '../../domain/staff_membro.dart';

sealed class StaffEstado {
  const StaffEstado();
}

class StaffCarregando extends StaffEstado {
  const StaffCarregando();
}

class StaffFalha extends StaffEstado {
  const StaffFalha();
}

class StaffPronto extends StaffEstado {
  const StaffPronto(this.membros);
  final List<StaffMembro> membros;
}
