import 'package:cubo/data/animales_profesionales_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const listas = {
    'animales': AnimalesProfesionalesData.animales,
    'profesiones': AnimalesProfesionalesData.profesiones,
  };

  for (final MapEntry(key: nombre, value: lista) in listas.entries) {
    test('todos los $nombre tienen un nivel entre 1 y 3', () {
      for (final entrada in lista) {
        expect(
          int.tryParse(entrada['nivel'] ?? ''),
          inInclusiveRange(1, 3),
          reason: entrada['nombre'],
        );
      }
    });

    test('hay $nombre de cada nivel', () {
      for (var nivel = 1; nivel <= 3; nivel++) {
        expect(
          AnimalesProfesionalesData.entreNiveles(lista, nivel, nivel),
          isNotEmpty,
          reason: 'nivel $nivel',
        );
      }
    });

    test('el rango completo devuelve todos los $nombre', () {
      expect(AnimalesProfesionalesData.entreNiveles(lista, 1, 3).length,
          lista.length);
    });
  }

  test('un rango solo devuelve entradas de esos niveles', () {
    final faciles = AnimalesProfesionalesData.entreNiveles(
      AnimalesProfesionalesData.animales,
      1,
      1,
    );
    expect(faciles.map((e) => e['nombre']), contains('Perro'));
    expect(faciles.map((e) => e['nombre']), isNot(contains('Ciempiés')));
  });
}
