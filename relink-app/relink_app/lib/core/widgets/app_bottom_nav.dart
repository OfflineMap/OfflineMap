import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';

/// 현재 활성화된 네비 탭
enum AppNavTab { map, nearby, assistant }

/// 플로팅 하단 네비게이션 (피그마 14:1371, 21:461)
/// 지도 / 등록(중앙) / 어시스턴트 세 자리. 활성 탭 아이콘은 파란 변형을 쓴다.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    this.activeTab = AppNavTab.map,
    this.onMapTap,
    this.onCenterTap,
    this.onAssistantTap,
  });

  final AppNavTab activeTab;
  final VoidCallback? onMapTap;
  final VoidCallback? onCenterTap;
  final VoidCallback? onAssistantTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 363,
      height: 75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.all(Radius.circular(60)),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowStrong,
            offset: Offset(0, 16),
            blurRadius: 32,
            spreadRadius: -4,
          ),
          BoxShadow(
            color: AppColors.shadowSoft,
            offset: Offset(0, 4),
            blurRadius: 4,
            spreadRadius: -4,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _NavSlot(
            onTap: onMapTap,
            child: SvgPicture.asset(
              activeTab == AppNavTab.map
                  ? 'assets/icons/icon_map_nav.svg'
                  : 'assets/icons/icon_map_nav_inactive.svg',
              width: 28,
              height: 28,
            ),
          ),
          const SizedBox(width: 10),
          _NavSlot(
            onTap: onCenterTap,
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: activeTab == AppNavTab.nearby
                    ? AppColors.navCenterActive
                    : AppColors.navCenterButton,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SvgPicture.asset(
                'assets/icons/icon_center.svg',
                width: 20,
                height: 23,
              ),
            ),
          ),
          const SizedBox(width: 10),
          _NavSlot(
            onTap: onAssistantTap,
            child: SvgPicture.asset(
              activeTab == AppNavTab.assistant
                  ? 'assets/icons/icon_robot_active.svg'
                  : 'assets/icons/icon_robot.svg',
              width: 25.67,
              height: 22.17,
            ),
          ),
        ],
      ),
    );
  }
}

class _NavSlot extends StatelessWidget {
  const _NavSlot({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 80,
        height: double.infinity,
        child: Center(child: child),
      ),
    );
  }
}
