import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Recuerda los jugadores de la última partida, compartidos entre todos los
/// juegos: si juegas al Impostor con 5 personas y cambias a La Asamblea, ya
/// salen esas 5 sin preguntar.
class LastPlayers {
  LastPlayers._();

  static const String storageKey = 'ultimos_jugadores';

  /// Dónde se guardaban antes (uno por juego). Solo se leen si aún no hay
  /// lista compartida.
  static const List<String> _legacyKeys = [
    'ultimos_jugadores_impostor',
    'ultimos_jugadores_describe_la_palabra',
    'ultimos_jugadores_memoria_fotografica',
  ];
  static const String _legacyAsambleaKey = 'asamblea_last_players';

  static Future<List<String>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final shared = prefs.getStringList(storageKey);
    if (shared != null) return List<String>.unmodifiable(shared);
    return List<String>.unmodifiable(_legacy(prefs));
  }

  static List<String> _legacy(SharedPreferences prefs) {
    for (final key in _legacyKeys) {
      final names = prefs.getStringList(key);
      if (names != null && names.isNotEmpty) return names;
    }
    final asamblea = prefs.getString(_legacyAsambleaKey);
    if (asamblea == null) return const [];
    try {
      return [for (final n in jsonDecode(asamblea) as List) n.toString()];
    } on FormatException {
      return const [];
    }
  }

  static Future<void> save(List<String> names) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(storageKey, List<String>.of(names));
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(storageKey);
    for (final key in [..._legacyKeys, _legacyAsambleaKey]) {
      await prefs.remove(key);
    }
  }
}

/// Bolsa de contenido sin repetir que se guarda entre partidas.
///
/// Lo que ya ha salido no vuelve a salir hasta que se han usado todas las
/// opciones de la lista o hasta que se pasa [resetAfter] sin jugar.
class NoRepeatBag {
  /// Tiempo sin jugar a partir del cual se olvida lo que ya salió.
  static const Duration resetAfter = Duration(hours: 12);

  final String name;
  final SharedPreferences _prefs;
  final Set<String> _used;
  final Random _random;

  NoRepeatBag._(this.name, this._prefs, this._used, this._random);

  static String _usedKey(String name) => 'sin_repetir_$name';
  static String _timeKey(String name) => 'sin_repetir_${name}_ts';

  static Future<NoRepeatBag> load(
    String name, {
    Random? random,
    DateTime? now,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final lastMs = prefs.getInt(_timeKey(name));
    final current = now ?? DateTime.now();
    final expired =
        lastMs == null ||
        current.difference(DateTime.fromMillisecondsSinceEpoch(lastMs)) >
            resetAfter;
    final used = expired
        ? <String>{}
        : (prefs.getStringList(_usedKey(name)) ?? const <String>[]).toSet();
    return NoRepeatBag._(name, prefs, used, random ?? Random());
  }

  bool wasUsed(String id) => _used.contains(id);

  /// Elige un elemento al azar de [pool] que no haya salido todavía. Si ya
  /// salieron todos, la bolsa se vacía para esa lista y se vuelve a empezar.
  T pick<T>(List<T> pool, {String Function(T item)? idOf}) {
    if (pool.isEmpty) {
      throw ArgumentError.value(pool, 'pool', 'La lista está vacía');
    }
    final id = idOf ?? (T item) => item.toString();
    var available = [
      for (final item in pool)
        if (!_used.contains(id(item))) item,
    ];
    if (available.isEmpty) {
      _forget(pool.map(id));
      available = pool;
    }
    final chosen = available[_random.nextInt(available.length)];
    markUsed(id(chosen));
    return chosen;
  }

  /// Baraja [pool] dejando primero lo que aún no ha salido. Útil para los
  /// juegos que reparten de una baraja: se marca cada carta con [markUsed]
  /// al mostrarla.
  List<T> deck<T>(List<T> pool, {String Function(T item)? idOf}) {
    final id = idOf ?? (T item) => item.toString();
    final fresh = <T>[];
    final seen = <T>[];
    for (final item in pool) {
      (_used.contains(id(item)) ? seen : fresh).add(item);
    }
    if (fresh.isEmpty) _forget(pool.map(id));
    return [...fresh..shuffle(_random), ...seen..shuffle(_random)];
  }

  /// Como [deck], pero al revés: para barajas que se reparten con
  /// `removeLast()`, lo que aún no ha salido queda al final.
  List<T> drawPile<T>(List<T> pool, {String Function(T item)? idOf}) =>
      deck(pool, idOf: idOf).reversed.toList();

  void markUsed(String id) => markAllUsed([id]);

  void markAllUsed(Iterable<String> ids) {
    _used.addAll(ids);
    _persist();
  }

  void _forget(Iterable<String> ids) {
    _used.removeAll(ids.toSet());
    _persist();
  }

  void _persist() {
    _prefs.setStringList(_usedKey(name), _used.toList());
    _prefs.setInt(_timeKey(name), DateTime.now().millisecondsSinceEpoch);
  }
}
