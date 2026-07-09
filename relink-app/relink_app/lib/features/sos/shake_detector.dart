import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:sensors_plus/sensors_plus.dart';

/// 기기를 세게 흔드는 동작을 감지한다.
/// 중력 대비 [threshold]배를 넘는 흔들림이 [window] 안에
/// [shakesToTrigger]번 이어지면 [onShake]를 호출한다.
class ShakeDetector {
  ShakeDetector({
    required this.onShake,
    this.threshold = 2.7,
    this.shakesToTrigger = 3,
    this.window = const Duration(milliseconds: 1500),
    this.cooldown = const Duration(seconds: 5),
  });

  final VoidCallback onShake;

  /// 흔들림 판정 기준 (g 단위 배수)
  final double threshold;
  final int shakesToTrigger;

  /// 연속 흔들림으로 인정하는 시간 창
  final Duration window;

  /// 트리거 후 재감지까지 쉬는 시간 (중복 발동 방지)
  final Duration cooldown;

  static const double _gravity = 9.80665;

  StreamSubscription<AccelerometerEvent>? _subscription;
  DateTime? _firstShakeAt;
  DateTime? _lastShakeAt;
  DateTime? _triggeredAt;
  int _shakeCount = 0;

  void start() {
    _subscription ??= accelerometerEventStream().listen(_onEvent);
  }

  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
  }

  void _onEvent(AccelerometerEvent event) {
    final gForce =
        sqrt(event.x * event.x + event.y * event.y + event.z * event.z) /
            _gravity;
    if (gForce < threshold) return;

    final now = DateTime.now();
    final triggeredAt = _triggeredAt;
    if (triggeredAt != null && now.difference(triggeredAt) < cooldown) return;

    // 같은 흔들림 파형의 연속 샘플은 한 번으로 센다.
    final lastShakeAt = _lastShakeAt;
    if (lastShakeAt != null &&
        now.difference(lastShakeAt) < const Duration(milliseconds: 200)) {
      return;
    }

    final firstShakeAt = _firstShakeAt;
    if (firstShakeAt == null || now.difference(firstShakeAt) > window) {
      _firstShakeAt = now;
      _shakeCount = 1;
    } else {
      _shakeCount++;
    }
    _lastShakeAt = now;

    if (_shakeCount >= shakesToTrigger) {
      _firstShakeAt = null;
      _shakeCount = 0;
      _triggeredAt = now;
      onShake();
    }
  }
}
