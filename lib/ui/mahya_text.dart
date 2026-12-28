import 'dart:math';
import 'dart:ui' show PointMode;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// 5×7 ampul matrisi; her satır 5 bitlik bir maske.
const _glyphs = {
  '0': [14, 17, 17, 17, 17, 17, 14],
  '1': [4, 12, 4, 4, 4, 4, 14],
  '2': [14, 17, 1, 6, 8, 16, 31],
  '3': [14, 17, 1, 6, 1, 17, 14],
  '4': [2, 6, 10, 18, 31, 2, 2],
  '5': [31, 16, 30, 1, 1, 17, 14],
  '6': [6, 8, 16, 30, 17, 17, 14],
  '7': [31, 1, 2, 4, 8, 8, 8],
  '8': [14, 17, 17, 14, 17, 17, 14],
  '9': [14, 17, 17, 15, 1, 2, 12],
};

/// HH:MM:SS için 39 sütun × 7 satır; [i] = sütun*7 + satır.
const mahyaColumns = 39;

List<bool> mahyaPattern(String text) {
  final cells = List.filled(mahyaColumns * 7, false);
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

/// İki minare arasına asılmış geri sayım.
class MahyaCountdown extends StatefulWidget {
  const MahyaCountdown({super.key, required this.remaining});

  final Duration remaining;

  @override
  State<MahyaCountdown> createState() => _MahyaCountdownState();
}

class _MahyaCountdownState extends State<MahyaCountdown>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 420), value: 1);
  late List<bool> _to = mahyaPattern(clockText(widget.remaining));
  late List<bool> _from = _to;

  @override
  void didUpdateWidget(MahyaCountdown old) {
    super.didUpdateWidget(old);
    final next = mahyaPattern(clockText(widget.remaining));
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
    final m = widget.remaining.inMinutes;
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
    final pitch = min(size.width / (mahyaColumns + 3), size.height / 9.5);
    final width = pitch * (mahyaColumns - 1);
    final left = (size.width - width) / 2;
    final sag = pitch * 1.6;
    double curve(double x) {
      final u = 2 * x / size.width - 1;
      return sag * (1 - u * u);
    }

    // Işıkların asıldığı ip, minarelere kadar uzanır.
    final rope = Path()..moveTo(0, 0);
    for (var x = 0.0; x <= size.width; x += size.width / 40) {
      rope.lineTo(x, curve(x));
    }
    canvas.drawPath(
        rope,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withValues(alpha: 0.38));

    final off = <Offset>[], lit = <Offset>[], on = <Offset>[], dying = <Offset>[];
    for (var col = 0; col < mahyaColumns; col++) {
      final x = left + col * pitch;
      for (var row = 0; row < 7; row++) {
        final i = col * 7 + row;
        final p = Offset(x, curve(x) + pitch * (row + 1));
        if (to[i]) {
          (from[i] ? lit : on).add(p);
        } else {
          (from[i] ? dying : off).add(p);
        }
      }
    }
    void dots(List<Offset> at, double diameter, Color color) =>
        canvas.drawPoints(
            PointMode.points,
            at,
            Paint()
              ..strokeCap = StrokeCap.round
              ..strokeWidth = diameter
              ..color = color);
    void bulbs(List<Offset> at, double level, [double pop = 1]) {
      dots(at, pitch * 1.75 * pop, Mahya.bulb.withValues(alpha: 0.13 * level));
      dots(at, pitch * 1.1 * pop, Mahya.bulb.withValues(alpha: 0.38 * level));
      dots(at, pitch * 0.62, Mahya.bulbCore.withValues(alpha: level));
    }

    dots(off, pitch * 0.3, Colors.white.withValues(alpha: 0.13));
    final v = Curves.easeOut.transform(t.value);
    bulbs(dying, 1 - v);
    bulbs(lit, 1);
    bulbs(on, v, 1 + 0.6 * sin(pi * v));
  }

  @override
  bool shouldRepaint(_MahyaPainter old) => old.to != to || old.from != from;
}
