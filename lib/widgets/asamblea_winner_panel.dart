import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../screens/asamblea_board_screen.dart' show LeyType;
import '../screens/asamblea_setup_screen.dart';
import 'asamblea_law_cards.dart';
import 'asamblea_role_portrait.dart';
import 'cubo_dialog.dart';
import 'cubo_widgets.dart';
import 'i18n_text.dart';

/// Contenido del popup de fin de partida de La Asamblea: el bando que gana,
/// por qué, el marcador de leyes y quién era quién.
class AsambleaWinnerPanel extends StatelessWidget {
  final bool ganaIzquierda;
  final String motivo;
  final int leyesIzquierda;
  final int leyesDerecha;
  final List<AsambleaPlayer> players;

  static const int leyesParaGanarIzquierda = 5;
  static const int leyesParaGanarDerecha = 6;

  const AsambleaWinnerPanel({
    super.key,
    required this.ganaIzquierda,
    required this.motivo,
    required this.leyesIzquierda,
    required this.leyesDerecha,
    required this.players,
  });

  @override
  Widget build(BuildContext context) {
    final bando = AsambleaRoleStyle.of(
      ganaIzquierda ? AsambleaRole.izquierda : AsambleaRole.derecha,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: AsambleaRolePortrait(
            role: ganaIzquierda ? AsambleaRole.izquierda : AsambleaRole.derecha,
            size: 150,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'gana la',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: CuboColors.whiteA(0.7),
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: AsambleaSidePill(
            label: bando.title,
            color: bando.color,
            fontSize: 26,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          motivo,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: CuboColors.whiteA(0.82),
            fontSize: 15,
            height: 1.3,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _Marcador(
                ley: LeyType.izquierda,
                leyes: leyesIzquierda,
                meta: leyesParaGanarIzquierda,
                gana: ganaIzquierda,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Marcador(
                ley: LeyType.derecha,
                leyes: leyesDerecha,
                meta: leyesParaGanarDerecha,
                gana: !ganaIzquierda,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const CuboDialogLabel('QUIÉN ERA QUIÉN'),
        _QuienEraQuien(players: players),
        const SizedBox(height: 10),
      ],
    );
  }
}

class _Marcador extends StatelessWidget {
  final LeyType ley;
  final int leyes;
  final int meta;
  final bool gana;

  const _Marcador({
    required this.ley,
    required this.leyes,
    required this.meta,
    required this.gana,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
      decoration: BoxDecoration(
        color: CuboColors.whiteA(gana ? 0.18 : 0.08),
        borderRadius: const BorderRadius.all(Radius.circular(20)),
        border: Border.all(
          color: gana ? CuboColors.white : CuboColors.whiteA(0.15),
          width: gana ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: AspectRatio(
              aspectRatio: 1 / kAsambleaCardRatio,
              child: AsambleaLawCardFace(ley: ley),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: m.Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '$leyes',
                      style: const TextStyle(
                        color: CuboColors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    TextSpan(
                      text: ' / $meta',
                      style: TextStyle(
                        color: CuboColors.whiteA(0.55),
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Todos los jugadores con su rol, de dos en dos. Los eliminados, apagados.
class _QuienEraQuien extends StatelessWidget {
  final List<AsambleaPlayer> players;

  const _QuienEraQuien({required this.players});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var row = 0; row < players.length; row += 2)
          Padding(
            padding: EdgeInsets.only(top: row == 0 ? 0 : 8),
            child: Row(
              children: [
                Expanded(child: _FichaRol(player: players[row])),
                const SizedBox(width: 8),
                Expanded(
                  child: row + 1 < players.length
                      ? _FichaRol(player: players[row + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _FichaRol extends StatelessWidget {
  final AsambleaPlayer player;

  const _FichaRol({required this.player});

  @override
  Widget build(BuildContext context) {
    final style = AsambleaRoleStyle.of(player.role);
    final vivo = player.isAlive;
    return Opacity(
      opacity: vivo ? 1 : 0.5,
      child: Container(
        padding: const EdgeInsets.fromLTRB(5, 5, 10, 5),
        decoration: BoxDecoration(
          color: CuboColors.whiteA(0.1),
          borderRadius: const BorderRadius.all(Radius.circular(999)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 15,
              backgroundColor: style.color,
              child: vivo
                  ? Text(
                      player.name.isEmpty
                          ? '?'
                          : player.name.characters.first.toUpperCase(),
                      style: const TextStyle(
                        color: CuboColors.blueInk,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    )
                  : const Icon(
                      Icons.close_rounded,
                      color: CuboColors.blueInk,
                      size: 18,
                    ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    player.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: CuboColors.white,
                      fontSize: 14,
                      height: 1.1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    style.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: style.color,
                      fontSize: 12,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
