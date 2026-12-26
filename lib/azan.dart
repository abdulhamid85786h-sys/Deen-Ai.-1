import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'settings.dart';

final _plugin = FlutterLocalNotificationsPlugin();
SharedPreferences? _prefs;
Future<void> _queue = Future.value();

bool azanOn(String n) => _prefs?.getBool('azan_$n') ?? true;

Future<void> setAzan(String n, bool v) async {
  await _prefs?.setBool('azan_$n', v);
  scheduleAzan();
}

AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
    .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

Future<void> startAzan() async {
  _prefs = await SharedPreferences.getInstance();
  await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher')));
  await _android?.requestNotificationsPermission();
  settings.addListener(scheduleAzan);
  scheduleAzan();
}

void scheduleAzan() {
  _queue = _queue.then((_) => _schedule()).catchError((e) {
    debugPrint('$e');
  });
}

NotificationDetails _details(bool fajr) => NotificationDetails(
    android: AndroidNotificationDetails(
        fajr ? 'azan_fajr' : 'azan_main', fajr ? 'Fajr Azan' : 'Azan',
        sound: RawResourceAndroidNotificationSound(fajr ? 'azan_fajr' : 'azan'),
        audioAttributesUsage: AudioAttributesUsage.alarm,
        importance: Importance.max,
        priority: Priority.high,
        category: AndroidNotificationCategory.alarm));

Future<void> _schedule() async {
  await _plugin.cancelAll();
  final exact = await _android?.canScheduleExactNotifications() ?? false;
  final now = DateTime.now();
  var id = 0;
  for (var d = 0; d < 30; d++) {
    final times = settings.times(DateTime(now.year, now.month, now.day + d));
    for (final e in times.entries) {
      if (e.key == 'Sunrise' || !azanOn(e.key) || !e.value.isAfter(DateTime.now())) {
        continue;
      }
      await _plugin.zonedSchedule(
        id++,
        '${e.key} ka waqt',
        '${e.key} ki namaz ka waqt ho gaya hai',
        tz.TZDateTime.from(e.value, tz.UTC),
        _details(e.key == 'Fajr'),
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}
