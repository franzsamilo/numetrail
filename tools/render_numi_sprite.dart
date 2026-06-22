// One-shot tool: regenerates the Numi character sprites used by the play
// screen. Each mood/frame gets its own PNG so the in-game character reads
// with more detail than a CustomPainter could carry on a low-DPI Android.
//
// Run with:
//
//   flutter test tools/render_numi_sprite.dart
//
// Produces in `assets/sprites/numi/`:
//   numi_idle.png        — standing, looking ahead
//   numi_blink.png       — idle, eyes closed (occasional blink frame)
//   numi_walk1.png       — mid-stride, left foot forward
//   numi_walk2.png       — mid-stride, right foot forward (walk cycle)
//   numi_happy.png       — celebrating, arms up
//   numi_jump.png        — airborne jump-for-joy (correct answer)
//   numi_sad.png         — slumped, sad face (push-back)
//   numi_dizzy.png       — bonked, X eyes (wrong answer)
//   numi_thinking.png    — head tilted, hand at chin
//
// All 512×512 PNGs with a transparent background so they can sit on the
// meadow / forest / cave / mountain sprites without a halo.

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

const double _s = 512;

// Storybook palette (matches lib/design/colors.dart).
const Color _ink = Color(0xFF2B1F14);
const Color _cream = Color(0xFFFFF6E0);
const Color _skin = Color(0xFFE6B889);
const Color _skinDeep = Color(0xFFC79466);
const Color _shirt = Color(0xFFD9A35E);
const Color _shirtDeep = Color(0xFFAE7E40);
const Color _pants = Color(0xFF3C2E1F);
const Color _boots = Color(0xFF2B1F14);
const Color _pack = Color(0xFF6FA34F);
const Color _packStrap = Color(0xFF4F8F3E);
const Color _ember = Color(0xFFE0612D);
const Color _emberDeep = Color(0xFFB23E1A);
const Color _amber = Color(0xFFF0B23A);
const Color _hair = Color(0xFFB6975A);

enum _Pose { idle, blink, walk1, walk2, happy, jump, sad, dizzy, thinking }

Future<void> main() async {
  test('regenerate Numetrail Numi sprite set', () async {
    final root = _projectRoot();
    final outDir = Directory('${root.path}/assets/sprites/numi')
      ..createSync(recursive: true);

    for (final pose in _Pose.values) {
      final bytes = await _renderSprite(pose);
      File('${outDir.path}/numi_${pose.name}.png').writeAsBytesSync(bytes);
    }
  });
}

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

Future<Uint8List> _renderSprite(_Pose pose) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  _paint(canvas, const Size(_s, _s), pose);
  final picture = recorder.endRecording();
  final image = await picture.toImage(_s.toInt(), _s.toInt());
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  return png!.buffer.asUint8List();
}

void _paint(Canvas canvas, Size size, _Pose pose) {
  final w = size.width;
  final h = size.height;
  final cx = w / 2;

  final ink = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w * 0.022
    ..strokeJoin = StrokeJoin.round
    ..color = _ink;

  // ---- 1. Floor shadow -------------------------------------------------
  // The jump pose is airborne, so its shadow shrinks and fades to read as
  // distance off the ground.
  final shadowW = pose == _Pose.jump ? w * 0.32 : w * 0.46;
  final shadowAlpha = pose == _Pose.jump ? 0.18 : 0.30;
  canvas.drawOval(
    Rect.fromCenter(
        center: Offset(cx, h * 0.94),
        width: shadowW,
        height: h * 0.06),
    Paint()..color = _ink.withValues(alpha: shadowAlpha),
  );

  // Lift the whole body for the jump pose (shadow stays on the ground).
  canvas.save();
  if (pose == _Pose.jump) canvas.translate(0, -h * 0.07);

  // ---- 2. Legs / boots -------------------------------------------------
  final legSpread = switch (pose) {
    _Pose.walk1 || _Pose.walk2 => w * 0.06,
    _Pose.happy => w * 0.04,
    _Pose.jump => w * 0.03,
    _ => 0.0,
  };
  final legLiftL = switch (pose) {
    _Pose.walk1 => -h * 0.03,
    _Pose.walk2 => h * 0.03,
    _Pose.jump => -h * 0.02,
    _ => 0.0,
  };
  final legLiftR = switch (pose) {
    _Pose.walk1 => h * 0.03,
    _Pose.walk2 => -h * 0.03,
    _Pose.jump => -h * 0.02,
    _ => 0.0,
  };

  void leg(double leftPx, double lift) {
    // Pants
    final r = Rect.fromLTWH(
        leftPx, h * 0.70 + lift, w * 0.10, h * 0.16);
    final rr = RRect.fromRectAndRadius(r, Radius.circular(w * 0.030));
    canvas.drawRRect(rr, Paint()..color = _pants);
    canvas.drawRRect(rr, ink);
    // Boot
    final boot = Rect.fromCenter(
        center: Offset(leftPx + w * 0.05, r.bottom + h * 0.03),
        width: w * 0.15,
        height: h * 0.060);
    canvas.drawOval(boot, Paint()..color = _boots);
    canvas.drawOval(boot, ink);
  }

  leg(cx - w * 0.15 - legSpread, legLiftL);
  leg(cx + w * 0.05 + legSpread, legLiftR);

  // ---- 3. Backpack -----------------------------------------------------
  // Drawn behind the body so the shoulder strap reads over it.
  final packRect = Rect.fromLTWH(
      cx - w * 0.32, h * 0.42, w * 0.18, h * 0.26);
  final packRR =
      RRect.fromRectAndRadius(packRect, Radius.circular(w * 0.05));
  canvas.drawRRect(packRR, Paint()..color = _pack);
  canvas.drawRRect(packRR, ink);
  // Pack flap detail
  canvas.drawLine(
      Offset(packRect.left + 4, packRect.top + h * 0.06),
      Offset(packRect.right - 4, packRect.top + h * 0.06),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.012
        ..color = _packStrap);

  // ---- 4. Torso --------------------------------------------------------
  final torso = Path()
    ..moveTo(cx - w * 0.20, h * 0.50)
    ..quadraticBezierTo(
        cx - w * 0.26, h * 0.65, cx - w * 0.16, h * 0.74)
    ..lineTo(cx + w * 0.16, h * 0.74)
    ..quadraticBezierTo(
        cx + w * 0.26, h * 0.65, cx + w * 0.20, h * 0.50)
    ..close();
  canvas.drawPath(torso, Paint()..color = _shirt);
  canvas.drawPath(torso, ink);

  // Pack strap across the shoulder.
  canvas.drawLine(
    Offset(cx - w * 0.14, h * 0.50),
    Offset(cx + w * 0.04, h * 0.65),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.022
      ..strokeCap = StrokeCap.round
      ..color = _packStrap,
  );

  // Belt line.
  canvas.drawLine(
    Offset(cx - w * 0.18, h * 0.71),
    Offset(cx + w * 0.18, h * 0.71),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.014
      ..color = _shirtDeep,
  );

  // ---- 5. Arms ---------------------------------------------------------
  if (pose == _Pose.happy || pose == _Pose.jump) {
    // Both arms raised up.
    _drawArm(canvas, ink, cx - w * 0.22, h * 0.45, math.pi * 0.72,
        bent: true);
    _drawArm(canvas, ink, cx + w * 0.22, h * 0.45, -math.pi * 0.72,
        bent: true);
  } else if (pose == _Pose.walk1) {
    _drawArm(canvas, ink, cx - w * 0.22, h * 0.54, -math.pi * 0.14);
    _drawArm(canvas, ink, cx + w * 0.22, h * 0.54, math.pi * 0.22);
  } else if (pose == _Pose.walk2) {
    // Opposite swing from walk1 — the second walk-cycle frame.
    _drawArm(canvas, ink, cx - w * 0.22, h * 0.54, -math.pi * 0.22);
    _drawArm(canvas, ink, cx + w * 0.22, h * 0.54, math.pi * 0.14);
  } else if (pose == _Pose.thinking) {
    _drawArm(canvas, ink, cx - w * 0.22, h * 0.55, 0);
    // Right arm bent up to chin.
    _drawArm(canvas, ink, cx + w * 0.22, h * 0.45, -math.pi * 0.55,
        bent: true);
  } else if (pose == _Pose.sad) {
    _drawArm(canvas, ink, cx - w * 0.22, h * 0.58, math.pi * 0.12);
    _drawArm(canvas, ink, cx + w * 0.22, h * 0.58, -math.pi * 0.12);
  } else if (pose == _Pose.dizzy) {
    // Arms flung out, off-balance.
    _drawArm(canvas, ink, cx - w * 0.22, h * 0.52, math.pi * 0.32);
    _drawArm(canvas, ink, cx + w * 0.22, h * 0.52, -math.pi * 0.28);
  } else {
    _drawArm(canvas, ink, cx - w * 0.22, h * 0.55, math.pi * 0.04);
    _drawArm(canvas, ink, cx + w * 0.22, h * 0.55, -math.pi * 0.04);
  }

  // ---- 6. Head ---------------------------------------------------------
  final headTiltAngle = switch (pose) {
    _Pose.thinking => -math.pi * 0.05,
    _Pose.sad => math.pi * 0.04,
    _Pose.happy => -math.pi * 0.02,
    _Pose.dizzy => math.pi * 0.09,
    _ => 0.0,
  };
  canvas.save();
  canvas.translate(cx, h * 0.28);
  canvas.rotate(headTiltAngle);
  canvas.translate(-cx, -h * 0.28);

  // Hair tuft (behind head).
  canvas.drawCircle(
      Offset(cx - w * 0.20, h * 0.22), w * 0.040, Paint()..color = _hair);
  canvas.drawCircle(
      Offset(cx - w * 0.16, h * 0.16), w * 0.046, Paint()..color = _hair);

  // Face.
  final face = Rect.fromCenter(
    center: Offset(cx, h * 0.30),
    width: w * 0.38,
    height: h * 0.40,
  );
  canvas.drawOval(face, Paint()..color = _skin);
  canvas.drawOval(face, ink);

  // Subtle skin shadow on the right side.
  canvas.drawArc(
    Rect.fromCenter(
        center: Offset(cx + w * 0.03, h * 0.30),
        width: w * 0.36,
        height: h * 0.38),
    -math.pi * 0.20,
    math.pi * 0.55,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.020
      ..strokeCap = StrokeCap.round
      ..color = _skinDeep.withValues(alpha: 0.35),
  );

  // Ears.
  canvas.drawOval(
    Rect.fromCenter(
        center: Offset(cx - w * 0.18, h * 0.30),
        width: w * 0.04,
        height: h * 0.06),
    Paint()..color = _skinDeep,
  );
  canvas.drawOval(
    Rect.fromCenter(
        center: Offset(cx + w * 0.18, h * 0.30),
        width: w * 0.04,
        height: h * 0.06),
    Paint()..color = _skinDeep,
  );

  // Cap crown — half oval on top of the head.
  final capRect = Rect.fromCenter(
    center: Offset(cx + w * 0.02, h * 0.17),
    width: w * 0.42,
    height: h * 0.16,
  );
  final crown = Path()
    ..addArc(capRect, math.pi, math.pi)
    ..close();
  canvas.drawPath(crown, Paint()..color = _ember);
  // Crown shadow band — sits along the inner lower edge.
  canvas.save();
  canvas.clipRect(Rect.fromLTWH(
      capRect.left, capRect.center.dy - h * 0.006,
      capRect.width, h * 0.018));
  canvas.drawPath(crown, Paint()..color = _emberDeep);
  canvas.restore();
  canvas.drawPath(crown, ink);

  // Cap brim — wide rounded strip attached at the crown bottom,
  // centred. Sits above the face oval, doesn't cross the eye line.
  final brimY = capRect.center.dy + h * 0.015;
  final brim = Rect.fromCenter(
    center: Offset(capRect.center.dx, brimY),
    width: w * 0.48,
    height: h * 0.034,
  );
  final brimRR = RRect.fromRectAndRadius(brim, Radius.circular(h * 0.014));
  canvas.drawRRect(brimRR, Paint()..color = _ember);
  canvas.drawRRect(brimRR, ink);
  // Cap button.
  canvas.drawCircle(
      Offset(capRect.center.dx, capRect.top + h * 0.014),
      w * 0.020,
      Paint()..color = _emberDeep);
  canvas.drawCircle(
      Offset(capRect.center.dx, capRect.top + h * 0.014),
      w * 0.020,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.008
        ..color = _ink);

  // Cheek blush.
  final blush = Paint()..color = _ember.withValues(alpha: 0.30);
  canvas.drawOval(
    Rect.fromCenter(
        center: Offset(cx - w * 0.10, h * 0.34),
        width: w * 0.07,
        height: h * 0.030),
    blush,
  );
  canvas.drawOval(
    Rect.fromCenter(
        center: Offset(cx + w * 0.10, h * 0.34),
        width: w * 0.07,
        height: h * 0.030),
    blush,
  );

  // Eyes + mouth — pose-dependent.
  _drawFace(canvas, ink, cx, h * 0.30, w, h, pose);

  canvas.restore();

  // ---- 7. Celebration extras ------------------------------------------
  if (pose == _Pose.happy || pose == _Pose.jump) {
    final sparkle = Paint()..color = _amber;
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.008
      ..color = _ink;
    final positions = <Offset>[
      Offset(cx - w * 0.32, h * 0.14),
      Offset(cx + w * 0.32, h * 0.14),
      Offset(cx - w * 0.42, h * 0.36),
      Offset(cx + w * 0.42, h * 0.36),
      Offset(cx, h * 0.06),
    ];
    for (final p in positions) {
      canvas.drawCircle(p, w * 0.018, sparkle);
      canvas.drawCircle(p, w * 0.018, outline);
    }
  } else if (pose == _Pose.dizzy) {
    // Three little stars circling the head — the "bonked" read.
    final star = Paint()..color = _amber;
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.008
      ..color = _ink;
    final positions = <Offset>[
      Offset(cx - w * 0.16, h * 0.07),
      Offset(cx + w * 0.02, h * 0.03),
      Offset(cx + w * 0.20, h * 0.08),
    ];
    for (final p in positions) {
      _drawStar(canvas, p, w * 0.030, star, outline);
    }
  }

  canvas.restore();
}

void _drawArm(
  Canvas canvas,
  Paint ink,
  double atX,
  double atY,
  double tilt, {
  bool bent = false,
}) {
  final w = _s;
  final h = _s;
  canvas.save();
  canvas.translate(atX, atY);
  canvas.rotate(tilt);
  final r = Rect.fromCenter(
      center: Offset.zero, width: w * 0.08, height: h * 0.20);
  final rr = RRect.fromRectAndRadius(r, Radius.circular(w * 0.035));
  canvas.drawRRect(rr, Paint()..color = _shirt);
  canvas.drawRRect(rr, ink);
  if (bent) {
    // Forearm.
    final fr = Rect.fromCenter(
        center: Offset(w * 0.04, -h * 0.08),
        width: w * 0.075,
        height: h * 0.16);
    final frr = RRect.fromRectAndRadius(fr, Radius.circular(w * 0.030));
    canvas.drawRRect(frr, Paint()..color = _shirt);
    canvas.drawRRect(frr, ink);
    // Hand at tip.
    canvas.drawCircle(
        Offset(w * 0.04, -h * 0.16), w * 0.044, Paint()..color = _skin);
    canvas.drawCircle(Offset(w * 0.04, -h * 0.16), w * 0.044, ink);
  } else {
    // Straight arm — hand at bottom.
    canvas.drawCircle(
        Offset(0, h * 0.10), w * 0.044, Paint()..color = _skin);
    canvas.drawCircle(Offset(0, h * 0.10), w * 0.044, ink);
  }
  canvas.restore();
}

/// Five-point star, filled then outlined.
void _drawStar(Canvas canvas, Offset c, double r, Paint fill, Paint outline) {
  final path = Path();
  for (var i = 0; i < 5; i++) {
    final outer = -math.pi / 2 + i * 2 * math.pi / 5;
    final inner = outer + math.pi / 5;
    final po = Offset(c.dx + r * math.cos(outer), c.dy + r * math.sin(outer));
    final pi2 =
        Offset(c.dx + r * 0.45 * math.cos(inner), c.dy + r * 0.45 * math.sin(inner));
    if (i == 0) {
      path.moveTo(po.dx, po.dy);
    } else {
      path.lineTo(po.dx, po.dy);
    }
    path.lineTo(pi2.dx, pi2.dy);
  }
  path.close();
  canvas.drawPath(path, fill);
  canvas.drawPath(path, outline);
}

void _drawFace(Canvas canvas, Paint ink, double cx, double cy, double w,
    double h, _Pose pose) {
  // Eye Y is relative to face center.
  final eyeY = cy + h * 0.02;
  final eyeGap = w * 0.085;
  final leftX = cx - eyeGap;
  final rightX = cx + eyeGap;

  if (pose == _Pose.happy || pose == _Pose.jump) {
    // Closed-arc happy eyes.
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.020
      ..strokeCap = StrokeCap.round
      ..color = _ink;
    for (final ex in <double>[leftX, rightX]) {
      final p = Path()
        ..moveTo(ex - w * 0.040, eyeY)
        ..quadraticBezierTo(ex, eyeY - h * 0.030, ex + w * 0.040, eyeY);
      canvas.drawPath(p, stroke);
    }
    // Open "oh!" mouth.
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(cx, cy + h * 0.16),
          width: w * 0.080,
          height: h * 0.050),
      Paint()..color = _ink,
    );
  } else if (pose == _Pose.sad) {
    // Slanted-down eyes (anime sad).
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.022
      ..strokeCap = StrokeCap.round
      ..color = _ink;
    for (final ex in <double>[leftX, rightX]) {
      final p = Path()
        ..moveTo(ex - w * 0.035, eyeY - h * 0.020)
        ..quadraticBezierTo(ex, eyeY + h * 0.020, ex + w * 0.035, eyeY);
      canvas.drawPath(p, stroke);
    }
    // Frown.
    final p = Path()
      ..moveTo(cx - w * 0.06, cy + h * 0.16)
      ..quadraticBezierTo(
          cx, cy + h * 0.12, cx + w * 0.06, cy + h * 0.16);
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.020
        ..strokeCap = StrokeCap.round
        ..color = _ink,
    );
  } else if (pose == _Pose.dizzy) {
    // X eyes + wavy mouth — the bonked look.
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.020
      ..strokeCap = StrokeCap.round
      ..color = _ink;
    for (final ex in <double>[leftX, rightX]) {
      final s = w * 0.030;
      canvas.drawLine(
          Offset(ex - s, eyeY - s), Offset(ex + s, eyeY + s), stroke);
      canvas.drawLine(
          Offset(ex + s, eyeY - s), Offset(ex - s, eyeY + s), stroke);
    }
    // Wavy (woozy) mouth.
    final p = Path()
      ..moveTo(cx - w * 0.06, cy + h * 0.15)
      ..quadraticBezierTo(
          cx - w * 0.02, cy + h * 0.12, cx, cy + h * 0.15)
      ..quadraticBezierTo(
          cx + w * 0.02, cy + h * 0.18, cx + w * 0.06, cy + h * 0.15);
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.018
        ..strokeCap = StrokeCap.round
        ..color = _ink,
    );
  } else if (pose == _Pose.thinking) {
    // Looking up-left.
    final pupil = Paint()..color = _ink;
    final sclera = Paint()..color = _cream;
    for (final ex in <double>[leftX, rightX]) {
      final c = Offset(ex - w * 0.008, eyeY - h * 0.005);
      canvas.drawOval(
        Rect.fromCenter(
            center: c, width: w * 0.046, height: h * 0.046),
        sclera,
      );
      canvas.drawOval(
        Rect.fromCenter(
            center: c, width: w * 0.046, height: h * 0.046),
        ink,
      );
      canvas.drawCircle(c.translate(-w * 0.008, -h * 0.008), w * 0.016, pupil);
    }
    // Neutral line mouth.
    canvas.drawLine(
      Offset(cx - w * 0.04, cy + h * 0.14),
      Offset(cx + w * 0.04, cy + h * 0.14),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.018
        ..strokeCap = StrokeCap.round
        ..color = _ink,
    );
  } else if (pose == _Pose.blink) {
    // Closed (blinking) eyes — gentle downward arcs — plus a smile.
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.020
      ..strokeCap = StrokeCap.round
      ..color = _ink;
    for (final ex in <double>[leftX, rightX]) {
      final p = Path()
        ..moveTo(ex - w * 0.040, eyeY)
        ..quadraticBezierTo(ex, eyeY + h * 0.022, ex + w * 0.040, eyeY);
      canvas.drawPath(p, stroke);
    }
    final p = Path()
      ..moveTo(cx - w * 0.060, cy + h * 0.12)
      ..quadraticBezierTo(
          cx, cy + h * 0.165, cx + w * 0.060, cy + h * 0.12);
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.022
        ..strokeCap = StrokeCap.round
        ..color = _ink,
    );
  } else {
    // Idle / walking — open eyes + smile.
    final pupil = Paint()..color = _ink;
    final sclera = Paint()..color = _cream;
    for (final ex in <double>[leftX, rightX]) {
      final c = Offset(ex, eyeY);
      canvas.drawOval(
        Rect.fromCenter(
            center: c, width: w * 0.048, height: h * 0.052),
        sclera,
      );
      canvas.drawOval(
        Rect.fromCenter(
            center: c, width: w * 0.048, height: h * 0.052),
        ink,
      );
      canvas.drawCircle(c.translate(w * 0.006, w * 0.004), w * 0.014, pupil);
      // Eye highlight.
      canvas.drawCircle(
          c.translate(-w * 0.008, -h * 0.012), w * 0.006, Paint()..color = _cream);
    }
    // Smile.
    final p = Path()
      ..moveTo(cx - w * 0.060, cy + h * 0.12)
      ..quadraticBezierTo(
          cx, cy + h * 0.165, cx + w * 0.060, cy + h * 0.12);
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.022
        ..strokeCap = StrokeCap.round
        ..color = _ink,
    );
  }
}
