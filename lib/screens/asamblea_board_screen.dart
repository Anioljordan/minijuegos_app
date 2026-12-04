import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart' hide Text;
import '../widgets/i18n_text.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'asamblea_setup_screen.dart';
import 'asamblea_roles_screen.dart';
import '../widgets/asamblea_law_board.dart';
import '../widgets/asamblea_role_portrait.dart';
import '../widgets/asamblea_law_cards.dart';
import '../widgets/asamblea_rules_dialog.dart';
import '../widgets/asamblea_winner_panel.dart';
import '../widgets/app_logo_button.dart';
import '../widgets/cubo_dialog.dart';
import '../widgets/cubo_game_widgets.dart';

enum LeyType { izquierda, derecha }

enum PoderDerecha {
  none,
  investigarJugador,
  verTresLeyes,
  eliminarJugador,
  elegirSiguientePresidente,
}

class AsambleaBoardScreen extends StatefulWidget {
  final List<AsambleaPlayer> players;

  const AsambleaBoardScreen({super.key, required this.players});

  @override
  State<AsambleaBoardScreen> createState() => _AsambleaBoardScreenState();
}

class _AsambleaBoardScreenState extends State<AsambleaBoardScreen> {
  static const String saveKey = 'asamblea_partida_guardada';

  late List<AsambleaPlayer> players;

  List<LeyType> mazo = [];
  List<LeyType> descarte = [];

  int leyesIzquierda = 0;
  int leyesDerecha = 0;

  int presidenteIndex = 0;
  int? portavozIndex;
  int? siguientePresidenteForzado;

  bool partidaTerminada = false;

  /// Siguiente casilla libre de cada tablero (destino de la carta aprobada).
  final GlobalKey _slotIzquierdaKey = GlobalKey();
  final GlobalKey _slotDerechaKey = GlobalKey();

  /// La carta aprobada aparece en grande y vuela a su casilla del tablero.
  Future<void> _animarLeyAlTablero(LeyType ley) async {
    final key = ley == LeyType.izquierda ? _slotIzquierdaKey : _slotDerechaKey;
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    final target = box == null || !box.hasSize
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    await playAsambleaLawFlight(context, ley: ley, target: target);
  }

  Future<void> _mostrarDialogoSalirTablero() async {
    await showCuboDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
          decoration: CuboDecorations.dialog(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const CuboDialogHeader(
                title: 'salir',
                icon: Icons.account_balance_rounded,
              ),
              const SizedBox(height: 18),
              Text(
                'La partida está guardada automáticamente. ¿Qué quieres hacer?',
                style: TextStyle(
                  color: CuboColors.white.withValues(alpha: 0.76),
                  fontSize: 14,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: mainButtonStyle(),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    'CONTINUAR JUGANDO',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                style: secondaryButtonStyle(),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    'SALIR AL MENÚ',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () async {
                  await _borrarPartidaGuardada();
                  if (!mounted) return;
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                style: secondaryButtonStyle(),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    'REINICIAR PARTIDA',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _initGame();
  }

  Future<void> _initGame() async {
    final cargado = await _cargarPartida();
    if (!cargado) {
      players = widget.players.map((p) {
        return AsambleaPlayer(name: p.name, role: p.role, isAlive: p.isAlive);
      }).toList();

      _crearMazo();
      presidenteIndex = _primerJugadorVivo();
      await _guardarPartida();
      if (mounted) setState(() {});
    }
  }

  int _primerJugadorVivo() {
    for (int i = 0; i < players.length; i++) {
      if (players[i].isAlive) return i;
    }
    return 0;
  }

  void _crearMazo() {
    mazo = [
      ...List.generate(6, (_) => LeyType.izquierda),
      ...List.generate(11, (_) => LeyType.derecha),
    ]..shuffle(Random());
  }

  void _rellenarMazoSiHaceFalta() {
    if (mazo.length < 3) {
      mazo.addAll(descarte);
      descarte.clear();
      mazo.shuffle(Random());
    }
  }

  List<LeyType> _robarTresCartas() {
    _rellenarMazoSiHaceFalta();
    return [mazo.removeAt(0), mazo.removeAt(0), mazo.removeAt(0)];
  }

  Future<void> _sacarLeyAleatoria() async {
    if (partidaTerminada) return;

    final confirmado = await showCuboDialog<bool>(
      context: context,
      builder: (dialogContext) => CuboDialogFrame(
        icon: Icons.casino_rounded,
        title: 'sacar ley',
        children: [
          const CuboDialogNote(
            '¿Seguro que quieres sacar una ley aleatoria? Una vez confirmada se añadirá directamente al tablero.',
          ),
          CuboDialogButton(
            label: 'CONFIRMAR',
            color: CuboColors.alert,
            onTap: () => Navigator.pop(dialogContext, true),
          ),
          CuboDialogButton(
            label: 'CANCELAR',
            primary: false,
            onTap: () => Navigator.pop(dialogContext, false),
          ),
        ],
      ),
    );

    if (confirmado != true || !mounted) return;

    _rellenarMazoSiHaceFalta();
    if (mazo.isEmpty) return;

    final ley = mazo.removeAt(0);

    await _animarLeyAlTablero(ley);
    if (!mounted) return;

    setState(() {
      if (ley == LeyType.izquierda) {
        leyesIzquierda++;
      } else {
        leyesDerecha++;
      }
    });

    await _guardarPartida();
    if (!mounted) return;

    await _comprobarVictoriaPorLeyes();
    if (partidaTerminada) return;

    if (ley == LeyType.derecha) {
      await _resolverPoderDerecha();
      if (partidaTerminada) return;
    }

    await _guardarPartida();
  }

  PoderDerecha _getPoderDerechaActual() =>
      _getPoderDerechaPorCasilla(leyesDerecha);

  String _textoPoder(PoderDerecha poder) {
    switch (poder) {
      case PoderDerecha.none:
        return 'Sin poder';
      case PoderDerecha.investigarJugador:
        return 'Investigar jugador';
      case PoderDerecha.verTresLeyes:
        return 'Ver 3 leyes';
      case PoderDerecha.eliminarJugador:
        return 'Eliminar jugador';
      case PoderDerecha.elegirSiguientePresidente:
        return 'Elegir presidente';
    }
  }

  /// Poder de cada casilla de la Derecha según el número de jugadores.
  /// Con 7 o más, la casilla 3 deja elegir al siguiente presidente.
  PoderDerecha _getPoderDerechaPorCasilla(int casillaDerecha) {
    final total = players.length;
    final investigar = total >= 9 ? const {1, 2} : const {2};

    if (casillaDerecha == 4 || casillaDerecha == 5) {
      return PoderDerecha.eliminarJugador;
    }
    if (total <= 6) {
      return casillaDerecha == 3
          ? PoderDerecha.verTresLeyes
          : PoderDerecha.none;
    }
    if (casillaDerecha == 3) return PoderDerecha.elegirSiguientePresidente;
    if (investigar.contains(casillaDerecha)) {
      return PoderDerecha.investigarJugador;
    }
    return PoderDerecha.none;
  }

  IconData _iconoPoder(PoderDerecha poder) {
    switch (poder) {
      case PoderDerecha.none:
        return Icons.remove_rounded;
      case PoderDerecha.investigarJugador:
        return Icons.search_rounded;
      case PoderDerecha.verTresLeyes:
        return Icons.visibility_outlined;
      case PoderDerecha.eliminarJugador:
        return Icons.close_rounded;
      case PoderDerecha.elegirSiguientePresidente:
        return Icons.how_to_vote_outlined;
    }
  }

  Future<void> _jugarTurno() async {
    if (partidaTerminada) return;

    final cartas = _robarTresCartas();
    final cartasTrasPresidente = await _modalPresidente(cartas);

    if (cartasTrasPresidente == null || cartasTrasPresidente.length != 2) {
      return;
    }

    final leyFinal = await _modalPortavoz(cartasTrasPresidente);
    if (leyFinal == null || !mounted) return;

    await _animarLeyAlTablero(leyFinal);
    if (!mounted) return;

    setState(() {
      if (leyFinal == LeyType.izquierda) {
        leyesIzquierda++;
      } else {
        leyesDerecha++;
      }
    });

    await _guardarPartida();
    await _comprobarVictoriaPorLeyes();
    if (partidaTerminada) return;

    if (leyFinal == LeyType.derecha) {
      await _resolverPoderDerecha();
      if (partidaTerminada) return;
    }

    _pasarSiguienteTurno();
    await _guardarPartida();
  }

  /// Opciones (índice, nombre) de los jugadores vivos.
  List<(int, String)> _opcionesJugadores({bool sinPresidente = true}) => [
    for (var i = 0; i < players.length; i++)
      if (players[i].isAlive && !(sinPresidente && i == presidenteIndex))
        (i, players[i].name),
  ];

  Future<List<LeyType>?> _modalPresidente(List<LeyType> cartas) async {
    bool cartasVisibles = true;

    // Guardamos índices y no tipos de ley,
    // porque pueden salir varias cartas iguales.
    final Set<int> cartasSeleccionadas = <int>{};

    return showCuboDialog<List<LeyType>>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setModalState) {
          final listas = cartasSeleccionadas.length == 2;
          return CuboDialogFrame(
            icon: Icons.account_balance_rounded,
            title: 'presidente',
            trailing: CuboDialogEyeToggle(
              visible: cartasVisibles,
              onTap: () =>
                  setModalState(() => cartasVisibles = !cartasVisibles),
            ),
            children: [
              CuboDialogNote(
                cartasVisibles
                    ? listas
                          ? '2 de 2 seleccionadas · pulsa CONFIRMAR'
                          : 'Selecciona las 2 cartas que pasarán a la siguiente elección'
                    : 'Cartas ocultas para pasar el móvil',
              ),
              AsambleaLawHand(
                cards: cartas,
                hidden: !cartasVisibles,
                selected: cartasSeleccionadas,
                onTap: cartasVisibles
                    ? (index) => setModalState(() {
                        if (!cartasSeleccionadas.remove(index) &&
                            cartasSeleccionadas.length < 2) {
                          cartasSeleccionadas.add(index);
                        }
                      })
                    : null,
              ),
              CuboDialogButton(
                label: 'CONFIRMAR CARTAS',
                onTap: cartasVisibles && listas
                    ? () {
                        // La carta no seleccionada se descarta y las otras
                        // dos pasan al portavoz.
                        for (var i = 0; i < cartas.length; i++) {
                          if (!cartasSeleccionadas.contains(i)) {
                            descarte.add(cartas[i]);
                          }
                        }
                        final elegidas = cartasSeleccionadas.toList()..sort();
                        Navigator.pop(dialogContext, [
                          for (final i in elegidas) cartas[i],
                        ]);
                      }
                    : null,
              ),
            ],
          );
        },
      ),
    );
  }

  Future<LeyType?> _modalPortavoz(List<LeyType> cartas) async {
    bool cartasVisibles = true;

    return showCuboDialog<LeyType>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setModalState) => CuboDialogFrame(
          icon: Icons.record_voice_over_rounded,
          title: 'portavoz',
          trailing: CuboDialogEyeToggle(
            visible: cartasVisibles,
            onTap: () => setModalState(() => cartasVisibles = !cartasVisibles),
          ),
          children: [
            CuboDialogNote(
              cartasVisibles
                  ? 'Pulsa una carta para aprobarla'
                  : 'Cartas ocultas para pasar el móvil',
            ),
            AsambleaLawHand(
              cards: cartas,
              hidden: !cartasVisibles,
              onTap: cartasVisibles
                  ? (index) {
                      // La otra carta se descarta.
                      descarte.add(cartas[1 - index]);
                      Navigator.pop(dialogContext, cartas[index]);
                    }
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _comprobarVictoriaPorLeyes() async {
    if (leyesIzquierda >= 5) {
      partidaTerminada = true;
      await _guardarPartida();
      await _mostrarGanador(
        '¡Gana la Izquierda!',
        'Se han aprobado 5 leyes de izquierda.',
      );
      return;
    }

    if (leyesDerecha >= 6) {
      partidaTerminada = true;
      await _guardarPartida();
      await _mostrarGanador(
        '¡Gana la Derecha!',
        'Se han aprobado 6 leyes de derecha.',
      );
    }
  }

  Future<void> _resolverPoderDerecha() async {
    final poder = _getPoderDerechaActual();

    switch (poder) {
      case PoderDerecha.none:
        return;
      case PoderDerecha.investigarJugador:
        await _investigarJugador();
        return;
      case PoderDerecha.verTresLeyes:
        await _verTresCartasDelMazo();
        return;
      case PoderDerecha.eliminarJugador:
        await _eliminarJugador();
        return;
      case PoderDerecha.elegirSiguientePresidente:
        await _elegirSiguientePresidente();
        return;
    }
  }

  Future<void> _investigarJugador() async {
    final elegido = await showCuboPlayerPicker(
      context,
      title: 'investigar',
      icon: Icons.search_rounded,
      note: 'Investigar jugador',
      options: _opcionesJugadores(),
    );

    if (elegido == null || !mounted) return;

    await showCuboDialog(
      context: context,
      builder: (dialogContext) => CuboDialogFrame(
        icon: Icons.search_rounded,
        title: 'resultado',
        children: [
          AsambleaRoleVerdict(
            name: players[elegido].name,
            role: players[elegido].role,
          ),
          CuboDialogButton(
            label: 'CERRAR',
            onTap: () => Navigator.pop(dialogContext),
          ),
        ],
      ),
    );
  }

  Future<void> _verTresCartasDelMazo() async {
    _rellenarMazoSiHaceFalta();
    final preview = mazo.take(3).toList();

    bool cartasVisibles = false;

    await showCuboDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setModalState) => CuboDialogFrame(
          icon: Icons.visibility_rounded,
          title: 'próximas leyes',
          trailing: CuboDialogEyeToggle(
            visible: cartasVisibles,
            onTap: () => setModalState(() => cartasVisibles = !cartasVisibles),
          ),
          children: [
            CuboDialogNote(
              cartasVisibles
                  ? 'Memoriza las leyes y vuelve a ocultarlas si vas a pasar el móvil'
                  : 'Cartas ocultas para pasar el móvil',
            ),
            AsambleaLawHand(cards: preview, hidden: !cartasVisibles),
            CuboDialogButton(
              label: 'CERRAR',
              onTap: () => Navigator.pop(dialogContext),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _eliminarJugador() async {
    final elegido = await showCuboPlayerPicker(
      context,
      title: 'eliminar',
      icon: Icons.close_rounded,
      note: 'Eliminar jugador',
      options: _opcionesJugadores(),
    );

    if (elegido == null) return;

    setState(() {
      players[elegido].isAlive = false;
    });

    await _guardarPartida();
    await _mostrarEliminado(players[elegido]);

    if (players[elegido].role == AsambleaRole.liderOculto) {
      partidaTerminada = true;
      await _guardarPartida();
      await _mostrarGanador(
        '¡Gana la Izquierda!',
        'El Dictador ha sido eliminado.',
      );
    }
  }

  /// Al eliminar a alguien se revela lo que era.
  Future<void> _mostrarEliminado(AsambleaPlayer jugador) async {
    if (!mounted) return;
    await showCuboDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => CuboDialogFrame(
        icon: Icons.close_rounded,
        title: 'eliminado',
        children: [
          AsambleaRoleVerdict(
            name: jugador.name,
            role: jugador.role,
            past: true,
          ),
          CuboDialogButton(
            label: 'CONTINUAR',
            onTap: () => Navigator.pop(dialogContext),
          ),
        ],
      ),
    );
  }

  Future<void> _elegirSiguientePresidente() async {
    final elegido = await showCuboPlayerPicker(
      context,
      title: 'presidente',
      icon: Icons.account_balance_rounded,
      note: 'Elegir jugador',
      options: _opcionesJugadores(sinPresidente: false),
    );

    if (elegido == null) return;

    siguientePresidenteForzado = elegido;
    await _guardarPartida();
    _snack('${players[elegido].name} ha sido seleccionado.');
  }

  void _pasarSiguienteTurno() {
    setState(() {
      portavozIndex = null;

      if (siguientePresidenteForzado != null) {
        presidenteIndex = siguientePresidenteForzado!;
        siguientePresidenteForzado = null;
      } else {
        presidenteIndex = _siguienteJugadorVivo(presidenteIndex);
      }
    });
  }

  int _siguienteJugadorVivo(int actual) {
    int next = actual;
    do {
      next = (next + 1) % players.length;
    } while (!players[next].isAlive);
    return next;
  }

  Future<void> _mostrarNormas() async {
    await showAsambleaRulesDialog(context);
  }

  /// Nueva partida con los mismos jugadores: se reparten roles nuevos y se
  /// va directamente al reparto, sin pasar por la configuración.
  Future<void> _reiniciarMismosJugadores() async {
    final nuevosJugadores = repartirRolesAsamblea([
      for (final player in players) player.name,
    ]);
    await _borrarPartidaGuardada();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => AsambleaRolesScreen(players: nuevosJugadores),
      ),
    );
  }

  /// Vuelve a la configuración (con los últimos jugadores ya puestos) para
  /// cambiar quién juega.
  Future<void> _reiniciarConOtrosJugadores() async {
    await _borrarPartidaGuardada();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AsambleaSetupScreen()),
      (route) => route.isFirst,
    );
  }

  Future<void> _mostrarGanador(String titulo, String mensaje) async {
    final ganaIzquierda = titulo.toLowerCase().contains('izquierda');

    await showCuboDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => CuboDialogFrame(
        icon: Icons.emoji_events_rounded,
        title: 'fin de la partida',
        children: [
          AsambleaWinnerPanel(
            ganaIzquierda: ganaIzquierda,
            motivo: mensaje,
            leyesIzquierda: leyesIzquierda,
            leyesDerecha: leyesDerecha,
            players: players,
          ),
          CuboDialogButton(
            label: 'REINICIAR PARTIDA',
            onTap: () {
              Navigator.of(dialogContext).pop();
              _reiniciarMismosJugadores();
            },
          ),
          CuboDialogButton(
            label: 'REINICIAR CON OTROS JUGADORES',
            primary: false,
            onTap: () {
              Navigator.of(dialogContext).pop();
              _reiniciarConOtrosJugadores();
            },
          ),
          CuboDialogButton(
            label: 'MENÚ PRINCIPAL',
            primary: false,
            onTap: () async {
              await _borrarPartidaGuardada();
              if (!mounted || !dialogContext.mounted) return;
              Navigator.of(dialogContext).pop();
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _reiniciarPartida() async {
    final opcion = await showCuboDialog<int>(
      context: context,
      builder: (dialogContext) => CuboDialogFrame(
        icon: Icons.restart_alt_rounded,
        title: 'reiniciar',
        children: [
          const CuboDialogNote('Se perderá el progreso actual.'),
          CuboDialogButton(
            label: 'REINICIAR PARTIDA',
            onTap: () => Navigator.pop(dialogContext, 1),
          ),
          CuboDialogButton(
            label: 'REINICIAR CON OTROS JUGADORES',
            primary: false,
            onTap: () => Navigator.pop(dialogContext, 2),
          ),
          CuboDialogButton(
            label: 'CANCELAR',
            primary: false,
            onTap: () => Navigator.pop(dialogContext),
          ),
        ],
      ),
    );

    if (opcion == 1) await _reiniciarMismosJugadores();
    if (opcion == 2) await _reiniciarConOtrosJugadores();
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          behavior: SnackBarBehavior.floating,
          backgroundColor: CuboColors.blue,
        ),
      );
  }

  Map<String, dynamic> _toJson() {
    return {
      'leyesIzquierda': leyesIzquierda,
      'leyesDerecha': leyesDerecha,
      'presidenteIndex': presidenteIndex,
      'portavozIndex': portavozIndex,
      'siguientePresidenteForzado': siguientePresidenteForzado,
      'partidaTerminada': partidaTerminada,
      'mazo': mazo.map((e) => e.name).toList(),
      'descarte': descarte.map((e) => e.name).toList(),
      'players': players.map((p) {
        return {'name': p.name, 'role': p.role?.name, 'isAlive': p.isAlive};
      }).toList(),
    };
  }

  Future<void> _guardarPartida() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(saveKey, jsonEncode(_toJson()));
  }

  Future<bool> _cargarPartida() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(saveKey);
    if (raw == null) return false;

    final data = jsonDecode(raw);

    setState(() {
      leyesIzquierda = data['leyesIzquierda'] ?? 0;
      leyesDerecha = data['leyesDerecha'] ?? 0;
      presidenteIndex = data['presidenteIndex'] ?? 0;
      portavozIndex = data['portavozIndex'];
      siguientePresidenteForzado = data['siguientePresidenteForzado'];
      partidaTerminada = data['partidaTerminada'] ?? false;

      mazo = (data['mazo'] as List)
          .map((e) => LeyType.values.firstWhere((v) => v.name == e))
          .toList();

      descarte = (data['descarte'] as List)
          .map((e) => LeyType.values.firstWhere((v) => v.name == e))
          .toList();

      players = (data['players'] as List).map((p) {
        return AsambleaPlayer(
          name: p['name'],
          role: p['role'] == null
              ? null
              : AsambleaRole.values.firstWhere((r) => r.name == p['role']),
          isAlive: p['isAlive'] ?? true,
        );
      }).toList();
    });

    return true;
  }

  Future<void> _borrarPartidaGuardada() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(saveKey);
  }

  ButtonStyle mainButtonStyle() {
    return CuboButtons.primary(padding: null);
  }

  ButtonStyle secondaryButtonStyle() {
    return CuboButtons.secondary(padding: null);
  }

  Widget circleButton({
    required Widget child,
    required VoidCallback onTap,
    required bool compact,
  }) {
    final size = compact ? 44.0 : 50.0;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: CuboColors.whiteA(0.08),
          border: Border.all(color: CuboColors.whiteA(0.85), width: 2.2),
        ),
        child: Center(child: child),
      ),
    );
  }

  Widget buildTopBar({required bool compact}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            AppLogoButton(
              compact: compact,
              onTap: () => Navigator.pop(context),
            ),

            Row(
              children: [
                circleButton(
                  compact: compact,
                  onTap: _reiniciarPartida,
                  child: Icon(
                    Icons.restart_alt_rounded,
                    color: CuboColors.white,
                    size: compact ? 23 : 27,
                  ),
                ),

                SizedBox(width: compact ? 9 : 12),

                circleButton(
                  compact: compact,
                  onTap: _mostrarNormas,
                  child: Icon(
                    Icons.question_mark_rounded,
                    color: CuboColors.white,
                    size: compact ? 23 : 27,
                  ),
                ),
              ],
            ),
          ],
        ),

        SizedBox(height: compact ? 12 : 20),

        CuboGameTitle(
          'tablero asamblea',
          side: CuboTitleSide.chill,
          illustration: null,
          compact: compact,
        ),
      ],
    );
  }

  Widget buildPanel({required Widget child, EdgeInsets? padding}) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(14),
      decoration: CuboDecorations.glass(),
      child: child,
    );
  }

  Widget sectionTitle(String text) {
    return Text(
      tr(text).toLowerCase(),
      style: const TextStyle(
        color: CuboColors.white,
        fontSize: 28,
        height: 0.95,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.7,
      ),
    );
  }

  /// Los dos tableros (izquierda en azul, derecha en rojo) a todo el alto.
  Widget _buildTableros({required bool compact}) {
    final poderes = <int, IconData>{
      for (var c = 1; c <= 6; c++)
        if (_getPoderDerechaPorCasilla(c) != PoderDerecha.none)
          c: _iconoPoder(_getPoderDerechaPorCasilla(c)),
    };
    final leyenda = <(IconData, String)>[
      for (final poder in {
        for (var c = 1; c <= 6; c++) _getPoderDerechaPorCasilla(c),
      })
        if (poder != PoderDerecha.none)
          (_iconoPoder(poder), _textoPoder(poder)),
    ];
    final gap = compact ? 10.0 : 14.0;
    return Column(
      children: [
        Expanded(
          child: AsambleaLawBoard(
            title: 'Izquierda',
            emblem: Icons.shield_rounded,
            total: 5,
            active: leyesIzquierda,
            palette: AsambleaBoardPalette.izquierda,
            nextSlotKey: _slotIzquierdaKey,
            lawCard: const AsambleaLawCardFace(ley: LeyType.izquierda),
            compact: compact,
          ),
        ),
        SizedBox(height: gap),
        Expanded(
          child: AsambleaLawBoard(
            title: 'Derecha',
            emblem: Icons.gavel_rounded,
            total: 6,
            active: leyesDerecha,
            palette: AsambleaBoardPalette.derecha,
            nextSlotKey: _slotDerechaKey,
            lawCard: const AsambleaLawCardFace(ley: LeyType.derecha),
            powers: poderes,
            legend: leyenda,
            compact: compact,
          ),
        ),
      ],
    );
  }

  /// Jugadores como fichas; los eliminados, tachados y apagados.
  Widget _buildJugadoresList() {
    return buildPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('Jugadores').toUpperCase(),
            style: const TextStyle(
              color: CuboColors.white,
              fontSize: 15,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < players.length; i++)
                _buildPlayerChip(i + 1, players[i].name, players[i].isAlive),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerChip(int number, String name, bool alive) {
    return Opacity(
      opacity: alive ? 1 : 0.45,
      child: Container(
        padding: const EdgeInsets.fromLTRB(5, 5, 14, 5),
        decoration: BoxDecoration(
          color: CuboColors.whiteA(0.12),
          borderRadius: const BorderRadius.all(Radius.circular(999)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: alive ? CuboColors.white : CuboColors.alert,
                shape: BoxShape.circle,
              ),
              child: alive
                  ? Text(
                      '$number',
                      style: const TextStyle(
                        color: CuboColors.blueInk,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    )
                  : const Icon(
                      Icons.close_rounded,
                      color: CuboColors.white,
                      size: 18,
                    ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: CuboColors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  decoration: alive ? null : TextDecoration.lineThrough,
                  decorationColor: CuboColors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBoardActionButton({
    required IconData icon,
    required String label,
    required Color backgroundColor,
    required Color foregroundColor,
    required VoidCallback? onTap,
    required bool compact,
  }) {
    final enabled = onTap != null;

    return Expanded(
      child: SizedBox(
        height: compact ? 54 : 62,
        child: Material(
          color: enabled
              ? backgroundColor
              : backgroundColor.withValues(alpha: 0.30),
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 9 : 12,
                vertical: compact ? 7 : 9,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: CuboColors.white.withValues(
                    alpha: enabled ? 0.30 : 0.12,
                  ),
                  width: 2,
                ),
                boxShadow: enabled
                    ? [
                        BoxShadow(
                          color: backgroundColor.withValues(alpha: 0.22),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    color: foregroundColor.withValues(
                      alpha: enabled ? 1 : 0.40,
                    ),
                    size: compact ? 22 : 25,
                  ),
                  SizedBox(width: compact ? 7 : 9),
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: foregroundColor.withValues(
                          alpha: enabled ? 1 : 0.40,
                        ),
                        fontSize: compact ? 13 : 14.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!mounted || (players.isEmpty && mazo.isEmpty && descarte.isEmpty)) {
      return const Scaffold(
        backgroundColor: CuboColors.blue,
        body: CuboGameBackground(
          accent: CuboColors.chill,
          halo: CuboHalo.topLeft,
          child: Center(
            child: CircularProgressIndicator(color: CuboColors.white),
          ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        await _mostrarDialogoSalirTablero();
      },
      child: Scaffold(
        backgroundColor: CuboColors.blue,
        body: CuboGameBackground(
          accent: CuboColors.chill,
          halo: CuboHalo.topLeft,
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxHeight < 740;
                final horizontalPadding = compact ? 13.0 : 18.0;
                final verticalPadding = compact ? 11.0 : 18.0;

                return Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    verticalPadding,
                    horizontalPadding,
                    compact ? 11 : 16,
                  ),
                  child: Column(
                    children: [
                      buildTopBar(compact: compact),
                      SizedBox(height: compact ? 9 : 13),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, box) => SingleChildScrollView(
                            child: Column(
                              children: [
                                // Los tableros llenan la pantalla; los
                                // jugadores quedan debajo, deslizando.
                                SizedBox(
                                  height: box.maxHeight,
                                  child: _buildTableros(compact: compact),
                                ),
                                SizedBox(height: compact ? 9 : 12),
                                _buildJugadoresList(),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: compact ? 6 : 9),
                      Row(
                        children: [
                          _buildBoardActionButton(
                            icon: Icons.casino_rounded,
                            label: 'LEY ALEATORIA',
                            backgroundColor: CuboColors.whiteA(0.14),
                            foregroundColor: CuboColors.white,
                            onTap: partidaTerminada ? null : _sacarLeyAleatoria,
                            compact: compact,
                          ),
                          const SizedBox(width: 10),
                          _buildBoardActionButton(
                            icon: Icons.play_arrow_rounded,
                            label: 'JUGAR TURNO',
                            backgroundColor: CuboColors.fiesta,
                            foregroundColor: CuboColors.blueInk,
                            onTap: partidaTerminada ? null : _jugarTurno,
                            compact: compact,
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
