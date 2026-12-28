import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models.dart';

enum Sky { clear, cloudy, fog, rain, snow, storm }

/// WMO hava kodları (Open-Meteo)
(Sky, String) describeWeather(int code) => switch (code) {
  0 => (Sky.clear, 'Açık'),
  1 || 2 => (Sky.clear, 'Az bulutlu'),
  3 => (Sky.cloudy, 'Bulutlu'),
  45 || 48 => (Sky.fog, 'Sisli'),
  >= 51 && <= 57 => (Sky.rain, 'Çisenti'),
  >= 61 && <= 67 || >= 80 && <= 82 => (Sky.rain, 'Yağmurlu'),
  >= 71 && <= 77 || 85 || 86 => (Sky.snow, 'Karlı'),
  >= 95 => (Sky.storm, 'Fırtınalı'),
  _ => (Sky.cloudy, 'Bulutlu'),
};

/// [date] yyyy-MM-dd
typedef DayWeather = ({String date, int code, double max, double min});

class Weather {
  const Weather(this.temperature, this.code, this.hourly, this.days);

  final double temperature;
  final int code;

  /// yyyy-MM-ddTHH (Türkiye saati) → derece
  final Map<String, double> hourly;

  /// Bugünden başlayarak beş gün
  final List<DayWeather> days;

  Sky get sky => describeWeather(code).$1;
  String get label => describeWeather(code).$2;

  /// Verilen günün HH:mm vaktine en yakın saatin sıcaklığı
  double? at(String date, String time) {
    final hm = time.split(':').map(int.parse).toList();
    final hour = (hm[0] + (hm[1] >= 30 ? 1 : 0)).clamp(0, 23);
    return hourly['${date}T${hour.toString().padLeft(2, '0')}'];
  }

  factory Weather.parse(dynamic j) {
    final times = (j['hourly']['time'] as List).cast<String>();
    final temps = j['hourly']['temperature_2m'] as List;
    final daily = j['daily'];
    return Weather(
      (j['current']['temperature_2m'] as num).toDouble(),
      (j['current']['weather_code'] as num).toInt(),
      {
        for (var i = 0; i < times.length; i++)
          if (temps[i] != null)
            times[i].substring(0, 13): (temps[i] as num).toDouble(),
      },
      [
        for (final (i, date) in (daily['time'] as List).indexed)
          if (daily['weather_code'][i] != null &&
              daily['temperature_2m_max'][i] != null &&
              daily['temperature_2m_min'][i] != null)
            (
              date: date as String,
              code: (daily['weather_code'][i] as num).toInt(),
              max: (daily['temperature_2m_max'][i] as num).toDouble(),
              min: (daily['temperature_2m_min'][i] as num).toDouble(),
            ),
      ],
    );
  }
}

Future<Weather> fetchWeather(http.Client client, Place place) async {
  final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
    'latitude': place.lat.toStringAsFixed(2),
    'longitude': place.lon.toStringAsFixed(2),
    'current': 'temperature_2m,weather_code',
    'hourly': 'temperature_2m',
    'daily': 'weather_code,temperature_2m_max,temperature_2m_min',
    'forecast_days': '5',
    'timezone': 'Europe/Istanbul',
  });
  final r = await client.get(uri).timeout(const Duration(seconds: 10));
  if (r.statusCode != 200) {
    throw http.ClientException('HTTP ${r.statusCode}', uri);
  }
  return Weather.parse(jsonDecode(r.body));
}
