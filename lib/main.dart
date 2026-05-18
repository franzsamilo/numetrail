import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/theme.dart';
import 'core/storage/hive_setup.dart';
import 'design/colors.dart';
import 'features/demo/primitives_demo_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initHive();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Color(0x00000000),
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: AppColors.parchment100,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const ProviderScope(child: NumetrailApp()));
}

class NumetrailApp extends StatelessWidget {
  const NumetrailApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Numetrail',
      debugShowCheckedModeBanner: false,
      theme: buildCodexTheme(),
      home: const PrimitivesDemoScreen(),
    );
  }
}
