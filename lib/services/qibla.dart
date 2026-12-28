import 'dart:math';

import 'package:flutter/services.dart';

/// Gerçek kuzeyden saat yönünde Kâbe açısı.
double qiblaBearing(double lat, double lon) {
  const rad = pi / 180;
  const kaabaLat = 21.4225 * rad, kaabaLon = 39.8262 * rad;
  final phi = lat * rad, dLon = kaabaLon - lon * rad;
  final y = sin(dLon) * cos(kaabaLat);
  final x = cos(phi) * sin(kaabaLat) - sin(phi) * cos(kaabaLat) * cos(dLon);
  return (atan2(y, x) / rad + 360) % 360;
}

/// Telefonun baktığı yön, gerçek kuzeye göre. Pusula yoksa hata verir.
Stream<double> headings(double lat, double lon) =>
    const EventChannel('iftariye/compass')
        .receiveBroadcastStream({'lat': lat, 'lon': lon})
        .map((e) => (e as num).toDouble());
