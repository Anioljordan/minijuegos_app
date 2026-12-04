import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart' hide Text;
import '../widgets/i18n_text.dart';
import '../core/game_memory.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'asamblea_roles_screen.dart';
import 'asamblea_board_screen.dart';
import '../widgets/asamblea_rules_dialog.dart';
import '../widgets/app_logo_button.dart';
import '../widgets/cubo_dialog.dart';
import '../widgets/cubo_game_widgets.dart';
import '../widgets/cubo_setup_widgets.dart';

enum AsambleaRole { izquierda, derecha, liderOculto }

class AsambleaPlayer {
  final String name;
  AsambleaRole? role;
  bool isAlive;

  AsambleaPlayer({required this.name, this.role, this.isAlive = true});
}

/// Jugadores de derecha según el total (sin contar al Dictador).
int asambleaRightCount(int total) {
  if (total <= 6) return 1;
  if (total <= 8) return 2;
  return 3;
}

/// Reparte los roles de una partida nueva. Los jugadores conservan su orden
/// (es el orden en que se pasan el móvil para ver la carta); lo que se
/// baraja son los roles, así el Dictador no sale siempre el primero.
List<AsambleaPlayer> repartirRolesAsamblea(List<String> nombres) {
  final total = nombres.length;
  final numDerecha = asambleaRightCount(total);
  final roles = <AsambleaRole>[
    AsambleaRole.liderOculto,
    for (int i = 0; i < numDerecha; i++) AsambleaRole.derecha,
    for (int i = numDerecha + 1; i < total; i++) AsambleaRole.izquierda,
  ]..shuffle(Random());

  return [
    for (int i = 0; i < total; i++)
      AsambleaPlayer(name: nombres[i])..role = roles[i],
  ];
}

class AsambleaSetupScreen extends StatefulWidget {
  const AsambleaSetupScreen({super.key});

  @override
  State<AsambleaSetupScreen> createState() => _AsambleaSetupScreenState();
}

class _AsambleaSetupScreenState extends State<AsambleaSetupScreen> {
  static const String savedGameKey = 'asamblea_partida_guardada';

  static const int minPlayers = 5;
  static const int maxPlayers = 10;

  final TextEditingController _controller = TextEditingController();
  final List<AsambleaPlayer> _players = [];

  int get playersCount => _players.length;

  bool _startupDialogShown = false;

  /// Paso visible de la configuración (solo interfaz).
  int _setupStep = 0;

  @override
  void initState() {
    super.initState();
    _initSetup();
  }

  Future<void> _initSetup() async {
    await _loadLastPlayers();

    if (!mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!_startupDialogShown) {
        _startupDialogShown = true;

        if (!mounted) return;

        await _showStartupDialogIfNeeded();
      }
    });
  }

  /// Al entrar, los últimos jugadores ya están puestos. Solo se pregunta
  /// algo si hay una partida a medias: continuarla o reiniciar.
  Future<void> _showStartupDialogIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(savedGameKey);
    if (saved == null || !mounted) return;

    // Si los jugadores han cambiado (p. ej. en otro juego), la partida
    // guardada ya no sirve: se reinicia sin preguntar.
    if (!_mismosJugadores(saved)) {
      await prefs.remove(savedGameKey);
      return;
    }

    final continuar = await showCuboDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => CuboDialogFrame(
        icon: Icons.account_balance_rounded,
        title: 'la asamblea',
        children: [
          const CuboDialogNote('Hay una partida a medias. ¿Qué quieres hacer?'),
          CuboDialogButton(
            label: 'CONTINUAR PARTIDA',
            onTap: () => Navigator.pop(dialogContext, true),
          ),
          CuboDialogButton(
            label: 'REINICIAR',
            primary: false,
            onTap: () => Navigator.pop(dialogContext, false),
          ),
        ],
      ),
    );

    if (continuar == true) {
      await _continueSavedGame();
    } else {
      await prefs.remove(savedGameKey);
    }
  }

  bool _mismosJugadores(String saved) {
    try {
      final data = jsonDecode(saved) as Map<String, dynamic>;
      final guardados = [
        for (final p in data['players'] as List) (p as Map)['name'].toString(),
      ];
      final actuales = [for (final p in _players) p.name];
      return guardados.length == actuales.length &&
          guardados.toSet().containsAll(actuales);
    } on Object {
      return false;
    }
  }

  /// Al cambiar los jugadores, la partida a medias deja de valer.
  Future<void> _descartarPartidaGuardada() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(savedGameKey);
  }

  Future<void> _continueSavedGame() async {
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const AsambleaBoardScreen(players: [])),
    );
  }

  Future<void> _loadLastPlayers() async {
    final names = await LastPlayers.load();
    if (!mounted) return;
    setState(() {
      _players
        ..clear()
        ..addAll(
          names.take(maxPlayers).map((name) => AsambleaPlayer(name: name)),
        );
    });
  }

  Future<void> _saveLastPlayers() =>
      LastPlayers.save(_players.map((p) => p.name).toList());

  String _nextAutomaticPlayerName() {
    int number = 1;

    while (_players.any(
      (player) => player.name.toLowerCase() == 'jugador $number',
    )) {
      number++;
    }

    return 'Jugador $number';
  }

  Future<void> _addPlayer() async {
    if (_players.length >= maxPlayers) {
      _snack('El máximo es de $maxPlayers jugadores');
      return;
    }

    final typedName = _controller.text.trim();

    final name = typedName.isEmpty ? _nextAutomaticPlayerName() : typedName;

    final duplicated = _players.any(
      (player) => player.name.toLowerCase() == name.toLowerCase(),
    );

    if (duplicated) {
      _snack('Ese jugador ya está añadido');
      return;
    }

    setState(() {
      _players.add(AsambleaPlayer(name: name));

      _controller.clear();
    });

    await _saveLastPlayers();
    await _descartarPartidaGuardada();
  }

  Future<void> _removePlayer(int index) async {
    setState(() {
      _players.removeAt(index);
    });

    await _saveLastPlayers();
    await _descartarPartidaGuardada();
  }

  bool _checkPlayersCount() {
    if (_players.length >= minPlayers && _players.length <= maxPlayers) {
      return true;
    }
    _snack(
      'La Asamblea necesita entre '
      '$minPlayers y $maxPlayers jugadores',
    );
    return false;
  }

  void _goToStep(int step) {
    if (step > _setupStep && !_checkPlayersCount()) return;
    FocusScope.of(context).unfocus();
    setState(() => _setupStep = step);
  }

  void _startGame() {
    if (!_checkPlayersCount()) return;

    final playersWithRoles = repartirRolesAsamblea([
      for (final p in _players) p.name,
    ]);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AsambleaRolesScreen(players: playersWithRoles),
      ),
    );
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

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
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

  /// «Atrás» vuelve al paso anterior de la configuración antes de salir.
  void _atras() {
    if (_setupStep > 0) setState(() => _setupStep--);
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
              onTap: () => Navigator.maybePop(context),
            ),
            circleButton(
              compact: compact,
              onTap: () => showAsambleaRulesDialog(context),
              child: Icon(
                Icons.question_mark_rounded,
                color: CuboColors.white,
                size: compact ? 23 : 27,
              ),
            ),
          ],
        ),

        SizedBox(height: compact ? 8 : 14),

        CuboGameTitle(
          'la asamblea',
          side: CuboTitleSide.chill,
          illustration: 'asamblea',
          compact: compact,
        ),
      ],
    );
  }

  Widget _buildSetupSteps() {
    final total = _players.length;
    final right = asambleaRightCount(total);
    return CuboSetupSteps(
      index: _setupStep,
      onStepChanged: _goToStep,
      onStart: _startGame,
      steps: [
        CuboSetupStep(
          title: 'JUGADORES',
          icon: Icons.groups_rounded,
          child: CuboPlayersEditor(
            players: [for (final p in _players) p.name],
            maxPlayers: maxPlayers,
            controller: _controller,
            onAdd: _addPlayer,
            onRemove: _removePlayer,
            emptyHint: 'Pulsa + sin escribir para añadir Jugador 1, Jugador 2…',
          ),
        ),
        CuboSetupStep(
          title: 'CONFIGURACIÓN',
          icon: Icons.how_to_vote_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CuboSetupInfoRow(
                title: 'Dictador',
                icon: Icons.visibility_off_rounded,
                value: '1',
              ),
              const SizedBox(height: 12),
              CuboSetupInfoRow(
                title: 'Derecha',
                icon: Icons.gavel_rounded,
                value: '$right',
              ),
              const SizedBox(height: 12),
              CuboSetupInfoRow(
                title: 'Izquierda',
                icon: Icons.shield_rounded,
                value: '${total - right - 1}',
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return CuboBackScope(
      canPop: _setupStep == 0,
      onBack: _atras,
      child: Scaffold(
      backgroundColor: CuboColors.blue,
      body: CuboGameBackground(
        accent: CuboColors.chill,
        halo: CuboHalo.topLeft,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final narrow = constraints.maxWidth < 380;
              final veryNarrow = constraints.maxWidth < 340;

              final compact = constraints.maxHeight < 740 || narrow;

              final horizontalPadding = veryNarrow
                  ? 8.0
                  : compact
                  ? 12.0
                  : 18.0;

              final verticalPadding = compact ? 10.0 : 18.0;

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

                    SizedBox(height: compact ? 9 : 14),

                    Expanded(child: _buildSetupSteps()),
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
