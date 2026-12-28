import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// 5×7 ampul matrisi; her satır 5 bitlik bir maske.
const _glyphs = {
  '0': [14, 17, 17, 17, 17, 17, 14],
  '1': [4, 12, 4, 4, 4, 4, 14],
  '2': [14, 17, 1, 2, 4, 8, 31],
  '3': [14, 17, 1, 6, 1, 17, 14],
  '4': [2, 6, 10, 18, 31, 2, 2],
  '5': [31, 16, 30, 1, 1, 17, 14],
  '6': [14, 16, 16, 30, 17, 17, 14],
  '7': [31, 1, 2, 4, 4, 4, 4],
  '8': [14, 17, 17, 14, 17, 17, 14],
  '9': [14, 17, 17, 15, 1, 1, 14],
};

bool _lit(String digit, int col, int row) =>
    col >= 0 &&
    col < 5 &&
    row >= 0 &&
    row < 7 &&
    _glyphs[digit]![row] >> (4 - col) & 1 == 1;

/// Uzaktan ve gözlüksüz okunabilsin diye yalnızca dört hane gösterilir:
/// bir saatten çoksa saat:dakika, azsa dakika:saniye.
({String left, String right, String leftUnit, String rightUnit}) countdownParts(
  Duration d,
) {
  final s = max(0, min(d.inSeconds, 99 * 3600));
  String two(int n) => n.toString().padLeft(2, '0');
  return s >= 3600
      ? (
          left: two(s ~/ 3600),
          right: two(s ~/ 60 % 60),
          leftUnit: 'saat',
          rightUnit: 'dakika',
        )
      : (
          left: two(s ~/ 60),
          right: two(s % 60),
          leftUnit: 'dakika',
          rightUnit: 'saniye',
        );
}

/// İki minare arasına asılmış geri sayım.
class MahyaCountdown extends StatefulWidget {
  const MahyaCountdown({super.key, required this.remaining});

  final Duration remaining;

  /// Rakamların genişliğe oranla kapladığı yükseklik
  static double heightFor(double width) => width / _units * 10.2;

  /// Rakamlar 5+2+5, ayraç, 5+2+5; iki yanda birer birim pay
  static const _units = 31.0;

  @override
  State<MahyaCountdown> createState() => _MahyaCountdownState();
}

class _MahyaCountdownState extends State<MahyaCountdown>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
    value: 1,
  );
  late String _to = _digits();
  late String _from = _to;

  String _digits() {
    final p = countdownParts(widget.remaining);
    return p.left + p.right;
  }

  @override
  void didUpdateWidget(MahyaCountdown old) {
    super.didUpdateWidget(old);
    final next = _digits();
    if (next == _to) return;
    _from = _to;
    _to = next;
    reduceMotion(context) ? _c.value = 1 : _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = countdownParts(widget.remaining);
    return Semantics(
      label:
          '${int.parse(p.left)} ${p.leftUnit} '
          '${int.parse(p.right)} ${p.rightUnit} kaldı',
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _MahyaPainter(
            _from,
            _to,
            _c,
            colon:
                p.leftUnit == 'dakika' ||
                widget.remaining.inSeconds.isEven ||
                reduceMotion(context),
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _MahyaPainter extends CustomPainter {
  _MahyaPainter(this.from, this.to, this.t, {required this.colon})
    : super(repaint: t);

  final String from, to;
  final Animation<double> t;
  final bool colon;

  @override
  void paint(Canvas canvas, Size size) {
    final p = size.width / MahyaCountdown._units;
    double curve(double x) {
      final u = 2 * x / size.width - 1;
      return p * 1.5 * (1 - u * u);
    }

    final rope = Path()..moveTo(0, 0);
    for (var i = 1; i <= 40; i++) {
      final x = size.width * i / 40;
      rope.lineTo(x, curve(x));
    }
    final string = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = Colors.white.withValues(alpha: 0.6);
    canvas.drawPath(rope, string);

    const starts = [2.0, 8.6, 17.4, 24.0];
    final v = Curves.easeOut.transform(t.value);
    for (var i = 0; i < 4; i++) {
      final left = starts[i] * p + p * 0.25;
      final mid = left + 2 * p;
      final at = Offset(left, curve(mid) + p * 1.5);
      // İpler rakamın en üst ışıklarına bağlanır.
      final top = [
        for (var c = 0; c < 5; c++)
          if (_lit(to[i], c, 0)) c.toDouble(),
      ];
      for (final dx in {top.first, top.last}) {
        final x = left + dx * p;
        canvas.drawLine(Offset(x, curve(x)), Offset(x, at.dy), string);
      }
      if (from[i] == to[i] || v == 1) {
        _digit(canvas, to[i], at, p);
      } else {
        // Eski rakam sönerken yenisi yanar.
        final box = Rect.fromLTWH(at.dx - p * 2, at.dy - p * 2, p * 8, p * 10);
        for (final (d, a) in [(from[i], 1 - v), (to[i], v)]) {
          canvas.saveLayer(
            box,
            Paint()..color = Colors.white.withValues(alpha: a),
          );
          _digit(canvas, d, at, p);
          canvas.restore();
        }
      }
    }
    final c = size.width / 2;
    for (final row in [2.0, 4.6]) {
      final o = Offset(c, curve(c) + p * (1.5 + row));
      canvas.drawCircle(o, p * 0.72, Paint()..color = _shade);
      canvas.drawCircle(
        o,
        p * 0.52,
        Paint()..color = colon ? _tube : _tube.withValues(alpha: 0.45),
      );
    }
  }

  static const _tube = Color(0xFFFFD98A);
  static final _shade = Mahya.night.withValues(alpha: 0.6);

  /// Işıklar tek tek nokta değil, kesintisiz kalın bir çizgi olarak okunur.
  void _digit(Canvas canvas, String d, Offset at, double p) {
    final path = Path();
    final bulbs = <Offset>[];
    for (var r = 0; r < 7; r++) {
      for (var c = 0; c < 5; c++) {
        if (!_lit(d, c, r)) continue;
        final o = at + Offset(c * p, r * p);
        bulbs.add(o);
        for (final (dc, dr) in [(1, 0), (0, 1), (1, 1), (-1, 1)]) {
          if (!_lit(d, c + dc, r + dr)) continue;
          // Köşegen, yalnızca dik komşu yoksa bağlanır.
          if (dc != 0 &&
              dr != 0 &&
              (_lit(d, c + dc, r) || _lit(d, c, r + dr))) {
            continue;
          }
          path
            ..moveTo(o.dx, o.dy)
            ..lineTo(o.dx + dc * p, o.dy + dr * p);
        }
      }
    }
    Paint stroke(double w, Color color) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = w
      ..color = color;
    canvas
      ..drawPath(
        path,
        stroke(p * 1.5, const Color(0xFFFFB52E).withValues(alpha: 0.5))
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, p * 0.9),
      )
      ..drawPath(path, stroke(p * 1.32, const Color(0xFF1A1B45)))
      ..drawPath(path, stroke(p * 0.96, _tube));
    final bulb = Paint()..color = Colors.white;
    for (final o in bulbs) {
      canvas.drawCircle(o, p * 0.26, bulb);
    }
  }

  @override
  bool shouldRepaint(_MahyaPainter old) =>
      old.to != to || old.from != from || old.colon != colon;
}
