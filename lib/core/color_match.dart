import 'dart:math' as math;
import 'dart:ui' show Color;

/// Lo parecidos que son dos colores *a la vista*, para puntuar Memoria
/// Fotográfica.
///
/// Antes se medía la distancia en RGB, que no se parece a cómo vemos: un
/// gris o un color de otro tono podían sacar un 60-70 %. Aquí se usa
/// CIEDE2000 (la fórmula estándar de diferencia de color percibida) y se
/// pasa a una nota de 0 a 1 que cae deprisa en cuanto el color es otro.

/// Diferencia de color a partir de la cual la nota queda a la mitad.
/// ΔE 5 ≈ 0,93 · ΔE 10 ≈ 0,76 · ΔE 20 ≈ 0,45 · ΔE 40 ≈ 0,17.
const double _halfScoreDeltaE = 18;

/// Nota de 0 (nada que ver) a 1 (idéntico).
double colorMatch(Color target, Color chosen) {
  final d = deltaE2000(target, chosen);
  return 1 / (1 + math.pow(d / _halfScoreDeltaE, 2));
}

/// Diferencia CIEDE2000 entre dos colores sRGB.
double deltaE2000(Color a, Color b) => deltaE2000Lab(_lab(a), _lab(b));

/// Color en CIELAB (iluminante D65): [L, a, b].
List<double> _lab(Color c) {
  double lineal(double v) => v <= 0.04045
      ? v / 12.92
      : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  final r = lineal(c.r);
  final g = lineal(c.g);
  final b = lineal(c.b);

  final x = (0.4124564 * r + 0.3575761 * g + 0.1804375 * b) / 0.95047;
  final y = (0.2126729 * r + 0.7151522 * g + 0.0721750 * b) / 1.0;
  final z = (0.0193339 * r + 0.1191920 * g + 0.9503041 * b) / 1.08883;

  double f(double t) =>
      t > 0.008856 ? math.pow(t, 1 / 3).toDouble() : 7.787 * t + 16 / 116;
  final fx = f(x);
  final fy = f(y);
  final fz = f(z);
  return [116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz)];
}

double _rad(double deg) => deg * math.pi / 180;
double _deg(double rad) => rad * 180 / math.pi;

/// CIEDE2000 sobre dos colores ya en CIELAB ([L, a, b]).
double deltaE2000Lab(List<double> lab1, List<double> lab2) {
  final l1 = lab1[0], a1 = lab1[1], b1 = lab1[2];
  final l2 = lab2[0], a2 = lab2[1], b2 = lab2[2];

  final c1 = math.sqrt(a1 * a1 + b1 * b1);
  final c2 = math.sqrt(a2 * a2 + b2 * b2);
  final cMedia = (c1 + c2) / 2;
  final c7 = math.pow(cMedia, 7);
  final g = 0.5 * (1 - math.sqrt(c7 / (c7 + math.pow(25, 7))));

  final a1p = (1 + g) * a1;
  final a2p = (1 + g) * a2;
  final c1p = math.sqrt(a1p * a1p + b1 * b1);
  final c2p = math.sqrt(a2p * a2p + b2 * b2);

  double tono(double b, double ap) {
    if (b == 0 && ap == 0) return 0;
    final h = _deg(math.atan2(b, ap));
    return h < 0 ? h + 360 : h;
  }

  final h1p = tono(b1, a1p);
  final h2p = tono(b2, a2p);

  final dLp = l2 - l1;
  final dCp = c2p - c1p;

  double dhp;
  if (c1p * c2p == 0) {
    dhp = 0;
  } else if ((h2p - h1p).abs() <= 180) {
    dhp = h2p - h1p;
  } else if (h2p - h1p > 180) {
    dhp = h2p - h1p - 360;
  } else {
    dhp = h2p - h1p + 360;
  }
  final dHp = 2 * math.sqrt(c1p * c2p) * math.sin(_rad(dhp / 2));

  final lpMedia = (l1 + l2) / 2;
  final cpMedia = (c1p + c2p) / 2;

  double hpMedia;
  if (c1p * c2p == 0) {
    hpMedia = h1p + h2p;
  } else if ((h1p - h2p).abs() <= 180) {
    hpMedia = (h1p + h2p) / 2;
  } else if (h1p + h2p < 360) {
    hpMedia = (h1p + h2p + 360) / 2;
  } else {
    hpMedia = (h1p + h2p - 360) / 2;
  }

  final t =
      1 -
      0.17 * math.cos(_rad(hpMedia - 30)) +
      0.24 * math.cos(_rad(2 * hpMedia)) +
      0.32 * math.cos(_rad(3 * hpMedia + 6)) -
      0.20 * math.cos(_rad(4 * hpMedia - 63));
  final dTheta = 30 * math.exp(-math.pow((hpMedia - 275) / 25, 2));
  final cp7 = math.pow(cpMedia, 7);
  final rc = 2 * math.sqrt(cp7 / (cp7 + math.pow(25, 7)));
  final lDesv = math.pow(lpMedia - 50, 2);
  final sl = 1 + 0.015 * lDesv / math.sqrt(20 + lDesv);
  final sc = 1 + 0.045 * cpMedia;
  final sh = 1 + 0.015 * cpMedia * t;
  final rt = -math.sin(_rad(2 * dTheta)) * rc;

  final tl = dLp / sl;
  final tc = dCp / sc;
  final th = dHp / sh;
  return math.sqrt(tl * tl + tc * tc + th * th + rt * tc * th);
}
