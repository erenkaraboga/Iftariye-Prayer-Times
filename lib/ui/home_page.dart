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
import 'ticker_text.dart';
import 'weather_icon.dart';

const hijriMonths = [
  'Muharrem',
  'Safer',
  'Rebiülevvel',
  'Rebiülahir',
  'Cemaziyelevvel',
  'Cemaziyelahir',
  'Recep',
  'Şaban',
  'Ramazan',
  'Şevval',
  'Zilkade',
  'Zilhicce',
];

/// Her şey tek ekranda, kaydırmadan: üstte tarih ve hava, ortada geri sayım,
/// caminin altında altı vakit. Yalnızca çok kısa ekranlarda kayar.
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.state});

  final AppState state;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  late final _sky = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 30),
  );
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = SkyLook.at(s.today, s.now);
    return Theme(
      data: mahyaTheme(),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: Material(
          color: look.ground,
          child: LayoutBuilder(
            builder: (context, box) => _layout(context, box.biggest, look),
          ),
        ),
      ),
    );
  }

  Widget _layout(BuildContext context, Size size, SkyLook look) {
    final pad = MediaQuery.paddingOf(context);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    // Geniş ekranda içerik ortada toplanır, gökyüzü kenarlara uzanır.
    final width = min(size.width, 560.0);
    final now = s.now;
    final next = nextPrayer(s.days, now);
    final today = s.today;
    final date = todayInTurkey(now);

    const header = 48.0;
    final dateH = 50 * scale, tickerH = 46 * scale, labelH = 46 * scale;
    final rope = width * 0.91;
    final countH = MahyaCountdown.heightFor(rope), unitsH = 28 * scale;
    final rowH = 64 * scale;
    final gridH = rowH * 2 + 10;
    final eventH = 44 * scale;
    const minScene = 84.0;
    final above = pad.top + header + dateH + tickerH + labelH;
    final fixed = above + countH + unitsH + gridH + pad.bottom + 10;
    final showEvent = fixed + eventH + minScene <= size.height;
    final forecast = [
      ...?s.weather?.days.where((d) => d.date.compareTo(dateKey(date)) >= 0),
    ];
    final forecastH = 92 * scale;
    final showForecast =
        forecast.length > 1 &&
        fixed + eventH + forecastH + minScene <= size.height;
    final below = (showEvent ? eventH : 0) + (showForecast ? forecastH : 0.0);
    final height = max(size.height, fixed + minScene + below);
    final skyH = height - gridH - pad.bottom - 10 - below;

    final scene = SizedBox(
      width: size.width,
      height: height,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: skyH,
            child: RepaintBoundary(
              child: CustomPaint(
                painter: SkyPainter(
                  look,
                  _sky,
                  ropeY: above / skyH,
                  arcTop: (above + countH + unitsH + 26) / skyH,
                  rope: rope,
                  weather: s.weather?.sky ?? Sky.clear,
                ),
              ),
            ),
          ),
          Positioned(
            top: pad.top,
            left: (size.width - width) / 2,
            width: width,
            bottom: pad.bottom + 10,
            child: Column(
              children: [
                SizedBox(height: header, child: _header(context)),
                SizedBox(height: dateH, child: _dateLine(date, today, now)),
                SizedBox(height: tickerH, child: _ticker(context, date, now)),
                if (next != null) ...[
                  SizedBox(height: labelH, child: _label(next)),
                  SizedBox(
                    width: rope,
                    height: countH,
                    child: MahyaCountdown(remaining: next.time.difference(now)),
                  ),
                  SizedBox(width: rope, height: unitsH, child: _units(rope)),
                ] else
                  Expanded(child: _empty()),
                const Spacer(),
                if (today != null)
                  SizedBox(
                    height: gridH,
                    child: _PrayerGrid(
                      day: today,
                      now: now,
                      next: next?.day.date == today.date ? next?.prayer : null,
                    ),
                  ),
                if (showForecast)
                  Container(
                    height: forecastH,
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                    child: ForecastStrip(days: forecast, today: dateKey(date)),
                  ),
                if (showEvent)
                  SizedBox(height: eventH, child: _event(date, today)),
              ],
            ),
          ),
        ],
      ),
    );
    return height > size.height ? SingleChildScrollView(child: scene) : scene;
  }

  Widget _header(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 10, right: 6),
    child: Row(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              onPressed: () => showPlacePicker(context, s),
              icon: const Icon(Icons.place, size: 21),
              label: Text(
                s.place?.label ?? 'Konum seç',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Ayarlar',
          color: Colors.white,
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => SettingsPage(state: s))),
          icon: const Icon(Icons.tune),
        ),
      ],
    ),
  );

  Widget _dateLine(DateTime date, PrayerDay? today, DateTime now) {
    const big = TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      color: Colors.white,
    );
    const small = TextStyle(fontSize: 15, color: Color(0xFFE3E8FF));
    final w = s.weather;
    final evening = w != null && today != null && today.at(aksam).isAfter(now)
        ? w.at(today.date, today.times[aksam])
        : null;
    Widget pair(CrossAxisAlignment side, String a, String? b) => Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: side,
      children: [
        Text(a, style: big, maxLines: 1, overflow: TextOverflow.ellipsis),
        if (b != null)
          Text(b, style: small, maxLines: 1, overflow: TextOverflow.ellipsis),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Row(
        children: [
          Expanded(
            child: pair(
              CrossAxisAlignment.start,
              DateFormat('d MMMM EEEE', 'tr').format(date),
              today == null
                  ? null
                  : '${today.hijriDay} ${hijriMonths[today.hijriMonth - 1]} ${today.hijriYear}',
            ),
          ),
          if (w != null)
            pair(
              CrossAxisAlignment.end,
              '${w.temperature.round()}° ${w.label}',
              evening == null
                  ? null
                  : '${today!.isRamadan ? 'İftarda' : 'Akşam'} ${evening.round()}°',
            ),
        ],
      ),
    );
  }

  Widget _ticker(BuildContext context, DateTime date, DateTime now) {
    final t = now.toUtc().add(const Duration(hours: 3));
    final c = currentContent(
      dailyContent,
      date,
      t.hour * 60 + t.minute,
      s.settings.dailyCount,
    );
    return Semantics(
      button: true,
      hint: 'Büyük yazıyla aç',
      child: InkWell(
        onTap: () => showContent(context, c),
        child: ColoredBox(
          color: const Color(0x4D0A0F30),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TickerText(
              text: '${c.text}  (${c.source})',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Mahya.bulbCore,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(NextPrayer next) => Align(
    alignment: Alignment.bottomCenter,
    child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      child: FittedBox(
        key: ValueKey(next.time),
        child: Text(
          '${countdownLabel(next)} kalan',
          style: const TextStyle(
            fontFamily: Mahya.display,
            fontSize: 31,
            height: 1.15,
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
        ),
      ),
    ),
  );

  Widget _units(double width) => ExcludeSemantics(
    child: Stack(
      children: [
        for (final (i, text) in ['saat', 'dakika', 'saniye'].indexed)
          Positioned(
            left: MahyaCountdown.centers[i] * width - 50,
            width: 100,
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
      ],
    ),
  );

  Widget _event(DateTime date, PrayerDay? today) {
    final upcoming = religiousDays.where(
      (r) => r.date.compareTo(dateKey(date)) >= 0,
    );
    final String text;
    if (today?.approximate ?? false) {
      text = 'Hesaplanan vakitler, birkaç dakika farklı olabilir';
    } else if (s.offline) {
      text = 'İnternet yok, kayıtlı vakitler gösteriliyor';
    } else if (upcoming.isEmpty) {
      return const SizedBox.shrink();
    } else {
      final r = upcoming.first;
      final left = daysBetween(date, r.day);
      text = left == 0
          ? '${r.isNight ? 'Bu gece' : 'Bugün'} ${r.name}'
          : '${r.name} $left gün sonra';
    }
    return Center(
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Mahya.bulb,
        ),
      ),
    );
  }

  Widget _empty() => Center(
    child: s.loading
        ? const CircularProgressIndicator(color: Mahya.bulb)
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Vakitler alınamadı',
                style: TextStyle(color: Colors.white, fontSize: 20),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: s.resume,
                child: const Text('Tekrar dene'),
              ),
            ],
          ),
  );
}

/// Altı vakit, iki sıra. Sıradaki vakit yanan bir lamba gibi dolu.
class _PrayerGrid extends StatelessWidget {
  const _PrayerGrid({required this.day, required this.now, required this.next});

  final PrayerDay day;
  final DateTime now;
  final int? next;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: Column(
      children: [
        for (final row in const [
          [0, 1, 2],
          [3, 4, 5],
        ])
          Expanded(child: Row(children: [for (final i in row) _cell(i)])),
      ],
    ),
  );

  Widget _cell(int i) {
    final on = i == next;
    final passed = !day.at(i).isAfter(now);
    final color = on
        ? Mahya.night
        : passed
        ? const Color(0xFFA9B3DC)
        : Colors.white;
    return Expanded(
      child: Semantics(
        selected: on,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          margin: const EdgeInsets.all(3),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? Mahya.bulb : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Mahya.bulb.withValues(alpha: on ? 0.45 : 0),
                blurRadius: 18,
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  i == aksam && day.isRamadan ? 'İftar' : prayerNames[i],
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.15,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
                Text(
                  day.times[i],
                  style: TextStyle(
                    fontSize: 25,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                    fontFeatures: tabular,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Akan yazının tamamı, büyük puntoyla.
void showContent(BuildContext context, DailyContent c) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: const Color(0xFF1A2354),
    builder: (context) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 4, 28, 40),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              c.title,
              style: const TextStyle(
                color: Mahya.bulb,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              c.text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 25,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              c.source,
              style: const TextStyle(color: Color(0xFFC3CBEE), fontSize: 17),
            ),
          ],
        ),
      ),
    ),
  );
}

int daysBetween(DateTime a, DateTime b) => DateTime.utc(
  b.year,
  b.month,
  b.day,
).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
