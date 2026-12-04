import 'package:cubo/screens/impostor_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('Impostor: atrás desde la configuración vuelve a los modos',
      (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ImpostorScreen()),
            ),
            child: const Text('LISTA CHILL'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('LISTA CHILL'));
    await _settle(tester);

    await tester.tap(find.text('CLÁSICO').first);
    await _settle(tester);
    expect(find.text('LISTA CHILL'), findsNothing);

    // Botón atrás del sistema: un solo paso, a los modos del impostor.
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(find.text('CLÁSICO'), findsWidgets);
    expect(find.text('LISTA CHILL'), findsNothing);

    // Otra vez: ahora sí sale a la lista.
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(find.text('LISTA CHILL'), findsOneWidget);
  });
}
