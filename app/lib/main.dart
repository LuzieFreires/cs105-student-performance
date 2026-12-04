import 'package:flutter/material.dart';

import 'api_client.dart';
import 'screens/about_screen.dart';
import 'screens/predict_screen.dart';
import 'screens/settings_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const StudentApp());
}

class StudentApp extends StatelessWidget {
  const StudentApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF1F5FA8);
    return MaterialApp(
      title: 'Student Early Warning',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system, // follows the phone's light/dark setting
      theme: ThemeData(colorSchemeSeed: seed, useMaterial3: true),
      darkTheme: ThemeData(colorSchemeSeed: seed, brightness: Brightness.dark, useMaterial3: true),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final ApiClient _api = ApiClient();
  int _index = 0;
  bool _aboutOpened = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_index == 0 ? 'Student Early Warning' : 'About the Model'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Server settings',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SettingsScreen(api: _api))),
          ),
        ],
      ),
      // IndexedStack keeps the form's contents when switching tabs
      body: IndexedStack(index: _index, children: [
        PredictScreen(api: _api),
        // The About page is only created (and calls the server) the first time it is opened
        _aboutOpened ? AboutScreen(api: _api) : const SizedBox.shrink(),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() {
          _index = i;
          if (i == 1) _aboutOpened = true;
        }),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.fact_check_outlined), selectedIcon: Icon(Icons.fact_check), label: 'Predict'),
          NavigationDestination(icon: Icon(Icons.info_outline), selectedIcon: Icon(Icons.info), label: 'About the Model'),
        ],
      ),
    );
  }
}
