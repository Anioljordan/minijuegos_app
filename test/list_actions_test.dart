import 'package:cubo/core/default_lists.dart';
import 'package:cubo/data/yo_nunca_data.dart';
import 'package:cubo/screens/yo_nunca_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 150));
  }
}

Future<List<String>> _guardadas() async =>
    (await SharedPreferences.getInstance()).getStringList('yo_nunca_frases')!;

void main() {
  testWidgets('Yo Nunca: vaciar y restaurar la lista', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      const MaterialApp(home: YoNuncaScreen(modo: 'normal')),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await _settle(tester);
    await tester.tap(find.byIcon(Icons.edit_rounded));
    await _settle(tester);

    await tester.tap(find.text('VACIAR LISTA'));
    await _settle(tester);
    await tester.tap(find.text('VACIAR'));
    await _settle(tester);
    expect(await _guardadas(), isEmpty);

    await tester.tap(find.text('RESTAURAR LISTA'));
    await _settle(tester);
    await tester.tap(find.text('RESTAURAR'));
    await _settle(tester);
    expect(await _guardadas(), originalList(yoNuncaFrases));
  });

  test('originalList quita repetidos y huecos', () {
    expect(originalList([' a ', 'A', '', 'b']), ['a', 'b']);
  });
}
