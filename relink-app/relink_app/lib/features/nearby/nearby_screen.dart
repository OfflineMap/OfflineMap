import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/back_title_header.dart';
import '../../core/widgets/relink_header.dart';
import '../assistant/assistant_screen.dart';
import '../map/widgets/profile_drawer.dart';
import 'nearby_controller.dart';
import 'qr_create_screen.dart';
import 'qr_scan_screen.dart';
import 'widgets/radial_wave_loader.dart';

/// 동기화 방식
enum NearbySyncMode { bluetooth, qr }

/// 탐색 진행 단계
enum _NearbyPhase { idle, searching, found }

/// 주변 기기 탐색 화면 (피그마 Frame 16, node 2:1324)
/// 탐색 버튼 → 로딩(36:412) → 기기 목록(32:588) 순서로 전환되고,
/// 실제 탐색/교환은 NearbyController(블루투스)가 담당한다.
class NearbyScreen extends ConsumerStatefulWidget {
  const NearbyScreen({super.key});

  @override
  ConsumerState<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends ConsumerState<NearbyScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  NearbySyncMode _syncMode = NearbySyncMode.bluetooth;
  _NearbyPhase _phase = _NearbyPhase.idle;
  NearbyExchangeStatus? _lastStatus;

  Future<void> _startSearching() async {
    final controller = ref.read(nearbyControllerProvider);
    final messenger = ScaffoldMessenger.of(context);

    await controller.requestPermissions();
    if (!(controller.permissionSnapshot?.canUseNearby ?? false)) {
      messenger.showSnackBar(
        SnackBar(content: Text(controller.permissionSummary)),
      );
      return;
    }

    if (mounted) setState(() => _phase = _NearbyPhase.searching);
    await controller.startDeviceSearch();
  }

  void _cancelSearching() {
    // 탐색만 멈추고 광고는 유지한다 (endpoint ID가 바뀌지 않게).
    unawaited(ref.read(nearbyControllerProvider).stopDiscovery());
    setState(() => _phase = _NearbyPhase.idle);
  }

  Future<void> _requestExchange() async {
    // 선택한 기기로 연결 요청 → 상대 수락 시 양방향 동기화가 진행된다.
    // 결과(synced/failed) 처리는 앱 루트 리스너가 담당한다.
    await ref.read(nearbyControllerProvider).sendExchangeRequest();
  }

  /// 컨트롤러 상태 변화에 따라 화면 단계를 전환한다.
  /// 잔존 상태에 반응하지 않도록 "상태가 바뀌는 순간"만 처리한다.
  void _syncPhaseWithController(NearbyController controller) {
    if (_phase == _NearbyPhase.searching && controller.endpoints.isNotEmpty) {
      if (controller.selectedEndpointId == null) {
        controller.selectEndpoint(controller.endpoints.first.id);
      }
      setState(() => _phase = _NearbyPhase.found);
      return;
    }

    final status = controller.exchangeStatus;
    if (status == _lastStatus) return;
    _lastStatus = status;

    // 탐색 시작이 실패하면 로딩 화면에 갇히지 않게 대기 화면으로 돌린다.
    if (_phase == _NearbyPhase.searching &&
        status == NearbyExchangeStatus.failed) {
      setState(() => _phase = _NearbyPhase.idle);
      return;
    }
    if (_phase != _NearbyPhase.idle &&
        status == NearbyExchangeStatus.synced) {
      setState(() => _phase = _NearbyPhase.idle);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(nearbyControllerProvider, (_, controller) {
      _syncPhaseWithController(controller);
    });

    switch (_phase) {
      case _NearbyPhase.searching:
        return _buildSearchingScreen();
      case _NearbyPhase.found:
        return _buildFoundScreen();
      case _NearbyPhase.idle:
        break;
    }

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      endDrawer: const ProfileDrawer(),
      drawerScrimColor: const Color(0x66000000),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            RelinkHeader(
              onMenuTap: () => _scaffoldKey.currentState?.openEndDrawer(),
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 120),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _syncMode == NearbySyncMode.bluetooth
                                ? '100m 이내 주변 기기를 탐색하려면 버튼을 눌러주세요'
                                : 'QR을 생성하거나 스캔하려면 버튼을 눌러주세요',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              height: 1.4,
                              color: AppColors.textGuide,
                            ),
                          ),
                          const SizedBox(height: 20),
                          if (_syncMode == NearbySyncMode.bluetooth)
                            _PillButton(
                              label: '주변 기기 탐색',
                              onTap: _startSearching,
                            )
                          else
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _PillButton(
                                  label: '생성',
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const QrCreateScreen(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                _PillButton(
                                  label: '스캔',
                                  filled: false,
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const QrScanScreen(),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 30 + 75 + 10,
                    child: Center(child: _buildSyncModeToggle()),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 30,
                    child: Center(
                      child: AppBottomNav(
                        activeTab: AppNavTab.nearby,
                        onMapTap: () => Navigator.of(
                          context,
                        ).popUntil((route) => route.isFirst),
                        onAssistantTap: () =>
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => const AssistantScreen(),
                              ),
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

  /// 탐색 중 로딩 화면 (피그마 36:412)
  /// 네비게이션 바 없이 로더와 안내 문구만 보여준다. 뒤로가기는 탐색을 취소한다.
  Widget _buildSearchingScreen() {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancelSearching();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const RelinkHeader(showMenu: false),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    RadialWaveLoader(size: 300),
                    SizedBox(height: 64),
                    Text(
                      '잠시만 기다려주세요...',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                        color: AppColors.textGuide,
                      ),
                    ),
                    SizedBox(height: 120),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 기기 목록 화면 (피그마 Frame 44, node 32:588)
  /// 뒤로가기(제스처/화살표)는 탐색 대기 화면으로 돌아간다.
  Widget _buildFoundScreen() {
    final controller = ref.watch(nearbyControllerProvider);
    final endpoints = controller.endpoints;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancelSearching();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BackTitleHeader(title: '주변 기기 탐색', onBack: _cancelSearching),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '주변 기기 발견',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                          color: Color(0xFF555555),
                        ),
                      ),
                      const Text(
                        '연결할 팀원을 선택하세요',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                          color: AppColors.textGuide,
                        ),
                      ),
                      const SizedBox(height: 20),
                      for (var i = 0; i < endpoints.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        _DeviceTile(
                          name: endpoints[i].name,
                          deviceId: endpoints[i].id,
                          selected:
                              endpoints[i].id == controller.selectedEndpointId,
                          onTap: () =>
                              controller.selectEndpoint(endpoints[i].id),
                        ),
                      ],
                      const Spacer(),
                      _buildExchangeButton(controller),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExchangeButton(NearbyController controller) {
    final inProgress =
        controller.isConnecting ||
        controller.exchangeStatus == NearbyExchangeStatus.requesting ||
        controller.exchangeStatus == NearbyExchangeStatus.syncing;

    return GestureDetector(
      onTap: inProgress ? null : _requestExchange,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: inProgress
              ? AppColors.navCenterActive.withValues(alpha: 0.6)
              : AppColors.navCenterActive,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (inProgress) ...[
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
            ],
            Text(
              inProgress ? '연결 중...' : '교환 요청',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w500,
                height: 1.4,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSyncModeToggle() {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.all(Radius.circular(999)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SyncModeItem(
            iconAsset: 'assets/icons/icon_bluetooth.svg',
            label: 'BLT',
            selected: _syncMode == NearbySyncMode.bluetooth,
            onTap: () => setState(() => _syncMode = NearbySyncMode.bluetooth),
          ),
          _SyncModeItem(
            iconAsset: 'assets/icons/icon_qr.svg',
            label: 'QR',
            selected: _syncMode == NearbySyncMode.qr,
            onTap: () => setState(() => _syncMode = NearbySyncMode.qr),
          ),
        ],
      ),
    );
  }
}

/// 파란 알약 버튼. [filled]가 false면 흰 배경에 파란 테두리 변형 (피그마 32:853)
class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.onTap,
    this.filled = true,
  });

  final String label;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
        decoration: BoxDecoration(
          color: filled ? AppColors.navCenterActive : Colors.white,
          border: Border.all(
            color: filled ? Colors.transparent : AppColors.navCenterActive,
          ),
          borderRadius: BorderRadius.circular(28),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: 1.4,
            color: filled ? Colors.white : AppColors.navCenterActive,
          ),
        ),
      ),
    );
  }
}

/// 발견된 기기 한 줄 (피그마 36:347)
class _DeviceTile extends StatelessWidget {
  const _DeviceTile({
    required this.name,
    required this.deviceId,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String deviceId;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEFF2FF) : const Color(0xFFFAFAFA),
          // 비선택도 투명 테두리를 둬서 선택 시 크기가 변하지 않게 한다.
          border: Border.all(
            color: selected ? AppColors.navCenterActive : Colors.transparent,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              name,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Color(0xFF6C6876),
              ),
            ),
            Text(
              deviceId,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: Color(0xFF9D9AA3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SyncModeItem extends StatelessWidget {
  const _SyncModeItem({
    required this.iconAsset,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String iconAsset;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.toggleInactive;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 100,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            children: [
              SvgPicture.asset(
                iconAsset,
                width: 24,
                height: 24,
                colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
