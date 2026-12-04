import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:cubo/core/game_memory.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('LastPlayers', () {
    test('devuelve vacío si nunca se ha jugado', () async {
      expect(await LastPlayers.load(), isEmpty);
    });

    test('los jugadores se comparten entre todos los juegos', () async {
      await LastPlayers.save(['Ana', 'Pau', 'Marc', 'Laia', 'Jordi']);
      expect(await LastPlayers.load(), ['Ana', 'Pau', 'Marc', 'Laia', 'Jordi']);
    });

    test('guardar una lista vacía la deja vacía', () async {
      await LastPlayers.save(['Ana']);
      await LastPlayers.save([]);
      expect(await LastPlayers.load(), isEmpty);
    });

    test('recupera los jugadores guardados con el sistema antiguo', () async {
      SharedPreferences.setMockInitialValues({
        'asamblea_last_players': '["Ana","Pau"]',
      });
      expect(await LastPlayers.load(), ['Ana', 'Pau']);
    });

    test('clear borra también lo antiguo', () async {
      SharedPreferences.setMockInitialValues({
        'asamblea_last_players': '["Ana"]',
        'ultimos_jugadores': <String>['Pau'],
      });
      await LastPlayers.clear();
      expect(await LastPlayers.load(), isEmpty);
    });
  });

  group('NoRepeatBag', () {
    const words = ['messi', 'ronaldo', 'xavi', 'iniesta'];

    test('no repite nada hasta haber sacado toda la lista', () async {
      final bag = await NoRepeatBag.load('test', random: Random(1));
      final picked = [for (var i = 0; i < words.length; i++) bag.pick(words)];
      expect(picked.toSet(), words.toSet());
    });

    test('al acabarse la lista vuelve a empezar', () async {
      final bag = await NoRepeatBag.load('test', random: Random(2));
      for (var i = 0; i < words.length; i++) {
        bag.pick(words);
      }
      expect(words, contains(bag.pick(words)));
    });

    test('lo que salió no vuelve a salir al reabrir el juego', () async {
      final first = await NoRepeatBag.load('test', random: Random(3));
      final messi = first.pick(['messi']);
      expect(messi, 'messi');

      final reopened = await NoRepeatBag.load('test', random: Random(3));
      expect(reopened.wasUsed('messi'), isTrue);
      for (var i = 0; i < 20; i++) {
        final bag = await NoRepeatBag.load('test', random: Random(i));
        expect(bag.deck(words).first, isNot('messi'));
      }
    });

    test('se olvida todo tras mucho tiempo sin jugar', () async {
      final bag = await NoRepeatBag.load('test');
      bag.pick(['messi']);

      final later = DateTime.now().add(
        NoRepeatBag.resetAfter + const Duration(minutes: 1),
      );
      final reopened = await NoRepeatBag.load('test', now: later);
      expect(reopened.wasUsed('messi'), isFalse);
    });

    test('deck pone primero lo que no ha salido', () async {
      final bag = await NoRepeatBag.load('test', random: Random(4));
      bag.markUsed('messi');
      bag.markUsed('xavi');
      final deck = bag.deck(words);
      expect(deck.take(2).toSet(), {'ronaldo', 'iniesta'});
      expect(deck.length, words.length);
    });
  });
}
