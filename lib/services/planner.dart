import 'package:timezone/timezone.dart' as tz;

import '../data/daily_content.dart';
import '../data/religious_days.dart';
import '../models.dart';

enum Channel { iftar, prayer, daily }

class Planned {
  const Planned(this.when, this.title, this.body, this.channel, {this.countTo});

  final tz.TZDateTime when;
  final String title, body;
  final Channel channel;

  /// Doluysa bildirim kilit ekranında bu ana canlı geri sayar.
  final tz.TZDateTime? countTo;
}

/// Eldeki günler için gönderilecek bildirimler, zamana göre sıralı.
List<Planned> planNotifications({
  required List<PrayerDay> days,
  required Settings settings,
  required List<DailyContent> content,
  required DateTime now,
  required int limit,
}) {
  final s = settings;
  final out = <Planned>[];
  for (final day in days) {
    final fasting = day.isRamadan || !s.ramadanOnly;
    final evening = day.isRamadan ? 'İftar' : 'Akşam';
    if (fasting && s.iftarSoon) {
      final at = day.at(aksam);
      out.add(
        Planned(
          at.subtract(Duration(minutes: s.iftarSoonMinutes)),
          '${evening == 'İftar' ? 'İftara' : 'Akşama'} ${durationText(s.iftarSoonMinutes)} kaldı',
          '$evening vakti ${day.times[aksam]}',
          Channel.iftar,
          countTo: at,
        ),
      );
    }
    if (fasting && s.sahurSoon) {
      final at = day.at(imsak);
      out.add(
        Planned(
          at.subtract(Duration(minutes: s.sahurSoonMinutes)),
          'İmsaka ${durationText(s.sahurSoonMinutes)} kaldı',
          'Sahur ${day.times[imsak]} vaktinde bitiyor',
          Channel.iftar,
          countTo: at,
        ),
      );
    }
    final iftarNotice = fasting && s.iftarNow;
    if (iftarNotice) {
      out.add(
        Planned(
          day.at(aksam),
          day.isRamadan ? 'İftar vakti' : 'Akşam vakti',
          day.isRamadan
              ? 'Hayırlı iftarlar, Allah kabul etsin.'
              : 'Akşam ezanı okunuyor (${day.times[aksam]})',
          Channel.iftar,
        ),
      );
    }
    for (var i = 0; i < prayerNames.length; i++) {
      if (!s.prayers[i] || (i == aksam && iftarNotice)) continue;
      out.add(
        Planned(
          day.at(i),
          '${prayerNames[i]} vakti girdi',
          'Saat ${day.times[i]}',
          Channel.prayer,
        ),
      );
    }
    final d = day.day;
    if (s.daily && content.isNotEmpty) {
      for (final (slot, minute) in contentMinutes(d, s.dailyCount).indexed) {
        final c = contentFor(content, d, slot, s.dailyCount);
        out.add(
          Planned(
            tz.TZDateTime(
              turkey,
              d.year,
              d.month,
              d.day,
              minute ~/ 60,
              minute % 60,
            ),
            c.title,
            '${c.text}\n${c.source}',
            Channel.daily,
          ),
        );
      }
    }
    if (s.religiousDays) {
      for (final r in religiousDays.where((r) => r.date == day.date)) {
        out.add(
          Planned(
            tz.TZDateTime(turkey, d.year, d.month, d.day, 8, 45),
            r.isNight ? 'Bu gece: ${r.name}' : 'Bugün: ${r.name}',
            r.note ?? 'Hayırlı olsun.',
            Channel.daily,
          ),
        );
      }
    }
  }
  out.removeWhere((p) => !p.when.isAfter(now));
  out.sort((a, b) => a.when.compareTo(b.when));
  return out.take(limit).toList();
}

String durationText(int minutes) =>
    minutes % 60 == 0 ? '${minutes ~/ 60} saat' : '$minutes dakika';
