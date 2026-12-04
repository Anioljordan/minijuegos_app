import 'package:flutter/material.dart' hide Text;

import 'cubo_dialog.dart';
import 'cubo_game_widgets.dart';
import 'i18n_text.dart';

/// Botones «VACIAR LISTA» y «RESTAURAR LISTA» de los editores de frases de
/// los juegos de fiesta. Cada uno pide confirmación antes de actuar.
class CuboListActions extends StatelessWidget {
  final VoidCallback onVaciar;
  final VoidCallback onRestaurar;
  final bool compact;

  const CuboListActions({
    super.key,
    required this.onVaciar,
    required this.onRestaurar,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ListActionButton(
            label: 'VACIAR LISTA',
            icon: Icons.delete_sweep_rounded,
            compact: compact,
            onTap: () async {
              if (await _confirmar(
                context,
                icon: Icons.delete_sweep_rounded,
                title: 'vaciar lista',
                note: 'Se borrará toda la lista.',
                label: 'VACIAR',
                color: CuboColors.alert,
              )) {
                onVaciar();
              }
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ListActionButton(
            label: 'RESTAURAR LISTA',
            icon: Icons.settings_backup_restore_rounded,
            compact: compact,
            onTap: () async {
              if (await _confirmar(
                context,
                icon: Icons.settings_backup_restore_rounded,
                title: 'restaurar lista',
                note:
                    'Volverá la lista original de la app y se quitará lo que hayas añadido tú.',
                label: 'RESTAURAR',
              )) {
                onRestaurar();
              }
            },
          ),
        ),
      ],
    );
  }

  static Future<bool> _confirmar(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String note,
    required String label,
    Color? color,
  }) async {
    final ok = await showCuboDialog<bool>(
      context: context,
      builder: (dialogContext) => CuboDialogFrame(
        icon: icon,
        title: title,
        children: [
          CuboDialogNote(note),
          CuboDialogButton(
            label: label,
            color: color,
            onTap: () => Navigator.pop(dialogContext, true),
          ),
          CuboDialogButton(
            label: 'CANCELAR',
            primary: false,
            onTap: () => Navigator.pop(dialogContext, false),
          ),
        ],
      ),
    );
    return ok ?? false;
  }
}

class _ListActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool compact;
  final VoidCallback onTap;

  const _ListActionButton({
    required this.label,
    required this.icon,
    required this.compact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: compact ? 42 : 46,
      child: OutlinedButton(
        onPressed: onTap,
        style: CuboButtons.secondary(
          padding: const EdgeInsets.symmetric(horizontal: 10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: compact ? 17 : 19),
            const SizedBox(width: 6),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    color: CuboColors.white,
                    fontSize: compact ? 11.5 : 12.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
