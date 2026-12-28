import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Logonun geometrisi: ışıklardan bir hilal ve yıldız, birim çemberde.
/// Tek renkli Android simgesi ve splash de aynı formülle üretilir (tool/make_icons.py).
final List<({Offset at, double r})> crescentBulbs = () {
  final out = <({Offset at, double r})>[];
  const n = 23;
  for (var i = 0; i < n; i++) {
    final s = i / (n - 1);
    final a = (20 + 264 * s) * pi / 180;
    final thick = 0.56 * pow(max(0.0, sin(pi * s)), 1.15).toDouble();
    final tracks = thick > 0.36 ? 3 : (thick > 0.14 ? 2 : 1);
    for (var k = 0; k < tracks; k++) {
      final radius = 1 - (tracks == 1 ? 0.0 : thick * k / (tracks - 1));
      out.add((
        at: Offset(cos(a), sin(a)) * radius + const Offset(0.1, -0.06),
        r: (0.03 + 0.032 * sin(pi * s)) * (0.4 + 0.6 * radius),
      ));
    }
  }
  // Hilalin ucundan sarkan sekiz köşeli yıldız
  for (var i = 0; i < 32; i++) {
    final a = i * pi / 16 - pi / 2;
    final radius = 0.34 - 0.15 * (4 - (i % 4 * 2 - 4).abs()) / 4;
    out.add((
      at: Offset(cos(a), sin(a)) * radius + const Offset(0.36, -0.1),
      r: 0.024,
    ));
  }
  return out;
}();

/// [lit] 0→1: ışıklar uçtan uca sırayla yanar.
class CrescentPainter extends CustomPainter {
  CrescentPainter(this.lit, {this.radius}) : super(repaint: lit);

  final Animation<double> lit;
  final double? radius;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final unit = radius ?? size.shortestSide * 0.42;
    final glow = Paint(), core = Paint();
    final n = crescentBulbs.length;
    for (var i = 0; i < n; i++) {
      final b = crescentBulbs[i];
      final on = ((lit.value * 1.25 - i / n) / 0.25).clamp(0.0, 1.0);
      final at = c + b.at * unit;
      if (on > 0) {
        final pop = 1 + 0.9 * sin(pi * on);
        glow.color = Mahya.bulb.withValues(alpha: 0.16 * on);
        canvas.drawCircle(at, b.r * unit * 2.9 * pop, glow);
        glow.color = Mahya.bulb.withValues(alpha: 0.28 * on);
        canvas.drawCircle(at, b.r * unit * 1.7 * pop, glow);
      }
      core.color = Color.lerp(const Color(0xFF3A4684), Mahya.bulbCore, on)!;
      canvas.drawCircle(at, b.r * unit, core);
    }
  }

  @override
  bool shouldRepaint(CrescentPainter old) => old.lit != lit;
}
