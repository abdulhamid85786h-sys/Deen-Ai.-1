import 'package:adhan/adhan.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

final settings = Settings();
const prayerNames = ['Fajr', 'Sunrise', 'Zuhr', 'Asr', 'Maghrib', 'Isha'];

class Settings extends ChangeNotifier {
  late SharedPreferences _p;
  Future<void> load() async => _p = await SharedPreferences.getInstance();

  bool get hanafi => _p.getBool('hanafi') ?? true;
  String get method => _p.getString('method') ?? 'karachi';
  double get lat => _p.getDouble('lat') ?? 28.6139;
  double get lng => _p.getDouble('lng') ?? 77.2090;
  String get place => _p.getString('place') ?? 'Delhi (default)';
  int offset(String n) => _p.getInt('off_$n') ?? 0;

  Future<void> setHanafi(bool v) => _save(_p.setBool('hanafi', v));
  Future<void> setMethod(String v) => _save(_p.setString('method', v));
  Future<void> setOffset(String n, int v) => _save(_p.setInt('off_$n', v));
  Future<void> setLocation(double a, double b, String name) async {
    await _p.setDouble('lat', a);
    await _p.setDouble('lng', b);
    await _save(_p.setString('place', name));
  }

  Future<void> _save(Future<bool> write) async {
    await write;
    notifyListeners();
  }

  /// Returns an error message, or null on success.
  Future<String?> useGps() async {
    if (!await Geolocator.isLocationServiceEnabled()) return 'Phone ki Location on karein';
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    if (p == LocationPermission.denied || p == LocationPermission.deniedForever) {
      return 'Location ki permission nahi mili';
    }
    try {
      final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 20)));
      await setLocation(pos.latitude, pos.longitude, 'GPS location');
      return null;
    } catch (_) {
      return 'Location nahi mil saki, dobara koshish karein';
    }
  }

  Map<String, DateTime> times(DateTime day) {
    final params = CalculationMethod.values.byName(method).getParameters()
      ..madhab = hanafi ? Madhab.hanafi : Madhab.shafi;
    final t = PrayerTimes(Coordinates(lat, lng), DateComponents.from(day), params);
    final raw = [t.fajr, t.sunrise, t.dhuhr, t.asr, t.maghrib, t.isha];
    return {
      for (var i = 0; i < 6; i++)
        prayerNames[i]: raw[i].add(Duration(minutes: offset(prayerNames[i])))
    };
  }
}
