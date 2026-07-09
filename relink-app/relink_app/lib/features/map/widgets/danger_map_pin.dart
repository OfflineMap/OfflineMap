import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';

/// 위험/SOS 지도 핀 (피그마 2:1282)
/// 빨간 원 + 흰 테두리 원 + 경고 아이콘, 아래에 뾰족한 꼬리가 붙는다.
class DangerMapPin extends StatelessWidget {
  const DangerMapPin({super.key});

  /// 꼬리를 포함한 전체 높이
  static const double width = 60;
  static const double height = 65.5;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 21,
            top: 54,
            child: SvgPicture.asset(
              'assets/icons/pin_tail.svg',
              width: 18,
              height: 11.5,
            ),
          ),
          Container(
            width: 60,
            height: 60,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.danger,
              shape: BoxShape.circle,
            ),
            child: Container(
              width: 50,
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.5),
              ),
              child: SvgPicture.asset(
                'assets/icons/icon_danger.svg',
                width: 30,
                height: 30,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
