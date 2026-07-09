import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 탐색 중 로딩 인디케이터 (피그마 36:412)
/// 빈 원 둘레에 방사형 선을 고정해 두고, 각도 방향으로 완만한 파형을
/// 겹쳐 이웃한 선들이 함께 넘실거리게 한다. 파형의 위상만 시간에 따라
/// 천천히 흘려보내서 물결이 원 둘레를 부드럽게 도는 느낌을 만든다.
/// repaint에 애니메이션을 넘겨 build/layout 없이 매 프레임 다시 그린다.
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
    duration: const Duration(milliseconds: 8000),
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
  _RadialWavePainter(this.animation, this.color)
      : _jitter = _buildJitter(),
        super(repaint: animation);

  final Animation<double> animation;
  final Color color;

  /// 선마다 고정된 미세 오차. 이웃 선과 살짝 어긋난 들쭉날쭉한
  /// 질감을 만들되, 시간에 따라 변하지 않아 움직임은 부드럽게 유지된다.
  final List<double> _jitter;

  static const int _count = 100;

  static List<double> _buildJitter() {
    final random = math.Random(7);
    return List.generate(_count, (_) => (random.nextDouble() - 0.5) * 0.16);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final side = math.min(size.width, size.height);
    final innerRadius = side * 0.22;
    final minLength = side * 0.02;
    final maxExtra = side * 0.27;

    final paint = Paint()
      ..color = color
      ..strokeWidth = side * 0.008
      ..strokeCap = StrokeCap.butt;

    final t = animation.value;

    for (var i = 0; i < _count; i++) {
      final angle = (i / _count) * math.pi * 2;

      // 각도 방향의 낮은 주파수 파형 3개를 겹친다.
      // 위상이 서로 다른 속도·방향으로 흐르므로 물결 봉우리들이
      // 천천히 돌면서 만나고 흩어져 별 모양 로브가 불규칙하게 변한다.
      final wave = 0.42 +
          0.34 * math.sin(5 * angle + 2 * math.pi * t) +
          0.24 * math.sin(3 * angle - 2 * math.pi * t * 2) +
          0.12 * math.sin(9 * angle + 2 * math.pi * t * 3);

      final length =
          minLength + maxExtra * (wave + _jitter[i]).clamp(0.0, 1.0);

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
