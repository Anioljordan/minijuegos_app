import 'package:flutter/material.dart' hide Text;

import 'cubo_game_widgets.dart';
import 'i18n_text.dart';

/// Colores de medalla para los tres primeros puestos.
const List<Color> _medallas = [
  CuboColors.fiesta,
  Color(0xFFD9E2F2),
  Color(0xFFE8A26A),
];

Color _colorPuesto(int puesto) =>
    puesto < _medallas.length ? _medallas[puesto] : CuboColors.whiteA(0.2);

/// Una fila del resultado de la ronda, casi sin texto: el puesto, el nombre,
/// una muestra partida en dos (a la izquierda el color que había que
/// recordar, a la derecha el que eligió) con el % de acierto en medio, y los
/// puntos que gana.
class ColorDuelRoundRow extends StatelessWidget {
  final int puesto;
  final String nombre;
  final Color objetivo;
  final Color elegido;
  final int precision;
  final int puntosRonda;
  final int puntosTotal;

  const ColorDuelRoundRow({
    super.key,
    required this.puesto,
    required this.nombre,
    required this.objetivo,
    required this.elegido,
    required this.precision,
    required this.puntosRonda,
    required this.puntosTotal,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
      decoration: BoxDecoration(
        color: CuboColors.whiteA(puesto == 0 ? 0.16 : 0.09),
        borderRadius: const BorderRadius.all(Radius.circular(24)),
        border: Border.all(
          color: puesto == 0 ? CuboColors.fiesta : CuboColors.whiteA(0.12),
          width: puesto == 0 ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          _Puesto(puesto: puesto),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nombre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: CuboColors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                _MuestraPartida(
                  objetivo: objetivo,
                  elegido: elegido,
                  precision: precision,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 56,
            child: _Puntos(ronda: puntosRonda, total: puntosTotal),
          ),
        ],
      ),
    );
  }
}

class _Puesto extends StatelessWidget {
  final int puesto;

  const _Puesto({required this.puesto});

  @override
  Widget build(BuildContext context) {
    final color = _colorPuesto(puesto);
    final medalla = puesto < _medallas.length;
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Text(
        '${puesto + 1}',
        style: TextStyle(
          color: medalla ? CuboColors.blueInk : CuboColors.white,
          fontSize: 16,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

/// Muestra de color en dos mitades: objetivo (con una diana) y elegido (con
/// una gota), y el % de acierto en una pastilla en la unión.
class _MuestraPartida extends StatelessWidget {
  final Color objetivo;
  final Color elegido;
  final int precision;

  const _MuestraPartida({
    required this.objetivo,
    required this.elegido,
    required this.precision,
  });

  static Color _tinta(Color fondo) => fondo.computeLuminance() > 0.45
      ? Colors.black.withValues(alpha: 0.45)
      : Colors.white.withValues(alpha: 0.75);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(16)),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    color: objetivo,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: 10),
                    child: Icon(
                      Icons.gps_fixed_rounded,
                      size: 18,
                      color: _tinta(objetivo),
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    color: elegido,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 10),
                    child: Icon(
                      Icons.colorize_rounded,
                      size: 18,
                      color: _tinta(elegido),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: CuboColors.white,
              borderRadius: const BorderRadius.all(Radius.circular(999)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              '$precision%',
              style: const TextStyle(
                color: CuboColors.blueInk,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Puntos extends StatelessWidget {
  final int ronda;
  final int total;

  const _Puntos({required this.ronda, required this.total});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          '+$ronda',
          style: const TextStyle(
            color: CuboColors.chill,
            fontSize: 26,
            height: 1,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.star_rounded, size: 15, color: CuboColors.whiteA(0.6)),
            const SizedBox(width: 2),
            Text(
              '$total',
              style: TextStyle(
                color: CuboColors.whiteA(0.7),
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Jugador del resultado final.
class ColorDuelStanding {
  final String nombre;
  final int puntos;

  const ColorDuelStanding(this.nombre, this.puntos);
}

/// Podio del resultado final: los tres primeros en escalones (el ganador en
/// medio y con corona) y el resto en filas debajo.
class ColorDuelPodium extends StatelessWidget {
  /// Ya ordenados de más a menos puntos.
  final List<ColorDuelStanding> ranking;

  const ColorDuelPodium({super.key, required this.ranking});

  @override
  Widget build(BuildContext context) {
    // Orden visual del podio: 2º, 1º, 3º.
    final orden = [1, 0, 2].where((i) => i < ranking.length).toList();
    const alturas = [118.0, 84.0, 60.0];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final i in orden)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _Escalon(
                    puesto: i,
                    jugador: ranking[i],
                    altura: alturas[i],
                  ),
                ),
              ),
          ],
        ),
        for (var i = 3; i < ranking.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Container(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
              decoration: BoxDecoration(
                color: CuboColors.whiteA(0.09),
                borderRadius: const BorderRadius.all(Radius.circular(999)),
              ),
              child: Row(
                children: [
                  _Puesto(puesto: i),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      ranking[i].nombre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CuboColors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.star_rounded,
                    size: 17,
                    color: CuboColors.whiteA(0.6),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    '${ranking[i].puntos}',
                    style: TextStyle(
                      color: CuboColors.whiteA(0.8),
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Escalon extends StatelessWidget {
  final int puesto;
  final ColorDuelStanding jugador;
  final double altura;

  const _Escalon({
    required this.puesto,
    required this.jugador,
    required this.altura,
  });

  @override
  Widget build(BuildContext context) {
    final color = _colorPuesto(puesto);
    final ganador = puesto == 0;
    final avatar = ganador ? 68.0 : 54.0;
    final inicial = jugador.nombre.isEmpty
        ? '?'
        : jugador.nombre.characters.first.toUpperCase();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (ganador)
          const Icon(
            Icons.emoji_events_rounded,
            color: CuboColors.fiesta,
            size: 34,
          ),
        Container(
          width: avatar,
          height: avatar,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: CuboColors.white, width: 3),
          ),
          child: Text(
            inicial,
            style: TextStyle(
              color: CuboColors.blueInk,
              fontSize: avatar * 0.42,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          jugador.nombre,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: CuboColors.white,
            fontSize: ganador ? 17 : 14,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: altura,
          width: double.infinity,
          padding: const EdgeInsets.only(top: 10),
          alignment: Alignment.topCenter,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [color, color.withValues(alpha: 0.55)],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${jugador.puntos}',
                style: TextStyle(
                  color: CuboColors.blueInk,
                  fontSize: ganador ? 28 : 22,
                  height: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Icon(
                Icons.star_rounded,
                size: 16,
                color: CuboColors.blueInk.withValues(alpha: 0.6),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
