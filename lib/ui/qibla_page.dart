import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../services/qibla.dart';
import 'theme.dart';

class QiblaPage extends StatefulWidget {
  const QiblaPage({super.key, required this.state, required this.active});

  final AppState state;

  /// Sensör yalnızca sekme açıkken çalışır.
  final bool active;

  @override
  State<QiblaPage> createState() => _QiblaPageState();
}

class _QiblaPageState extends State<QiblaPage> {
  StreamSubscription<double>? _sub;

  /// Kesintisiz (sarmayan) ve yumuşatılmış yön
  double? _heading;
  bool _missing = false, _aligned = false;

  double get _bearing {
    final p = widget.state.place!;
    return qiblaBearing(p.lat, p.lon);
  }

  @override
  void initState() {
    super.initState();
    if (widget.active) _listen();
  }

  @override
  void didUpdateWidget(QiblaPage old) {
    super.didUpdateWidget(old);
    if (widget.active && _sub == null) _listen();
    if (!widget.active) {
      _sub?.cancel();
      _sub = null;
    }
  }

  void _listen() {
    final p = widget.state.place!;
    _sub = headings(p.lat, p.lon).listen(
      _onHeading,
      onError: (_) {
        if (mounted) setState(() => _missing = true);
      },
    );
  }

  void _onHeading(double value) {
    final old = _heading;
    final h = old == null ? value : old + _wrap(value - old) * 0.2;
    // Sınırda titremesin diye çıkış eşiği girişten geniş.
    final off = _wrap(_bearing - h).abs();
    final aligned = off < (_aligned ? 6 : 3);
    if (aligned && !_aligned) HapticFeedback.heavyImpact();
    setState(() {
      _heading = h;
      _missing = false;
      _aligned = aligned;
    });
  }

  static double _wrap(double d) => (d + 540) % 360 - 180;

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), c = t.colorScheme;
    final h = _heading;
    final diff = h == null ? null : _wrap(_bearing - h);
    final message = _missing
        ? 'Bu cihazda pusula sensörü yok'
        : diff == null
        ? 'Pusula bekleniyor'
        : _aligned
        ? 'Kıbleye dönüksünüz'
        : '${diff.abs().round()}° ${diff > 0 ? 'sağa' : 'sola'} dönün';
    return Scaffold(
      appBar: AppBar(title: const Text('Kıble')),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: _aligned ? 1 : 0),
                      duration: const Duration(milliseconds: 500),
                      builder: (context, glow, _) => Compass(
                        heading: h ?? 0,
                        bearing: _bearing,
                        glow: glow,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Semantics(
              liveRegion: _aligned,
              child: Text(
                message,
                style: t.textTheme.headlineMedium?.copyWith(
                  fontSize: 30,
                  color: _aligned ? Mahya.bulb : null,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 0, 32, 32),
              child: Text(
                'Kuzeyden ${_bearing.round()}°, ${widget.state.place!.label}. '
                'Telefonu yere paralel tutun, metal eşyalardan uzak durun.',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.onSurfaceVariant, height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pirinç pusula. [glow] 1 olunca kıble bulunmuştur, çerçeve parlar.
class Compass extends StatelessWidget {
  const Compass({
    super.key,
    required this.heading,
    required this.bearing,
    required this.glow,
  });

  final double heading, bearing, glow;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      CustomPaint(painter: _CasePainter(glow)),
      Transform.rotate(
        angle: -heading * _rad,
        child: RepaintBoundary(
          child: CustomPaint(painter: _RosePainter(bearing)),
        ),
      ),
      CustomPaint(painter: _GlassPainter(glow)),
    ],
  );
}

const _rad = pi / 180;

/// Pusulanın dönmeyen gövdesi: pirinç çember ve lacivert kadran.
class _CasePainter extends CustomPainter {
  _CasePainter(this.glow);

  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * 0.44;
    canvas
      ..drawCircle(
        c + Offset(0, r * 0.05),
        r * 1.02,
        Paint()
          ..color = const Color(0xB3000208)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.08),
      )
      ..drawCircle(
        c,
        r * 1.02,
        Paint()
          ..color = Mahya.bulb.withValues(alpha: 0.55 * glow)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.12),
      );
    // Çevresi dönülünce ışık alan ve gölgede kalan yerleri olan pirinç
    const brass = [
      Color(0xFFF9E3A8),
      Color(0xFFB07E2C),
      Color(0xFF6E4914),
      Color(0xFFD9AC54),
      Color(0xFFFFF1C9),
      Color(0xFF9A6B22),
      Color(0xFF5E3D10),
      Color(0xFFC6963F),
      Color(0xFFF9E3A8),
    ];
    final box = Rect.fromCircle(center: c, radius: r);
    canvas
      ..drawCircle(
        c,
        r,
        Paint()
          ..shader = const SweepGradient(
            colors: brass,
            transform: GradientRotation(-pi * 0.7),
          ).createShader(box),
      )
      ..drawCircle(
        c,
        r * 0.925,
        Paint()
          ..shader = const SweepGradient(
            colors: brass,
            transform: GradientRotation(pi * 0.3),
          ).createShader(box),
      )
      ..drawCircle(
        c,
        r * 0.9,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(0, -0.25),
            radius: 1.1,
            colors: [Color(0xFF2B3A80), Color(0xFF151E4E), Color(0xFF090E2A)],
            stops: [0, 0.6, 1],
          ).createShader(box),
      );
  }

  @override
  bool shouldRepaint(_CasePainter old) => old.glow != glow;
}

/// Telefonla birlikte dönen gül: dereceler, yönler, yıldız ve kıble ibresi.
class _RosePainter extends CustomPainter {
  _RosePainter(this.bearing);

  final double bearing;

  static const _gold = Color(0xFFE0B765);

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide * 0.44;
    canvas.translate(size.width / 2, size.height / 2);

    for (var d = 0; d < 360; d += 3) {
      final major = d % 30 == 0, mid = d % 15 == 0;
      canvas
        ..save()
        ..rotate(d * _rad)
        ..drawLine(
          Offset(0, -r * 0.875),
          Offset(
            0,
            -r *
                (major
                    ? 0.8
                    : mid
                    ? 0.825
                    : 0.845),
          ),
          Paint()
            ..strokeWidth = r * (major ? 0.014 : 0.007)
            ..color = major ? _gold : const Color(0xFF9AA6DA),
        )
        ..restore();
      if (major && d % 90 != 0) {
        _text(canvas, '$d', d, r * 0.735, r * 0.072, const Color(0xFFC3CBEE));
      }
    }
    _star(canvas, r);
    for (final (d, label) in [(0, 'K'), (90, 'D'), (180, 'G'), (270, 'B')]) {
      _text(
        canvas,
        label,
        d,
        r * 0.7,
        r * 0.17,
        d == 0 ? const Color(0xFFFF7A66) : Colors.white,
      );
    }
    _needle(canvas, r);
  }

  /// Selçuklu yıldızı: iç içe geçen iki kare ve ışınları
  void _star(Canvas canvas, double r) {
    for (var i = 0; i < 16; i++) {
      final main = i.isEven;
      final len = r * (main ? (i % 4 == 0 ? 0.58 : 0.44) : 0.3);
      final half = r * (main ? 0.075 : 0.045);
      canvas
        ..save()
        ..rotate(i * pi / 8);
      for (final side in [-1.0, 1.0]) {
        canvas.drawPath(
          Path()
            ..moveTo(0, -len)
            ..lineTo(side * half, -half * 2)
            ..lineTo(0, 0)
            ..close(),
          Paint()
            ..color = side < 0
                ? const Color(0xFF55659F)
                : const Color(0xFF2C3972),
        );
      }
      canvas.restore();
    }
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.009
      ..color = _gold.withValues(alpha: 0.75);
    final half = r * 0.235;
    for (final a in [0.0, pi / 4]) {
      canvas
        ..save()
        ..rotate(a)
        ..drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: half * 2,
            height: half * 2,
          ),
          line,
        )
        ..restore();
    }
    canvas
      ..drawCircle(Offset.zero, r * 0.335, line)
      ..drawCircle(
        Offset.zero,
        r * 0.62,
        line..color = _gold.withValues(alpha: 0.3),
      );
  }

  void _needle(Canvas canvas, double r) {
    canvas
      ..save()
      ..rotate(bearing * _rad);
    final needle = Path()
      ..moveTo(0, -r * 0.4)
      ..lineTo(r * 0.062, 0)
      ..lineTo(0, r * 0.36)
      ..lineTo(-r * 0.062, 0)
      ..close();
    canvas.drawPath(
      needle.shift(Offset(r * 0.012, r * 0.02)),
      Paint()
        ..color = const Color(0x99000208)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.018),
    );
    for (final (side, front, back) in [
      (-1.0, const Color(0xFFFFE7A6), const Color(0xFFD5DBEC)),
      (1.0, const Color(0xFFD9962A), const Color(0xFF7F8AAE)),
    ]) {
      for (final (tip, color) in [(-r * 0.4, front), (r * 0.36, back)]) {
        canvas.drawPath(
          Path()
            ..moveTo(0, tip)
            ..lineTo(side * r * 0.062, 0)
            ..lineTo(0, 0)
            ..close(),
          Paint()..color = color,
        );
      }
    }
    canvas.translate(0, -r * 0.51);
    _kaaba(canvas, r * 0.1);
    canvas.restore();
  }

  void _kaaba(Canvas canvas, double k) {
    final box = Rect.fromLTRB(-k, -k, k, k);
    const gold = Color(0xFFF3C55F);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          box.inflate(k * 0.16),
          Radius.circular(k * 0.2),
        ),
        Paint()..color = gold,
      )
      ..drawRect(box, Paint()..color = const Color(0xFF111219))
      ..drawRect(
        Rect.fromLTRB(-k, -k * 0.58, k, -k * 0.26),
        Paint()..color = gold,
      )
      ..drawRect(
        Rect.fromLTRB(k * 0.12, k * 0.1, k * 0.58, k),
        Paint()..color = gold,
      );
  }

  static void _text(
    Canvas canvas,
    String text,
    int degree,
    double radius,
    double size,
    Color color,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: size > 20 ? Mahya.display : 'Figtree',
          fontSize: size,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas
      ..save()
      ..rotate(degree * _rad)
      ..translate(0, -radius);
    tp.paint(canvas, -tp.size.center(Offset.zero));
    canvas.restore();
    tp.dispose();
  }

  @override
  bool shouldRepaint(_RosePainter old) => old.bearing != bearing;
}

/// En üstte: orta pim, cam yansıması ve telefonun baktığı yön.
class _GlassPainter extends CustomPainter {
  _GlassPainter(this.glow);

  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * 0.44;
    final pin = Rect.fromCircle(center: c, radius: r * 0.05);
    canvas
      ..drawCircle(
        c,
        r * 0.05,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.4, -0.5),
            radius: 1.1,
            colors: [Color(0xFFFFF4D2), Color(0xFFC9963C), Color(0xFF5E3D10)],
          ).createShader(pin),
      )
      ..save()
      ..clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.9)))
      ..drawOval(
        Rect.fromCenter(
          center: c - Offset(0, r * 0.72),
          width: r * 1.9,
          height: r * 1.1,
        ),
        Paint()
          ..shader =
              const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x26FFFFFF), Color(0x05FFFFFF)],
              ).createShader(
                Rect.fromLTRB(0, c.dy - r, size.width, c.dy - r * 0.17),
              ),
      )
      ..restore()
      ..drawPath(
        Path()
          ..moveTo(c.dx, c.dy - r * 0.83)
          ..lineTo(c.dx - r * 0.07, c.dy - r * 1.03)
          ..lineTo(c.dx + r * 0.07, c.dy - r * 1.03)
          ..close(),
        Paint()
          ..color = Color.lerp(const Color(0xFFFF7A66), Colors.white, glow)!,
      );
  }

  @override
  bool shouldRepaint(_GlassPainter old) => old.glow != glow;
}
