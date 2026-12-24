import 'dart:async';
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'azan.dart';
import 'main.dart';
import 'settings.dart';

String clock(BuildContext c, DateTime t) => TimeOfDay.fromDateTime(t).format(c);
Widget title(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Text(t, style: const TextStyle(fontSize: 28, fontFamily: 'serif', color: gold)));

Future<void> detect(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(const SnackBar(content: Text('Location dhoond rahe hain...')));
  final error = await settings.useGps();
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
      SnackBar(content: Text(error ?? 'Location lock ho gayi: ${settings.place}')));
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeState();
}

class _HomeState extends State<HomeScreen> {
  Timer? timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    timer?.cancel();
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
      TextButton.icon(
          onPressed: () => detect(context),
          icon: const Icon(Icons.my_location),
          label: const Text('GPS se location lock karein')),
      const SizedBox(height: 24),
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

class NamazScreen extends StatefulWidget {
  const NamazScreen({super.key});
  @override
  State<NamazScreen> createState() => _NamazState();
}

class _NamazState extends State<NamazScreen> {
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [
        title('Namaz ke Waqt'),
        Text(settings.place),
        for (final e in settings.times(DateTime.now()).entries)
          Card(
              child: ListTile(
            title: Text(e.key),
            subtitle: Text(clock(context, e.value),
                style: const TextStyle(fontSize: 20, color: gold)),
            trailing: e.key == 'Sunrise'
                ? null
                : Switch(
                    value: azanOn(e.key),
                    onChanged: (v) async {
                      await setAzan(e.key, v);
                      setState(() {});
                    }),
          )),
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
          decoration: const InputDecoration(labelText: 'Waqt ke hisaab ka tareeqa'),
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
          onTap: () => detect(context),
        ),
        ListTile(
            leading: const Icon(Icons.search),
            title: const Text('Jagah dhoondein'),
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
    final text = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);
    await showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Apni jagah likhein'),
        content: TextField(
          controller: text,
          decoration: const InputDecoration(hintText: 'Shehar, gaon ya pincode'),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(c);
              final error = await settings.search(text.text);
              messenger.showSnackBar(
                  SnackBar(content: Text(error ?? 'Location save ho gayi')));
            },
            child: const Text('Dhoondein'),
          ),
        ],
      ),
    );
  }
}
