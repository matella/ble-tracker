import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../state/radar_blips.dart';

class RadarPainter extends CustomPainter {
  RadarPainter({
    required this.blips,
    required this.sweepAngle,
    required this.ringRadii,
    this.ringLabels = const [],
  });

  final List<RadarBlip> blips;
  final double sweepAngle;
  final List<double> ringRadii; // fractions of canvas radius, one per band
  final List<String> ringLabels;

  static const _ringColor = Color(0xFF1E4D3A);
  static const _blipColor = Color(0xFF4ADE80);
  static const _sweepTrailRadians = 0.85;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;

    // Cosmetic sweep (FR-16): trailing glowing wedge ending at sweepAngle.
    // SweepGradient spans [0, 2π] and rotates by sweepAngle so the bright
    // leading edge lands at sweepAngle and the rest of the disc stays clear.
    const trailFraction = _sweepTrailRadians / (2 * math.pi);
    final sweepPaint = Paint()
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: 2 * math.pi,
        colors: const [
          Color(0x004ADE80),
          Color(0x004ADE80),
          Color(0x404ADE80),
        ],
        stops: const [0.0, 1.0 - trailFraction, 1.0],
        transform: GradientRotation(sweepAngle),
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, sweepPaint);

    // Crisp leading sweep beam.
    final beamPaint = Paint()
      ..color = const Color(0x884ADE80)
      ..strokeWidth = 1.5;
    canvas.drawLine(
      center,
      center + Offset.fromDirection(sweepAngle, radius),
      beamPaint,
    );

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = _ringColor;
    for (var i = 0; i < ringRadii.length; i++) {
      final r = ringRadii[i] * radius;
      canvas.drawCircle(center, r, ringPaint);
      if (i < ringLabels.length && ringLabels[i].isNotEmpty) {
        final tp = TextPainter(
          text: TextSpan(
            text: ringLabels[i],
            style: const TextStyle(color: Color(0x994ADE80), fontSize: 10),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - r + 2));
      }
    }

    // Center dot = the user (FR-13).
    canvas.drawCircle(center, 5, Paint()..color = _blipColor);

    final blipPaint = Paint();
    final haloPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final blip in blips) {
      final pos =
          center + Offset.fromDirection(blip.angle, blip.radius * radius);
      blipPaint.color = _blipColor.withValues(alpha: blip.opacity);
      canvas.drawCircle(pos, 7, blipPaint);
      haloPaint.color = _blipColor.withValues(alpha: blip.opacity * 0.4);
      canvas.drawCircle(pos, 11, haloPaint);
    }
  }

  @override
  bool shouldRepaint(RadarPainter old) =>
      old.blips != blips ||
      old.sweepAngle != sweepAngle ||
      old.ringRadii != ringRadii ||
      old.ringLabels != ringLabels;
}
