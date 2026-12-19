import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'state/launcher_controller.dart';
import 'theme/omon_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const OmonLauncherApp());
}

class OmonLauncherApp extends StatefulWidget {
  const OmonLauncherApp({super.key, this.controller});

  final LauncherController? controller;

  @override
  State<OmonLauncherApp> createState() => _OmonLauncherAppState();
}

class _OmonLauncherAppState extends State<OmonLauncherApp> {
  // Pre-build both brutalist themes once to avoid per-update ThemeData churn.
  static final ThemeData _lightTheme = OmonTheme.build(
    brightness: Brightness.light,
  );
  static final ThemeData _darkTheme = OmonTheme.build(
    brightness: Brightness.dark,
  );

  late final LauncherController _controller;
  late final bool _ownsController;
  late final Widget _home;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? LauncherController();
    _home = HomeScreen(controller: _controller);
    if (_ownsController) {
      _controller.initialize();
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      child: _home,
      builder: (context, homeChild) {
        return MaterialApp(
          title: _controller.strings.appTitle,
          debugShowCheckedModeBanner: false,
          themeMode: _controller.settings.themeMode,
          theme: _lightTheme,
          darkTheme: _darkTheme,
          home: homeChild,
        );
      },
    );
  }
}
