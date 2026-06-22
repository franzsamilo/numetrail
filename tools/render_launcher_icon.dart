// One-shot tool: regenerates the PNGs used by `flutter_launcher_icons` so
// the Android launcher matches the in-app kid-explorer Numi mascot under
// the Storybook Adventure palette.
//
// Run with:
//
//   flutter test tools/render_launcher_icon.dart
//
// Why a test? The Dart `ui` rendering pipeline (PictureRecorder → toImage)
// requires the Flutter engine to be initialized, which `flutter test` does
// for us. This file is intentionally NOT under `test/`, so the normal
// `flutter test` run doesn't keep regenerating icons on every CI pass.
//
// After running this, regenerate the platform icons with:
//
//   flutter pub run flutter_launcher_icons

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

const _size = 1024.0;

// Storybook Adventure palette (mirrors lib/design/colors.dart so the
// launcher reads as the same product the moment the user taps in).
const Color _cream = Color(0xFFFFF6E0);
const Color _ember = Color(0xFFE0612D);
const Color _ink = Color(0xFF2B1F14);
const Color _skin = Color(0xFFE6B889);

Future<void> main() async {
  test('regenerate Numetrail launcher icons', () async {
    final root = _projectRoot();
    final iconDir = Directory('${root.path}/assets/icon')..createSync(
        recursive: true);

    final full = await _renderIcon(withBackground: true);
    File('${iconDir.path}/launcher.png').writeAsBytesSync(full);

    final fg = await _renderIcon(withBackground: false);
    File('${iconDir.path}/launcher_foreground.png').writeAsBytesSync(fg);

    expect(full.lengthInBytes, greaterThan(1024));
    expect(fg.lengthInBytes, greaterThan(1024));
  });
}

/// Walk up the cwd tree until we find a `pubspec.yaml` — that's the
/// Numetrail project root regardless of how the test was invoked.
Directory _projectRoot() {
  var dir = Directory.current;
  for (var i = 0; i < 6; i++) {
    if (File('${dir.path}/pubspec.yaml').existsSync()) return dir;
    final parent = dir.parent;
    if (parent.path == dir.path) break;
    dir = parent;
  }
  throw StateError(
      'Could not find project root from ${Directory.current.path}');
}

Future<Uint8List> _renderIcon({required bool withBackground}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  _paintIcon(canvas, const Size(_size, _size),
      withBackground: withBackground);
  final picture = recorder.endRecording();
  final image =
      await picture.toImage(_size.toInt(), _size.toInt());
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  return png!.buffer.asUint8List();
}

void _paintIcon(Canvas canvas, Size size, {required bool withBackground}) {
  final w = size.width;
  final h = size.height;
  final cx = w / 2;
  final cy = h / 2;

  // ---- 1. Background — bold radial gradient + sparkles -------------------
  if (withBackground) {
    // Vibrant coral → saffron radial — sticker-style, eye-catching at
    // any size.
    final bgShader = ui.Gradient.radial(
      Offset(cx, cy - h * 0.05),
      w * 0.75,
      <Color>[
        const Color(0xFFFFC56A),
        _ember,
        const Color(0xFFB22F25),
      ],
      <double>[0.0, 0.65, 1.0],
    );
    canvas.drawRect(Offset.zero & size, Paint()..shader = bgShader);

    // Scattered cream sparkles — abstract "magic" feel without
    // resorting to a literal scene.
    final sparkle = Paint()..color = _cream;
    void star(double sx, double sy, double r) {
      final p = Path();
      for (var i = 0; i < 10; i++) {
        final outer = i.isEven;
        final rr = outer ? r : r * 0.42;
        final a = -math.pi / 2 + i * math.pi / 5;
        final px = sx + math.cos(a) * rr;
        final py = sy + math.sin(a) * rr;
        if (i == 0) {
          p.moveTo(px, py);
        } else {
          p.lineTo(px, py);
        }
      }
      p.close();
      canvas.drawPath(p, sparkle);
    }
    star(w * 0.15, h * 0.18, w * 0.030);
    star(w * 0.86, h * 0.14, w * 0.024);
    star(w * 0.10, h * 0.78, w * 0.020);
    star(w * 0.90, h * 0.82, w * 0.030);
    star(w * 0.78, h * 0.50, w * 0.018);
  }

  // ---- 2. Iconic mascot — a chunky round face with cap, nothing else ----
  // Android adaptive-icon safe zone is ~66 % of the canvas; size accordingly.
  final r = withBackground ? w * 0.34 : w * 0.30;
  _paintMascotHead(canvas, Offset(cx, cy + h * 0.04), r: r);
}

/// A clean, abstract mascot face: chunky round head, simple beanie cap
/// (no brim — more iconic), two big sweet eyes, a tiny smile. Sticker
/// design language.
void _paintMascotHead(Canvas canvas, Offset center, {required double r}) {
  final cx = center.dx;
  final cy = center.dy;
  final ink = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = r * 0.085
    ..strokeJoin = StrokeJoin.round
    ..color = _ink;

  // ---- Face — perfectly round (sticker-style) ----------------------------
  canvas.drawCircle(Offset(cx, cy), r, Paint()..color = _skin);
  // Soft shading arc on the bottom-right for dimension.
  canvas.save();
  canvas.clipPath(Path()..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r)));
  canvas.drawCircle(
    Offset(cx + r * 0.22, cy + r * 0.16),
    r * 0.92,
    Paint()..color = const Color(0xFFD49A6F).withValues(alpha: 0.35),
  );
  canvas.restore();
  canvas.drawCircle(Offset(cx, cy), r, ink);

  // ---- Beanie cap — a clean dome on top of the head, no brim ------------
  final capRect = Rect.fromCenter(
    center: Offset(cx, cy - r * 0.68),
    width: r * 1.78,
    height: r * 0.86,
  );
  final crown = Path()
    ..addArc(capRect, math.pi, math.pi)
    ..close();
  canvas.drawPath(crown, Paint()..color = _ember);
  // Crown shadow band along the lower interior.
  canvas.save();
  canvas.clipRect(Rect.fromLTWH(
      capRect.left, capRect.center.dy - r * 0.05,
      capRect.width, r * 0.14));
  canvas.drawPath(crown, Paint()..color = const Color(0xFFB23E1A));
  canvas.restore();
  canvas.drawPath(crown, ink);

  // Cap pom-pom on top.
  canvas.drawCircle(
    Offset(capRect.center.dx, capRect.top + r * 0.02),
    r * 0.16,
    Paint()..color = _cream,
  );
  canvas.drawCircle(
    Offset(capRect.center.dx, capRect.top + r * 0.02),
    r * 0.16,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.060
      ..color = _ink,
  );

  // ---- Cheek blush — soft warm coral ------------------------------------
  final blush = Paint()..color = _ember.withValues(alpha: 0.32);
  canvas.drawOval(
    Rect.fromCenter(
        center: Offset(cx - r * 0.55, cy + r * 0.28),
        width: r * 0.34,
        height: r * 0.18),
    blush,
  );
  canvas.drawOval(
    Rect.fromCenter(
        center: Offset(cx + r * 0.55, cy + r * 0.28),
        width: r * 0.34,
        height: r * 0.18),
    blush,
  );

  // ---- Eyes — big sweet sticker-style with highlights -------------------
  final eyeY = cy + r * 0.05;
  final eyeGap = r * 0.36;
  final scleraR = r * 0.22;
  final pupilR = r * 0.13;
  for (final ex in <double>[cx - eyeGap, cx + eyeGap]) {
    // Outer outline first for a solid silhouette.
    canvas.drawCircle(
      Offset(ex, eyeY),
      scleraR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.085
        ..color = _ink,
    );
    canvas.drawCircle(Offset(ex, eyeY), scleraR - r * 0.02, Paint()..color = _cream);
    canvas.drawCircle(
        Offset(ex + r * 0.025, eyeY + r * 0.02), pupilR, Paint()..color = _ink);
    // Two highlights — a big one upper-left, a tiny one lower-right.
    canvas.drawCircle(
      Offset(ex - r * 0.06, eyeY - r * 0.08),
      r * 0.055,
      Paint()..color = _cream,
    );
    canvas.drawCircle(
      Offset(ex + r * 0.06, eyeY + r * 0.05),
      r * 0.024,
      Paint()..color = _cream,
    );
  }

  // ---- Tiny smile — a small curved arc ----------------------------------
  final mouth = Path()
    ..moveTo(cx - r * 0.16, cy + r * 0.48)
    ..quadraticBezierTo(
        cx, cy + r * 0.62, cx + r * 0.16, cy + r * 0.48);
  canvas.drawPath(
    mouth,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.075
      ..strokeCap = StrokeCap.round
      ..color = _ink,
  );
}

