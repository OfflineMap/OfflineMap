import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 탐색 중 로딩 인디케이터 (피그마 36:412)
/// 빈 원 둘레에 방사형 선을 그리고, 선 길이를 sin 파형으로 바꾸면서
/// 전체를 천천히 회전시킨다. repaint에 애니메이션을 넘겨
/// build/layout 없이 매 프레임 다시 그린다.
class RadialWaveLoader extends StatefulWidget {
  const RadialWaveLoader({
    super.key,
    this.size = 300,
    this.color = Colors.black,
  });

  final double size;
  final Color color;

  @override
  State<RadialWaveLoader> createState() => _RadialWaveLoaderState();
}

class _RadialWaveLoaderState extends State<RadialWaveLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: widget.size,
      child: CustomPaint(
        painter: _RadialWavePainter(_controller, widget.color),
      ),
    );
  }
}

class _RadialWavePainter extends CustomPainter {
  _RadialWavePainter(this.animation, this.color) : super(repaint: animation);

  final Animation<double> animation;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final side = math.min(size.width, size.height);
    final innerRadius = side * 0.30;
    final baseLength = side * 0.06;
    final waveLength = side * 0.16;
    const count = 90;

    final paint = Paint()
      ..color = color
      ..strokeWidth = side * 0.008
      ..strokeCap = StrokeCap.butt;

    for (var i = 0; i < count; i++) {
      final t = i / count;
      final angle = t * math.pi * 2 + animation.value * math.pi * 2;

      // 주기가 다른 두 파형을 겹쳐 불규칙한 폭발형 실루엣을 만든다.
      final waveA =
          (math.sin((t * 4.5 + animation.value * 1.6) * math.pi * 2) + 1) / 2;
      final waveB =
          (math.sin((t * 9.0 - animation.value * 2.2) * math.pi * 2) + 1) / 2;

      final length = baseLength +
          waveLength * (0.35 + waveA * 0.65) * (0.8 + waveB * 0.25);

      final start = Offset(
        center.dx + math.cos(angle) * innerRadius,
        center.dy + math.sin(angle) * innerRadius,
      );
      final end = Offset(
        center.dx + math.cos(angle) * (innerRadius + length),
        center.dy + math.sin(angle) * (innerRadius + length),
      );

      canvas.drawLine(start, end, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RadialWavePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
