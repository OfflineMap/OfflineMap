import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 탐색 중 로딩 인디케이터 (피그마 36:412)
/// 빈 원 둘레에 방사형 선을 고정해 두고, 선마다 다른 위상·속도·진폭의
/// sin 파형으로 길이만 늘였다 줄여 불규칙하게 맥동하는 느낌을 만든다.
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
    duration: const Duration(milliseconds: 4000),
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
      : _lines = _buildLineParams(),
        super(repaint: animation);

  final Animation<double> animation;
  final Color color;
  final List<_LineParams> _lines;

  static const int _count = 90;

  /// 선마다 고정 랜덤 파라미터를 만들어 서로 다르게 맥동하게 한다.
  /// seed를 고정해 리빌드돼도 모양이 튀지 않고,
  /// 속도를 정수 배로 둬서 repeat 루프가 매끄럽게 이어진다.
  static List<_LineParams> _buildLineParams() {
    final random = math.Random(7);
    return List.generate(_count, (i) {
      return _LineParams(
        phase: random.nextDouble(),
        speed: 2 + random.nextInt(4), // 루프당 2~5회 진동
        amplitude: 0.4 + random.nextDouble() * 0.6,
        base: 0.2 + random.nextDouble() * 0.5,
      );
    });
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final side = math.min(size.width, size.height);
    final innerRadius = side * 0.30;
    final minLength = side * 0.03;
    final maxExtra = side * 0.17;

    final paint = Paint()
      ..color = color
      ..strokeWidth = side * 0.008
      ..strokeCap = StrokeCap.butt;

    for (var i = 0; i < _count; i++) {
      final line = _lines[i];
      final angle = (i / _count) * math.pi * 2;

      // 각 선이 자기 위상/속도로 0~1 사이를 오간다.
      final wave = (math.sin(
                (animation.value * line.speed + line.phase) * math.pi * 2,
              ) +
              1) /
          2;

      final length =
          minLength + maxExtra * (line.base + line.amplitude * wave).clamp(0.0, 1.0);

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

class _LineParams {
  const _LineParams({
    required this.phase,
    required this.speed,
    required this.amplitude,
    required this.base,
  });

  final double phase;
  final int speed;
  final double amplitude;
  final double base;
}
