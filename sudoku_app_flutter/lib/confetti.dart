/*
 * qqwing - Sudoku solver and generator
 * Copyright (C) 2006-2014 Stephen Ostermiller http://ostermiller.org/
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 */

import 'dart:math';

import 'package:flutter/material.dart';

/// Rain of confetti from the top edge, played whenever [trigger] changes.
///
/// The `confetti` package paints relative to its own box origin and is clipped
/// to it, which made it impossible to have it fall over the whole screen from
/// the top; this painter does it directly and stops on its own.
class ConfettiOverlay extends StatefulWidget {
  const ConfettiOverlay({
    super.key,
    required this.trigger,
    this.duration = const Duration(seconds: 4),
    this.pieces = 140,
  });

  final int trigger;
  final Duration duration;
  final int pieces;

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  @override
  void initState() {
    super.initState();
    if (widget.trigger > 0) _controller.forward(from: 0);
  }

  @override
  void didUpdateWidget(ConfettiOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trigger != widget.trigger) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final palette = [
      colors.primary,
      colors.secondary,
      colors.tertiary,
      colors.error,
      colors.primaryFixed,
    ];
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          key: const ValueKey('confetti-paint'),
          size: Size.infinite,
          painter: ConfettiPainter(
            progress: _controller.value,
            pieces: widget.pieces,
            palette: palette,
          ),
        ),
      ),
    );
  }
}

/// Deterministic pieces, so the same progress always paints the same frame.
class ConfettiPainter extends CustomPainter {
  ConfettiPainter({
    required this.progress,
    required this.pieces,
    required this.palette,
  });

  final double progress;
  final int pieces;
  final List<Color> palette;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final paint = Paint()..style = PaintingStyle.fill;
    final fade = progress < 0.8 ? 1.0 : (1 - progress) / 0.2;

    for (int i = 0; i < pieces; i++) {
      final random = Random(i * 7919);
      final startX = random.nextDouble();
      final speed = 1.2 + random.nextDouble() * 1.6;
      final delay = random.nextDouble() * 0.35;
      final local = ((progress - delay) * speed) % 1.0;
      if (progress < delay || local <= 0) continue;

      final sway = sin((progress * 6 + i) * pi) * size.width * 0.04;
      final x = startX * size.width + sway;
      final y = local * (size.height + 40) - 20;
      final width = 6.0 + random.nextDouble() * 6;
      final height = width * (0.5 + random.nextDouble());
      final angle = (progress * 8 + i) * pi;

      paint.color = palette[i % palette.length].withValues(
        alpha: fade.clamp(0.0, 1.0),
      );
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: width, height: height),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.pieces != pieces ||
      oldDelegate.palette != palette;
}
