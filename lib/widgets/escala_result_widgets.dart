import 'package:flutter/material.dart' hide Text;

import 'cubo_game_widgets.dart';
import 'i18n_text.dart';

/// Insignia de puntos del resultado de Escala Mental: un círculo grande del
/// color del resultado con «+4» y, al lado, una palabra corta (¡CLAVADO!)
/// y la distancia a la posición real.
class EscalaPuntosBadge extends StatelessWidget {
  final int puntos;
  final Color color;
  final IconData icon;
  final String mensaje;

  /// Lo lejos que quedó la respuesta de la posición real.
  final int distancia;
  final bool compact;

  const EscalaPuntosBadge({
    super.key,
    required this.puntos,
    required this.color,
    required this.icon,
    required this.mensaje,
    required this.distancia,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final size = compact ? 72.0 : 88.0;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.6, end: 1),
          duration: const Duration(milliseconds: 520),
          curve: Curves.elasticOut,
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: CuboColors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.45),
                  blurRadius: 22,
                ),
              ],
            ),
            child: Text(
              '+$puntos',
              style: TextStyle(
                color: CuboColors.blueInk,
                fontSize: size * 0.42,
                height: 1,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
        SizedBox(width: compact ? 12 : 16),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  mensaje,
                  maxLines: 1,
                  style: TextStyle(
                    color: CuboColors.white,
                    fontSize: compact ? 24 : 30,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: CuboColors.whiteA(0.14),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, color: color, size: 16),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.straighten_rounded,
                      color: CuboColors.whiteA(0.75),
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$distancia',
                      style: const TextStyle(
                        color: CuboColors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
