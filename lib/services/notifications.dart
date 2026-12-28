import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'planner.dart';

class Notifications {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void> _queue = Future.value();

  /// iOS en fazla 64, Android 500 bekleyen kayda izin verir.
  static int get limit => Platform.isIOS ? 60 : 400;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  /// Bildirimler kurulamazsa uygulama yine açılır.
  Future<void> init() async {
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_moon'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
    } on PlatformException catch (e) {
      debugPrint('Bildirimler başlatılamadı: $e');
    }
  }

  Future<bool> requestPermission() async {
    if (Platform.isIOS) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                  IOSFlutterLocalNotificationsPlugin>()
              ?.requestPermissions(alert: true, sound: true) ??
          false;
    }
    return await _android?.requestNotificationsPermission() ?? false;
  }

  Future<bool> enabled() async =>
      Platform.isIOS || (await _android?.areNotificationsEnabled() ?? false);

  Future<bool> exactAllowed() async =>
      Platform.isIOS ||
      (await _android?.canScheduleExactNotifications() ?? false);

  Future<void> requestExact() async => _android?.requestExactAlarmsPermission();

  Future<void> openSettings() async => _plugin.openAppNotificationSettings();

  /// Bekleyen bütün bildirimleri [plan] ile değiştirir. Çağrılar sıraya girer.
  Future<void> replaceAll(List<Planned> plan) =>
      _queue = _queue.then((_) => _replaceAll(plan)).catchError((Object e) {
        debugPrint('Bildirimler planlanamadı: $e');
      });

  Future<void> _replaceAll(List<Planned> plan) async {
    await _plugin.cancelAllPendingNotifications();
    var mode = await exactAllowed()
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    for (final p in plan) {
      Future<void> schedule() => _plugin.zonedSchedule(
            // Dakika + tür; her bildirim için sabit ve benzersiz.
            id: p.when.millisecondsSinceEpoch ~/ 60000 * 3 + p.channel.index,
            title: p.title,
            body: p.body,
            scheduledDate: p.when,
            notificationDetails: _details(p),
            androidScheduleMode: mode,
          );
      try {
        await schedule();
      } on PlatformException {
        // İzin planlama sırasında geri alınmış olabilir.
        if (mode == AndroidScheduleMode.inexactAllowWhileIdle) rethrow;
        mode = AndroidScheduleMode.inexactAllowWhileIdle;
        await schedule();
      }
    }
  }

  NotificationDetails _details(Planned p) {
    final (id, name, importance) = switch (p.channel) {
      Channel.iftar => ('iftar', 'İftar ve sahur', Importance.high),
      Channel.prayer => ('prayer', 'Namaz vakitleri', Importance.high),
      Channel.daily => ('daily', 'Günün içeriği', Importance.defaultImportance),
    };
    final countTo = p.countTo;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        id,
        name,
        importance: importance,
        styleInformation: BigTextStyleInformation(p.body),
        visibility: NotificationVisibility.public,
        when: countTo?.millisecondsSinceEpoch,
        usesChronometer: countTo != null,
        chronometerCountDown: countTo != null,
        timeoutAfter: countTo?.difference(p.when).inMilliseconds,
      ),
      iOS: const DarwinNotificationDetails(),
    );
  }
}
