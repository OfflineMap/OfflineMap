import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// ReLink 로고 + 햄버거 메뉴 헤더 (피그마 32:445, 2:1325)
/// 로딩 화면(36:412)처럼 메뉴가 없는 변형은 [showMenu]를 끈다.
class RelinkHeader extends StatelessWidget {
  const RelinkHeader({super.key, this.showMenu = true, this.onMenuTap});

  final bool showMenu;

  /// 햄버거 메뉴 탭 동작 (프로필 패널 열기)
  final VoidCallback? onMenuTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'ReLink',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 24,
              fontWeight: FontWeight.w800,
              height: 32 / 24,
              letterSpacing: -0.6,
              color: Colors.black,
            ),
          ),
          if (showMenu)
            GestureDetector(
              onTap: onMenuTap,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: SvgPicture.asset(
                  'assets/icons/icon_hamburger.svg',
                  width: 14,
                  height: 10,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
