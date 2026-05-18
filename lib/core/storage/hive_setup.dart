import 'package:hive_flutter/hive_flutter.dart';

/// Opens Hive and all three app boxes.
///
/// Idempotent: a stored [Future] ensures the work runs at most once, even if
/// called concurrently from multiple call sites.
Future<void>? _initFuture;

Future<void> initHive() => _initFuture ??= _doInit();

Future<void> _doInit() async {
  await Hive.initFlutter();
  await Future.wait([
    Hive.openBox<String>('player'),
    Hive.openBox<String>('session'),
    Hive.openBox<String>('stats'),
  ]);
}
