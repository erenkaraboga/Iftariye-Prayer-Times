import 'dart:math';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/weather.dart';
import 'theme.dart';

/// WMO koduna göre küçük, renkli hava simgesi.
class WeatherIcon extends StatelessWidget {
  const WeatherIcon(this.code, {super.key, this.size = 34});

  final int code;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _WeatherIconPainter(code));
}

class _WeatherIconPainter extends CustomPainter {
  _WeatherIconPainter(this.code);

  final int code;

  static const _drop = Color(0xFF7DB8FF);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 34);
    final sky = describeWeather(code).$1;
    if (code == 0) return _sun(canvas, const Offset(17, 17), 7.5);
    if (sky == Sky.clear) {
      _sun(canvas, const Offset(22.5, 11.5), 5.8);
      return _cloud(canvas, const Offset(-1, 3), const Color(0xFFF2F5FF));
    }
    if (sky == Sky.cloudy) {
      canvas
        ..save()
        ..translate(12, -1.5)
        ..scale(0.68);
      _cloud(canvas, Offset.zero, const Color(0xFF8D9ACB));
      canvas.restore();
      return _cloud(canvas, const Offset(-1, 2), const Color(0xFFE3E8FA));
    }
    _cloud(
      canvas,
      const Offset(0, -4),
      sky == Sky.storm ? const Color(0xFFB4BEE4) : const Color(0xFFE3E8FA),
    );
    final line = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.3
      ..color = _drop;
    switch (sky) {
      case Sky.rain:
        for (final x in [11.0, 17.5, 24.0]) {
          canvas.drawLine(Offset(x, 25), Offset(x - 2, 30.5), line);
        }
      case Sky.snow:
        for (final (x, y) in [(10.0, 26.5), (17.0, 30.0), (24.0, 26.5)]) {
          canvas.drawCircle(Offset(x, y), 1.9, Paint()..color = Colors.white);
        }
      case Sky.fog:
        line.color = const Color(0xFFAEB9E2);
        canvas
          ..drawLine(const Offset(7, 26), const Offset(27, 26), line)
          ..drawLine(const Offset(11, 30.5), const Offset(23, 30.5), line);
      default:
        canvas.drawPath(
          Path()
            ..moveTo(18.5, 19)
            ..lineTo(12.5, 27)
            ..lineTo(16.5, 27)
            ..lineTo(14.5, 33)
            ..lineTo(22, 24.5)
            ..lineTo(17.8, 24.5)
            ..close(),
          Paint()..color = Mahya.bulb,
        );
    }
  }

  void _sun(Canvas canvas, Offset c, double r) {
    final ray = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.2
      ..color = Mahya.bulb;
    for (var i = 0; i < 8; i++) {
      final d = Offset(cos(i * pi / 4), sin(i * pi / 4));
      canvas.drawLine(c + d * (r + 3), c + d * (r + 5.6), ray);
    }
    canvas.drawCircle(c, r, Paint()..color = Mahya.bulb);
  }

  void _cloud(Canvas canvas, Offset at, Color color) {
    final p = Paint()..color = color;
    canvas
      ..drawCircle(at + const Offset(11, 19), 6, p)
      ..drawCircle(at + const Offset(18, 14.5), 7.8, p)
      ..drawCircle(at + const Offset(25.5, 19.5), 5.5, p)
      ..drawRRect(
        RRect.fromLTRBR(
          at.dx + 5,
          at.dy + 17,
          at.dx + 31,
          at.dy + 25,
          const Radius.circular(4),
        ),
        p,
      );
  }

  @override
  bool shouldRepaint(_WeatherIconPainter old) => old.code != code;
}

/// Beş günlük tahmin, yan yana.
class ForecastStrip extends StatelessWidget {
  const ForecastStrip({super.key, required this.days, required this.today});

  final List<DayWeather> days;

  /// yyyy-MM-dd
  final String today;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final d in days)
        Expanded(
          child: Semantics(
            label:
                '${_name(d, 'EEEE')}, ${describeWeather(d.code).$2}, '
                'en yüksek ${d.max.round()}, en düşük ${d.min.round()} derece',
            excludeSemantics: true,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _name(d, 'E'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFCAD2F4),
                    ),
                  ),
                  const SizedBox(height: 3),
                  WeatherIcon(d.code),
                  const SizedBox(height: 3),
                  Text.rich(
                    TextSpan(
                      text: '${d.max.round()}°',
                      children: [
                        TextSpan(
                          text: ' ${d.min.round()}°',
                          style: const TextStyle(
                            fontWeight: FontWeight.w500,
                            color: Color(0xFFA9B3DC),
                          ),
                        ),
                      ],
                    ),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      fontFeatures: tabular,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );

  String _name(DayWeather d, String pattern) => d.date == today
      ? 'Bugün'
      : DateFormat(pattern, 'tr').format(DateTime.parse(d.date));
}
