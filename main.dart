import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'services/app_state.dart';
import 'services/audio_service.dart';
import 'theme/game_theme.dart';
import 'ui/screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  final state = await AppState.load();
  runApp(LadderLegendsApp(state: state));
}

class LadderLegendsApp extends StatefulWidget {
  const LadderLegendsApp({super.key, required this.state});

  final AppState state;

  @override
  State<LadderLegendsApp> createState() => _LadderLegendsAppState();
}

class _LadderLegendsAppState extends State<LadderLegendsApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => AudioService.instance.activate());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      AudioService.instance.onAppResumed();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      AudioService.instance.onAppPaused();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AudioService.instance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: widget.state,
      child: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          final t = widget.state.theme;
          SystemChrome.setSystemUIOverlayStyle(
            SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: t.isDark ? Brightness.light : Brightness.dark,
              systemNavigationBarColor: t.background.last,
              systemNavigationBarIconBrightness: t.isDark ? Brightness.light : Brightness.dark,
            ),
          );
          return MaterialApp(
            title: 'Ladder Legends',
            debugShowCheckedModeBanner: false,
            theme: buildAppTheme(t),
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
