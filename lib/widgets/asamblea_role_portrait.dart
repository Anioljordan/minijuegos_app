import 'package:flutter/material.dart' hide Text;

import '../screens/asamblea_setup_screen.dart';
import 'cubo_widgets.dart';
import 'i18n_text.dart';

/// Datos visuales de cada rol de La Asamblea: nombre, color y personaje.
class AsambleaRoleStyle {
  final String title;
  final Color color;
  final String illustration;

  const AsambleaRoleStyle._(this.title, this.color, this.illustration);

  static AsambleaRoleStyle of(AsambleaRole? role) {
    switch (role) {
      case AsambleaRole.derecha:
        return const AsambleaRoleStyle._(
          'Derecha',
          CuboColors.alert,
          'asamblea_derecha',
        );
      case AsambleaRole.liderOculto:
        return const AsambleaRoleStyle._(
          'Dictador',
          CuboColors.fiesta,
          'asamblea_dictador',
        );
      case AsambleaRole.izquierda:
      case null:
        return const AsambleaRoleStyle._(
          'Izquierda',
          CuboColors.chill,
          'asamblea_izquierda',
        );
    }
  }
}

/// Personaje del rol sobre un halo de su color. Solo es decoración: el
/// texto del rol lo pone quien lo usa.
class AsambleaRolePortrait extends StatelessWidget {
  final AsambleaRole? role;
  final double size;

  const AsambleaRolePortrait({super.key, required this.role, this.size = 200});

  @override
  Widget build(BuildContext context) {
    final style = AsambleaRoleStyle.of(role);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    style.color.withValues(alpha: 0.55),
                    style.color.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          CuboIllustration(style.illustration, size: size * 0.94),
        ],
      ),
    );
  }
}

/// Cara de la carta secreta: solo "TU ROL", el nombre del rol y su
/// personaje grande.
class AsambleaRoleFace extends StatelessWidget {
  final AsambleaRole? role;

  const AsambleaRoleFace({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    final style = AsambleaRoleStyle.of(role);
    final portrait = (MediaQuery.sizeOf(context).height * 0.3).clamp(
      150.0,
      280.0,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          tr('TU ROL'),
          style: TextStyle(
            color: CuboColors.whiteA(0.66),
            fontSize: 12,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.9,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          tr(style.title),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: style.color,
            fontSize: 42,
            height: 1.0,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: 12),
        AsambleaRolePortrait(role: role, size: portrait),
      ],
    );
  }
}

/// Retrato del rol con el nombre del jugador grande y centrado y, debajo,
/// una etiqueta del color del rol: «Ana · es de · IZQUIERDA». Con [past]
/// habla en pasado, para cuando el jugador ya ha sido eliminado.
class AsambleaRoleVerdict extends StatelessWidget {
  final String name;
  final AsambleaRole? role;
  final bool past;

  const AsambleaRoleVerdict({
    super.key,
    required this.name,
    required this.role,
    this.past = false,
  });

  String get _link {
    final dictador = role == AsambleaRole.liderOculto;
    if (past) return dictador ? 'era el' : 'era de';
    return dictador ? 'es el' : 'es de';
  }

  @override
  Widget build(BuildContext context) {
    final style = AsambleaRoleStyle.of(role);
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        children: [
          AsambleaRolePortrait(role: role, size: 170),
          const SizedBox(height: 10),
          Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: CuboColors.white,
              fontSize: 26,
              height: 1.1,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _link,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: CuboColors.whiteA(0.7),
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          AsambleaSidePill(label: style.title, color: style.color),
        ],
      ),
    );
  }
}

/// Etiqueta grande del color de un bando: «IZQUIERDA», «DERECHA»...
class AsambleaSidePill extends StatelessWidget {
  final String label;
  final Color color;
  final double fontSize;

  const AsambleaSidePill({
    super.key,
    required this.label,
    required this.color,
    this.fontSize = 18,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: fontSize * 1.1,
        vertical: fontSize * 0.45,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.all(Radius.circular(999)),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: CuboColors.blueInk,
          fontSize: fontSize,
          letterSpacing: fontSize * 0.07,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
