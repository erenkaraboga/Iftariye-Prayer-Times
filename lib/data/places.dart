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

  /// Adı eşleşen iller. Hiçbiri eşleşmezse yazılan ilçenin bulunduğu iller,
  /// eşleşen ilçeyle birlikte.
  List<({String name, String? district})> provinces([String query = '']) {
    final q = normalize(query);
    final names = {for (final p in all) p.province};
    final byName = _ranked(names, (n) => n, q);
    if (byName.isNotEmpty) {
      return [for (final n in byName) (name: n, district: null)];
    }
    final found = <String, String>{};
    for (final p in _ranked(all, (p) => p.district, q)) {
      found.putIfAbsent(p.province, () => p.district);
    }
    return [for (final e in found.entries) (name: e.key, district: e.value)];
  }

  /// İl merkezi başta olmak üzere ilin ilçeleri.
  List<Place> districts(String province, [String query = '']) => _ranked(
    all.where((p) => p.province == province),
    (p) => p.district,
    normalize(query),
  );

  /// Önce sorguyla başlayanlar, sonra içinde geçenler.
  static List<T> _ranked<T>(
    Iterable<T> items,
    String Function(T) name,
    String q,
  ) {
    bool starts(T x) => normalize(name(x)).startsWith(q);
    return [
      ...items.where(starts),
      ...items.where((x) => !starts(x) && normalize(name(x)).contains(q)),
    ];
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
