import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/back_title_header.dart';
import 'nearby_controller.dart';

/// QR 생성 화면 (피그마 Frame 49, node 33:233)
/// 이 기기의 QR 초대장(RelinkQrInvite)을 표시하고 1분마다 새로 갱신한다.
/// 상대 기기가 스캔하면 Nearby 연결이 시작되고 실제 동기화는 블루투스로 진행된다.
class QrCreateScreen extends ConsumerStatefulWidget {
  const QrCreateScreen({super.key});

  @override
  ConsumerState<QrCreateScreen> createState() => _QrCreateScreenState();
}

class _QrCreateScreenState extends ConsumerState<QrCreateScreen> {
  static const int _validSeconds = 60;

  int _remainingSeconds = _validSeconds;
  Timer? _countdownTimer;
  late NearbyExchangeStatus _lastStatus;

  @override
  void initState() {
    super.initState();
    // 직전 교환이 남긴 synced 상태에 반응해 화면이 바로 닫히지 않도록
    // 진입 시점 상태를 기억해 두고 "변화"만 감지한다.
    _lastStatus = ref.read(nearbyControllerProvider).exchangeStatus;
    _createFirstInvite();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  /// 권한을 요청한 뒤 첫 초대장을 만들고 갱신 타이머를 시작한다.
  Future<void> _createFirstInvite() async {
    _countdownTimer?.cancel();
    final controller = ref.read(nearbyControllerProvider);
    await controller.requestPermissions();
    if (!mounted) return;
    if (!(controller.permissionSnapshot?.canUseNearby ?? false)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(controller.permissionSummary)),
      );
      return;
    }

    await controller.createQrInvite();
    if (!mounted) return;

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _remainingSeconds--;
        if (_remainingSeconds <= 0) {
          // 유효 시간이 끝나면 새 초대장(새 토큰)으로 다시 1분을 센다.
          _remainingSeconds = _validSeconds;
          unawaited(ref.read(nearbyControllerProvider).createQrInvite());
        }
      });
    });
  }

  String get _timerLabel {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    // 상대가 스캔해 동기화가 "완료되는 순간"에만 QR 생성/스캔 버튼 화면으로
    // 돌아간다. (잔존 synced 상태에 반응하면 진입하자마자 닫혀버린다)
    ref.listen(nearbyControllerProvider, (_, controller) {
      final status = controller.exchangeStatus;
      if (status == _lastStatus) return;
      _lastStatus = status;
      if (status == NearbyExchangeStatus.synced && mounted) {
        Navigator.of(context).maybePop();
      }
    });

    final qrData = ref.watch(nearbyControllerProvider).activeQrInviteText;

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
                      child: qrData == null
                          ? SizedBox.square(
                              dimension: 274,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    ref
                                            .watch(nearbyControllerProvider)
                                            .lastError ??
                                        'QR을 준비하고 있습니다...',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      height: 1.4,
                                      color: AppColors.textGuide,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  TextButton(
                                    onPressed: () =>
                                        unawaited(_createFirstInvite()),
                                    child: const Text('다시 시도'),
                                  ),
                                ],
                              ),
                            )
                          : Container(
                              color: Colors.white,
                              child: QrImageView(
                                data: qrData,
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
