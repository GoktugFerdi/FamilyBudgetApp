import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 3 katmanlı organik Bezier + yükselen kıvılcım fizik animasyonlu canlı ateş widget'ı.
/// Seri aktifken 60/120fps akıcı biçimde alevlenerek hareket eder; seri 0 iken
/// pil tasarrufu için animasyonu durdurur ve dingin köz hâlinde görünür.
class AnimatedFlameIcon extends StatefulWidget {
  final double size;
  final bool isActive;
  final bool isAtRisk;

  const AnimatedFlameIcon({
    super.key,
    this.size = 24,
    this.isActive = true,
    this.isAtRisk = false,
  });

  @override
  State<AnimatedFlameIcon> createState() => _AnimatedFlameIconState();
}

class _AnimatedFlameIconState extends State<AnimatedFlameIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1650),
    );
    if (widget.isActive) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedFlameIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isActive && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!widget.isActive || reduceMotion) {
      return SizedBox(
        width: widget.size,
        height: widget.size,
        child: CustomPaint(
          painter: _OrganicFlamePainter(
            phase: 0.25,
            isActive: widget.isActive,
            isAtRisk: widget.isAtRisk,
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
          return CustomPaint(
            painter: _OrganicFlamePainter(
              phase: _controller.value,
              isActive: widget.isActive,
              isAtRisk: widget.isAtRisk,
            ),
          );
        },
      ),
    );
  }
}

class _OrganicFlamePainter extends CustomPainter {
  final double phase;
  final bool isActive;
  final bool isAtRisk;

  _OrganicFlamePainter({
    required this.phase,
    required this.isActive,
    required this.isAtRisk,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final t = phase * 2 * math.pi;

    // İkili harmonik salınım — doğal, tekrarlayıcı görünmeyen alev hareketi
    final sway1 = isActive ? math.sin(t) * w * 0.065 : 0.0;
    final sway2 = isActive ? math.cos(t * 2.0 + 0.6) * w * 0.045 : 0.0;
    final stretch = isActive ? math.sin(t * 2.0) * h * 0.045 : 0.0;
    final breathe = isActive ? math.cos(t) * w * 0.025 : 0.0;

    if (!isActive) {
      // Dingin / pasif köz silueti
      final dormantPath = _buildFlamePath(
        w: w,
        h: h,
        tipX: w * 0.5,
        tipY: h * 0.18,
        bellyLeft: w * 0.18,
        bellyRight: w * 0.82,
        bottomY: h * 0.90,
      );
      final paint = Paint()
        ..color = Colors.grey.withValues(alpha: 0.45)
        ..style = PaintingStyle.fill;
      canvas.drawPath(dormantPath, paint);
      return;
    }

    // 0. Yumuşak ortam parıltısı (glow)
    final glowColor = isAtRisk
        ? const Color(0xFFD97706).withValues(alpha: 0.24)
        : const Color(0xFFEA580C).withValues(alpha: 0.28);
    final glowPaint = Paint()
      ..color = glowColor
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.22);
    canvas.drawCircle(Offset(w * 0.5, h * 0.60), w * 0.34 + breathe, glowPaint);

    // 1. Dış Katman — Derin Kor Turuncusu
    final outerPath = _buildFlamePath(
      w: w,
      h: h,
      tipX: w * 0.50 + sway1 + sway2 * 0.5,
      tipY: h * 0.11 - stretch,
      bellyLeft: w * 0.14 - breathe,
      bellyRight: w * 0.86 + breathe,
      bottomY: h * 0.92,
    );
    final outerGradient = LinearGradient(
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
      colors: isAtRisk
          ? const [Color(0xFFB45309), Color(0xFFD97706), Color(0xFFF59E0B)]
          : const [Color(0xFFB91C1C), Color(0xFFEA580C), Color(0xFFFB923C)],
    );
    canvas.drawPath(
      outerPath,
      Paint()..shader = outerGradient.createShader(Offset.zero & size),
    );

    // 2. Orta Katman — Zıt Fazlı Dans Eden Alev Dili
    final midPath = _buildFlamePath(
      w: w,
      h: h,
      tipX: w * 0.50 - sway1 * 0.7 + sway2,
      tipY: h * 0.28 + stretch * 0.6,
      bellyLeft: w * 0.25,
      bellyRight: w * 0.75,
      bottomY: h * 0.90,
    );
    const midGradient = LinearGradient(
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
      colors: [Color(0xFFF97316), Color(0xFFFACC15)],
    );
    canvas.drawPath(
      midPath,
      Paint()..shader = midGradient.createShader(Offset.zero & size),
    );

    // 3. İç Çekirdek — Sıcak Güneş Sarısı
    final corePath = _buildFlamePath(
      w: w,
      h: h,
      tipX: w * 0.50 + sway2 * 0.5,
      tipY: h * 0.48 - stretch * 0.4,
      bellyLeft: w * 0.36,
      bellyRight: w * 0.64,
      bottomY: h * 0.88,
    );
    const coreGradient = LinearGradient(
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
      colors: [Color(0xFFFEF08A), Color(0xFFFFFBEB)],
    );
    canvas.drawPath(
      corePath,
      Paint()..shader = coreGradient.createShader(Offset.zero & size),
    );

    // 4. Yükselen Kıvılcım Parçacığı (Spark)
    final sparkProgress = phase;
    final sparkOpacity = math.sin(sparkProgress * math.pi).clamp(0.0, 1.0);
    if (sparkOpacity > 0.05) {
      final sparkX = w * 0.52 + math.sin(t * 1.5) * w * 0.14;
      final sparkY = h * (0.28 - sparkProgress * 0.25);
      final sparkRadius = w * (0.055 * (1 - sparkProgress * 0.5));
      canvas.drawCircle(
        Offset(sparkX, sparkY),
        sparkRadius,
        Paint()
          ..color = const Color(0xFFFDE047).withValues(alpha: sparkOpacity * 0.9),
      );
    }
  }

  Path _buildFlamePath({
    required double w,
    required double h,
    required double tipX,
    required double tipY,
    required double bellyLeft,
    required double bellyRight,
    required double bottomY,
  }) {
    final cx = w * 0.5;
    final path = Path()
      ..moveTo(cx, bottomY)
      ..cubicTo(
        bellyLeft,
        bottomY,
        bellyLeft * 0.92,
        h * 0.52,
        tipX,
        tipY,
      )
      ..cubicTo(
        bellyRight * 1.04,
        h * 0.50,
        bellyRight,
        bottomY,
        cx,
        bottomY,
      )
      ..close();
    return path;
  }

  @override
  bool shouldRepaint(covariant _OrganicFlamePainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.isActive != isActive ||
        oldDelegate.isAtRisk != isAtRisk;
  }
}
