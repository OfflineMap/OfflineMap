import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/back_title_header.dart';
import '../../data/local/device_identity_store.dart';
import '../../data/local/hive_boxes.dart';
import '../../data/sync/payload_codec.dart';

/// QR 생성 화면 (피그마 Frame 49, node 33:233)
/// 이 기기의 payload를 QR로 표시하고 1분 유효 시간을 카운트다운한다.
class QrCreateScreen extends StatefulWidget {
  const QrCreateScreen({super.key});

  @override
  State<QrCreateScreen> createState() => _QrCreateScreenState();
}

class _QrCreateScreenState extends State<QrCreateScreen> {
  static const int _validSeconds = 60;

  String? _qrData;
  int _remainingSeconds = _validSeconds;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _generatePayload();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _remainingSeconds--;
        if (_remainingSeconds <= 0) {
          // 유효 시간이 끝나면 payload를 새로 만들어 다시 1분을 센다.
          _remainingSeconds = _validSeconds;
          _generatePayload();
        }
      });
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _generatePayload() async {
    // TODO: FULL_SYNC payload로 확장한다. 지금은 연결 검증용 hello payload.
    try {
      final deviceId =
          await DeviceIdentityStore(HiveBoxes.appMeta).getOrCreateDeviceId();
      if (!mounted) return;
      setState(() => _qrData = const PayloadCodec().encodeHello(deviceId));
    } on StateError {
      // Hive 미초기화(테스트 등) 시 데모 문자열로 대체한다.
      if (!mounted) return;
      setState(() => _qrData = 'relink-demo');
    }
  }

  String get _timerLabel {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const BackTitleHeader(title: 'QR 생성'),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 30, 20, 0),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '주변 기기와 정보 교환',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                          color: Color(0xFF555555),
                        ),
                      ),
                      Text(
                        _timerLabel,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          height: 1.4,
                          color: Color(0xFFFF291A),
                        ),
                      ),
                    ],
                  ),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '다른 기기에 이 QR을 스캔해주세요',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                        color: AppColors.textGuide,
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFEFEF),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Center(
                      child: _qrData == null
                          ? const SizedBox.square(dimension: 274)
                          : Container(
                              color: Colors.white,
                              child: QrImageView(
                                data: _qrData!,
                                version: QrVersions.auto,
                                size: 274,
                                padding: const EdgeInsets.all(16),
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
