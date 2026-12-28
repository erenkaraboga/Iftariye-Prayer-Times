import 'dart:convert';

import '../models.dart';

/// Karşılaştırma için: Türkçe harfleri sadeleştirir, boşluk ve işaretleri atar.
String normalize(String s) {
  const map = {
    'İ': 'i',
    'I': 'i',
    'ı': 'i',
    'Ş': 's',
    'ş': 's',
    'Ğ': 'g',
    'ğ': 'g',
    'Ü': 'u',
    'ü': 'u',
    'Ö': 'o',
    'ö': 'o',
    'Ç': 'c',
    'ç': 'c',
    'â': 'a',
  };
  return s
      .split('')
      .map((c) => map[c] ?? c)
      .join()
      .toLowerCase()
      .replaceAll(RegExp('[^a-z0-9]'), '');
}

class PlaceIndex {
  PlaceIndex(this.all);

  final List<Place> all;

  factory PlaceIndex.parse(String json) {
    final all = <Place>[];
    for (final r in jsonDecode(json) as List) {
      final province = r['n'] as String;
      final places = [
        for (final d in r['d'] as List)
          Place(
            id: d[0] as String,
            province: province,
            district: d[1] as String,
            lat: (r['lat'] as num).toDouble(),
            lon: (r['lon'] as num).toDouble(),
          ),
      ];
      // İl merkezi listenin başında dursun.
      all.addAll(places.where((p) => p.isCentre));
      all.addAll(places.where((p) => !p.isCentre));
    }
    return PlaceIndex(all);
  }

  List<Place> search(String query) {
    final q = normalize(query);
    if (q.isEmpty) return all;
    int rank(Place p) {
      final d = normalize(p.district), v = normalize(p.province);
      if (d == q) return 0;
      if (d.startsWith(q)) return 1;
      if (v.startsWith(q)) return 2;
      return d.contains(q) || v.contains(q) ? 3 : 4;
    }

    return [for (var r = 0; r < 4; r++) ...all.where((p) => rank(p) == r)];
  }

  /// İlçe listede yoksa (Diyanet merkez ilçeleri il adıyla yayımlar) il merkezi.
  Place? match(String? province, String? district) {
    if (province == null) return null;
    final v = normalize(province), d = normalize(district ?? '');
    final inProvince = all.where((p) => normalize(p.province) == v).toList();
    if (inProvince.isEmpty) return null;
    return inProvince.firstWhere(
      (p) => normalize(p.district) == d,
      orElse: () => inProvince.firstWhere(
        (p) => p.isCentre,
        orElse: () => inProvince.first,
      ),
    );
  }
}
