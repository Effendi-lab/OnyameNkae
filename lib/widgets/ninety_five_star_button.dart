import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../utils/constants.dart';

/// A nine-pointed star button with the number 95 inside.
class NinetyFiveStarButton extends StatelessWidget {
  final VoidCallback onPressed;
  final double size;

  const NinetyFiveStarButton({
    super.key,
    required this.onPressed,
    this.size = 32,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: '95 counter',
      onPressed: onPressed,
      icon: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size.square(size),
              painter: const _NinePointedStarPainter(color: AppColors.accent),
            ),
            Text(
              '95',
              style: TextStyle(
                fontSize: size * 0.28,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                height: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NinePointedStarPainter extends CustomPainter {
  const _NinePointedStarPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.shortestSide / 2;
    final innerRadius = outerRadius * 0.5;
    const points = 9;

    final path = Path();
    for (var i = 0; i < points * 2; i++) {
      final radius = i.isEven ? outerRadius : innerRadius;
      final angle = -math.pi / 2 + i * math.pi / points;
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _NinePointedStarPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
