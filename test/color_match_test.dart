import 'dart:ui';

import 'package:cubo/core/color_match.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('deltaE2000Lab (pares de referencia de Sharma et al.)', () {
    const casos = [
      ([50.0, 2.6772, -79.7751], [50.0, 0.0, -82.7485], 2.0425),
      ([50.0, 2.5, 0.0], [50.0, 0.0, -2.5], 4.3065),
      ([50.0, 2.5, 0.0], [73.0, 25.0, -18.0], 27.1492),
      ([60.2574, -34.0099, 36.2677], [60.4626, -34.1751, 39.4387], 1.2644),
      ([22.7233, 20.0904, -46.6940], [23.0331, 14.9730, -42.5619], 2.0373),
    ];
    for (final (a, b, esperado) in casos) {
      test('$a vs $b', () {
        expect(deltaE2000Lab(a, b), closeTo(esperado, 1e-3));
      });
    }
  });

  group('colorMatch', () {
    const rojo = Color(0xFFE0533A);

    test('el mismo color es un 100 %', () {
      expect(colorMatch(rojo, rojo), closeTo(1, 1e-9));
    });

    test('un tono casi igual puntúa muy alto', () {
      expect(colorMatch(rojo, const Color(0xFFD9583F)), greaterThan(0.85));
    });

    test('un color que no tiene nada que ver puntúa muy bajo', () {
      expect(colorMatch(rojo, const Color(0xFF3AA6E0)), lessThan(0.15));
      expect(colorMatch(rojo, const Color(0xFF2C8A3A)), lessThan(0.15));
    });

    test('un gris no se lleva media puntuación contra un color vivo', () {
      expect(colorMatch(rojo, const Color(0xFF808080)), lessThan(0.35));
    });

    test('quien se acerca más saca más nota', () {
      const objetivo = Color(0xFF3A7BE0);
      const cerca = Color(0xFF4A80D8);
      const medio = Color(0xFF6A60C8);
      const lejos = Color(0xFF50B060);
      final l = [cerca, medio, lejos].map((c) => colorMatch(objetivo, c)).toList();
      expect(l[0], greaterThan(l[1]));
      expect(l[1], greaterThan(l[2]));
    });
  });
}
