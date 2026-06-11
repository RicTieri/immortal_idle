import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/home_screen.dart';
import 'services/game_controller.dart';
import 'services/save_service.dart';

void main() {
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.black,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.black,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const ImmortalIdleApp());
}

class ImmortalIdleApp extends StatefulWidget {
  const ImmortalIdleApp({super.key, this.saveService, this.startLoop = true});

  final SaveService? saveService;
  final bool startLoop;

  @override
  State<ImmortalIdleApp> createState() => _ImmortalIdleAppState();
}

class _ImmortalIdleAppState extends State<ImmortalIdleApp> {
  late final GameController _controller;

  @override
  void initState() {
    super.initState();
    _controller = GameController(
      widget.saveService ?? SharedPreferencesSaveService(),
      startLoop: widget.startLoop,
    );
    unawaited(_controller.initialize());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const background = Colors.black;
    const white = Colors.white;
    const softWhite = Color(0xFFE5E5E5);
    const muted = Color(0xFF8D8D8D);
    const border = Color(0xFF262626);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Via dell’Immortale',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: background,
        colorScheme: const ColorScheme.dark(
          primary: white,
          onPrimary: background,
          secondary: softWhite,
          onSecondary: background,
          secondaryContainer: Color(0xFF171717),
          onSecondaryContainer: white,
          surface: background,
          onSurface: white,
          outline: border,
          surfaceContainerHighest: Color(0xFF171717),
          onSurfaceVariant: muted,
        ),
        textTheme: ThemeData.dark().textTheme.apply(
          bodyColor: softWhite,
          displayColor: white,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: white,
            foregroundColor: background,
            shape: const StadiumBorder(),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: softWhite,
            side: const BorderSide(color: border),
            shape: const StadiumBorder(),
          ),
        ),
      ),
      home: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (!_controller.isReady) {
            return const _LoadingScreen();
          }
          return HomeScreen(controller: _controller);
        },
      ),
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: SizedBox(
          height: 54,
          width: 54,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(strokeWidth: 1.5),
              Icon(Icons.self_improvement_rounded, size: 25),
            ],
          ),
        ),
      ),
    );
  }
}
