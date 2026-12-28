import 'dart:math';
import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Hedefle aynı sayıda tanesi olan kehribar tesbih. Tek ip hâlinde serilidir;
/// sayılan tane, parmakla çekilmiş gibi ipteki boşluğu geçer.
class Tesbih extends StatefulWidget {
  const Tesbih({super.key, required this.count, required this.target});

  /// Bu turda sayılan
  final int count;
  final int target;

  /// 33'ten uzun tesbihlerde her 33 tanede bir nişane (ince gümüş pul) durur.
  static int stopsFor(int target) => (target - 1) ~/ 33;

  @override
  State<Tesbih> createState() => _TesbihState();
}

class _TesbihState extends State<Tesbih> with SingleTickerProviderStateMixin {
  late final _tap = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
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
      painter: _TesbihPainter(widget.count, widget.target, _tap),
    ),
  );
}

class _TesbihPainter extends CustomPainter {
  _TesbihPainter(this.count, this.target, this.tap) : super(repaint: tap);

  final int count, target;
  final Animation<double> tap;

  static const _unit = Rect.fromLTRB(-1, -1, 1, 1);

  // Kehribar: kenarda koyu, ışığın çıktığı alt yanda sıcak ve saydam.
  static final _body = Paint()
    ..shader = const RadialGradient(
      center: Alignment(0.25, 0.4),
      radius: 1.05,
      colors: [
        Color(0xFFFFC65C),
        Color(0xFFEE9A26),
        Color(0xFFBB5F0E),
        Color(0xFF6B2C06),
      ],
      stops: [0, 0.38, 0.76, 1],
    ).createShader(_unit);
  static final _sheen = Paint()
    ..shader = const RadialGradient(
      center: Alignment(-0.38, -0.5),
      radius: 0.55,
      colors: [Color(0xCCFFF3D6), Color(0x55FFE0A0), Color(0x00FFE0A0)],
      stops: [0, 0.4, 1],
    ).createShader(_unit);
  static final _glint = Paint()..color = const Color(0xF2FFFFFF);
  static final _shadow = Paint()
    ..color = const Color(0x8C02040F)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.32);

  static const _silver = [
    Color(0xFF6F7787),
    Color(0xFFF6F8FC),
    Color(0xFFB4BCCB),
    Color(0xFF596071),
  ];

  /// İmameden çıkıp imameye dönen, elden bırakılmış gibi duran ilmek
  static Path _loop(Size s, double bottom) {
    final w = s.width, cx = w / 2;
    final edge = w * 0.055, top = w * 0.055;
    final mid = top + (bottom - top) * 0.42;
    return Path()
      ..moveTo(cx, bottom)
      ..cubicTo(
        cx - w * 0.17,
        bottom - w * 0.1, //
        edge,
        bottom - (bottom - mid) * 0.42, //
        edge,
        mid,
      )
      ..cubicTo(edge, top + (mid - top) * 0.4, cx - w * 0.25, top, cx, top)
      ..cubicTo(
        cx + w * 0.25,
        top, //
        w - edge,
        top + (mid - top) * 0.4, //
        w - edge,
        mid,
      )
      ..cubicTo(
        w - edge,
        bottom - (bottom - mid) * 0.42, //
        cx + w * 0.17,
        bottom - w * 0.1, //
        cx,
        bottom,
      );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final tail = size.width * 0.27;
    final bottom = size.height - tail;
    final path = _loop(size, bottom);
    final PathMetric metric = path.computeMetrics().first;

    const slack = 2.4, stopWidth = 0.5;
    final stops = Tesbih.stopsFor(target);
    // İki uçta, imameye girerken taneler birbirine değmesin.
    const ends = 1.5;
    final step =
        metric.length / (target + stops * stopWidth + slack + ends * 2);
    final r = step / 2;

    // İp ve gölgesi
    final cord = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.6, r * 0.16);
    canvas
      ..drawPath(
        path.shift(Offset(r * 0.2, r * 0.4)),
        cord..color = const Color(0x6602040F),
      )
      ..drawPath(path, cord..color = const Color(0xFFD9C7A0));

    final slide = Curves.easeInOutCubic.transform(min(1, tap.value * 3.4));
    double shift(int i) => i >= count
        ? slack
        : i == count - 1
        ? slack * (1 - slide)
        : 0;
    double along(int i) =>
        (ends + i + 0.5 + (i ~/ 33) * stopWidth + shift(i)) * step;

    final beads = [
      for (var i = 0; i < target; i++) metric.getTangentForOffset(along(i))!,
    ];
    for (final b in beads) {
      canvas
        ..save()
        ..translate(b.position.dx + r * 0.22, b.position.dy + r * 0.42)
        ..scale(r)
        ..drawCircle(Offset.zero, 0.98, _shadow)
        ..restore();
    }
    for (var k = 1; k <= stops; k++) {
      final at = metric.getTangentForOffset(
        along(k * 33) - (0.5 + stopWidth / 2) * step,
      )!;
      _stop(canvas, at.position, -at.angle, r);
    }
    for (final (i, b) in beads.indexed) {
      _bead(canvas, b.position, r, i);
    }
    _tassel(canvas, Offset(size.width / 2, bottom), tail);
  }

  /// Işık hep aynı yerden gelir, o yüzden tane iple birlikte dönmez.
  void _bead(Canvas canvas, Offset at, double r, int i) {
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..scale(r * 0.985)
      ..drawCircle(Offset.zero, 1, _body);
    // Hiçbir kehribar tanesi diğeriyle tıpatıp aynı değildir.
    final tone = (i * 37 % 11) / 11;
    canvas
      ..drawCircle(
        Offset.zero,
        1,
        Paint()..color = const Color(0xFF7A2E00).withValues(alpha: 0.2 * tone),
      )
      ..drawCircle(Offset.zero, 1, _sheen)
      ..rotate(-0.6)
      ..drawOval(
        Rect.fromCenter(
          center: const Offset(-0.06, -0.62),
          width: 0.46,
          height: 0.2,
        ),
        _glint,
      )
      ..restore();
  }

  void _stop(Canvas canvas, Offset at, double angle, double r) {
    final box = Rect.fromCenter(
      center: Offset.zero,
      width: r * 0.8,
      height: r * 2.3,
    );
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(angle)
      ..drawRRect(
        RRect.fromRectAndRadius(box, Radius.circular(r * 0.35)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: _silver,
            stops: [0, 0.3, 0.6, 1],
          ).createShader(box),
      )
      ..restore();
  }

  /// Kehribar imame, gümüş başlık ve kazaz püskül; her sayışta sallanır.
  void _tassel(Canvas canvas, Offset at, double tail) {
    final swing = 0.2 * sin(tap.value * pi * 5) * pow(1 - tap.value, 1.5);
    final u = tail / 20;
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(swing.toDouble());

    Paint metal(double half) => Paint()
      ..shader = const LinearGradient(
        colors: _silver,
        stops: [0, 0.32, 0.62, 1],
      ).createShader(Rect.fromLTRB(-half, 0, half, 1));

    // Püskül telleri, tek tek görünür.
    for (var i = -8; i <= 8; i++) {
      final f = i / 8;
      final x = f * u * 1.0, end = f * u * 2.5 - swing * u * 5;
      canvas.drawPath(
        Path()
          ..moveTo(x, u * 11.6)
          ..cubicTo(
            x * 1.9,
            u * 13.5, //
            end * 0.95,
            u * 16, //
            end,
            u * (19.6 - f * f * 0.7),
          ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = u * 0.3
          ..color = Color.lerp(
            const Color(0xFFF1F4FA),
            const Color(0xFF7C8598),
            (i.isEven ? 0.15 : 0.6) + f.abs() * 0.25,
          )!,
      );
    }

    // İmame
    final imame = Path()
      ..moveTo(-u * 0.75, -u * 0.8)
      ..cubicTo(-u * 1.9, u * 1.2, -u * 1.7, u * 4.6, -u * 0.85, u * 7.6)
      ..lineTo(u * 0.85, u * 7.6)
      ..cubicTo(u * 1.7, u * 4.6, u * 1.9, u * 1.2, u * 0.75, -u * 0.8)
      ..close();
    canvas
      ..drawPath(
        imame.shift(Offset(u * 0.35, u * 0.5)),
        Paint()
          ..color = const Color(0x8002040F)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, u * 0.6),
      )
      ..drawPath(
        imame,
        Paint()
          ..shader = const LinearGradient(
            colors: [
              Color(0xFF7A3407),
              Color(0xFFF7B548),
              Color(0xFFE08A1C),
              Color(0xFF6B2C06),
            ],
            stops: [0, 0.34, 0.66, 1],
          ).createShader(Rect.fromLTRB(-u * 1.8, 0, u * 1.8, 1)),
      )
      ..drawRRect(
        RRect.fromLTRBR(
          -u * 0.85,
          u * 0.9,
          -u * 0.45,
          u * 4.8,
          Radius.circular(u * 0.2),
        ),
        Paint()..color = const Color(0xB3FFF6E0),
      );

    void ring(double y, double half, double h) => canvas.drawRRect(
      RRect.fromLTRBR(-half, y, half, y + h, Radius.circular(h * 0.45)),
      metal(half),
    );
    ring(-u * 1.5, u * 1.05, u * 0.9);
    ring(u * 7.3, u * 1.15, u * 0.8);
    canvas.drawCircle(
      Offset(0, u * 9),
      u * 1.05,
      Paint()
        ..shader =
            const RadialGradient(
              center: Alignment(-0.4, -0.5),
              radius: 1.1,
              colors: [Color(0xFFFFFFFF), Color(0xFFB4BCCB), Color(0xFF565D6E)],
            ).createShader(
              Rect.fromCircle(center: Offset(0, u * 9), radius: u * 1.05),
            ),
    );
    ring(u * 9.9, u * 0.95, u * 0.6);
    ring(u * 10.4, u * 1.35, u * 1.5);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TesbihPainter old) =>
      old.count != count || old.target != target;
}
