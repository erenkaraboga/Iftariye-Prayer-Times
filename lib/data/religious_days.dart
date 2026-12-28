import '../models.dart';

class ReligiousDay {
  const ReligiousDay(this.date, this.name, {this.isNight = false, this.note});

  final String date, name;

  /// Kandil gibi akşamı idrak edilen günler
  final bool isNight;
  final String? note;
  DateTime get day => DateTime.parse(date);
}

/// Kaynak: Diyanet, 2027 dini günler tablosu
/// https://vakithesaplama.diyanet.gov.tr/icerik.php?icerik=154
/// Her yıl yeni takvim yayımlandığında genişletilmelidir.
const religiousDays = [
  ReligiousDay('2027-01-04', 'Miraç Kandili', isNight: true),
  ReligiousDay('2027-01-22', 'Berat Kandili', isNight: true),
  ReligiousDay(
    '2027-02-07',
    'İlk teravih',
    isNight: true,
    note: 'Bu gece ilk sahura kalkılır',
  ),
  ReligiousDay('2027-02-08', 'Ramazan başlangıcı', note: 'İlk oruç'),
  ReligiousDay('2027-03-05', 'Kadir Gecesi', isNight: true),
  ReligiousDay('2027-03-08', 'Ramazan Bayramı arifesi', note: 'Son oruç'),
  ReligiousDay('2027-03-09', 'Ramazan Bayramı', note: '9–11 Mart'),
  ReligiousDay('2027-05-15', 'Kurban Bayramı arifesi'),
  ReligiousDay('2027-05-16', 'Kurban Bayramı', note: '16–19 Mayıs'),
  ReligiousDay('2027-06-06', 'Hicri yılbaşı', note: '1 Muharrem 1449'),
  ReligiousDay('2027-06-15', 'Aşure Günü'),
  ReligiousDay('2027-08-13', 'Mevlid Kandili', isNight: true),
  ReligiousDay('2027-11-29', 'Üç ayların başlangıcı'),
  ReligiousDay('2027-12-02', 'Regaib Kandili', isNight: true),
  ReligiousDay('2027-12-24', 'Miraç Kandili', isNight: true),
];

/// Bilinen Ramazan aralıkları (ilk ve son oruç günü dahil).
const ramadans = [(first: '2027-02-08', last: '2027-03-08', hijriYear: 1448)];

/// Bugünü içeren veya sıradaki Ramazan.
({String first, String last, int hijriYear})? upcomingRamadan(DateTime today) {
  final key = dateKey(today);
  for (final r in ramadans) {
    if (r.last.compareTo(key) >= 0) return r;
  }
  return null;
}
