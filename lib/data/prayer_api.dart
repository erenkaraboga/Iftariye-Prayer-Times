import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models.dart';
import 'weather.dart';

class PrayerApi {
  PrayerApi([http.Client? client]) : _client = client ?? http.Client();

  final http.Client _client;

  Future<dynamic> _get(Uri uri) async {
    final r = await _client.get(uri).timeout(const Duration(seconds: 12));
    if (r.statusCode != 200) {
      throw http.ClientException('HTTP ${r.statusCode}', uri);
    }
    return jsonDecode(utf8.decode(r.bodyBytes));
  }

  Future<Weather> weather(Place place) => fetchWeather(_client, place);

  /// Diyanet'in yayımladığı yaklaşık bir aylık vakitler.
  Future<List<PrayerDay>> diyanet(Place place) async => parseDiyanet(
    await _get(Uri.https('ezanvakti.emushaf.net', '/vakitler/${place.id}')),
  );

  /// Diyanet yöntemiyle hesaplanmış bir miladi ay.
  Future<List<PrayerDay>> calculated(Place place, int year, int month) async =>
      parseAladhan(
        await _get(
          Uri.https('api.aladhan.com', '/v1/calendar/$year/$month', {
            // Konumun tamı gerekmez; iki ondalık (~1 km) yeterli.
            'latitude': place.lat.toStringAsFixed(2),
            'longitude': place.lon.toStringAsFixed(2),
            'method': '13',
            'timezonestring': 'Europe/Istanbul',
          }),
        ),
      );

  /// Önce Diyanet; ulaşılamazsa bu ay ve gelecek ayın hesaplanmış vakitleri.
  Future<List<PrayerDay>> load(Place place, DateTime today) async {
    try {
      final days = await diyanet(place);
      if (days.any((d) => d.date == dateKey(today))) return days;
    } catch (_) {
      // Yedek kaynağa geçilir; o da başarısızsa hata aşağıdan yükselir.
    }
    final next = DateTime(today.year, today.month + 1);
    final months = await Future.wait([
      calculated(place, today.year, today.month),
      calculated(place, next.year, next.month),
    ]);
    return months.expand((m) => m).toList();
  }
}

String _checkTime(String s) {
  if (!RegExp(r'^\d{2}:\d{2}$').hasMatch(s)) {
    throw FormatException('Geçersiz vakit', s);
  }
  return s;
}

List<PrayerDay> parseDiyanet(dynamic json) {
  final days = [
    for (final d in json as List)
      () {
        final date = (d['MiladiTarihKisa'] as String).split('.');
        final hijri = (d['HicriTarihKisa'] as String)
            .split('.')
            .map(int.parse)
            .toList();
        return PrayerDay(
          date:
              '${date[2]}-${date[1].padLeft(2, '0')}-${date[0].padLeft(2, '0')}',
          times: [
            for (final k in [
              'Imsak',
              'Gunes',
              'Ogle',
              'Ikindi',
              'Aksam',
              'Yatsi',
            ])
              _checkTime(d[k] as String),
          ],
          hijriDay: hijri[0],
          hijriMonth: hijri[1],
          hijriYear: hijri[2],
        );
      }(),
  ];
  return days..sort((a, b) => a.date.compareTo(b.date));
}

List<PrayerDay> parseAladhan(dynamic json) => [
  for (final d in json['data'] as List)
    () {
      final g = (d['date']['gregorian']['date'] as String).split('-');
      final h = d['date']['hijri'];
      return PrayerDay(
        date: '${g[2]}-${g[1]}-${g[0]}',
        times: [
          // Aladhan'ın "Imsak" alanı 10 dk erkendir; Diyanet imsakı Fajr'dır.
          for (final k in [
            'Fajr',
            'Sunrise',
            'Dhuhr',
            'Asr',
            'Maghrib',
            'Isha',
          ])
            _checkTime((d['timings'][k] as String).split(' ').first),
        ],
        hijriDay: int.parse(h['day'] as String),
        hijriMonth: h['month']['number'] as int,
        hijriYear: int.parse(h['year'] as String),
        approximate: true,
      );
    }(),
];
