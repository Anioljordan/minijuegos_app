import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;

import '../screens/asamblea_board_screen.dart' show LeyType;
import 'asamblea_law_board.dart';
import 'cubo_widgets.dart';
import 'i18n_text.dart';

/// Proporción alto/ancho de una carta de ley.
const double kAsambleaCardRatio =
    1.45; // Igual que AsambleaLawBoard._cardRatio.

AsambleaBoardPalette _paletteOf(LeyType ley) => ley == LeyType.izquierda
    ? AsambleaBoardPalette.izquierda
    : AsambleaBoardPalette.derecha;

/// Cara de una carta de ley: color del bando, dibujo y nombre.
class AsambleaLawCardFace extends StatelessWidget {
  final LeyType ley;
  final bool selected;

  const AsambleaLawCardFace({
    super.key,
    required this.ley,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = _paletteOf(ley);
    final izquierda = ley == LeyType.izquierda;
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        return _CardShell(
          width: w,
          gradient: [palette.light, palette.dark],
          borderColor: selected ? CuboColors.fiesta : CuboColors.white,
          borderWidth: selected ? w * 0.045 : w * 0.03,
          glow: selected ? CuboColors.fiesta : null,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _CardStripesPainter(CuboColors.whiteA(0.07)),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(w * 0.07),
                child: Column(
                  children: [
                    _label(tr('LEY'), w * 0.1, CuboColors.whiteA(0.85)),
                    Expanded(
                      child: Center(
                        child: Container(
                          padding: EdgeInsets.all(w * 0.05),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: CuboColors.whiteA(0.18),
                            border: Border.all(
                              color: CuboColors.whiteA(0.35),
                              width: w * 0.012,
                            ),
                          ),
                          child: CuboIllustration(
                            izquierda
                                ? 'asamblea_ley_izquierda'
                                : 'asamblea_ley_derecha',
                            size: w * 0.62,
                          ),
                        ),
                      ),
                    ),
                    _label(
                      tr(izquierda ? 'IZQUIERDA' : 'DERECHA'),
                      w * 0.115,
                      CuboColors.white,
                    ),
                  ],
                ),
              ),
              if (selected)
                Positioned(
                  top: w * 0.05,
                  right: w * 0.05,
                  child: Container(
                    width: w * 0.24,
                    height: w * 0.24,
                    decoration: const BoxDecoration(
                      color: CuboColors.fiesta,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: w * 0.18,
                      color: CuboColors.blueInk,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  static Widget _label(String text, double size, Color color) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        maxLines: 1,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: FontWeight.w900,
          letterSpacing: size * 0.12,
        ),
      ),
    );
  }
}

/// Reverso de una carta de ley, igual para los dos bandos.
class AsambleaLawCardBack extends StatelessWidget {
  const AsambleaLawCardBack({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        return _CardShell(
          width: w,
          gradient: const [CuboColors.blueLight, CuboColors.blueDeep],
          borderColor: CuboColors.white,
          borderWidth: w * 0.03,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _CardStripesPainter(CuboColors.whiteA(0.08)),
                ),
              ),
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.all(w * 0.08),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(w * 0.08),
                      border: Border.all(
                        color: CuboColors.whiteA(0.3),
                        width: w * 0.015,
                      ),
                    ),
                  ),
                ),
              ),
              Center(
                child: Container(
                  width: w * 0.46,
                  height: w * 0.46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: CuboColors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: w * 0.08,
                        offset: Offset(0, w * 0.03),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.account_balance_rounded,
                    color: CuboColors.blue,
                    size: w * 0.26,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CardShell extends StatelessWidget {
  final double width;
  final List<Color> gradient;
  final Color borderColor;
  final double borderWidth;
  final Color? glow;
  final Widget child;

  const _CardShell({
    required this.width,
    required this.gradient,
    required this.borderColor,
    required this.borderWidth,
    required this.child,
    this.glow,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(width * 0.12);
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient,
        ),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: (glow ?? Colors.black).withValues(
              alpha: glow == null ? 0.3 : 0.6,
            ),
            blurRadius: width * (glow == null ? 0.1 : 0.18),
            offset: Offset(0, width * 0.05),
          ),
        ],
      ),
      child: ClipRRect(borderRadius: radius, child: child),
    );
  }
}

/// Carta girada [angle] radianes sobre el eje vertical: de cara entre
/// -π/2 y π/2, del revés en el resto.
class AsambleaLawCard extends StatelessWidget {
  final LeyType ley;
  final double angle;
  final bool selected;

  const AsambleaLawCard({
    super.key,
    required this.ley,
    this.angle = 0,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final faceUp = math.cos(angle) > 0;
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()
        ..setEntry(3, 2, 0.0015)
        ..rotateY(angle),
      child: faceUp
          ? AsambleaLawCardFace(ley: ley, selected: selected)
          : Transform(
              alignment: Alignment.center,
              transform: Matrix4.rotationY(math.pi),
              child: const AsambleaLawCardBack(),
            ),
    );
  }
}

/// Cartas en fila que llegan repartidas (vuelan desde arriba y se dan la
/// vuelta) y que giran boca abajo cuando [hidden] es true.
class AsambleaLawHand extends StatefulWidget {
  final List<LeyType> cards;
  final bool hidden;
  final Set<int> selected;
  final ValueChanged<int>? onTap;

  const AsambleaLawHand({
    super.key,
    required this.cards,
    this.hidden = false,
    this.selected = const {},
    this.onTap,
  });

  @override
  State<AsambleaLawHand> createState() => _AsambleaLawHandState();
}

class _AsambleaLawHandState extends State<AsambleaLawHand>
    with TickerProviderStateMixin {
  static const int _staggerMs = 170;
  static const int _slideMs = 420;
  static const int _flipMs = 280;
  static const double _maxCardWidth = 112;
  static const double _gap = 10;
  static const double _lift = 14;

  late final AnimationController _deal;
  late final AnimationController _hide;

  int get _dealMs =>
      (widget.cards.length - 1) * _staggerMs + _slideMs + _flipMs;

  @override
  void initState() {
    super.initState();
    _deal = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _dealMs),
    )..forward();
    _hide = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
      value: widget.hidden ? 1 : 0,
    );
  }

  @override
  void didUpdateWidget(AsambleaLawHand oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hidden != widget.hidden) {
      widget.hidden ? _hide.forward() : _hide.reverse();
    }
  }

  @override
  void dispose() {
    _deal.dispose();
    _hide.dispose();
    super.dispose();
  }

  double _phase(double ms, int start, int length) =>
      ((ms - start) / length).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final n = widget.cards.length;
    return LayoutBuilder(
      builder: (context, box) {
        final cardW = math.min(
          (box.maxWidth - _gap * (n - 1)) / n,
          _maxCardWidth,
        );
        final cardH = cardW * kAsambleaCardRatio;
        return SizedBox(
          height: cardH + _lift + 8,
          child: AnimatedBuilder(
            animation: Listenable.merge([_deal, _hide]),
            builder: (context, _) {
              final ms = _deal.value * _dealMs;
              final hide = Curves.easeInOut.transform(_hide.value);
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < n; i++) ...[
                    if (i > 0) const SizedBox(width: _gap),
                    _animatedCard(i, n, ms, hide, cardW, cardH),
                  ],
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _animatedCard(
    int i,
    int n,
    double ms,
    double hide,
    double cardW,
    double cardH,
  ) {
    final start = i * _staggerMs;
    final slide = Curves.easeOutCubic.transform(_phase(ms, start, _slideMs));
    final flip = Curves.easeInOut.transform(
      _phase(ms, start + _slideMs - 60, _flipMs),
    );
    // Llegan desde el mazo, arriba y al centro, boca abajo y torcidas.
    final fromX = ((n - 1) / 2 - i) * (cardW + _gap);
    final dx = fromX * (1 - slide);
    final dy = -(cardH + 160) * (1 - slide);
    final tilt = (i - (n - 1) / 2 - 1.2) * 0.22 * (1 - slide);
    final selected = widget.selected.contains(i);
    final lift = selected && hide < 0.5 ? -_lift : 0.0;
    final angle = math.pi * (1 - flip) + math.pi * hide;

    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutBack,
      transform: Matrix4.translationValues(0, lift, 0),
      width: cardW,
      height: cardH,
      child: AsambleaLawCard(
        ley: widget.cards[i],
        angle: angle,
        selected: selected,
      ),
    );

    return Opacity(
      opacity: slide < 0.05 ? slide / 0.05 : 1,
      child: Transform.translate(
        offset: Offset(dx, dy),
        child: Transform.rotate(
          angle: tilt,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap == null || flip < 1 || hide > 0
                ? null
                : () => widget.onTap!(i),
            child: card,
          ),
        ),
      ),
    );
  }
}

/// Carta aprobada que aparece en grande y vuela hasta su casilla del
/// tablero ([target], en coordenadas globales). Termina al llegar.
Future<void> playAsambleaLawFlight(
  BuildContext context, {
  required LeyType ley,
  required Rect? target,
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  final done = Completer<void>();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _LawFlight(
      ley: ley,
      target: target,
      onDone: () {
        entry.remove();
        if (!done.isCompleted) done.complete();
      },
    ),
  );
  overlay.insert(entry);
  return done.future;
}

class _LawFlight extends StatefulWidget {
  final LeyType ley;
  final Rect? target;
  final VoidCallback onDone;

  const _LawFlight({
    required this.ley,
    required this.target,
    required this.onDone,
  });

  @override
  State<_LawFlight> createState() => _LawFlightState();
}

class _LawFlightState extends State<_LawFlight>
    with SingleTickerProviderStateMixin {
  static const double _bigWidth = 170;

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _seg(double t, double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final center = screen.center(Offset.zero);
    final target = widget.target;
    return AbsorbPointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          final appear = Curves.easeOutBack.transform(_seg(t, 0, 0.3));
          final travel = Curves.easeInOutCubic.transform(_seg(t, 0.45, 0.9));
          final fade = 1 - _seg(t, 0.9, 1);

          final endCenter = target?.center ?? center;
          final endScale = target == null ? 0.6 : target.width / _bigWidth;
          final pos = Offset.lerp(center, endCenter, travel)!;
          final scale = (0.4 + 0.6 * appear) * (1 + (endScale - 1) * travel);
          final spin = (1 - appear) * -0.5 + travel * 0.12 * (1 - travel);
          final dim = 0.45 * (1 - _seg(t, 0.4, 0.8));

          return Stack(
            children: [
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: dim * appear),
                ),
              ),
              Positioned(
                left: pos.dx - _bigWidth / 2,
                top: pos.dy - _bigWidth * kAsambleaCardRatio / 2,
                width: _bigWidth,
                height: _bigWidth * kAsambleaCardRatio,
                child: Opacity(
                  opacity: fade.clamp(0.0, 1.0),
                  child: Transform.rotate(
                    angle: spin,
                    child: Transform.scale(
                      scale: scale,
                      child: AsambleaLawCard(ley: widget.ley),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CardStripesPainter extends CustomPainter {
  final Color color;

  const _CardStripesPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.width * 0.06;
    final gap = size.width * 0.16;
    for (var x = -size.height; x < size.width; x += gap) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_CardStripesPainter oldDelegate) =>
      oldDelegate.color != color;
}
