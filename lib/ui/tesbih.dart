import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Hedef kadar tane, dıştan içe halkalara bölünür.
List<int> tesbihRings(int target) => switch (target) {
  33 => const [33],
  99 => const [39, 33, 27],
  _ => const [39, 33, 28],
};

/// Hedefle aynı sayıda tanesi olan, tek renk tesbih. Sayılan tane, gerçek
/// tesbihteki gibi ipteki boşluğu geçip sayılanların yanına kayar.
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

  static const _color = Mahya.turquoise;

  @override
  void paint(Canvas canvas, Size size) {
    final rings = tesbihRings(target);
    final side = min(size.width, size.height / 1.16);
    final c = Offset(size.width / 2, side / 2);
    final outer = side * 0.45;

    // Altta imameye yer bırakan açıklık
    const gap = 0.17;
    // Sayılanla sayılmayan taneler arasındaki boşluk, tane cinsinden
    const slack = 2.2;
    final threadPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = dark ? const Color(0xFF46529A) : const Color(0xFFB3BEE6);
    final slide = Curves.easeOutCubic.transform(min(1, tap.value * 2.6));
    var index = 0;
    for (final (ring, beads) in rings.indexed) {
      final radius = outer - ring * side * 0.083;
      final span = 2 * pi - (ring == 0 ? gap * 2 : 0);
      final step = span / (beads + slack);
      final r = min(radius * step / 2 * 0.94, side * 0.036);
      final start = pi / 2 + (ring == 0 ? gap : 0) + step / 2;
      canvas.drawCircle(c, radius, threadPaint);
      for (var i = 0; i < beads; i++, index++) {
        final shift = index >= count
            ? slack
            : index == count - 1
            ? slack * (1 - slide)
            : 0.0;
        final a = start + (i + shift) * step;
        _bead(canvas, c + Offset(cos(a), sin(a)) * radius, r);
      }
    }
    _tassel(canvas, c + Offset(0, outer), side);
  }

  void _bead(Canvas canvas, Offset p, double r) => canvas.drawCircle(
    p,
    r,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.45),
        radius: 0.95,
        colors: [
          Color.lerp(_color, Colors.white, 0.62)!,
          _color,
          Color.lerp(_color, Mahya.night, 0.4)!,
        ],
        stops: const [0, 0.42, 1],
      ).createShader(Rect.fromCircle(center: p, radius: r)),
  );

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
      ..color = _color;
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
