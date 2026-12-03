import 'dart:math';
import 'package:flutter/material.dart' hide Text;
import '../core/game_memory.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/i18n_text.dart';
import '../widgets/cubo_dialog.dart';
import '../data/animales_profesionales_data.dart';
import '../widgets/cubo_game_widgets.dart';
import '../core/app_settings.dart';
import '../core/animal_profession_i18n.dart';

class AnimalesProfesionalesScreen extends StatefulWidget {
  const AnimalesProfesionalesScreen({super.key});

  @override
  State<AnimalesProfesionalesScreen> createState() =>
      _AnimalesProfesionalesScreenState();
}

class _AnimalesProfesionalesScreenState
    extends State<AnimalesProfesionalesScreen> {
  final Random _random = Random();

  AnimalProfesionalItem? _itemActual;
  bool _oculto = false;

  static const _todos = RangeValues(
    AnimalesProfesionalesData.nivelMinimo * 1.0,
    AnimalesProfesionalesData.nivelMaximo * 1.0,
  );
  static const _prefAnimales = 'animales_prof_rango_animales';
  static const _prefProfesiones = 'animales_prof_rango_profesiones';

  /// Dificultad de cada mitad de la carta, por separado.
  RangeValues _rangoAnimales = _todos;
  RangeValues _rangoProfesiones = _todos;

  /// Animales y profesiones que ya han salido en partidas recientes.
  NoRepeatBag? _bolsaAnimales;
  NoRepeatBag? _bolsaProfesiones;

  @override
  void initState() {
    super.initState();
    _cargarRangos();
    _cargarBolsas();
  }

  Future<void> _cargarBolsas() async {
    final animales = await NoRepeatBag.load('animales_prof_animales');
    final profesiones = await NoRepeatBag.load('animales_prof_profesiones');
    if (!mounted) return;
    _bolsaAnimales = animales;
    _bolsaProfesiones = profesiones;
  }

  Future<void> _cargarRangos() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _rangoAnimales = _leerRango(prefs.getStringList(_prefAnimales));
      _rangoProfesiones = _leerRango(prefs.getStringList(_prefProfesiones));
    });
  }

  static RangeValues _leerRango(List<String>? guardado) {
    if (guardado == null || guardado.length != 2) return _todos;
    final desde = double.tryParse(guardado[0]);
    final hasta = double.tryParse(guardado[1]);
    if (desde == null || hasta == null || desde > hasta) return _todos;
    return RangeValues(
      desde.clamp(_todos.start, _todos.end),
      hasta.clamp(_todos.start, _todos.end),
    );
  }

  Future<void> _guardarRangos() async {
    final prefs = await SharedPreferences.getInstance();
    String n(double v) => v.round().toString();
    await prefs.setStringList(_prefAnimales, [
      n(_rangoAnimales.start),
      n(_rangoAnimales.end),
    ]);
    await prefs.setStringList(_prefProfesiones, [
      n(_rangoProfesiones.start),
      n(_rangoProfesiones.end),
    ]);
  }

  Map<String, String> _alAzar(
    List<Map<String, String>> lista,
    RangeValues rango,
    NoRepeatBag? bolsa,
  ) {
    final candidatos = AnimalesProfesionalesData.entreNiveles(
      lista,
      rango.start.round(),
      rango.end.round(),
    );
    // Si un rango se quedara vacío, mejor sacar cualquiera que nada.
    final fuente = candidatos.isEmpty ? lista : candidatos;
    if (bolsa == null) return fuente[_random.nextInt(fuente.length)];
    return bolsa.pick(fuente, idOf: (e) => e['nombre']!);
  }

  void _generarNuevo() {
    final animal = _alAzar(
      AnimalesProfesionalesData.animales,
      _rangoAnimales,
      _bolsaAnimales,
    );
    final profesion = _alAzar(
      AnimalesProfesionalesData.profesiones,
      _rangoProfesiones,
      _bolsaProfesiones,
    );

    setState(() {
      _itemActual = AnimalProfesionalItem(
        animal: animal["nombre"]!,
        profesion: profesion["nombre"]!,
        animalEmoji: animal["emoji"]!,
        profesionEmoji: profesion["emoji"]!,
      );
      _oculto = false;
    });
  }

  void _toggleOcultar() {
    if (_itemActual == null) return;

    setState(() {
      _oculto = !_oculto;
    });
  }

  void mostrarNormas() {
    showCuboDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
          decoration: CuboDecorations.dialog(),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.78,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const CuboDialogHeader(),
                  const SizedBox(height: 18),
                  const Text(
                    'ANIMALES PROFESIONALES',
                    style: TextStyle(
                      color: CuboColors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const CuboRulesItem(
                    icon: Icons.casino_rounded,
                    title: 'Saca una carta',
                    text:
                        'Pulsa la flecha para sacar un animal y una profesión al azar.',
                  ),
                  const CuboRulesItem(
                    icon: Icons.theater_comedy_rounded,
                    title: 'Haz la mímica',
                    text: 'Representa el animal mientras haces esa profesión.',
                  ),
                  const CuboRulesItem(
                    icon: Icons.visibility_off_rounded,
                    title: 'Oculta la carta',
                    text:
                        'Con el ojo ocultas la carta para pasar el móvil sin enseñar la respuesta.',
                  ),
                  const CuboRulesItem(
                    icon: Icons.groups_rounded,
                    title: 'Adivinad',
                    text:
                        'Los demás tienen que adivinar el animal y la profesión.',
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: CuboButtons.primary(),
                      child: const Text(
                        'ENTENDIDO',
                        style: TextStyle(
                          fontSize: 16,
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
        ),
      ),
    );
  }

  void _mostrarDificultad() {
    showCuboDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) {
          void cambiar(VoidCallback cambio) {
            setState(cambio);
            setDialogState(() {});
            _guardarRangos();
          }

          return CuboDialogFrame(
            icon: Icons.tune_rounded,
            title: 'dificultad',
            trailing: const CuboDialogCloseButton(),
            children: [
              const CuboDialogNote(
                'Elige por separado lo difícil que es la mímica del animal y la de la profesión.',
              ),
              const SizedBox(height: 14),
              _RangoNiveles(
                titulo: 'ANIMALES',
                icono: Icons.pets_rounded,
                valores: _rangoAnimales,
                onChanged: (v) => cambiar(() => _rangoAnimales = v),
              ),
              const SizedBox(height: 18),
              _RangoNiveles(
                titulo: 'PROFESIONES',
                icono: Icons.work_rounded,
                valores: _rangoProfesiones,
                onChanged: (v) => cambiar(() => _rangoProfesiones = v),
              ),
              const SizedBox(height: 10),
              CuboDialogButton(
                label: 'LISTO',
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _botonDificultad() {
    return CuboPressable(
      onTap: _mostrarDificultad,
      child: const CuboStatusChip('dificultad', icon: Icons.tune_rounded),
    );
  }

  Widget buildTopBar({required bool compact}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CuboGameHeader(onRules: mostrarNormas, status: _botonDificultad()),
        SizedBox(height: compact ? 6 : 12),
        CuboGameTitle(
          'animales profesionales',
          side: CuboTitleSide.chill,
          illustration: 'animales',
          compact: compact,
        ),
      ],
    );
  }

  Widget buildCard() {
    final item = _itemActual;
    final key = item == null
        ? 'empty'
        : _oculto
        ? 'hidden-${item.animal}-${item.profesion}'
        : '${item.animal}-${item.profesion}';

    return CuboCardStack(
      maxHeight: 440,
      child: Container(
        key: ValueKey(key),
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
        decoration: CuboDecorations.playCard,
        child: Column(
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: CuboStatusChip(
                'animales profesionales',
                icon: Icons.pets_rounded,
                light: true,
              ),
            ),
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(width: 300, child: _buildContenido()),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const CuboPillBar(width: 40, height: 5, color: CuboColors.chill),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CuboColors.blue,
      body: CuboGameBackground(
        accent: CuboColors.chill,
        halo: CuboHalo.topLeft,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 740;
              final gap = compact ? 12.0 : 18.0;

              return Padding(
                padding: EdgeInsets.fromLTRB(
                  compact ? 13 : 18,
                  compact ? 11 : 18,
                  compact ? 13 : 18,
                  compact ? 11 : 16,
                ),
                child: Column(
                  children: [
                    buildTopBar(compact: compact),
                    SizedBox(height: gap),
                    Expanded(child: buildCard()),
                    SizedBox(height: gap),
                    CuboActionBar(
                      height: compact ? 60 : 68,
                      secondaryIcon: _oculto
                          ? Icons.visibility_rounded
                          : Icons.visibility_off_rounded,
                      onSecondary: _toggleOcultar,
                      onPrimary: _generarNuevo,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  TextStyle get _bigWord => CuboText.cardPhrase(size: 40);

  Widget _buildContenido() {
    final item = _itemActual;
    if (item == null) {
      return Text(
        'Pulsa la flecha para sacar la primera carta',
        textAlign: TextAlign.center,
        style: CuboText.cardPhrase(size: 30),
      );
    }

    if (_oculto) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CuboCardBadge(
            icon: Icons.visibility_off_rounded,
            accent: CuboColors.chill,
          ),
          const SizedBox(height: 18),
          Text(
            'Carta oculta',
            textAlign: TextAlign.center,
            style: CuboText.cardPhrase(size: 34),
          ),
          const SizedBox(height: 10),
          Text(
            'Pasa el móvil sin enseñar la combinación',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: CuboColors.blueInk.withValues(alpha: 0.62),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      );
    }

    final language = AppSettings.instance.language;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${item.animalEmoji}  ${item.profesionEmoji}',
          style: const TextStyle(fontSize: 64),
        ),
        const SizedBox(height: 18),
        Text(
          localizedAnimalName(item.animal, language),
          textAlign: TextAlign.center,
          style: _bigWord,
        ),
        const SizedBox(height: 6),
        Text(
          'haciendo de',
          style: TextStyle(
            color: CuboColors.blueInk.withValues(alpha: 0.6),
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          localizedProfessionName(item.profesion, language),
          textAlign: TextAlign.center,
          style: _bigWord,
        ),
      ],
    );
  }
}

/// Rango de dificultad (Fácil · Media · Difícil) con dos tiradores.
class _RangoNiveles extends StatelessWidget {
  final String titulo;
  final IconData icono;
  final RangeValues valores;
  final ValueChanged<RangeValues> onChanged;

  const _RangoNiveles({
    required this.titulo,
    required this.icono,
    required this.valores,
    required this.onChanged,
  });

  static const _nombres = ['Fácil', 'Media', 'Difícil'];

  String _nombre(double nivel) => tr(_nombres[nivel.round() - 1]);

  @override
  Widget build(BuildContext context) {
    final resumen = valores.start == valores.end
        ? _nombre(valores.start)
        : '${_nombre(valores.start)} – ${_nombre(valores.end)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icono, color: CuboColors.chill, size: 18),
            const SizedBox(width: 8),
            Text(
              titulo,
              style: const TextStyle(
                color: CuboColors.white,
                fontSize: 13,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.7,
              ),
            ),
            const Spacer(),
            Text(
              resumen,
              style: TextStyle(
                color: CuboColors.whiteA(0.75),
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 6,
            activeTrackColor: CuboColors.chill,
            inactiveTrackColor: CuboColors.whiteA(0.18),
            thumbColor: CuboColors.white,
            overlayColor: CuboColors.whiteA(0.12),
            activeTickMarkColor: CuboColors.whiteA(0.7),
            inactiveTickMarkColor: CuboColors.whiteA(0.35),
            rangeThumbShape: const RoundRangeSliderThumbShape(
              enabledThumbRadius: 11,
            ),
          ),
          child: RangeSlider(
            values: valores,
            min: AnimalesProfesionalesData.nivelMinimo * 1.0,
            max: AnimalesProfesionalesData.nivelMaximo * 1.0,
            divisions:
                AnimalesProfesionalesData.nivelMaximo -
                AnimalesProfesionalesData.nivelMinimo,
            onChanged: onChanged,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final nombre in _nombres)
                Text(
                  nombre,
                  style: TextStyle(
                    color: CuboColors.whiteA(0.6),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
