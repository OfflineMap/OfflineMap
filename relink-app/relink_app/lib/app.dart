import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import 'data/local/hive_boxes.dart';
import 'data/local/notification_store.dart';
import 'features/map/map_screen.dart';
import 'features/nearby/nearby_controller.dart';
import 'features/nearby/widgets/exchange_request_dialog.dart';
import 'features/sos/shake_detector.dart';

/// RE:LINK 앱 루트. 테마와 첫 화면을 정의하고,
/// 어느 화면에서든 교환 요청 수신 다이얼로그와 동기화 결과를 띄운다.
class RelinkApp extends ConsumerStatefulWidget {
  const RelinkApp({super.key});

  @override
  ConsumerState<RelinkApp> createState() => _RelinkAppState();
}

class _RelinkAppState extends ConsumerState<RelinkApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  NearbyExchangeStatus _lastStatus = NearbyExchangeStatus.idle;
  bool _requestDialogOpen = false;
  bool _sosDialogOpen = false;
  bool _sosConfirmOpen = false;
  bool _sosInFlight = false;
  String? _lastSosRequestId;
  late final ShakeDetector _shakeDetector;
  final NotificationStore _notificationStore =
      NotificationStore(HiveBoxes.notifications);

  @override
  void initState() {
    super.initState();
    // 기기를 세게 흔들면 어느 화면에서든 SOS 전송 확인을 띄운다.
    _shakeDetector = ShakeDetector(onShake: _onShakeDetected);
    _shakeDetector.start();
    // 권한이 이미 있으면 앱 시작과 함께 수신 대기(광고)를 켜서
    // 어느 화면에 있어도 교환 요청을 받을 수 있게 한다.
    // 광고는 여기서 한 번 켠 뒤 유지된다 (재시작하면 endpoint ID가 바뀜).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(nearbyControllerProvider).checkPermissions());
    });
  }

  @override
  void dispose() {
    unawaited(_shakeDetector.stop());
    super.dispose();
  }

  Future<void> _onShakeDetected() async {
    if (_sosConfirmOpen || _sosDialogOpen) return;
    final context = _navigatorKey.currentContext;
    if (context == null) return;

    _sosConfirmOpen = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SOS를 보내시겠어요?',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              const Text(
                '주변 기기에 구조 요청을 알립니다.',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF777777),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFFF0E0E),
                      ),
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('보내기'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('취소'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    _sosConfirmOpen = false;
    if (confirmed != true) return;

    await _sendSos();
  }

  Future<void> _sendSos() async {
    final controller = ref.read(nearbyControllerProvider);
    final position = await _currentPosition();
    _sosInFlight = true;
    _messengerKey.currentState?.showSnackBar(
      const SnackBar(content: Text('주변 기기를 찾아 SOS를 전송합니다...')),
    );
    await controller.sendSosRequest(
      requesterName: '',
      latitude: position?.latitude,
      longitude: position?.longitude,
    );
  }

  Future<Position?> _currentPosition() async {
    try {
      return await Geolocator.getLastKnownPosition() ??
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 5),
            ),
          );
    } on Object {
      return null;
    }
  }

  void _onNearbyChanged(NearbyController controller) {
    final sosRequest = controller.incomingSosRequest;
    if (sosRequest != null && sosRequest.requestId != _lastSosRequestId) {
      _lastSosRequestId = sosRequest.requestId;
      unawaited(_notificationStore.add(
        type: AppNotificationType.sos,
        message: '${sosRequest.senderName}님이 SOS를 보냈습니다',
        detail: '지도의 SOS 탭에서 위치를 확인하세요',
      ));
      unawaited(_showIncomingSosDialog(controller));
    }

    final status = controller.exchangeStatus;
    if (status == _lastStatus) return;
    _lastStatus = status;

    switch (status) {
      case NearbyExchangeStatus.incomingRequest:
        _showIncomingRequestDialog(controller);
      case NearbyExchangeStatus.synced:
        final message = _sosInFlight
            ? 'SOS를 주변 기기에 전송했습니다'
            : '정보 교환 성공! 생존 정보가 동기화되었습니다';
        _messengerKey.currentState?.showSnackBar(
          SnackBar(content: Text(message)),
        );
        unawaited(_notificationStore.add(
          type: AppNotificationType.success,
          message: message,
        ));
        _sosInFlight = false;
      case NearbyExchangeStatus.failed:
        final error = controller.lastError;
        if (error != null) {
          final message = _sosInFlight ? 'SOS 전송 실패' : '정보 교환 실패';
          _messengerKey.currentState?.showSnackBar(
            SnackBar(content: Text('$message: $error')),
          );
          unawaited(_notificationStore.add(
            type: AppNotificationType.failure,
            message: message,
            detail: error,
          ));
        }
        _sosInFlight = false;
      default:
        break;
    }
  }

  Future<void> _showIncomingSosDialog(NearbyController controller) async {
    if (_sosDialogOpen) return;
    final context = _navigatorKey.currentContext;
    if (context == null) return;

    _sosDialogOpen = true;
    final senderName = controller.incomingSosRequest?.senderName ?? '알 수 없음';
    await showDialog<void>(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '주변에서 SOS 요청을 보냈습니다!',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Text(
                  '요청자: $senderName',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF777777),
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('확인'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    controller.dismissIncomingSosRequest();
    _sosDialogOpen = false;
  }

  Future<void> _showIncomingRequestDialog(NearbyController controller) async {
    if (_requestDialogOpen) return;
    final context = _navigatorKey.currentContext;
    if (context == null) return;

    _requestDialogOpen = true;
    final accepted = await ExchangeRequestDialog.show(
      context,
      requesterName: controller.incomingExchangeRequest?.senderName ?? '알 수 없음',
    );
    _requestDialogOpen = false;

    if (accepted == true) {
      await controller.acceptExchangeRequest();
    } else {
      await controller.rejectExchangeRequest();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(nearbyControllerProvider, (_, controller) {
      _onNearbyChanged(controller);
    });

    return MaterialApp(
      title: 'RE:LINK',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _messengerKey,
      theme: ThemeData(
        fontFamily: 'Pretendard',
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0052FF)),
      ),
      home: const MapScreen(),
    );
  }
}
