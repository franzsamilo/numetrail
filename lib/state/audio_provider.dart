import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/audio/audio_service.dart';

/// Singleton AudioService bound to Riverpod so widgets can read it via
/// `ref.read(audioServiceProvider)`.
final audioServiceProvider = Provider<AudioService>(
  (ref) => AudioService.instance,
);
