import 'package:timezone/timezone.dart' as tz;

/// Vakit sırası uygulamanın her yerinde aynıdır.
const prayerNames = ['İmsak', 'Güneş', 'Öğle', 'İkindi', 'Akşam', 'Yatsı'];
const imsak = 0;
const aksam = 4;
const ramadanMonth = 9;

/// Türkiye vakitleri, telefonun saat diliminden bağımsız yorumlanır.
tz.Location get turkey => tz.getLocation('Europe/Istanbul');

String dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class PrayerDay {
  const PrayerDay({
    required this.date,
    required this.times,
    required this.hijriDay,
    required this.hijriMonth,
    required this.hijriYear,
    this.approximate = false,
  });

  /// yyyy-MM-dd
  final String date;

  /// [prayerNames] sırasıyla altı adet HH:mm
  final List<String> times;
  final int hijriDay, hijriMonth, hijriYear;

  /// Diyanet verisi değil, astronomik hesap.
  final bool approximate;

  bool get isRamadan => hijriMonth == ramadanMonth;
  DateTime get day => DateTime.parse(date);

  tz.TZDateTime at(int prayer) {
    final d = day;
    final hm = times[prayer].split(':');
    return tz.TZDateTime(
      turkey,
      d.year,
      d.month,
      d.day,
      int.parse(hm[0]),
      int.parse(hm[1]),
    );
  }

  Map<String, dynamic> toJson() => {
    'd': date,
    't': times,
    'h': [hijriDay, hijriMonth, hijriYear],
    'a': approximate,
  };

  factory PrayerDay.fromJson(Map<String, dynamic> j) {
    final h = (j['h'] as List).cast<int>();
    return PrayerDay(
      date: j['d'] as String,
      times: (j['t'] as List).cast<String>(),
      hijriDay: h[0],
      hijriMonth: h[1],
      hijriYear: h[2],
      approximate: j['a'] as bool? ?? false,
    );
  }
}

typedef NextPrayer = ({PrayerDay day, int prayer, tz.TZDateTime time});

/// [now] sonrasındaki ilk vakit. Yatsıdan sonra ertesi günün imsakına geçer.
NextPrayer? nextPrayer(List<PrayerDay> days, DateTime now) {
  for (final day in days) {
    for (var i = 0; i < prayerNames.length; i++) {
      final time = day.at(i);
      if (time.isAfter(now)) return (day: day, prayer: i, time: time);
    }
  }
  return null;
}

String countdownLabel(NextPrayer n) => switch (n.prayer) {
  0 => n.day.isRamadan ? 'Sahurun bitmesine' : 'İmsaka',
  1 => 'Güneşe',
  2 => 'Öğleye',
  3 => 'İkindiye',
  4 => n.day.isRamadan ? 'İftara' : 'Akşama',
  _ => 'Yatsıya',
};

class Place {
  const Place({
    required this.id,
    required this.province,
    required this.district,
    required this.lat,
    required this.lon,
  });

  /// Diyanet ilçe numarası
  final String id;
  final String province, district;

  /// GPS kullanıldıysa cihazın, yoksa il merkezinin koordinatı
  final double lat, lon;

  bool get isCentre => province == district;
  String get label => isCentre ? province : '$district, $province';

  Place withPosition(double lat, double lon) =>
      Place(id: id, province: province, district: district, lat: lat, lon: lon);

  Map<String, dynamic> toJson() => {
    'id': id,
    'province': province,
    'district': district,
    'lat': lat,
    'lon': lon,
  };

  factory Place.fromJson(Map<String, dynamic> j) => Place(
    id: j['id'] as String,
    province: j['province'] as String,
    district: j['district'] as String,
    lat: (j['lat'] as num).toDouble(),
    lon: (j['lon'] as num).toDouble(),
  );
}

class Settings {
  Settings();

  bool iftarSoon = true;
  int iftarSoonMinutes = 60;
  bool iftarNow = true;
  bool sahurSoon = true;
  int sahurSoonMinutes = 45;

  /// İftar ve sahur bildirimleri yalnızca Ramazan'da gelsin.
  bool ramadanOnly = true;
  List<bool> prayers = List.filled(6, true);
  bool daily = true;

  /// Günde kaç ayet, hadis veya dua
  int dailyCount = 5;
  bool religiousDays = true;

  /// Vakitler bildirim panelinde sürekli dursun.
  bool panel = true;

  Map<String, dynamic> toJson() => {
    'iftarSoon': iftarSoon,
    'iftarSoonMinutes': iftarSoonMinutes,
    'iftarNow': iftarNow,
    'sahurSoon': sahurSoon,
    'sahurSoonMinutes': sahurSoonMinutes,
    'ramadanOnly': ramadanOnly,
    'prayers': prayers,
    'daily': daily,
    'dailyCount': dailyCount,
    'religiousDays': religiousDays,
    'panel': panel,
  };

  factory Settings.fromJson(Map<String, dynamic> j) {
    final s = Settings();
    s.iftarSoon = j['iftarSoon'] as bool? ?? s.iftarSoon;
    s.iftarSoonMinutes = j['iftarSoonMinutes'] as int? ?? s.iftarSoonMinutes;
    s.iftarNow = j['iftarNow'] as bool? ?? s.iftarNow;
    s.sahurSoon = j['sahurSoon'] as bool? ?? s.sahurSoon;
    s.sahurSoonMinutes = j['sahurSoonMinutes'] as int? ?? s.sahurSoonMinutes;
    s.ramadanOnly = j['ramadanOnly'] as bool? ?? s.ramadanOnly;
    s.prayers = (j['prayers'] as List?)?.cast<bool>().toList() ?? s.prayers;
    s.daily = j['daily'] as bool? ?? s.daily;
    s.dailyCount = j['dailyCount'] as int? ?? s.dailyCount;
    s.religiousDays = j['religiousDays'] as bool? ?? s.religiousDays;
    s.panel = j['panel'] as bool? ?? s.panel;
    return s;
  }
}

/// Kaydedilmiş bir zikir
class DhikrRecord {
  const DhikrRecord(this.name, this.count, this.at);

  final String name;
  final int count;
  final DateTime at;

  Map<String, dynamic> toJson() => {
    'n': name,
    'c': count,
    't': at.millisecondsSinceEpoch,
  };

  factory DhikrRecord.fromJson(Map<String, dynamic> j) => DhikrRecord(
    j['n'] as String,
    j['c'] as int,
    DateTime.fromMillisecondsSinceEpoch(j['t'] as int),
  );
}
