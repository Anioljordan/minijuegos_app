import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// `true` solo en la app nativa de iOS (no en la web abierta desde un iPhone).
///
/// En iOS se ocultan La Ruleta y se cambia el nombre del mood "fiesta" por
/// "risas", porque App Review rechazó Cubo como juego para beber (4.3(b)).
bool get esIOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
