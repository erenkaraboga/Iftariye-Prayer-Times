import 'dart:async';
import 'dart:math';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/daily_content.dart';
import '../data/religious_days.dart';
import '../data/weather.dart';
import '../models.dart';
import 'mahya_text.dart';
import 'place_picker.dart';
import 'settings_page.dart';
import 'sky.dart';
import 'theme.dart';

const hijriMonths = [
  'Muharrem', 'Safer', 'Rebiülevvel', 'Rebiülahir', 'Cemaziyelevvel',
  'Cemaziyelahir', 'Recep', 'Şaban', 'Ramazan', 'Şevval', 'Zilkade', 'Zilhicce',
];

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.state});

  final AppState state;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  late final _sky =
      AnimationController(vsync: this, duration: const Duration(seconds: 30));
  final _scroll = ScrollController();
  Timer? _tick;

  AppState get s => widget.state;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && TickerMode.valuesOf(context).enabled) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    reduceMotion(context) ? _sky.stop() : _sky.repeat();
  }

  @override
  void dispose() {
    _tick?.cancel();
    _sky.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = s.now;
    final look = SkyLook.at(s.today, now);
    final next = nextPrayer(s.days, now);
    final height =
        (MediaQuery.sizeOf(context).height * 0.6).clamp(400.0, 620.0);
    return Theme(
      data: mahyaTheme(Brightness.dark),
      child: ColoredBox(
        color: look.ground,
        child: ListView(
          controller: _scroll,
          padding: EdgeInsets.zero,
          children: [
            ClipRect(
              child: SizedBox(
                  height: height, child: _hero(context, look, next, height)),
            ),
            Material(
              color: look.ground,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 6, 24, 40),
                    // Ana ekran her temada koyudur; metinler de o temayı alsın.
                    child: Builder(
                        builder: (context) => _details(context, now, next)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hero(
      BuildContext context, SkyLook look, NextPrayer? next, double height) {
    const ropeY = 0.36;
    final width = MediaQuery.sizeOf(context).width;
    final top = MediaQuery.paddingOf(context).top;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Aşağı çekince gökyüzü boşluk bırakmadan, kaydırınca yavaşça iner.
        AnimatedBuilder(
          animation: _scroll,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: SkyPainter(look, _sky,
                  ropeY: ropeY, weather: s.weather?.sky ?? Sky.clear),
              size: Size(width, height),
            ),
          ),
          builder: (context, child) => Transform.translate(
            offset: Offset(
                0, _scroll.hasClients ? max(0, _scroll.offset) * 0.35 : 0),
            child: child,
          ),
        ),
        Positioned(
          top: top + 4,
          left: 12,
          right: 4,
          child: Row(
            children: [
              Flexible(
                child: TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  onPressed: () => showPlacePicker(context, s),
                  icon: const Icon(Icons.place_outlined, size: 20),
                  label: Text(s.place?.label ?? 'Konum seç',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Ayarlar',
                color: Colors.white,
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => SettingsPage(state: s))),
                icon: const Icon(Icons.tune),
              ),
            ],
          ),
        ),
        if (next != null) ...[
          Positioned(
            left: 48,
            right: 48,
            bottom: height * (1 - ropeY) + 6,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 600),
              child: Text(
                countdownLabel(next),
                key: ValueKey(next.time),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontFamily: Mahya.display,
                    fontSize: 32,
                    height: 1.1,
                    color: Colors.white),
              ),
            ),
          ),
          Positioned(
            left: width * 0.045,
            right: width * 0.045,
            top: height * (ropeY + 0.015),
            height: height * 0.2,
            child: MahyaCountdown(remaining: next.time.difference(s.now)),
          ),
        ] else
          Positioned(
            left: 48,
            right: 48,
            top: height * 0.38,
            child: s.loading
                ? const Center(
                    child: CircularProgressIndicator(color: Mahya.bulb))
                : Column(
                    children: [
                      const Text('Vakitler alınamadı',
                          style: TextStyle(color: Colors.white, fontSize: 20)),
                      const SizedBox(height: 12),
                      FilledButton(
                          onPressed: s.resume,
                          child: const Text('Tekrar dene')),
                    ],
                  ),
          ),
      ],
    );
  }

  Widget _details(BuildContext context, DateTime now, NextPrayer? next) {
    final t = Theme.of(context);
    final today = s.today;
    final date = todayInTurkey(now);
    final muted = t.colorScheme.onSurfaceVariant;
    final upcoming =
        religiousDays.where((r) => r.date.compareTo(dateKey(date)) >= 0);
    final daily = contentFor(dailyContent, date);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(DateFormat('d MMMM EEEE', 'tr').format(date),
                      style: t.textTheme.titleLarge),
                  if (today != null)
                    Text(
                        '${today.hijriDay} ${hijriMonths[today.hijriMonth - 1]} ${today.hijriYear}',
                        style: TextStyle(color: muted, fontSize: 15)),
                ],
              ),
            ),
            if (s.weather case final w?) _WeatherNow(weather: w, today: today, now: now),
          ],
        ),
        const SizedBox(height: 14),
        if (today != null)
          for (var i = 0; i < prayerNames.length; i++)
            _PrayerRow(
              name: i == aksam && today.isRamadan ? 'İftar' : prayerNames[i],
              time: today.times[i],
              passed: !today.at(i).isAfter(now),
              next: next?.day.date == today.date && next?.prayer == i,
              pulse: _sky,
            ),
        if (s.offline || (today?.approximate ?? false))
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              today?.approximate ?? false
                  ? 'Diyanet verisine ulaşılamadı. Hesaplanan vakitler birkaç dakika farklı olabilir.'
                  : 'Çevrimdışı. Kayıtlı vakitler gösteriliyor.',
              style: TextStyle(color: muted),
            ),
          ),
        const SizedBox(height: 34),
        if (upcoming.isNotEmpty) ...[
          _NextReligiousDay(day: upcoming.first, today: date),
          const SizedBox(height: 34),
        ],
        Text(daily.title,
            style: TextStyle(
                color: t.colorScheme.primary, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Text(daily.text,
            style: t.textTheme.titleLarge
                ?.copyWith(height: 1.4, fontWeight: FontWeight.w400)),
        const SizedBox(height: 8),
        Text(daily.source, style: TextStyle(color: muted)),
      ],
    );
  }
}

class _WeatherNow extends StatelessWidget {
  const _WeatherNow(
      {required this.weather, required this.today, required this.now});

  final Weather weather;
  final PrayerDay? today;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final d = today;
    final evening = d != null && d.at(aksam).isAfter(now)
        ? weather.at(d.date, d.times[aksam])
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text('${weather.temperature.round()}° ${weather.label}',
            style: t.textTheme.titleLarge),
        if (evening != null)
          Text('${d!.isRamadan ? 'İftarda' : 'Akşam'} ${evening.round()}°',
              style: TextStyle(
                  color: t.colorScheme.onSurfaceVariant, fontSize: 15)),
      ],
    );
  }
}

class _PrayerRow extends StatelessWidget {
  const _PrayerRow({
    required this.name,
    required this.time,
    required this.passed,
    required this.next,
    required this.pulse,
  });

  final String name, time;
  final bool passed, next;
  final Animation<double> pulse;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final color = next
        ? Mahya.bulb
        : passed
            ? c.onSurfaceVariant
            : c.onSurface;
    final style = TextStyle(
        fontSize: next ? 23 : 18,
        fontWeight: next ? FontWeight.w700 : FontWeight.w500,
        color: color,
        fontFeatures: tabular);
    return Semantics(
      selected: next,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: next ? 9 : 8),
        child: Row(
          children: [
            SizedBox(
              width: 34,
              height: 26,
              child: CustomPaint(painter: _BulbPainter(passed, next, pulse)),
            ),
            Expanded(
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 500),
                style: DefaultTextStyle.of(context).style.merge(style),
                child: Text(name),
              ),
            ),
            Text(time, style: style),
          ],
        ),
      ),
    );
  }
}

/// Geçen vakitlerin ışığı yanık, sıradakinin ışığı nefes alır.
class _BulbPainter extends CustomPainter {
  _BulbPainter(this.passed, this.next, this.t) : super(repaint: next ? t : null);

  final bool passed, next;
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(7, size.height / 2);
    if (next) {
      final p = 0.5 + 0.5 * sin(t.value * 2 * pi * 15);
      canvas.drawCircle(c, 9 + 5 * p,
          Paint()..color = Mahya.bulb.withValues(alpha: 0.28 - 0.14 * p));
      canvas.drawCircle(c, 5.5, Paint()..color = Mahya.bulbCore);
    } else if (passed) {
      canvas.drawCircle(
          c, 4, Paint()..color = Mahya.bulb.withValues(alpha: 0.65));
    } else {
      canvas.drawCircle(
          c,
          3.8,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = Colors.white.withValues(alpha: 0.5));
    }
  }

  @override
  bool shouldRepaint(_BulbPainter old) =>
      old.passed != passed || old.next != next;
}

class _NextReligiousDay extends StatelessWidget {
  const _NextReligiousDay({required this.day, required this.today});

  final ReligiousDay day;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final left = daysBetween(today, day.day);
    return Row(
      children: [
        Text(
          left == 0 ? (day.isNight ? 'Bu gece' : 'Bugün') : '$left',
          style: t.textTheme.headlineLarge
              ?.copyWith(color: const Color(0xFF6FD3CF), fontSize: left == 0 ? 26 : 44),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(left == 0 ? day.name : 'gün sonra ${day.name}',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w600)),
              Text(DateFormat('d MMMM EEEE', 'tr').format(day.day),
                  style: TextStyle(color: t.colorScheme.onSurfaceVariant)),
            ],
          ),
        ),
      ],
    );
  }
}

int daysBetween(DateTime a, DateTime b) => DateTime.utc(b.year, b.month, b.day)
    .difference(DateTime.utc(a.year, a.month, a.day))
    .inDays;
