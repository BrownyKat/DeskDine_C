import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../screens/home_screen.dart';
import '../screens/splash_screen.dart';
import '../state/deskdine_controller.dart';
import '../state/deskdine_stage.dart';
import 'deskdine_theme.dart';

class DeskDineApp extends StatelessWidget {
  const DeskDineApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DeskDineController>(
      builder: (context, controller, _) {
        return MaterialApp(
          title: 'DeskDine',
          debugShowCheckedModeBanner: false,
          theme: DeskDineTheme.lightTheme,
          home: switch (controller.stage) {
            DeskDineStage.booting => const SplashScreen(),
            DeskDineStage.landing => const HomeScreen(),
            DeskDineStage.ready => const HomeScreen(),
          },
        );
      },
    );
  }
}
