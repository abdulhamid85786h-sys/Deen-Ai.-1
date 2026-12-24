import 'dart:async';
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'main.dart';
import 'settings.dart';

String clock(BuildContext c, DateTime t) => TimeOfDay.fromDateTime(t).format(c);
Widget title(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Text(t, style: const TextStyle(fontSize: 28, fontFamily: 'serif', color: gold)));

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeState();
}

class _HomeState extends State<HomeScreen> {
  late final Timer timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  @override
  void initState() {
    super.initState();
    timer.isActive;
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final all = [
      for (var d = -1; d <= 1; d++)
        ...settings.times(DateTime(now.year, now.month, now.day + d)).entries
    ].where((e) => e.key != 'Sunrise').toList();
    final i = all.indexWhere((e) => e.value.isAfter(now));
    final next = all[i], prev = all[i - 1];
    final left = next.value.difference(now);
    final done = 1 - left.inSeconds / next.value.difference(prev.value).inSeconds;
    String two(int n) => '$n'.padLeft(2, '0');
    return ListView(padding: const EdgeInsets.all(20), children: [
      title('Assalamu Alaikum'),
      Text(settings.place),
      const SizedBox(height: 32),
      Center(
        child: SizedBox.square(
          dimension: 260,
          child: Stack(fit: StackFit.expand, children: [
            CircularProgressIndicator(value: done.clamp(0, 1), strokeWidth: 7, backgroundColor: panel),
            Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Text('Agli namaz'),
              Text(next.key, style: const TextStyle(fontSize: 48, fontFamily: 'serif', color: gold)),
              Text('${two(left.inHours)}:${two(left.inMinutes % 60)}:${two(left.inSeconds % 60)}',
                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
              Text(clock(context, next.value)),
            ]),
          ]),
        ),
      ),
    ]);
  }
}

class NamazScreen extends StatelessWidget {
  const NamazScreen({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [
        title('Namaz ke Waqt'),
        for (final e in settings.times(DateTime.now()).entries)
          Card(
              child: ListTile(
                  title: Text(e.key),
                  trailing: Text(clock(context, e.value), style: const TextStyle(fontSize: 20, color: gold)))),
      ]);
}

class QiblaScreen extends StatelessWidget {
  const QiblaScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final deg = Qibla(Coordinates(settings.lat, settings.lng)).direction;
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      title('Qibla'),
      Transform.rotate(angle: deg * 3.14159265 / 180, child: const Icon(Icons.navigation, size: 160, color: gold)),
      const SizedBox(height: 24),
      Text('North se ${deg.toStringAsFixed(1)}° (clockwise)', style: const TextStyle(fontSize: 20)),
      const Padding(
          padding: EdgeInsets.all(24),
          child: Text('Screen ka upar wala hissa North ki taraf rakhein.', textAlign: TextAlign.center)),
    ]);
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [
        title('Settings'),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text('Hanafi')),
            ButtonSegment(value: false, label: Text('Shafi')),
          ],
          selected: {settings.hanafi},
          onSelectionChanged: (v) => settings.setHanafi(v.first),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          value: settings.method,
          decoration: const InputDecoration(labelText: 'Calculation method'),
          items: const [
            DropdownMenuItem(value: 'karachi', child: Text('Karachi')),
            DropdownMenuItem(value: 'muslim_world_league', child: Text('Muslim World League')),
            DropdownMenuItem(value: 'umm_al_qura', child: Text('Umm al-Qura')),
          ],
          onChanged: (v) => settings.setMethod(v!),
        ),
        ListTile(
          leading: const Icon(Icons.my_location),
          title: const Text('GPS se location'),
          subtitle: Text(settings.place),
          onTap: () async {
            final error = await settings.useGps();
            if (error != null && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
            }
          },
        ),
        ListTile(
            leading: const Icon(Icons.edit_location_alt),
            title: const Text('Manual location'),
            onTap: () => manual(context)),
        const Text('Waqt adjustment (minute)'),
        for (final n in prayerNames)
          Row(children: [
            Expanded(child: Text(n)),
            IconButton(onPressed: () => settings.setOffset(n, settings.offset(n) - 1), icon: const Icon(Icons.remove)),
            Text('${settings.offset(n)}'),
            IconButton(onPressed: () => settings.setOffset(n, settings.offset(n) + 1), icon: const Icon(Icons.add)),
          ]),
      ]);

  Future<void> manual(BuildContext context) async {
    final lat = TextEditingController(text: '${settings.lat}');
    final lng = TextEditingController(text: '${settings.lng}');
    await showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Manual location'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: lat, decoration: const InputDecoration(labelText: 'Latitude')),
          TextField(controller: lng, decoration: const InputDecoration(labelText: 'Longitude')),
        ]),
        actions: [
          TextButton(
            onPressed: () {
              final a = double.tryParse(lat.text), b = double.tryParse(lng.text);
              if (a == null || b == null || a.abs() > 90 || b.abs() > 180) return;
              settings.setLocation(a, b, 'Manual location');
              Navigator.pop(c);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
