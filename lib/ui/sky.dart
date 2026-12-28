import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/weather.dart';
import '../models.dart';
import 'theme.dart';

/// Günün bir anındaki gökyüzü.
class SkyLook {
  const SkyLook({
    required this.top,
    required this.mid,
    required this.horizon,
    required this.ground,
    required this.night,
    required this.sun,
    required this.moon,
    required this.hijriDay,
  });

  final Color top, mid, horizon, ground;

  /// 0 gündüz, 1 gece
  final double night;

  /// Yaydaki konum 0→1; ufkun altındaysa null
  final double? sun, moon;
  final int hijriDay;

  static const _night = (
    Color(0xFF070B26),
    Color(0xFF141C4F),
    Color(0xFF2E2F72),
    Color(0xFF080C24),
    1.0,
  );
  static const _dawn = (
    Color(0xFF161B4D),
    Color(0xFF5A3F7E),
    Color(0xFFE88C6F),
    Color(0xFF12143A),
    0.7,
  );
  static const _sunrise = (
    Color(0xFF2A4F92),
    Color(0xFF8D7BAE),
    Color(0xFFFFBE85),
    Color(0xFF1A2350),
    0.15,
  );
  static const _day = (
    Color(0xFF134A8E),
    Color(0xFF2C7DB8),
    Color(0xFF8CCBDC),
    Color(0xFF122C57),
    0.0,
  );
  static const _afternoon = (
    Color(0xFF1D4A8C),
    Color(0xFF4C7FB0),
    Color(0xFFF0CB8E),
    Color(0xFF162A54),
    0.0,
  );
  static const _dusk = (
    Color(0xFF231C58),
    Color(0xFF9B3F72),
    Color(0xFFFF9A5C),
    Color(0xFF170F38),
    0.45,
  );

  factory SkyLook.at(PrayerDay? day, DateTime now) {
    final t = now.toUtc().add(const Duration(hours: 3));
    final m = t.hour * 60 + t.minute + t.second / 60;
    double minute(int i) {
      final hm =
          (day?.times ??
                  const [
                    '05:30',
                    '07:00',
                    '13:00',
                    '16:30',
                    '19:00',
                    '20:30',
                  ])[i]
              .split(':');
      return int.parse(hm[0]) * 60.0 + int.parse(hm[1]);
    }

    final rise = minute(1), set = minute(4);
    final keys = [
      (0.0, _night),
      (minute(0) - 25, _night),
      (minute(0) + (rise - minute(0)) * 0.45, _dawn),
      (rise + 8, _sunrise),
      (rise + 85, _day),
      (minute(3), _day),
      (set - 50, _afternoon),
      (set + 6, _dusk),
      (max(minute(5), set + 30) + 10, _night),
      (1441.0, _night),
    ];
    var i = 0;
    while (i < keys.length - 2 && m >= keys[i + 1].$1) {
      i++;
    }
    final (a, b) = (keys[i], keys[i + 1]);
    final f = ((m - a.$1) / max(1, b.$1 - a.$1)).clamp(0.0, 1.0);
    Color mix(Color x, Color y) => Color.lerp(x, y, f)!;
    final up = m >= rise && m <= set;
    final nightLength = 1440 - (set - rise);
    return SkyLook(
      top: mix(a.$2.$1, b.$2.$1),
      mid: mix(a.$2.$2, b.$2.$2),
      horizon: mix(a.$2.$3, b.$2.$3),
      ground: mix(a.$2.$4, b.$2.$4),
      night: a.$2.$5 + (b.$2.$5 - a.$2.$5) * f,
      sun: up ? (m - rise) / (set - rise) : null,
      moon: up ? null : ((m - set + 1440) % 1440) / nightLength,
      hijriDay: day?.hijriDay ?? 4,
    );
  }
}

final _stars = () {
  final r = Random(9);
  return [
    for (var i = 0; i < 90; i++)
      (
        x: r.nextDouble(),
        y: pow(r.nextDouble(), 1.4) * 0.8,
        size: 0.5 + r.nextDouble() * 1.1,
        phase: r.nextDouble() * 2 * pi,
        speed: 1 + r.nextInt(4),
      ),
  ];
}();

/// Gökyüzü, güneş/ay ve cami silüeti. [time] 0→1 döner (30 sn).
class SkyPainter extends CustomPainter {
  SkyPainter(
    this.look,
    this.time, {
    this.ropeY = 0.3,
    this.arcTop = 0.59,
    this.rope,
    this.weather = Sky.clear,
  }) : super(repaint: time);

  final SkyLook look;
  final Animation<double> time;

  /// Mahya ipinin minarelere bağlandığı yükseklik (0-1)
  final double ropeY;

  /// Güneşin ve ayın çıktığı en yüksek nokta (0-1)
  final double arcTop;

  /// Minareler arası mesafe, piksel
  final double? rope;
  final Sky weather;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    canvas.clipRect(rect);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [look.top, look.mid, look.horizon],
          stops: const [0, 0.55, 0.95],
        ).createShader(rect),
    );
    _paintStars(canvas, size);

    Offset arc(double p) => Offset(
      w / 2 + min(w, 620) * (0.68 * p - 0.34),
      h * (0.96 - (0.96 - arcTop) * sin(pi * p)),
    );
    final sun = look.sun, moon = look.moon;
    if (sun != null) _paintSun(canvas, arc(sun), min(w, 560) * 0.055);
    if (moon != null) _paintMoon(canvas, arc(moon), min(w, 560) * 0.05);

    _paintClouds(canvas, size);

    // Uzak tepeler
    final hills = Path()..moveTo(0, h);
    for (var i = 0; i <= 40; i++) {
      final x = i / 40;
      hills.lineTo(
        w * x,
        h * (0.875 - 0.03 * sin(x * 7 + 1) - 0.018 * sin(x * 17)),
      );
    }
    hills
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      hills,
      Paint()..color = Color.lerp(look.ground, look.horizon, 0.32)!,
    );
    _paintCity(canvas, size);
    _paintBirds(canvas, size);
    _paintMosque(canvas, size);
    _paintFall(canvas, size);
  }

  void _paintStars(Canvas canvas, Size size) {
    if (look.night < 0.05) return;
    final p = Paint();
    for (final s in _stars) {
      final twinkle =
          0.55 + 0.45 * sin(time.value * 2 * pi * s.speed * 3 + s.phase);
      p.color = Colors.white.withValues(alpha: look.night * twinkle * 0.9);
      canvas.drawCircle(Offset(s.x * size.width, s.y * size.height), s.size, p);
    }
  }

  /// Bulutlar 30 saniyelik döngüde tam bir tur atar; geçiş dikişsizdir.
  void _paintClouds(Canvas canvas, Size size) {
    if (weather == Sky.clear) return;
    final w = size.width, h = size.height;
    final base = Color.lerp(look.mid, Colors.white, 0.25 * (1 - look.night))!;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = Color.lerp(
          look.mid,
          const Color(0xFF39415F),
          0.6,
        )!.withValues(alpha: weather == Sky.cloudy ? 0.22 : 0.38),
    );
    final p = Paint()..color = base.withValues(alpha: 0.42);
    for (var i = 0; i < 5; i++) {
      final drift = 0.04 * sin(2 * pi * (time.value + i * 0.21));
      final cx = w * (0.08 + i * 0.22 + drift);
      final cy = h * (0.64 + 0.07 * sin(i * 2.4));
      final r = w * (0.075 + 0.02 * (i % 3));
      final cloud = Path();
      for (final (dx, dy, k) in [
        (-1.3, 0.25, 0.7),
        (-0.5, -0.15, 1.0),
        (0.45, -0.3, 1.1),
        (1.35, 0.2, 0.75),
      ]) {
        cloud.addOval(
          Rect.fromCircle(
            center: Offset(cx + dx * r, cy + dy * r),
            radius: r * k,
          ),
        );
      }
      canvas.drawPath(cloud, p);
    }
    if (weather == Sky.fog) {
      canvas.drawRect(
        Rect.fromLTRB(0, h * 0.55, w, h),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: 0),
              Colors.white.withValues(alpha: 0.3),
            ],
          ).createShader(Rect.fromLTRB(0, h * 0.55, w, h)),
      );
    }
  }

  void _paintFall(Canvas canvas, Size size) {
    final snow = weather == Sky.snow;
    if (!snow && weather != Sky.rain && weather != Sky.storm) return;
    final p = Paint()
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: snow ? 0.75 : 0.34);
    for (final s in _stars) {
      final turns = snow ? 2 + s.speed : 22 + s.speed * 3;
      final y = (s.phase / (2 * pi) + time.value * turns) % 1 * size.height;
      final x = s.x * size.width;
      if (snow) {
        canvas.drawCircle(
          Offset(x + 9 * sin(time.value * 2 * pi * 6 + s.phase), y),
          s.size * 1.3,
          p,
        );
      } else {
        canvas.drawLine(Offset(x, y), Offset(x - 2.5, y + 13), p);
      }
    }
  }

  void _paintSun(Canvas canvas, Offset c, double r) {
    final breathe = 1 + 0.05 * sin(time.value * 2 * pi * 4);
    final halo = r * 4.6 * breathe;
    canvas.drawCircle(
      c,
      halo,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFE9B0).withValues(alpha: 0.65),
            const Color(0xFFFFD27A).withValues(alpha: 0.18),
            const Color(0x00FFD27A),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(Rect.fromCircle(center: c, radius: halo)),
    );
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFFFFF1C9));
  }

  /// Ay, hicri güne göre gerçek evresinde çizilir.
  void _paintMoon(Canvas canvas, Offset c, double r) {
    final halo = r * 4;
    canvas.drawCircle(
      c,
      halo,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFDDE4FF).withValues(alpha: 0.32),
            const Color(0x00DDE4FF),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: halo)),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()..color = Color.lerp(look.mid, Colors.white, 0.12)!,
    );
    final phase = (look.hijriDay / 29.53).clamp(0.03, 0.97);
    final waxing = phase < 0.5;
    final k = cos(2 * pi * phase); // 1 yeni ay, -1 dolunay
    final path = Path();
    for (var i = 0; i <= 24; i++) {
      final a = -pi / 2 + pi * i / 24;
      final p = Offset(cos(a) * r, sin(a) * r);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    for (var i = 24; i >= 0; i--) {
      final a = -pi / 2 + pi * i / 24;
      path.lineTo(cos(a) * r * k, sin(a) * r);
    }
    path.close();
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(-0.35)
      ..scale(waxing ? 1 : -1, 1)
      ..drawPath(path, Paint()..color = const Color(0xFFF6F1DC))
      ..restore();
  }

  /// Ufukta, puslu ikinci bir şehir silueti
  void _paintCity(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Paint()..color = Color.lerp(look.ground, look.horizon, 0.2)!;
    final k = min(w, 620.0);
    for (final (x, s) in [(0.17, 1.0), (0.3, 0.6), (0.71, 0.65), (0.85, 1.1)]) {
      final c = Offset(w * x, h * 0.925), r = k * 0.045 * s;
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), pi, pi, true, p);
      for (final side in [-1.35, 1.35]) {
        final mx = c.dx + r * side;
        canvas.drawPath(
          Path()
            ..moveTo(mx - 1.6, h)
            ..lineTo(mx - 1.6, c.dy - r * 1.5)
            ..lineTo(mx, c.dy - r * 2.1)
            ..lineTo(mx + 1.6, c.dy - r * 1.5)
            ..lineTo(mx + 1.6, h)
            ..close(),
          p,
        );
      }
      canvas.drawRect(
        Rect.fromLTRB(c.dx - r * 1.5, c.dy, c.dx + r * 1.5, h),
        p,
      );
    }
  }

  /// Gündüz martılar geçer.
  void _paintBirds(Canvas canvas, Size size) {
    final alpha = 1 - look.night * 3;
    if (alpha <= 0 || weather == Sky.rain || weather == Sky.storm) return;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.85 * alpha);
    for (var i = 0; i < 5; i++) {
      final x = ((time.value + i * 0.045 + (i > 2 ? 0.4 : 0)) % 1) * 1.2 - 0.1;
      final y =
          arcTop +
          (0.9 - arcTop) * (0.2 + 0.09 * (i * 2 % 5)) +
          0.008 * sin(time.value * 2 * pi * 3 + i);
      final flap = 3.5 * sin(time.value * 2 * pi * (26 + i * 3));
      final c = Offset(x * size.width, y * size.height), s = 5.0 + i % 3;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx - s, c.dy - flap)
          ..quadraticBezierTo(c.dx - s * 0.4, c.dy - 2, c.dx, c.dy)
          ..quadraticBezierTo(c.dx + s * 0.4, c.dy - 2, c.dx + s, c.dy - flap),
        p,
      );
    }
  }

  void _paintMosque(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final body = Paint()..color = look.ground;
    void dome(double cx, double base, double r) {
      final path = Path()
        ..moveTo(cx - r, base)
        ..cubicTo(
          cx - r * 1.02,
          base - r * 0.72,
          cx - r * 0.45,
          base - r * 0.98,
          cx,
          base - r * 1.12,
        )
        ..cubicTo(
          cx + r * 0.45,
          base - r * 0.98,
          cx + r * 1.02,
          base - r * 0.72,
          cx + r,
          base,
        )
        ..close();
      canvas.drawPath(path, body);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(cx, base - r * 1.2),
          width: 1.6,
          height: r * 0.3,
        ),
        body,
      );
      canvas.drawCircle(Offset(cx, base - r * 1.36), 2.2, body);
    }

    final u = min(min(w, 620.0), h * (1 - arcTop) * 2.6);
    final cx = w / 2;
    dome(cx, h * 0.915, u * 0.15);
    canvas.drawRect(
      Rect.fromLTRB(cx - u * 0.165, h * 0.912, cx + u * 0.165, h),
      body,
    );
    for (final s in [-1, 1]) {
      dome(cx + s * u * 0.2, h * 0.95, u * 0.075);
      dome(cx + s * u * 0.31, h * 0.968, u * 0.05);
    }
    canvas.drawRect(
      Rect.fromLTRB(cx - u * 0.36, h * 0.948, cx + u * 0.36, h),
      body,
    );
    canvas.drawRect(Rect.fromLTRB(0, h * 0.965, w, h + 1), body);

    // Minareler: mahya ipi şerefelerin hizasında bağlanır.
    for (final x in [
      cx - (rope ?? w * 0.91) / 2,
      cx + (rope ?? w * 0.91) / 2,
    ]) {
      final top = h * ropeY;
      final t = min(w, 560) * 0.0105;
      canvas.drawRect(Rect.fromLTRB(x - t, top, x + t, h), body);
      canvas.drawPath(
        Path()
          ..moveTo(x - t * 1.25, top)
          ..lineTo(x, top - h * 0.085)
          ..lineTo(x + t * 1.25, top)
          ..close(),
        body,
      );
      for (final y in [0.09, 0.27]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(x, top + h * y),
              width: t * 4,
              height: h * 0.012,
            ),
            const Radius.circular(1.5),
          ),
          body,
        );
      }
      canvas.drawRect(
        Rect.fromLTRB(x - t * 1.7, h * 0.8, x + t * 1.7, h),
        body,
      );
    }

    // Akşam olunca pencereler yanar.
    final glow = ((look.night - 0.25) / 0.5).clamp(0.0, 1.0);
    if (glow > 0) {
      final light = Paint()..color = Mahya.bulb.withValues(alpha: 0.85 * glow);
      for (var i = -3; i <= 3; i++) {
        final r = Rect.fromCenter(
          center: Offset(cx + i * u * 0.042, h * 0.942),
          width: u * 0.013,
          height: h * 0.022,
        );
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            r,
            topLeft: const Radius.circular(9),
            topRight: const Radius.circular(9),
          ),
          light,
        );
      }
    }
  }

  @override
  bool shouldRepaint(SkyPainter old) =>
      old.look != look ||
      old.weather != weather ||
      old.ropeY != ropeY ||
      old.arcTop != arcTop;
}
