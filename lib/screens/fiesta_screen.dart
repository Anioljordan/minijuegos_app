import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart' hide Text;

import '../widgets/cubo_menu_layout.dart';
import 'ruleta_retos_screen.dart';
import 'moneda_screen.dart';
import 'piccolo_screen.dart';
import 'ping_pong_screen.dart';
import 'prueba_verdad_screen.dart';
import 'uno_dos_screen.dart';
import 'yo_nunca_modes_screen.dart';

class FiestaScreen extends StatelessWidget {
  const FiestaScreen({super.key});

  /// En iOS no se muestra La Ruleta: App Review la considera un juego para
  /// beber (guideline 4.3(b)). En Android y en la web sigue disponible.
  static bool get _mostrarRuleta =>
      kIsWeb || defaultTargetPlatform != TargetPlatform.iOS;

  static List<CuboMenuGame> get _games => [
        for (final game in _todosLosJuegos)
          if (game.title != 'La Ruleta' || _mostrarRuleta) game,
      ];

  static final List<CuboMenuGame> _todosLosJuegos = [
    CuboMenuGame(
      title: 'Yo Nunca',
      illustration: 'yo_nunca',
      fallbackIcon: Icons.front_hand_rounded,
      builder: (_) => const YoNuncaModesScreen(),
    ),
    CuboMenuGame(
      title: 'Señala al más probable',
      illustration: 'senala',
      fallbackIcon: Icons.back_hand_rounded,
      builder: (_) => const PiccoloScreen(),
    ),
    CuboMenuGame(
      title: '1 & 2',
      illustration: 'uno_dos',
      fallbackIcon: Icons.looks_two_rounded,
      builder: (_) => const UnoDosScreen(),
    ),
    CuboMenuGame(
      title: 'Prueba o verdad',
      illustration: 'prueba_verdad',
      fallbackIcon: Icons.style_rounded,
      builder: (_) => const PruebaVerdadScreen(),
    ),
    CuboMenuGame(
      title: 'La Ruleta',
      illustration: 'ruleta',
      fallbackIcon: Icons.casino_rounded,
      builder: (_) => const RuletaRetosScreen(),
    ),
    CuboMenuGame(
      title: 'Moneda',
      illustration: 'moneda',
      fallbackIcon: Icons.monetization_on_rounded,
      builder: (_) => const MonedaScreen(),
    ),
    CuboMenuGame(
      title: 'Ping Pong',
      illustration: 'ping_pong',
      fallbackIcon: Icons.sports_tennis_rounded,
      builder: (_) => const PingPongScreen(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return CuboMenuLayout(
      title: 'fiesta',
      heroIllustration: 'fiesta_hero',
      mirrored: false,
      games: _games,
    );
  }
}
