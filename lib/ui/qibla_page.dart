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
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: _aligned ? 1 : 0),
                      duration: const Duration(milliseconds: 500),
                      builder: (context, glow, _) => CustomPaint(
                        painter: _DialPainter(
                          heading: h ?? 0,
                          bearing: _bearing,
                          glow: glow,
                          ink: c.onSurface,
                          muted: c.outlineVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Semantics(
              liveRegion: _aligned,
              child: Text(message, style: t.textTheme.headlineMedium),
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

class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.heading,
    required this.bearing,
    required this.glow,
    required this.ink,
    required this.muted,
  });

  final double heading, bearing, glow;
  final Color ink, muted;

  @override
  void paint(Canvas canvas, Size size) {
    const rad = pi / 180;
    final c = size.center(Offset.zero);
    final r = size.shortestSide * 0.38;
    Offset at(double deg, double radius) =>
        c + Offset(sin(deg * rad), -cos(deg * rad)) * radius;

    if (glow > 0) {
      canvas.drawCircle(
        c,
        r * 1.3,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Mahya.bulb.withValues(alpha: 0.42 * glow),
              Mahya.bulb.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: r * 1.3)),
      );
    }
    // 72 ışıklık halka; hizalanınca kıbleden iki yana doğru yanar.
    final target = bearing - heading;
    for (var i = 0; i < 72; i++) {
      final a = i * 5 - heading;
      final away = ((a - target + 540) % 360 - 180).abs() / 180;
      final on = ((glow * 1.3 - away) / 0.3).clamp(0.0, 1.0);
      final p = at(a, r);
      final dot = i % 18 == 0 ? 4.5 : 2.6;
      if (on > 0) {
        canvas.drawCircle(
          p,
          dot * 2.6,
          Paint()..color = Mahya.bulb.withValues(alpha: 0.3 * on),
        );
      }
      canvas.drawCircle(
        p,
        dot,
        Paint()..color = Color.lerp(muted, const Color(0xFFF0B03C), on)!,
      );
    }
    for (final (deg, label) in [(0, 'K'), (90, 'D'), (180, 'G'), (270, 'B')]) {
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontFamily: Mahya.display,
            fontSize: 22,
            color: deg == 0 ? Mahya.coral : ink,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        at(deg - heading, r * 0.82) - tp.size.center(Offset.zero),
      );
    }
    // Telefonun baktığı yön
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy - r * 1.2)
        ..lineTo(c.dx - 9, c.dy - r * 1.2 - 15)
        ..lineTo(c.dx + 9, c.dy - r * 1.2 - 15)
        ..close(),
      Paint()..color = ink,
    );
    // Kâbe'ye uzanan çizgi
    canvas.drawLine(
      c,
      at(target, r * 0.5),
      Paint()
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = Color.lerp(Mahya.turquoise, const Color(0xFFF0B03C), glow)!,
    );
    canvas.drawCircle(c, 5, Paint()..color = ink);
    canvas
      ..save()
      ..translate(at(target, r * 0.62).dx, at(target, r * 0.62).dy)
      ..rotate(target * rad);
    final k = r * 0.13;
    final box = Rect.fromCenter(
      center: Offset.zero,
      width: k * 2,
      height: k * 2,
    );
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(box.inflate(1.5), const Radius.circular(4)),
        Paint()..color = const Color(0xFFB98A2E),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(3)),
        Paint()..color = const Color(0xFF14151F),
      )
      ..drawRect(
        Rect.fromLTWH(-k, -k * 0.5, k * 2, k * 0.3),
        Paint()..color = Mahya.bulb,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.heading != heading ||
      old.glow != glow ||
      old.ink != ink ||
      old.bearing != bearing;
}
