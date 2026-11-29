import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/pw_colors.dart';
import '../../../../core/theme/pw_theme.dart';
import '../../domain/staff_membro.dart';
import 'staff_estado.dart';
import 'staff_view_model.dart';

const _papeis = <String>['admin', 'staff_editor', 'staff_basico', 'sala_guerras'];
const _rotuloPapel = <String, String>{
  'admin': 'Admin',
  'staff_editor': 'Staff editor',
  'staff_basico': 'Staff básico',
  'sala_guerras': 'Sala de guerras',
};

/// The admin-only Staff screen: the list of logins, with role, enable/disable
/// and password controls. Every action goes through the Worker (see
/// [StaffViewModel]); the controls on the admin's own row are greyed so they
/// cannot lock themselves out.
class StaffView extends StatelessWidget {
  const StaffView({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<StaffViewModel>()..carregar(),
    child: const _Tela(),
  );
}

class _Tela extends StatelessWidget {
  const _Tela();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: PWColors.surface,
    appBar: AppBar(
      backgroundColor: PWColors.surface,
      title: const Text(
        'Staff',
        style: TextStyle(fontFamily: PWTheme.display, color: PWColors.papel),
      ),
    ),
    body: BlocBuilder<StaffViewModel, StaffEstado>(
      builder: (context, estado) => switch (estado) {
        StaffCarregando() => const Center(
          child: CircularProgressIndicator(color: PWColors.accent),
        ),
        StaffFalha() => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Não deu para carregar a staff.',
                style: TextStyle(color: PWColors.textMuted),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => context.read<StaffViewModel>().carregar(),
                child: const Text('Tentar de novo'),
              ),
            ],
          ),
        ),
        StaffPronto(:final membros) => _Lista(membros: membros),
      },
    ),
  );
}

class _Lista extends StatelessWidget {
  const _Lista({required this.membros});

  final List<StaffMembro> membros;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [for (final m in membros) _CartaoMembro(membro: m)],
      ),
    ),
  );
}

class _CartaoMembro extends StatelessWidget {
  const _CartaoMembro({required this.membro});

  final StaffMembro membro;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<StaffViewModel>();
    return Card(
      color: PWColors.painel,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    membro.login,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: PWColors.papel,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (membro.eu) const _Etiqueta('você', PWColors.accent),
                if (membro.desativado)
                  const _Etiqueta('desativado', PWColors.danger),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                DropdownButton<String>(
                  value: _papeis.contains(membro.papel) ? membro.papel : null,
                  hint: const Text('sem papel'),
                  dropdownColor: PWColors.painel,
                  // The admin's own role is greyed so they cannot demote
                  // themselves out of the panel; the Worker enforces it too.
                  onChanged: membro.eu
                      ? null
                      : (novo) async {
                          if (novo == null || novo == membro.papel) return;
                          final m = ScaffoldMessenger.of(context);
                          _flash(m, await vm.mudarPapel(membro.id, novo));
                        },
                  items: [
                    for (final p in _papeis)
                      DropdownMenuItem(
                        value: p,
                        child: Text(
                          _rotuloPapel[p] ?? p,
                          style: const TextStyle(color: PWColors.papel),
                        ),
                      ),
                  ],
                ),
                TextButton.icon(
                  onPressed: () => _trocarSenha(context, vm),
                  icon: const Icon(Icons.key_outlined, size: 18),
                  label: const Text('Trocar senha'),
                ),
                TextButton.icon(
                  onPressed: membro.eu
                      ? null
                      : () async {
                          final m = ScaffoldMessenger.of(context);
                          _flash(
                            m,
                            await vm.mudarAtivo(membro.id, membro.desativado),
                          );
                        },
                  icon: Icon(
                    membro.desativado ? Icons.lock_open : Icons.block,
                    size: 18,
                  ),
                  label: Text(membro.desativado ? 'Reativar' : 'Desativar'),
                  style: TextButton.styleFrom(
                    foregroundColor: membro.desativado
                        ? PWColors.ok
                        : PWColors.danger,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _flash(ScaffoldMessengerState m, bool ok) {
    m.showSnackBar(
      SnackBar(content: Text(ok ? 'Feito.' : 'Não deu — tente de novo.')),
    );
  }

  Future<void> _trocarSenha(BuildContext context, StaffViewModel vm) async {
    final messenger = ScaffoldMessenger.of(context);
    final controller = TextEditingController();
    final nova = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: PWColors.painel,
        title: Text(
          'Nova senha de ${membro.login}',
          style: const TextStyle(color: PWColors.papel, fontSize: 16),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: PWColors.papel),
          decoration: const InputDecoration(hintText: 'mínimo 6 caracteres'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Trocar'),
          ),
        ],
      ),
    );
    if (nova == null) return;
    if (nova.length < 6) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('A senha precisa de ao menos 6 caracteres.'),
        ),
      );
      return;
    }
    _flash(messenger, await vm.trocarSenha(membro.id, nova));
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta(this.texto, this.cor);

  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(left: 8),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: cor.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(texto, style: TextStyle(color: cor, fontSize: 11)),
  );
}
