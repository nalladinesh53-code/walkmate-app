// lib/shared/widgets/ring_progress_painter.dart

import 'dart:math' as math;
import 'package:flutter/material.dart';

class RingProgressPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final Color trackColor;
  final Color progressColor;

  RingProgressPainter({
    required this.progress,
    this.strokeWidth = 14,
    this.trackColor = const Color(0xFF1A2744),
    this.progressColor = const Color(0xFF0F9E74),
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);

      final gradient = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: sweepAngle - math.pi / 2,
        colors: const [
          Color(0xFF1D9E75),
          Color(0xFF0F9E74),
        ],
        transform: const GradientRotation(-math.pi / 2),
      );

      final progressPaint = Paint()
        ..shader = gradient.createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweepAngle,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(RingProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor;
  }
}

class AnimatedRingProgress extends StatefulWidget {
  final double progress;
  final double size;
  final double strokeWidth;
  final Color trackColor;
  final Color progressColor;
  final Widget? child;

  const AnimatedRingProgress({
    super.key,
    required this.progress,
    this.size = 200,
    this.strokeWidth = 14,
    this.trackColor = const Color(0xFF1A2744),
    this.progressColor = const Color(0xFF0F9E74),
    this.child,
  });

  @override
  State<AnimatedRingProgress> createState() => _AnimatedRingProgressState();
}

class _AnimatedRingProgressState extends State<AnimatedRingProgress>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  double _previousProgress = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _animation = Tween<double>(
      begin: 0,
      end: widget.progress,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));

    _controller.forward();
  }

  @override
  void didUpdateWidget(AnimatedRingProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress != widget.progress) {
      _previousProgress = _animation.value;
      _animation = Tween<double>(
        begin: _previousProgress,
        end: widget.progress,
      ).animate(CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOut,
      ));
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            children: [
              CustomPaint(
                size: Size(widget.size, widget.size),
                painter: RingProgressPainter(
                  progress: _animation.value,
                  strokeWidth: widget.strokeWidth,
                  trackColor: widget.trackColor,
                  progressColor: widget.progressColor,
                ),
              ),
              if (widget.child != null)
                Positioned.fill(
                  child: Center(child: widget.child),
                ),
            ],
          ),
        );
      },
    );
  }
}