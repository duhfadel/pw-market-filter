/// One row of the admin Staff screen — a login, its role, and whether the
/// account is disabled. [eu] marks the caller's own row, so the screen can grey
/// out the controls that would lock them out of their own panel.
class StaffMembro {
  const StaffMembro({
    required this.id,
    required this.login,
    required this.papel,
    required this.desativado,
    required this.eu,
  });

  final String id;
  final String login;
  final String? papel;
  final bool desativado;
  final bool eu;

  factory StaffMembro.fromJson(Map<String, dynamic> j) => StaffMembro(
    id: j['id'] as String,
    login: (j['login'] as String?) ?? '',
    papel: j['papel'] as String?,
    desativado: j['desativado'] == true,
    eu: j['eu'] == true,
  );
}
