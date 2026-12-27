import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class LetsKnowAiIcon extends StatelessWidget {
  final double size;
  final bool showBorder;

  const LetsKnowAiIcon({
    super.key,
    this.size = 44,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.navyPrimary, AppTheme.navyDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.26),
        border: showBorder
            ? Border.all(
                color: AppTheme.goldAccent.withValues(alpha: 0.85),
                width: 1.5,
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: AppTheme.navyDark.withValues(alpha: 0.22),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: CustomPaint(
        painter: _JusticeEmblemPainter(color: AppTheme.goldAccent),
      ),
    );
  }
}

class LetsKnowAiBrandLockup extends StatelessWidget {
  final bool darkBackground;
  final double iconSize;
  final String? subtitle;

  const LetsKnowAiBrandLockup({
    super.key,
    this.darkBackground = true,
    this.iconSize = 42,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final titleColor = darkBackground ? Colors.white : AppTheme.navyDark;
    final subColor = darkBackground ? Colors.white70 : Colors.grey.shade600;

    return Row(
      children: [
        LetsKnowAiIcon(size: iconSize),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 4,
                children: [
                  Text(
                    "Let's Know AI",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: titleColor,
                      fontSize: iconSize * 0.45,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.goldAccent.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: AppTheme.goldAccent.withValues(alpha: 0.7),
                      ),
                    ),
                    child: const Text(
                      'BNS • BNSS • BSA',
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        color: AppTheme.goldAccent,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: subColor, fontSize: 11.5),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _JusticeEmblemPainter extends CustomPainter {
  final Color color;

  _JusticeEmblemPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.055
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // Center pillar
    canvas.drawLine(
      Offset(w * 0.5, h * 0.24),
      Offset(w * 0.5, h * 0.76),
      stroke,
    );

    // Base stand
    canvas.drawLine(
      Offset(w * 0.32, h * 0.76),
      Offset(w * 0.68, h * 0.76),
      stroke,
    );

    // Top balance beam
    canvas.drawLine(
      Offset(w * 0.24, h * 0.36),
      Offset(w * 0.76, h * 0.36),
      stroke,
    );

    // Top crown dot
    canvas.drawCircle(Offset(w * 0.5, h * 0.22), w * 0.045, fill);

    // Left pan
    canvas.drawLine(
      Offset(w * 0.24, h * 0.36),
      Offset(w * 0.16, h * 0.54),
      stroke,
    );
    canvas.drawLine(
      Offset(w * 0.24, h * 0.36),
      Offset(w * 0.32, h * 0.54),
      stroke,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.24, h * 0.54),
        width: w * 0.18,
        height: h * 0.12,
      ),
      0,
      3.14159,
      false,
      stroke,
    );

    // Right pan
    canvas.drawLine(
      Offset(w * 0.76, h * 0.36),
      Offset(w * 0.68, h * 0.54),
      stroke,
    );
    canvas.drawLine(
      Offset(w * 0.76, h * 0.36),
      Offset(w * 0.84, h * 0.54),
      stroke,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.76, h * 0.54),
        width: w * 0.18,
        height: h * 0.12,
      ),
      0,
      3.14159,
      false,
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _JusticeEmblemPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}