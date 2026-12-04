import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Köşe vizör çerçevesi, stilize fiş çizgileri ve yukarı-aşağı yumuşak
/// tarama ışını çizen organik CustomPainter fiş tarayıcı animasyonu.
class AnimatedReceiptScannerIcon extends StatefulWidget {
  final double size;
  final Color color;
  final bool showReceiptLines;
  final Duration duration;

  const AnimatedReceiptScannerIcon({
    super.key,
    this.size = 24,
    required this.color,
    this.showReceiptLines = true,
    this.duration = const Duration(milliseconds: 2200),
  });

  @override
  State<AnimatedReceiptScannerIcon> createState() =>
      _AnimatedReceiptScannerIconState();
}

class _AnimatedReceiptScannerIconState extends State<AnimatedReceiptScannerIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      return SizedBox(
        width: widget.size,
        height: widget.size,
        child: CustomPaint(
          painter: _ReceiptScannerPainter(
            progress: 0.5,
            color: widget.color,
            showReceiptLines: widget.showReceiptLines,
          ),
        ),
      );
    }

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          // Yumuşak sinüzoidal yukarı-aşağı salınım (0.0 -> 1.0 -> 0.0)
          final sweep = 0.5 - 0.5 * math.cos(_controller.value * 2 * math.pi);
          return CustomPaint(
            painter: _ReceiptScannerPainter(
              progress: sweep,
              color: widget.color,
              showReceiptLines: widget.showReceiptLines,
            ),
          );
        },
      ),
    );
  }
}

class _ReceiptScannerPainter extends CustomPainter {
  final double progress;
  final Color color;
  final bool showReceiptLines;

  _ReceiptScannerPainter({
    required this.progress,
    required this.color,
    required this.showReceiptLines,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = (w * 0.085).clamp(1.6, 3.2);
    final pad = w * 0.10;
    final cornerLen = w * 0.22;
    final radius = w * 0.08;

    // 1. Vizör Köşe Çerçeveleri (4 Köşe)
    final bracketPaint = Paint()
      ..color = color.withValues(alpha: 0.90)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Sol üst
    canvas.drawPath(
      Path()
        ..moveTo(pad, pad + cornerLen)
        ..lineTo(pad, pad + radius)
        ..quadraticBezierTo(pad, pad, pad + radius, pad)
        ..lineTo(pad + cornerLen, pad),
      bracketPaint,
    );
    // Sağ üst
    canvas.drawPath(
      Path()
        ..moveTo(w - pad - cornerLen, pad)
        ..lineTo(w - pad - radius, pad)
        ..quadraticBezierTo(w - pad, pad, w - pad, pad + radius)
        ..lineTo(w - pad, pad + cornerLen),
      bracketPaint,
    );
    // Sol alt
    canvas.drawPath(
      Path()
        ..moveTo(pad, h - pad - cornerLen)
        ..lineTo(pad, h - pad - radius)
        ..quadraticBezierTo(pad, h - pad, pad + radius, h - pad)
        ..lineTo(pad + cornerLen, h - pad),
      bracketPaint,
    );
    // Sağ alt
    canvas.drawPath(
      Path()
        ..moveTo(w - pad - cornerLen, h - pad)
        ..lineTo(w - pad - radius, h - pad)
        ..quadraticBezierTo(w - pad, h - pad, w - pad, h - pad - radius)
        ..lineTo(w - pad, h - pad - cornerLen),
      bracketPaint,
    );

    // 2. İç Fiş Satırları (tarama çizgisi üzerinden geçtikçe parlar)
    final scanY = h * (0.20 + progress * 0.60);
    if (showReceiptLines) {
      final lineYs = [h * 0.32, h * 0.49, h * 0.66];
      final lineWidths = [0.46, 0.34, 0.40];
      for (int i = 0; i < lineYs.length; i++) {
        final ly = lineYs[i];
        final dist = (scanY - ly).abs() / (h * 0.25);
        final highlight = (1.0 - dist).clamp(0.0, 1.0);
        final linePaint = Paint()
          ..color = color.withValues(alpha: 0.24 + highlight * 0.56)
          ..strokeWidth = (stroke * 0.72).clamp(1.2, 2.5)
          ..strokeCap = StrokeCap.round;

        final startX = w * 0.27;
        final endX = startX + w * lineWidths[i];
        canvas.drawLine(Offset(startX, ly), Offset(endX, ly), linePaint);
      }
    }

    // 3. Yumuşak Işık İzi (Glow Trail)
    final trailRect = Rect.fromLTRB(
      pad + stroke,
      (scanY - h * 0.10).clamp(pad, h - pad),
      w - pad - stroke,
      (scanY + h * 0.10).clamp(pad, h - pad),
    );
    final trailPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: 0.0),
          color.withValues(alpha: 0.26),
          color.withValues(alpha: 0.0),
        ],
      ).createShader(trailRect);
    canvas.drawRect(trailRect, trailPaint);

    // 4. Keskin Tarama Lazer Çizgisi
    final beamPaint = Paint()
      ..color = color
      ..strokeWidth = (stroke * 0.85).clamp(1.4, 2.8)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(pad + stroke * 0.8, scanY),
      Offset(w - pad - stroke * 0.8, scanY),
      beamPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ReceiptScannerPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.showReceiptLines != showReceiptLines;
  }
}
