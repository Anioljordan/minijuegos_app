import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' hide Text;
import '../widgets/i18n_text.dart';
import '../core/game_memory.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/escala_data.dart';
import '../widgets/app_logo_button.dart';
import '../widgets/cubo_game_widgets.dart';
import '../widgets/escala_result_widgets.dart';
import '../widgets/escala_picker_sheet.dart';

class EscalaScreen extends StatefulWidget {
  const EscalaScreen({super.key});

  @override
  State<EscalaScreen> createState() => _EscalaScreenState();
}

class _EscalaScreenState extends State<EscalaScreen> {
  final math.Random random = math.Random();

  bool get _isNarrowScreen => MediaQuery.sizeOf(context).width < 380;

  bool get _isVeryNarrowScreen => MediaQuery.sizeOf(context).width < 340;

  bool get _isCompactScreen =>
      MediaQuery.sizeOf(context).height < 740 || _isNarrowScreen;

  Widget _singleLineResponsiveText(
    String text, {
    required TextStyle style,
    Alignment alignment = Alignment.center,
  }) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.visible,
        textAlign: TextAlign.center,
        style: style,
      ),
    );
  }

  final TextEditingController izquierdaController = TextEditingController();
  final TextEditingController derechaController = TextEditingController();
  final TextEditingController respuestaController = TextEditingController();

  late Map<String, String> escalaActual;

  List<Map<String, String>> escalasGuardadas = [];

  int valorReal = 50;
  double valorAdivinado = 50;
  String respuestaJugador1 = '';

  bool escalaActualEsPersonalizada = false;

  /// Última categoría filtrada en el selector (null = todas).
  String? categoriaSelector;

  int fase = 0;

  /// El jugador 1 destapa la posición secreta con el ojo.
  bool _secretoVisible = false;

  @override
  void initState() {
    super.initState();
    inicializarPantalla();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
    });
  }

  @override
  void dispose() {
    izquierdaController.dispose();
    derechaController.dispose();
    respuestaController.dispose();
    super.dispose();
  }

  /// Escalas de la app que ya han salido en partidas recientes.
  NoRepeatBag? _bolsa;

  static String _idEscala(Map<String, String> e) =>
      '${e['izquierda']}|${e['derecha']}';

  Map<String, String> _escalaAleatoria() =>
      _bolsa?.pick<Map<String, String>>(escalasJuego, idOf: _idEscala) ??
      escalasJuego[random.nextInt(escalasJuego.length)];

  Future<void> inicializarPantalla() async {
    await cargarEscalasGuardadas();
    _bolsa = await NoRepeatBag.load('escala');

    // Solo es la escala de partida: no cuenta como usada hasta que se elige.
    escalaActual = escalasJuego[random.nextInt(escalasJuego.length)];
    valorReal = random.nextInt(101);
    valorAdivinado = 50;
    respuestaJugador1 = '';
    izquierdaController.clear();
    derechaController.clear();
    respuestaController.clear();
    escalaActualEsPersonalizada = false;
    fase = 0;

    if (mounted) setState(() {});
  }

  Future<void> cargarEscalasGuardadas() async {
    final prefs = await SharedPreferences.getInstance();
    final lista = prefs.getStringList('escalas_guardadas') ?? [];

    escalasGuardadas = lista.map((item) {
      final decoded = jsonDecode(item) as Map<String, dynamic>;
      return {
        'izquierda': decoded['izquierda'] as String,
        'derecha': decoded['derecha'] as String,
      };
    }).toList();
  }

  Future<void> guardarEscalaActual() async {
    if (!escalaActualEsPersonalizada) return;

    final yaExiste = escalasGuardadas.any(
      (e) =>
          e['izquierda'] == escalaActual['izquierda'] &&
          e['derecha'] == escalaActual['derecha'],
    );

    if (yaExiste) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Esta escala ya está guardada')),
      );
      return;
    }

    escalasGuardadas.add({
      'izquierda': escalaActual['izquierda']!,
      'derecha': escalaActual['derecha']!,
    });

    final prefs = await SharedPreferences.getInstance();
    final encoded = escalasGuardadas.map((e) => jsonEncode(e)).toList();

    await prefs.setStringList('escalas_guardadas', encoded);

    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Escala guardada')));

    setState(() {});
  }

  bool get _escalaActualGuardada => escalasGuardadas.any(
    (e) =>
        e['izquierda'] == escalaActual['izquierda'] &&
        e['derecha'] == escalaActual['derecha'],
  );

  void nuevaRondaMismaEscala() {
    setState(() {
      valorReal = random.nextInt(101);
      valorAdivinado = 50;
      respuestaJugador1 = '';
      respuestaController.clear();
      fase = 1;
      _secretoVisible = false;
    });
  }

  /// «Atrás» retrocede un paso: adivinar → jugador 1; desde el jugador 1 o
  /// el resultado vuelve a elegir escala.
  void _atras() {
    if (fase == 3) {
      setState(() {
        fase = 1;
        _secretoVisible = false;
      });
    } else {
      volverAElegirEscala();
    }
  }

  void volverAElegirEscala() {
    setState(() {
      valorReal = random.nextInt(101);
      valorAdivinado = 50;
      respuestaJugador1 = '';
      respuestaController.clear();
      izquierdaController.clear();
      derechaController.clear();
      fase = 0;
    });
  }

  void usarEscalaAleatoria() {
    setState(() {
      escalaActual = _escalaAleatoria();
      escalaActualEsPersonalizada = false;
      valorReal = random.nextInt(101);
      valorAdivinado = 50;
      respuestaJugador1 = '';
      respuestaController.clear();
      fase = 1;
      _secretoVisible = false;
    });
  }

  void usarEscalaElegida(Map<String, String> escala) {
    _bolsa?.markUsed(_idEscala(escala));
    setState(() {
      escalaActual = escala;
      escalaActualEsPersonalizada = false;
      valorReal = random.nextInt(101);
      valorAdivinado = 50;
      respuestaJugador1 = '';
      respuestaController.clear();
      fase = 1;
      _secretoVisible = false;
    });
  }

  void usarEscalaPersonalizada() {
    final izquierda = izquierdaController.text.trim();
    final derecha = derechaController.text.trim();

    if (izquierda.isEmpty || derecha.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Rellena los dos extremos')));
      return;
    }

    setState(() {
      escalaActual = {'izquierda': izquierda, 'derecha': derecha};
      escalaActualEsPersonalizada = true;
      valorReal = random.nextInt(101);
      valorAdivinado = 50;
      respuestaJugador1 = '';
      respuestaController.clear();
      fase = 1;
      _secretoVisible = false;
    });
  }

  void usarEscalaGuardada(Map<String, String> escala) {
    setState(() {
      escalaActual = escala;
      escalaActualEsPersonalizada = true;
      valorReal = random.nextInt(101);
      valorAdivinado = 50;
      respuestaJugador1 = '';
      respuestaController.clear();
      fase = 1;
      _secretoVisible = false;
    });
  }

  void confirmarRespuesta() {
    final texto = respuestaController.text.trim();

    setState(() {
      // Puede quedar vacío.
      respuestaJugador1 = texto;
      respuestaController.clear();

      // Va directamente a la pantalla de adivinar.
      fase = 3;
    });
  }

  void confirmarAdivinanza() {
    setState(() {
      fase = 4;
    });
  }

  int calcularDiferencia() {
    return (valorReal - valorAdivinado.round()).abs();
  }

  int calcularPuntos() {
    final d = calcularDiferencia();

    if (d <= 3) return 4;
    if (d <= 8) return 2;
    if (d <= 15) return 1;
    return 0;
  }

  ButtonStyle mainButtonStyle({Color color = CuboColors.white}) {
    final foreground = color == CuboColors.blue || color == CuboColors.alert
        ? CuboColors.white
        : CuboColors.blueInk;

    // Botón principal: píldora blanca del sistema Cubo.
    if (color == CuboColors.white) {
      return CuboButtons.primary(
        padding: const EdgeInsets.symmetric(horizontal: 8),
      );
    }

    // Botones de acento de cada fase: misma píldora con su color.
    return ElevatedButton.styleFrom(
      backgroundColor: color,
      foregroundColor: foreground,
      disabledBackgroundColor: color.withValues(alpha: 0.28),
      disabledForegroundColor: foreground.withValues(alpha: 0.45),
      elevation: 0,
      shadowColor: Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      shape: const StadiumBorder(),
    );
  }

  ButtonStyle secondaryButtonStyle() {
    return CuboButtons.secondary(
      padding: const EdgeInsets.symmetric(horizontal: 16),
    );
  }

  /// Fases de juego visibles (la 2 ya no existe: el jugador 1 ve la
  /// posición y escribe la pista en la misma pantalla).
  static const Map<int, (String, IconData)> _pasosFase = {
    1: ('Jugador 1', Icons.visibility_rounded),
    3: ('Jugador 2', Icons.touch_app_rounded),
    4: ('Resultado', Icons.emoji_events_rounded),
  };

  Widget buildTopBar({required bool compact}) {
    final enJuego = fase > 0;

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
            CuboCircleButton(
              icon: Icons.question_mark_rounded,
              size: compact ? 44 : 50,
              onTap: mostrarNormas,
            ),
          ],
        ),
        SizedBox(height: compact ? 6 : 12),
        CuboGameTitle(
          'escala mental',
          side: CuboTitleSide.chill,
          illustration: enJuego ? null : 'escala',
          compact: compact,
        ),
        if (enJuego) ...[
          SizedBox(height: compact ? 10 : 14),
          Row(
            children: [
              CuboProgressDots(
                total: _pasosFase.length,
                current: _pasosFase.keys.toList().indexOf(fase),
              ),
              const Spacer(),
              Flexible(
                flex: 3,
                child: CuboStatusChip(
                  _pasosFase[fase]!.$1,
                  icon: _pasosFase[fase]!.$2,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  /// Tarjeta de cristal. Con [fill] ocupa todo el alto libre y centra su
  /// contenido, para que el botón quede abajo y no sobre espacio.
  Widget buildGlassCard({
    required Widget child,
    EdgeInsets? padding,
    bool fill = false,
  }) {
    final compact = _isCompactScreen;
    final veryNarrow = _isVeryNarrowScreen;

    final card = Container(
      width: double.infinity,
      padding:
          padding ??
          EdgeInsets.all(
            veryNarrow
                ? 10
                : compact
                ? 13
                : 17,
          ),
      decoration: CuboDecorations.glassRaised(radius: CuboRadii.card),
      child: fill ? Center(child: SingleChildScrollView(child: child)) : child,
    );
    return fill ? Expanded(child: card) : card;
  }

  Widget buildFancyButton({
    required String text,
    required VoidCallback? onPressed,
    Color color = CuboColors.white,
    IconData? icon,
  }) {
    final compact = _isCompactScreen;
    final veryNarrow = _isVeryNarrowScreen;

    final foreground = color == CuboColors.blue || color == CuboColors.alert
        ? CuboColors.white
        : CuboColors.blueInk;

    return SizedBox(
      width: double.infinity,
      height: compact ? 54 : 62,
      child: ElevatedButton(
        onPressed: onPressed,
        style: mainButtonStyle(color: color),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: veryNarrow
                ? 7
                : compact
                ? 11
                : 15,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  color: foreground,
                  size: veryNarrow
                      ? 19
                      : compact
                      ? 21
                      : 24,
                ),

                SizedBox(width: veryNarrow ? 5 : 9),
              ],

              // Flexible (no Expanded): el icono queda pegado al texto y
              // el conjunto centrado, como en los demás juegos.
              Flexible(
                child: _singleLineResponsiveText(
                  tr(text).toUpperCase(),
                  alignment: Alignment.center,
                  style: TextStyle(
                    color: foreground,
                    fontSize: compact ? 12.5 : 14.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildCustomField({
    required TextEditingController controller,
    required String label,
    int maxLines = 1,
    IconData? icon,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(
        color: CuboColors.white,
        fontWeight: FontWeight.w700,
      ),
      cursorColor: CuboColors.white,
      decoration: InputDecoration(
        labelText: tr(label),
        labelStyle: TextStyle(
          color: CuboColors.white.withValues(alpha: 0.62),
          fontWeight: FontWeight.w700,
        ),
        prefixIcon: icon == null
            ? null
            : Icon(
                icon,
                color: CuboColors.white.withValues(alpha: 0.7),
                size: 20,
              ),
        prefixIconConstraints: const BoxConstraints(minWidth: 40),
        filled: true,
        fillColor: CuboColors.whiteA(0.12),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 16,
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
          borderSide: BorderSide.none,
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
          borderSide: BorderSide(color: CuboColors.chill, width: 2),
        ),
      ),
    );
  }

  Widget rulesItem({
    required IconData icon,
    required String title,
    required String text,
  }) {
    return CuboRulesItem(icon: icon, title: title, text: text);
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
                    'ESCALA MENTAL',
                    style: TextStyle(
                      color: CuboColors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),

                  const SizedBox(height: 14),

                  rulesItem(
                    icon: Icons.swap_horiz_rounded,
                    title: 'Elegid escala',
                    text:
                        'La escala tiene dos extremos. Por ejemplo: comida buenísima y comida horrible.',
                  ),

                  rulesItem(
                    icon: Icons.visibility_rounded,
                    title: 'Jugador 1 mira',
                    text: 'El jugador 1 ve una posición secreta entre 0 y 100.',
                  ),

                  rulesItem(
                    icon: Icons.edit_rounded,
                    title: 'Escribe pista',
                    text:
                        'Jugador 1 escribe una respuesta sin decir ningún número.',
                  ),

                  rulesItem(
                    icon: Icons.track_changes_rounded,
                    title: 'Jugador 2 adivina',
                    text:
                        'Jugador 2 coloca la aguja donde cree que estaba la posición.',
                  ),

                  rulesItem(
                    icon: Icons.emoji_events_rounded,
                    title: 'Puntuación',
                    text:
                        'Diferencia de 3 o menos = 4 puntos. De 8 o menos = 2. De 15 o menos = 1.',
                  ),

                  const SizedBox(height: 8),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: CuboButtons.primary(padding: EdgeInsets.zero),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Text(
                          'ENTENDIDO',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.4,
                          ),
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

  double _valorDesdePosicion(Offset position, Size size) {
    final center = Offset(size.width / 2, size.height - 10);

    final dx = position.dx - center.dx;
    final dy = position.dy - center.dy;

    double angle = math.atan2(dy, dx);

    // atan2 devuelve valores negativos en la parte superior.
    // Los convertimos al rango 0 -> 2π.
    if (angle < 0) {
      angle += math.pi * 2;
    }

    // Nuestro medidor va desde:
    // izquierda = π
    // derecha   = 2π
    //
    // Si el dedo baja por debajo del semicírculo,
    // lo llevamos al extremo más cercano.
    if (angle < math.pi) {
      angle = dx < 0 ? math.pi : math.pi * 2;
    }

    final value = ((angle - math.pi) / math.pi) * 100;

    return value.clamp(0.0, 100.0);
  }

  /// Los dos extremos de la escala como píldoras con flecha.
  Widget buildScaleEnds() {
    final compact = _isCompactScreen;

    Widget extremo(String text, {required bool derecha}) {
      final icon = Icon(
        derecha ? Icons.east_rounded : Icons.west_rounded,
        color: CuboColors.white.withValues(alpha: 0.75),
        size: compact ? 15 : 17,
      );
      return Expanded(
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 12,
            vertical: compact ? 8 : 10,
          ),
          decoration: BoxDecoration(
            color: CuboColors.white.withValues(alpha: 0.12),
            borderRadius: CuboRadii.inputAll,
            border: Border.all(color: CuboColors.white.withValues(alpha: 0.22)),
          ),
          child: Row(
            children: [
              if (!derecha) ...[icon, const SizedBox(width: 6)],
              Expanded(
                child: Text(
                  text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: derecha ? TextAlign.right : TextAlign.left,
                  style: TextStyle(
                    color: CuboColors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: compact ? 11.5 : 13,
                    height: 1.15,
                  ),
                ),
              ),
              if (derecha) ...[const SizedBox(width: 6), icon],
            ],
          ),
        ),
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          extremo(escalaActual['izquierda']!, derecha: false),
          SizedBox(width: compact ? 8 : 10),
          extremo(escalaActual['derecha']!, derecha: true),
        ],
      ),
    );
  }

  Widget buildMedidorSemicircular({
    int? valor,
    int? valorSecundario,
    bool mostrarZonasPuntuacion = false,
    int? centroZonas,
    bool interactivo = false,
    int? marcaReal,
  }) {
    final compact = _isCompactScreen;
    final veryNarrow = _isVeryNarrowScreen;

    final gaugeHeight = veryNarrow
        ? 140.0
        : compact
        ? 165.0
        : 215.0;

    return Column(
      children: [
        SizedBox(
          height: gaugeHeight,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final gaugeSize = Size(constraints.maxWidth, gaugeHeight);

              void actualizar(Offset position) {
                if (!interactivo) return;
                final nuevoValor = _valorDesdePosicion(position, gaugeSize);
                setState(() {
                  valorAdivinado = nuevoValor;
                });
              }

              final painted = CustomPaint(
                size: gaugeSize,
                painter: NeedleGaugePainter(
                  valorPrincipal: valor?.toDouble(),
                  valorSecundario: valorSecundario?.toDouble(),
                  mostrarZonasPuntuacion: mostrarZonasPuntuacion,
                  centroZonas: (centroZonas ?? valor ?? valorSecundario ?? 50)
                      .toDouble(),
                  marcaReal: marcaReal?.toDouble(),
                ),
              );
              if (!interactivo) return painted;

              // El arrastre se queda el gesto en cuanto el dedo toca el
              // medidor, así la pantalla no hace scroll al mover la aguja.
              return RawGestureDetector(
                behavior: HitTestBehavior.opaque,
                gestures: {
                  _EagerPanGestureRecognizer:
                      GestureRecognizerFactoryWithHandlers<
                        _EagerPanGestureRecognizer
                      >(_EagerPanGestureRecognizer.new, (recognizer) {
                        recognizer.onDown = (d) => actualizar(d.localPosition);
                        recognizer.onUpdate = (d) =>
                            actualizar(d.localPosition);
                      }),
                },
                child: painted,
              );
            },
          ),
        ),
        SizedBox(height: compact ? 10 : 14),
        buildScaleEnds(),
      ],
    );
  }

  /// Abre el selector de escalas por categoría y empieza con la elegida.
  Future<void> abrirSelectorEscalas() async {
    final elegida = await mostrarSelectorEscalas(
      context,
      categoriaInicial: categoriaSelector,
      onCategoriaCambiada: (c) => categoriaSelector = c,
    );
    if (!mounted || elegida == null) return;
    usarEscalaElegida(elegida);
  }

  /// Ficha grande y cuadrada de la pantalla de elegir escala: un icono y
  /// una palabra.
  Widget buildOptionTile({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    required bool primary,
  }) {
    final compact = _isCompactScreen;
    return CuboPressable(
      onTap: onTap,
      child: Container(
        height: compact ? 132 : 158,
        decoration: CuboDecorations.glassRaised(radius: CuboRadii.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: compact ? 60 : 70,
              height: compact ? 60 : 70,
              decoration: BoxDecoration(
                color: primary ? CuboColors.chill : CuboColors.whiteA(0.14),
                borderRadius: CuboRadii.mdAll,
              ),
              child: Icon(
                icon,
                color: primary ? CuboColors.blueInk : CuboColors.white,
                size: compact ? 32 : 38,
              ),
            ),
            SizedBox(height: compact ? 10 : 14),
            Text(
              label,
              maxLines: 1,
              style: CuboText.label(
                size: compact ? 17 : 19,
                color: CuboColors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildDividerText(String text) {
    Widget linea() => Expanded(
      child: Container(
        height: 1.5,
        decoration: BoxDecoration(
          color: CuboColors.white.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(1),
        ),
      ),
    );

    return Row(
      children: [
        linea(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            text,
            style: TextStyle(
              color: CuboColors.white.withValues(alpha: 0.7),
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        linea(),
      ],
    );
  }

  Widget buildSavedScaleTile(Map<String, String> escala, int index) {
    final compact = _isCompactScreen;
    final style = TextStyle(
      color: CuboColors.white,
      fontSize: compact ? 12 : 13,
      height: 1.15,
      fontWeight: FontWeight.w800,
    );

    return CuboEntrance(
      index: index,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: CuboPressable(
          onTap: () => usarEscalaGuardada(escala),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            decoration: CuboDecorations.glass(radius: CuboRadii.md),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    escala['izquierda']!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: style,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(
                    Icons.swap_horiz_rounded,
                    color: CuboColors.white.withValues(alpha: 0.6),
                    size: 20,
                  ),
                ),
                Expanded(
                  child: Text(
                    escala['derecha']!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: style,
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: CuboColors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: CuboColors.blue,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Elegir escala: arriba «crea la tuya» y las guardadas; abajo, a mano,
  /// las dos fichas grandes (aleatoria y elegir).
  Widget buildPantallaElegirEscala() {
    final compact = _isCompactScreen;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.only(top: compact ? 8 : 14, bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CuboEntrance(index: 1, child: buildDividerText('crea la tuya')),
                SizedBox(height: compact ? 12 : 16),
                CuboEntrance(
                  index: 2,
                  child: Row(
                    children: [
                      Expanded(
                        child: buildCustomField(
                          controller: izquierdaController,
                          label: 'Izquierda',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: buildCustomField(
                          controller: derechaController,
                          label: 'Derecha',
                        ),
                      ),
                      const SizedBox(width: 8),
                      CuboPressable(
                        onTap: usarEscalaPersonalizada,
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: const BoxDecoration(
                            color: CuboColors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            color: CuboColors.blueInk,
                            size: 30,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (escalasGuardadas.isNotEmpty) ...[
                  SizedBox(height: compact ? 18 : 24),
                  Row(
                    children: [
                      Icon(
                        Icons.bookmark_rounded,
                        color: CuboColors.whiteA(0.7),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(height: 1.5, color: CuboColors.whiteA(0.22)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < escalasGuardadas.length; i++)
                    buildSavedScaleTile(escalasGuardadas[i], i + 3),
                ],
              ],
            ),
          ),
        ),
        SizedBox(height: compact ? 10 : 14),
        CuboEntrance(
          index: 3,
          child: Row(
            children: [
              Expanded(
                child: buildOptionTile(
                  label: 'Aleatoria',
                  icon: Icons.casino_rounded,
                  onTap: usarEscalaAleatoria,
                  primary: true,
                ),
              ),
              SizedBox(width: compact ? 10 : 12),
              Expanded(
                child: buildOptionTile(
                  label: 'Elegir',
                  icon: Icons.format_list_bulleted_rounded,
                  onTap: abrirSelectorEscalas,
                  primary: false,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Jugador 1: destapa la posición secreta con el ojo (con las zonas de
  /// puntos alrededor) y escribe la pista en la misma pantalla.
  Widget buildPantallaInicioJugador1() {
    final compact = _isCompactScreen;
    final ojoGrande = compact ? 72.0 : 84.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        buildGlassCard(
          fill: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                alignment: Alignment.topCenter,
                children: [
                  buildMedidorSemicircular(
                    valor: _secretoVisible ? valorReal : null,
                    mostrarZonasPuntuacion: _secretoVisible,
                    centroZonas: valorReal,
                  ),
                  if (!_secretoVisible)
                    Padding(
                      padding: EdgeInsets.only(top: compact ? 46 : 70),
                      child: CuboPressable(
                        onTap: () => setState(() => _secretoVisible = true),
                        child: Container(
                          width: ojoGrande,
                          height: ojoGrande,
                          decoration: BoxDecoration(
                            color: CuboColors.white,
                            shape: BoxShape.circle,
                            boxShadow: CuboShadows.soft,
                          ),
                          child: Icon(
                            Icons.visibility_rounded,
                            color: CuboColors.blueInk,
                            size: ojoGrande * 0.46,
                          ),
                        ),
                      ),
                    )
                  else
                    Align(
                      alignment: Alignment.topRight,
                      child: CuboCircleButton(
                        icon: Icons.visibility_off_rounded,
                        size: compact ? 40 : 44,
                        onTap: () => setState(() => _secretoVisible = false),
                      ),
                    ),
                ],
              ),
              SizedBox(height: compact ? 14 : 18),
              buildCustomField(
                controller: respuestaController,
                label: 'Tu pista',
                icon: Icons.lightbulb_rounded,
              ),
            ],
          ),
        ),
        SizedBox(height: compact ? 14 : 18),
        buildFancyButton(
          text: 'Listo',
          icon: Icons.check_rounded,
          onPressed: confirmarRespuesta,
        ),
      ],
    );
  }

  /// Jugador 2: la pista en grande y la aguja para arrastrar.
  Widget buildPantallaAdivinar() {
    final compact = _isCompactScreen;
    final sinPista = respuestaJugador1.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        buildGlassCard(
          fill: true,
          child: Column(
            children: [
              CuboCardSwitcher(
                child: CuboHeroCard(
                  key: ValueKey('pista-$valorReal-$respuestaJugador1'),
                  padding: EdgeInsets.fromLTRB(16, compact ? 14 : 18, 16, 18),
                  child: Column(
                    children: [
                      Icon(
                        sinPista
                            ? Icons.lightbulb_outline_rounded
                            : Icons.lightbulb_rounded,
                        color: CuboColors.fiesta,
                        size: compact ? 26 : 30,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        sinPista ? '—' : respuestaJugador1,
                        textAlign: TextAlign.center,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: CuboColors.blueInk,
                          fontSize: compact ? 23 : 27,
                          height: 1.08,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: compact ? 14 : 20),
              buildMedidorSemicircular(
                valor: valorAdivinado.round(),
                interactivo: true,
              ),
            ],
          ),
        ),
        SizedBox(height: compact ? 14 : 18),
        buildFancyButton(
          text: 'Confirmar',
          icon: Icons.check_circle_rounded,
          onPressed: confirmarAdivinanza,
        ),
      ],
    );
  }

  Widget buildPantallaResultado() {
    final compact = _isCompactScreen;
    final puntos = calcularPuntos();
    final Color resultColor;
    final IconData resultIcon;
    final String resultMessage;

    switch (puntos) {
      case 4:
        resultColor = CuboColors.fiesta;
        resultIcon = Icons.emoji_events_rounded;
        resultMessage = '¡CLAVADO!';
        break;

      case 2:
        resultColor = CuboColors.chill;
        resultIcon = Icons.track_changes_rounded;
        resultMessage = '¡MUY CERCA!';
        break;

      case 1:
        resultColor = CuboColors.white;
        resultIcon = Icons.near_me_rounded;
        resultMessage = 'CASI';
        break;

      default:
        resultColor = CuboColors.alert;
        resultIcon = Icons.refresh_rounded;
        resultMessage = 'LEJOS';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        buildGlassCard(
          fill: true,
          child: Column(
            children: [
              EscalaPuntosBadge(
                puntos: puntos,
                color: resultColor,
                icon: resultIcon,
                mensaje: resultMessage,
                distancia: calcularDiferencia(),
                compact: compact,
              ),
              SizedBox(height: compact ? 10 : 16),
              buildMedidorSemicircular(
                valor: null,
                valorSecundario: valorAdivinado.round(),
                mostrarZonasPuntuacion: true,
                centroZonas: valorReal,
                marcaReal: valorReal,
              ),
            ],
          ),
        ),
        SizedBox(height: compact ? 14 : 18),
        Row(
          children: [
            Expanded(
              child: buildFancyButton(
                text: 'Otra ronda',
                icon: Icons.refresh_rounded,
                onPressed: nuevaRondaMismaEscala,
              ),
            ),
            if (escalaActualEsPersonalizada && !_escalaActualGuardada) ...[
              const SizedBox(width: 10),
              CuboCircleButton(
                icon: Icons.bookmark_add_rounded,
                size: compact ? 52 : 58,
                tooltip: tr('Guardar escala'),
                onTap: guardarEscalaActual,
              ),
            ],
            const SizedBox(width: 10),
            CuboCircleButton(
              icon: Icons.swap_horiz_rounded,
              size: compact ? 52 : 58,
              tooltip: tr('Cambiar escala'),
              onTap: volverAElegirEscala,
            ),
          ],
        ),
      ],
    );
  }

  Widget buildContenido() {
    Widget contenido;

    switch (fase) {
      case 0:
        contenido = buildPantallaElegirEscala();
        break;

      case 1:
        contenido = buildPantallaInicioJugador1();
        break;

      case 3:
        contenido = buildPantallaAdivinar();
        break;

      case 4:
        contenido = buildPantallaResultado();
        break;

      default:
        contenido = buildPantallaElegirEscala();
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,

      // Evita que AnimatedSwitcher centre el contenido verticalmente.
      layoutBuilder: (Widget? currentChild, List<Widget> previousChildren) {
        return Stack(
          alignment: Alignment.topCenter,
          children: [
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        );
      },

      transitionBuilder: (child, animation) {
        final slide = Tween<Offset>(
          begin: const Offset(0.04, 0),
          end: Offset.zero,
        ).animate(animation);

        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: slide, child: child),
        );
      },

      // Todas las fases llenan el alto: contenido arriba, botones abajo.
      child: KeyedSubtree(key: ValueKey(fase), child: contenido),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CuboBackScope(
      canPop: fase == 0,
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
                  compact ? 10 : 16,
                ),
                child: Column(
                  children: [
                    buildTopBar(compact: compact),

                    SizedBox(height: compact ? 7 : 10),

                    Expanded(child: buildContenido()),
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

/// Arrastre que gana al scroll: acepta el gesto en cuanto el dedo baja.
class _EagerPanGestureRecognizer extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class NeedleGaugePainter extends CustomPainter {
  final double? valorPrincipal;
  final double? valorSecundario;
  final bool mostrarZonasPuntuacion;
  final double centroZonas;

  /// Marca blanca en el borde con la posición real (pantalla de resultado).
  final double? marcaReal;

  NeedleGaugePainter({
    required this.valorPrincipal,
    this.valorSecundario,
    required this.mostrarZonasPuntuacion,
    required this.centroZonas,
    this.marcaReal,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // El centro debe coincidir con _valorDesdePosicion.
    final center = Offset(size.width / 2, size.height - 10);
    final outerRadius = math.min(size.width / 2 - 14, size.height - 14);
    final innerRadius = outerRadius * 0.42;

    final outerRect = Rect.fromCircle(center: center, radius: outerRadius);
    final innerRect = Rect.fromCircle(center: center, radius: innerRadius);

    // Pista translúcida con un brillo arriba.
    final track = _ringPath(outerRect, innerRect, math.pi, math.pi);
    canvas.drawPath(
      track,
      Paint()
        // Cada extremo de la escala con su color: azul claro a la izquierda,
        // amarillo a la derecha.
        ..shader = LinearGradient(
          colors: [
            CuboColors.chill.withValues(alpha: 0.45),
            Colors.white.withValues(alpha: 0.18),
            CuboColors.fiesta.withValues(alpha: 0.45),
          ],
        ).createShader(outerRect),
    );

    if (mostrarZonasPuntuacion) {
      const zonas = [
        (-15.0, -9.0, CuboColors.white, '1'),
        (-8.0, -4.0, CuboColors.chill, '2'),
        (-3.0, 3.0, CuboColors.fiesta, '4'),
        (4.0, 8.0, CuboColors.chill, '2'),
        (9.0, 15.0, CuboColors.white, '1'),
      ];
      for (final zona in zonas) {
        drawZonaRellenaConTexto(
          canvas,
          center,
          outerRadius,
          innerRadius,
          centroZonas + zona.$1,
          centroZonas + zona.$2,
          zona.$3,
          zona.$4,
        );
      }
    }

    // Marcas cada 5, más largas cada 10.
    for (var v = 0; v <= 100; v += 5) {
      final major = v % 10 == 0;
      final angle = valueToAngle(v.toDouble());
      final dir = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        center + dir * (outerRadius - (major ? 13 : 8)),
        center + dir * (outerRadius - 4),
        Paint()
          ..color = Colors.white.withValues(alpha: major ? 0.75 : 0.4)
          ..strokeWidth = major ? 2.2 : 1.4
          ..strokeCap = StrokeCap.round,
      );
    }

    // Contorno.
    final borde = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = Colors.white.withValues(alpha: 0.4);
    canvas.drawArc(outerRect, math.pi, math.pi, false, borde);
    canvas.drawArc(innerRect, math.pi, math.pi, false, borde);

    if (marcaReal != null) {
      _drawMarcaReal(canvas, center, outerRadius, marcaReal!);
    }

    if (valorPrincipal != null) {
      drawNeedle(canvas, center, outerRadius, valorPrincipal!);
    }
    if (valorSecundario != null) {
      drawNeedle(canvas, center, outerRadius, valorSecundario!);
    }

    // Eje central.
    canvas.drawCircle(
      center + const Offset(0, 2),
      19,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.2)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(center, 18, Paint()..color = CuboColors.white);
    canvas.drawCircle(center, 8, Paint()..color = CuboColors.blue);
  }

  Path _ringPath(
    Rect outerRect,
    Rect innerRect,
    double startAngle,
    double sweepAngle,
  ) {
    return Path()
      ..arcTo(outerRect, startAngle, sweepAngle, false)
      ..arcTo(innerRect, startAngle + sweepAngle, -sweepAngle, false)
      ..close();
  }

  void drawZonaRellenaConTexto(
    Canvas canvas,
    Offset center,
    double outerRadius,
    double innerRadius,
    double fromValue,
    double toValue,
    Color color,
    String texto,
  ) {
    final inicio = valueToAngle(fromValue.clamp(0, 100));
    final fin = valueToAngle(toValue.clamp(0, 100));
    final sweep = fin - inicio == 0 ? 0.02 : fin - inicio;

    final outerRect = Rect.fromCircle(center: center, radius: outerRadius);
    final innerRect = Rect.fromCircle(center: center, radius: innerRadius);

    canvas.drawPath(
      _ringPath(outerRect, innerRect, inicio, sweep),
      Paint()..color = color,
    );

    final angleMedio = inicio + sweep / 2;
    final textRadius = (outerRadius + innerRadius) / 2;
    final textOffset =
        center +
        Offset(math.cos(angleMedio), math.sin(angleMedio)) * textRadius;

    final textPainter = TextPainter(
      text: TextSpan(
        text: tr(texto),
        style: const TextStyle(
          color: CuboColors.blueInk,
          fontFamily: CuboText.fontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    textPainter.paint(
      canvas,
      textOffset - Offset(textPainter.width / 2, textPainter.height / 2),
    );
  }

  void _drawMarcaReal(
    Canvas canvas,
    Offset center,
    double outerRadius,
    double valor,
  ) {
    final angle = valueToAngle(valor);
    final dir = Offset(math.cos(angle), math.sin(angle));
    final normal = Offset(-dir.dy, dir.dx);
    final punta = center + dir * (outerRadius + 1);
    final base = center + dir * (outerRadius + 11);
    final path = Path()
      ..moveTo(punta.dx, punta.dy)
      ..lineTo((base + normal * 7).dx, (base + normal * 7).dy)
      ..lineTo((base - normal * 7).dx, (base - normal * 7).dy)
      ..close();
    canvas.drawPath(path, Paint()..color = CuboColors.white);
  }

  /// Aguja blanca afilada con sombra suave.
  void drawNeedle(
    Canvas canvas,
    Offset center,
    double outerRadius,
    double valor,
  ) {
    final angle = valueToAngle(valor);
    final dir = Offset(math.cos(angle), math.sin(angle));
    final normal = Offset(-dir.dy, dir.dx);
    final tip = center + dir * (outerRadius - 6);
    final baseLeft = center + normal * 6;
    final baseRight = center - normal * 6;

    final path = Path()
      ..moveTo(baseLeft.dx, baseLeft.dy)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(baseRight.dx, baseRight.dy)
      ..close();

    canvas.drawShadow(path, Colors.black, 4, false);
    canvas.drawPath(path, Paint()..color = CuboColors.white);
  }

  double valueToAngle(double value) {
    return math.pi + (math.pi * (value / 100));
  }

  @override
  bool shouldRepaint(covariant NeedleGaugePainter oldDelegate) {
    return oldDelegate.valorPrincipal != valorPrincipal ||
        oldDelegate.valorSecundario != valorSecundario ||
        oldDelegate.mostrarZonasPuntuacion != mostrarZonasPuntuacion ||
        oldDelegate.centroZonas != centroZonas ||
        oldDelegate.marcaReal != marcaReal;
  }
}
