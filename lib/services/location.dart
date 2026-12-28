import 'package:flutter/widgets.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import '../data/places.dart';
import '../models.dart';

/// Kullanıcıya olduğu gibi gösterilebilen hata.
class UserError implements Exception {
  const UserError(this.message);
  final String message;
}

Future<Place> locate(PlaceIndex index) async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw const UserError('Telefonun konumu kapalı. Açıp tekrar deneyin.');
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    throw const UserError('Konum izni verilmedi. İlçenizi listeden seçin.');
  }
  try {
    final pos =
        await Geolocator.getLastKnownPosition() ??
        await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 15),
          ),
        );
    final marks = await Geocoding().placemarkFromCoordinates(
      pos.latitude,
      pos.longitude,
      locale: const Locale('tr', 'TR'),
    );
    for (final m in marks) {
      final place = index.match(m.administrativeArea, m.subAdministrativeArea);
      if (place != null) return place.withPosition(pos.latitude, pos.longitude);
    }
  } catch (_) {
    throw const UserError('Konum bulunamadı. İlçenizi listeden seçin.');
  }
  throw const UserError('Konumunuz Türkiye dışında görünüyor.');
}
