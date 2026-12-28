import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Hedef kadar tane, dıştan içe halkalara bölünür.
List<int> tesbihRings(int target) => switch (target) {
  33 => const [33],
  99 => const [39, 33, 27],
  _ => const [39, 33, 28],
};

/// Hedefle aynı sayıda tanesi olan tesbih. Sayılan her tane yanar.
class Tesbih extends StatefulWidget {
  const Tesbih({super.key, required this.count, required this.target});

  /// Bu turda sayılan
  final int count;
  final int target;

  @override
  State<Tesbih> createState() => _TesbihState();
}

class _TesbihState extends State<Tesbih> with SingleTickerProviderStateMixin {
  late final _tap = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    value: 1,
  );

  @override
  void didUpdateWidget(Tesbih old) {
    super.didUpdateWidget(old);
    if (old.count != widget.count && !reduceMotion(context)) {
      _tap.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _tap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.infinite,
      painter: _TesbihPainter(
        widget.count,
        widget.target,
        _tap,
        dark: Theme.of(context).brightness == Brightness.dark,
      ),
    ),
  );
}

class _TesbihPainter extends CustomPainter {
  _TesbihPainter(this.count, this.target, this.tap, {required this.dark})
    : super(repaint: tap);

  final int count, target;
  final Animation<double> tap;
  final bool dark;

  /// Her halka İznik çinisinden bir renk alır.
  static const _colors = [
    Color(0xFF2FA9A6),
    Color(0xFF4A67D6),
    Color(0xFFE0705E),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rings = tesbihRings(target);
    final side = min(size.width, size.height / 1.16);
    final c = Offset(size.width / 2, side / 2);
    final outer = side * 0.45;
    final progress = count / target;
    final done = count == target;

    // Ortadaki kandil, zikir ilerledikçe parlar.
    final inner = side * 0.2;
    final wave = Curves.easeOut.transform(tap.value);
    canvas.drawCircle(
      c,
      inner * 1.5,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Mahya.bulb.withValues(alpha: 0.08 + 0.5 * progress),
            Mahya.bulb.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: inner * 1.5)),
    );
    if (wave < 1) {
      canvas.drawCircle(
        c,
        inner * (0.6 + (done ? 1.9 : 0.8) * wave),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = done ? 5 : 2.5
          ..color = const Color(0xFFF0B03C)
              .withValues(alpha: (done ? 0.8 : 0.45) * (1 - wave)),
      );
    }

    // Altta imameye yer bırakan açıklık
    const gap = 0.17;
    final threadPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = dark ? const Color(0xFF46529A) : const Color(0xFFB3BEE6);
    var index = 0;
    for (final (ring, beads) in rings.indexed) {
      final radius = outer - ring * side * 0.083;
      final span = 2 * pi - (ring == 0 ? gap * 2 : 0);
      final step = span / beads;
      final r = min(radius * step / 2 * 0.9, side * 0.036);
      final start = pi / 2 + (ring == 0 ? gap : 0) + step / 2;
      canvas.drawCircle(c, radius, threadPaint);
      final color = _colors[ring];
      for (var i = 0; i < beads; i++, index++) {
        final a = start + i * step;
        final p = c + Offset(cos(a), sin(a)) * radius;
        final on = index < count;
        final newest = index == count - 1;
        final pop = newest ? sin(pi * min(1, tap.value * 2)) : 0.0;
        final grow = rings.length == 1 ? 0.5 : 0.28;
        _bead(canvas, p, r * (1 + grow * pop), color, on, pop * grow * 1.4);
      }
    }
    _tassel(canvas, c + Offset(0, outer), side);
  }

  void _bead(
    Canvas canvas,
    Offset p,
    double r,
    Color color,
    bool on,
    double pop,
  ) {
    if (on) {
      canvas.drawCircle(
        p,
        r * (1.5 + pop),
        Paint()
          ..color = const Color(0xFFFFB52E)
              .withValues(alpha: (dark ? 0.26 : 0.3) + 0.2 * pop),
      );
    }
    final colors = on
        ? const [Color(0xFFFFF6DC), Color(0xFFFFC44F), Color(0xFFD98A1F)]
        : [
            Color.lerp(color, Colors.white, 0.62)!,
            color,
            Color.lerp(color, Mahya.night, 0.4)!,
          ];
    canvas.drawCircle(
      p,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.45),
          radius: 0.95,
          colors: colors,
          stops: const [0, 0.42, 1],
        ).createShader(Rect.fromCircle(center: p, radius: r)),
    );
  }

  /// İmame ve püskül; her sayışta sönümlenerek sallanır.
  void _tassel(Canvas canvas, Offset at, double side) {
    final swing = 0.3 * sin(tap.value * pi * 5) * pow(1 - tap.value, 1.6);
    final u = side * 0.022;
    const gold = Color(0xFFE2A53A);
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(swing.toDouble());
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, u * 0.8),
          width: u * 1.5,
          height: u * 3.8,
        ),
        Radius.circular(u * 0.75),
      ),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFFE3A1), gold, Color(0xFFB97818)],
        ).createShader(Rect.fromLTWH(-u, 0, u * 2, 1)),
    );
    canvas.drawCircle(Offset(0, u * 3.3), u * 0.72, Paint()..color = gold);
    final thread = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = u * 0.26
      ..color = _colors[2];
    for (var i = -3; i <= 3; i++) {
      canvas.drawPath(
        Path()
          ..moveTo(i * u * 0.12, u * 3.8)
          ..quadraticBezierTo(
            i * u * 0.42,
            u * 5.4,
            i * u * 0.36 - swing * u * 3,
            u * (7.4 - i.abs() * 0.12),
          ),
        thread,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TesbihPainter old) =>
      old.count != count || old.target != target || old.dark != dark;
}
