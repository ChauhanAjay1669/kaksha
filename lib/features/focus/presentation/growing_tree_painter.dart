import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Lightweight CustomPainter that gradually grows a tree as a focus session
/// progresses from 0.0 to 1.0.
class GrowingTreeView extends StatelessWidget {
  const GrowingTreeView({
    super.key,
    required this.progress,
    this.size = 180,
  });

  final double progress;
  final double size;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Focus tree ${(progress * 100).toInt()} percent grown',
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _TreePainter(
            progress: progress.clamp(0.0, 1.0),
            trunkColor: const Color(0xFF6D4C41),
            leafColor: cs.primary,
            accentColor: cs.secondary,
            groundColor: cs.outline,
          ),
        ),
      ),
    );
  }
}

class _TreePainter extends CustomPainter {
  _TreePainter({
    required this.progress,
    required this.trunkColor,
    required this.leafColor,
    required this.accentColor,
    required this.groundColor,
  });

  final double progress;
  final Color trunkColor;
  final Color leafColor;
  final Color accentColor;
  final Color groundColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final baseY = h * 0.86;
    final centerX = w * 0.5;

    // Ground line
    final groundPaint = Paint()
      ..color = groundColor
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.2, baseY),
      Offset(w * 0.8, baseY),
      groundPaint,
    );

    // Trunk grows in 0.0 -> 0.5
    final trunkProgress = (progress / 0.5).clamp(0.0, 1.0);
    final trunkHeight = h * 0.36 * trunkProgress;
    final trunkTopY = baseY - trunkHeight;

    final trunkPaint = Paint()
      ..color = trunkColor
      ..strokeWidth = 6 + 4 * trunkProgress
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(centerX, baseY),
      Offset(centerX, trunkTopY),
      trunkPaint,
    );

    // Branches appear 0.3 -> 0.7
    if (progress > 0.3) {
      final branchP = ((progress - 0.3) / 0.4).clamp(0.0, 1.0);
      final branchPaint = Paint()
        ..color = trunkColor
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(centerX, trunkTopY + trunkHeight * 0.35),
        Offset(centerX - 24 * branchP, trunkTopY + trunkHeight * 0.1),
        branchPaint,
      );
      canvas.drawLine(
        Offset(centerX, trunkTopY + trunkHeight * 0.25),
        Offset(centerX + 24 * branchP, trunkTopY + trunkHeight * 0.02),
        branchPaint,
      );
    }

    // Canopy grows 0.35 -> 1.0
    if (progress > 0.35) {
      final canopyP = ((progress - 0.35) / 0.65).clamp(0.0, 1.0);
      final leafPaint = Paint()..color = leafColor.withValues(alpha: 0.9);
      canvas.drawCircle(
        Offset(centerX, trunkTopY - 8 * canopyP),
        30 * canopyP,
        leafPaint,
      );
      canvas.drawCircle(
        Offset(centerX - 22 * canopyP, trunkTopY + 6),
        20 * canopyP,
        leafPaint,
      );
      canvas.drawCircle(
        Offset(centerX + 22 * canopyP, trunkTopY + 4),
        20 * canopyP,
        leafPaint,
      );
    }

    // Blossoms at >= 0.9
    if (progress >= 0.9) {
      final bloomP = ((progress - 0.9) / 0.1).clamp(0.0, 1.0);
      final bloomPaint = Paint()..color = accentColor;
      for (var i = 0; i < 4; i++) {
        final angle = i * math.pi / 2 + 0.4;
        canvas.drawCircle(
          Offset(
            centerX + math.cos(angle) * 20,
            trunkTopY - 6 + math.sin(angle) * 14,
          ),
          4 * bloomP,
          bloomPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_TreePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
