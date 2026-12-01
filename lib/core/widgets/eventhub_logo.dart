import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class EventHubLogo extends StatelessWidget {
  const EventHubLogo({super.key, this.size = 56});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xff603bc6)
            : Theme.of(context).colorScheme.primary,
        borderRadius: BorderRadius.circular(size * 17 / 56),
      ),
      child: CustomPaint(
        size: Size.square(size),
        painter: const _FourPetalPainter(),
      ),
    ),
  );
}

class _FourPetalPainter extends CustomPainter {
  const _FourPetalPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.width / 56);
    final petal = Path()
      ..moveTo(0, -1.5)
      ..cubicTo(-11, -6, -7.5, -17, -1.5, -16)
      ..cubicTo(4.5, -16, 5.5, -7, 0, -1.5)
      ..close();
    final paint = Paint()..color = Colors.white;
    for (var i = 0; i < 4; i++) {
      canvas.drawPath(petal, paint);
      canvas.rotate(math.pi / 2);
    }
  }

  @override
  bool shouldRepaint(_FourPetalPainter oldDelegate) => false;
}
