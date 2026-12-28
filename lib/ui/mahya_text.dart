import 'dart:math';
import 'dart:ui' show PointMode;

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

/// SS:DD:SS için 39 sütun × 7 satır; dizin = sütun * 7 + satır.
const _columns = 39;

List<bool> _pattern(String text) {
  final cells = List.filled(_columns * 7, false);
  var x = 0;
  for (final ch in text.split('')) {
    if (ch == ':') {
      cells[x * 7 + 2] = cells[x * 7 + 4] = true;
      x += 2;
      continue;
    }
    final g = _glyphs[ch]!;
    for (var row = 0; row < 7; row++) {
      for (var col = 0; col < 5; col++) {
        if (g[row] >> (4 - col) & 1 == 1) cells[(x + col) * 7 + row] = true;
      }
    }
    x += 6;
  }
  return cells;
}

String clockText(Duration d) {
  final s = max(0, min(d.inSeconds, 99 * 3600 + 3599));
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(s ~/ 3600)}:${two(s ~/ 60 % 60)}:${two(s % 60)}';
}

/// İki minare arasına asılmış ampullerle geri sayım.
class MahyaCountdown extends StatefulWidget {
  const MahyaCountdown({super.key, required this.remaining});

  final Duration remaining;

  static const _units = _columns + 2.4;

  static double heightFor(double width) => width / _units * 10;

  /// Saat, dakika ve saniye çiftlerinin orta noktaları (genişliğe oranla)
  static final centers = [
    for (final col in [5, 19, 33]) 0.5 + (col - (_columns - 1) / 2) / _units,
  ];

  @override
  State<MahyaCountdown> createState() => _MahyaCountdownState();
}

class _MahyaCountdownState extends State<MahyaCountdown>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  );
  late List<bool> _to = _pattern(clockText(widget.remaining));
  late List<bool> _from = _to;

  @override
  void didUpdateWidget(MahyaCountdown old) {
    super.didUpdateWidget(old);
    if (clockText(old.remaining) == clockText(widget.remaining)) return;
    _from = _to;
    _to = _pattern(clockText(widget.remaining));
    reduceMotion(context) ? _c.value = 1 : _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = max(0, widget.remaining.inMinutes);
    return Semantics(
      label: '${m ~/ 60} saat ${m % 60} dakika kaldı',
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _MahyaPainter(_from, _to, _c),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _MahyaPainter extends CustomPainter {
  _MahyaPainter(this.from, this.to, this.t) : super(repaint: t);

  final List<bool> from, to;
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    final pitch = size.width / MahyaCountdown._units;
    final left = (size.width - pitch * (_columns - 1)) / 2;
    double curve(double x) {
      final u = 2 * x / size.width - 1;
      return pitch * 1.6 * (1 - u * u);
    }

    // Işıkların asıldığı ip, minarelere kadar uzanır.
    final rope = Path()..moveTo(0, 0);
    for (var i = 1; i <= 40; i++) {
      final x = size.width * i / 40;
      rope.lineTo(x, curve(x));
    }
    canvas.drawPath(
      rope,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withValues(alpha: 0.6),
    );

    final off = <Offset>[], lit = <Offset>[], on = <Offset>[];
    final dying = <Offset>[];
    for (var col = 0; col < _columns; col++) {
      final x = left + col * pitch;
      for (var row = 0; row < 7; row++) {
        final i = col * 7 + row;
        final p = Offset(x, curve(x) + pitch * (row + 1.3));
        if (to[i]) {
          (from[i] ? lit : on).add(p);
        } else {
          (from[i] ? dying : off).add(p);
        }
      }
    }
    void dots(List<Offset> at, double d, Color color, [double blur = 0]) =>
        canvas.drawPoints(
          PointMode.points,
          at,
          Paint()
            ..strokeCap = StrokeCap.round
            ..strokeWidth = d * pitch
            ..color = color
            ..maskFilter = blur == 0
                ? null
                : MaskFilter.blur(BlurStyle.normal, blur * pitch),
        );
    void bulbs(List<Offset> at, double level, [double pop = 1]) {
      if (at.isEmpty || level == 0) return;
      // Koyu gölge, gündüz göğünde de ışığı öne çıkarır.
      dots(at, 1.9, Mahya.night.withValues(alpha: 0.42 * level), 0.5);
      dots(at, 2 * pop, _glow.withValues(alpha: 0.5 * level), 0.7);
      dots(at, 1.12 * pop, _glow.withValues(alpha: 0.85 * level));
      dots(at, 0.86, const Color(0xFFFFEFB8).withValues(alpha: level));
      dots(at, 0.5, Colors.white.withValues(alpha: level));
    }

    dots(off, 0.26, Colors.white.withValues(alpha: 0.12));
    final v = Curves.easeOut.transform(t.value);
    bulbs(dying, 1 - v);
    bulbs(lit, 1);
    bulbs(on, v, 1 + 0.4 * sin(pi * v));
  }

  static const _glow = Color(0xFFFFBE3D);

  @override
  bool shouldRepaint(_MahyaPainter old) => old.to != to || old.from != from;
}
