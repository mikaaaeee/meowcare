import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

/// MeowCare's cat mascot. Its eyes follow [pointer] (a position on the
/// screen, in global coordinates) and it blinks every few seconds.
///
/// Pass null to make the cat look straight ahead.
/// [headOnly] draws just the head (used on the welcome screen).
class CatMascot extends StatefulWidget {
  const CatMascot({super.key, required this.pointer, this.headOnly = false});

  final ValueListenable<Offset?> pointer;
  final bool headOnly;

  @override
  State<CatMascot> createState() => _CatMascotState();
}

class _CatMascotState extends State<CatMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  );
  Timer? _blinkTimer;
  final _random = math.Random();

  @override
  void initState() {
    super.initState();
    _scheduleBlink();
  }

  void _scheduleBlink() {
    // Blink at a slightly random time, like a real cat
    final wait = Duration(milliseconds: 2500 + _random.nextInt(3000));
    _blinkTimer = Timer(wait, () async {
      if (!mounted) return;
      await _blink.forward();
      if (!mounted) return;
      await _blink.reverse();
      if (mounted) _scheduleBlink();
    });
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _blink.dispose();
    super.dispose();
  }

  /// Converts the screen position into a position inside this widget.
  Offset? _toLocal(Offset? global) {
    if (global == null) return null;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !box.attached) return null;
    return box.globalToLocal(global);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'MeowCare cat mascot',
      image: true,
      child: AnimatedBuilder(
        animation: Listenable.merge([widget.pointer, _blink]),
        builder: (context, _) => CustomPaint(
          painter: _CatPainter(
            headOnly: widget.headOnly,
            lookAt: _toLocal(widget.pointer.value),
            // 0 = eyes open, 1 = closed
            blink: Curves.easeInOut.transform(_blink.value),
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

/// Draws the cat. All shapes are drawn on a 300 × 320 "design" canvas,
/// then scaled to fit whatever space the widget gets.
class _CatPainter extends CustomPainter {
  _CatPainter({
    required this.lookAt,
    required this.blink,
    this.headOnly = false,
  });

  final Offset? lookAt; // local position to look at, or null
  final double blink;
  final bool headOnly;

  Size get _designSize =>
      headOnly ? const Size(300, 228) : const Size(300, 320);

  // Colours
  static const _fur = Color(0xFF3B0A24); // deep plum
  static const _furShade = Color(0xFF2A0619);
  static const _innerEar = Color(0xFFFF7EB6);
  static const _collar = Color(0xFFDB2777);
  static const _iris = Color(0xFFE11D48);
  static const _pupil = Color(0xFF2A0619);
  static const _noseMouth = Color(0xFFFF7EB6);
  static const _white = Colors.white;

  static const _leftEye = Offset(106, 122);
  static const _rightEye = Offset(194, 122);

  @override
  void paint(Canvas canvas, Size size) {
    // Fit the design canvas into the real size, centred
    final scale = math.min(
      size.width / _designSize.width,
      size.height / _designSize.height,
    );
    final origin = Offset(
      (size.width - _designSize.width * scale) / 2,
      (size.height - _designSize.height * scale) / 2,
    );

    // Where the pointer is, in design coordinates
    final target = lookAt == null ? null : (lookAt! - origin) / scale;

    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(scale);
    // Keep everything inside the design box (the body is cut at the bottom)
    canvas.clipRect(Offset.zero & _designSize);

    final paint = Paint()..isAntiAlias = true;

    if (!headOnly) _drawBodyAndBackground(canvas, paint);

    _drawHead(canvas, paint, target);

    if (!headOnly) _drawCollar(canvas, paint);

    canvas.restore();
  }

  void _drawBodyAndBackground(Canvas canvas, Paint paint) {
    // ── Background circle + sparkles ───────────────────────────────
    canvas.drawCircle(
      const Offset(150, 150),
      140,
      paint..color = _white.withValues(alpha: 0.45),
    );
    paint.color = _white.withValues(alpha: 0.9);
    for (final dot in const [
      Offset(28, 60), Offset(270, 40), Offset(250, 250), Offset(40, 230),
      Offset(285, 150), Offset(15, 150), Offset(220, 300),
    ]) {
      canvas.drawCircle(dot, 3, paint);
    }

    // ── Tail ───────────────────────────────────────────────────────
    final tail = Path()
      ..moveTo(95, 300)
      ..cubicTo(40, 300, 10, 270, 0, 245);
    canvas.drawPath(
      tail,
      Paint()
        ..color = _fur
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..strokeCap = StrokeCap.round,
    );

    // ── Body ───────────────────────────────────────────────────────
    paint.color = _fur;
    canvas.drawOval(const Rect.fromLTWH(62, 178, 176, 200), paint);
    // shading on the right side of the body
    paint.color = _furShade;
    canvas.drawPath(
      Path()
        ..moveTo(210, 200)
        ..quadraticBezierTo(250, 260, 232, 330)
        ..lineTo(200, 330)
        ..quadraticBezierTo(215, 260, 195, 205)
        ..close(),
      paint,
    );

    // white chest
    paint.color = _white;
    canvas.drawOval(const Rect.fromLTWH(113, 208, 74, 86), paint);

    // front legs (thin dark lines) and white paws
    final leg = Paint()
      ..color = _furShade
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(122, 260), const Offset(122, 305), leg);
    canvas.drawLine(const Offset(178, 260), const Offset(178, 305), leg);
    paint.color = _white;
    canvas.drawOval(const Rect.fromLTWH(92, 300, 46, 26), paint);
    canvas.drawOval(const Rect.fromLTWH(162, 300, 46, 26), paint);
  }

  void _drawCollar(Canvas canvas, Paint paint) {
    // ── Collar + name tag ──────────────────────────────────────────
    paint.color = _collar;
    canvas.drawPath(
      Path()
        ..moveTo(78, 198)
        ..quadraticBezierTo(150, 232, 222, 198)
        ..lineTo(216, 220)
        ..quadraticBezierTo(150, 252, 84, 220)
        ..close(),
      paint,
    );
    paint.color = const Color(0xFFFBCFE8);
    canvas.drawCircle(const Offset(150, 250), 15, paint);
    final tag = TextPainter(
      text: const TextSpan(
        text: 'M',
        style: TextStyle(
          color: _fur,
          fontSize: 17,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tag.paint(canvas, Offset(150 - tag.width / 2, 250 - tag.height / 2));
  }

  void _drawHead(Canvas canvas, Paint paint, Offset? target) {
    // ── Ears ───────────────────────────────────────────────────────
    paint.color = _fur;
    canvas.drawPath(_roundedTriangle(const Offset(48, 118), const Offset(62, 22), const Offset(128, 62)), paint);
    canvas.drawPath(_roundedTriangle(const Offset(252, 118), const Offset(238, 22), const Offset(172, 62)), paint);
    paint.color = _innerEar;
    canvas.drawPath(_roundedTriangle(const Offset(66, 92), const Offset(72, 42), const Offset(108, 66)), paint);
    canvas.drawPath(_roundedTriangle(const Offset(234, 92), const Offset(228, 42), const Offset(192, 66)), paint);

    // ── Head ───────────────────────────────────────────────────────
    paint.color = _fur;
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(150, 128), width: 218, height: 172),
      paint,
    );

    // ── Eyes (follow the pointer) ──────────────────────────────────
    _drawEye(canvas, _leftEye, target);
    _drawEye(canvas, _rightEye, target);

    // ── Nose, mouth, whiskers ──────────────────────────────────────
    paint.color = _noseMouth;
    canvas.drawPath(
      _roundedTriangle(const Offset(140, 152), const Offset(160, 152), const Offset(150, 163)),
      paint,
    );
    final mouth = Paint()
      ..color = _noseMouth
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(150, 163)
        ..quadraticBezierTo(146, 176, 134, 172)
        ..moveTo(150, 163)
        ..quadraticBezierTo(154, 176, 166, 172),
      mouth,
    );

    final whisker = Paint()
      ..color = _white
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(18, 150), const Offset(90, 158), whisker);
    canvas.drawLine(const Offset(22, 172), const Offset(90, 166), whisker);
    canvas.drawLine(const Offset(282, 150), const Offset(210, 158), whisker);
    canvas.drawLine(const Offset(278, 172), const Offset(210, 166), whisker);
  }

  void _drawEye(Canvas canvas, Offset center, Offset? target) {
    const eyeRadius = 27.0;
    const maxLook = 9.0; // how far the iris can move from the centre

    // Direction to the pointer, capped so the iris stays inside the eye
    var look = Offset.zero;
    if (target != null) {
      final delta = target - center;
      final distance = delta.distance;
      if (distance > 0) {
        final reach = math.min(maxLook, distance / 12);
        look = delta / distance * reach;
      }
    }

    final openness = 1 - blink * 0.92;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    // Blinking squashes the eye vertically
    canvas.scale(1, openness);

    final paint = Paint()..isAntiAlias = true;
    final eyeShape = Rect.fromCircle(center: Offset.zero, radius: eyeRadius);
    canvas.clipPath(Path()..addOval(eyeShape));

    paint.color = _white;
    canvas.drawOval(eyeShape, paint);

    paint.color = _iris;
    canvas.drawOval(
      Rect.fromCenter(center: look, width: 30, height: 36),
      paint,
    );
    paint.color = _pupil;
    canvas.drawOval(
      Rect.fromCenter(center: look, width: 11, height: 26),
      paint,
    );
    paint.color = _white;
    canvas.drawCircle(look + const Offset(6, -9), 4.5, paint);

    canvas.restore();
  }

  /// A triangle with softly rounded corners.
  Path _roundedTriangle(Offset a, Offset b, Offset c) {
    const r = 0.18; // how much of each side is used for rounding
    Offset lerp(Offset p, Offset q, double t) => Offset.lerp(p, q, t)!;
    return Path()
      ..moveTo(lerp(a, b, r).dx, lerp(a, b, r).dy)
      ..lineTo(lerp(a, b, 1 - r).dx, lerp(a, b, 1 - r).dy)
      ..quadraticBezierTo(b.dx, b.dy, lerp(b, c, r).dx, lerp(b, c, r).dy)
      ..lineTo(lerp(b, c, 1 - r).dx, lerp(b, c, 1 - r).dy)
      ..quadraticBezierTo(c.dx, c.dy, lerp(c, a, r).dx, lerp(c, a, r).dy)
      ..lineTo(lerp(c, a, 1 - r).dx, lerp(c, a, 1 - r).dy)
      ..quadraticBezierTo(a.dx, a.dy, lerp(a, b, r).dx, lerp(a, b, r).dy)
      ..close();
  }

  @override
  bool shouldRepaint(_CatPainter old) =>
      old.lookAt != lookAt || old.blink != blink || old.headOnly != headOnly;
}
