import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/relink_header.dart';
import '../assistant/assistant_screen.dart';
import 'widgets/radial_wave_loader.dart';

/// 동기화 방식
enum NearbySyncMode { bluetooth, qr }

/// 주변 기기 탐색 화면 (피그마 Frame 16, node 2:1324)
/// 탐색 버튼을 누르면 로딩 화면(36:412)으로 전환된다.
class NearbyScreen extends StatefulWidget {
  const NearbyScreen({super.key});

  @override
  State<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends State<NearbyScreen> {
  NearbySyncMode _syncMode = NearbySyncMode.bluetooth;
  bool _isSearching = false;

  @override
  Widget build(BuildContext context) {
    if (_isSearching) {
      return _buildSearchingScreen();
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const RelinkHeader(),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 120),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            '100m 이내 주변 기기를 탐색하려면 버튼을 눌러주세요',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              height: 1.4,
                              color: AppColors.textGuide,
                            ),
                          ),
                          const SizedBox(height: 20),
                          _buildDiscoverButton(),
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
                        onMapTap: () => Navigator.of(context)
                            .popUntil((route) => route.isFirst),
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
        if (!didPop) setState(() => _isSearching = false);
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

  Widget _buildDiscoverButton() {
    return GestureDetector(
      // TODO: NearbyRepository.startDiscovery/startAdvertising과 연결하고
      // endpoint를 찾으면 기기 목록 화면으로 전환한다.
      onTap: () => setState(() => _isSearching = true),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.navCenterActive,
          borderRadius: BorderRadius.circular(28),
        ),
        child: const Text(
          '주변 기기 탐색',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: 1.4,
            color: Colors.white,
          ),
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
            onTap: () =>
                setState(() => _syncMode = NearbySyncMode.bluetooth),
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
    final color =
        selected ? AppColors.primary : AppColors.toggleInactive;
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
