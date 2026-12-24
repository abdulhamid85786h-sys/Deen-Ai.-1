import 'package:flutter/material.dart';
import 'azan.dart';
import 'settings.dart';
import 'screens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await settings.load();
  runApp(const MyApp());
  startAzan();
}

const gold = Color(0xFFE2C48D), ink = Color(0xFF0B0F1A), panel = Color(0xFF141A29);

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Namaz',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: gold, brightness: Brightness.dark)
              .copyWith(primary: gold, surface: ink),
          scaffoldBackgroundColor: ink,
          cardColor: panel,
        ),
        home: const Shell(),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: settings,
        builder: (_, __) => Scaffold(
          body: SafeArea(
            child: [HomeScreen(), NamazScreen(), QiblaScreen(), SettingsScreen()][tab],
          ),
          bottomNavigationBar: NavigationBar(
            backgroundColor: ink,
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
              NavigationDestination(icon: Icon(Icons.mosque_outlined), label: 'Namaz'),
              NavigationDestination(icon: Icon(Icons.explore_outlined), label: 'Qibla'),
              NavigationDestination(icon: Icon(Icons.tune), label: 'Settings'),
            ],
          ),
        ),
      );
}
