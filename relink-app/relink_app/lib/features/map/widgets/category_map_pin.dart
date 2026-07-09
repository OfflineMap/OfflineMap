import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// 카테고리별 지도 핀 색/아이콘 (피그마 39:796 컴포넌트 셋)
enum MapPinCategory {
  danger('위험', Color(0xFFFF0E0E), Color(0xFFFF383C),
      'assets/icons/icon_danger.svg', 30, 30),
  water('식수', Color(0xFF3763DE), Color(0xFF3763DE),
      'assets/icons/icon_cat_water.svg', 30, 30),
  medicine('의약품', Color(0xFF29A339), Color(0xFF29A339),
      'assets/icons/icon_pin_pill.svg', 30, 30),
  shelter('대피소', Color(0xFF222222), Color(0xFF222222),
      'assets/icons/icon_pin_shelter.svg', 30, 24),
  food('식량', Color(0xFF67463F), Color(0xFF67463F),
      'assets/icons/icon_pin_food.svg', 30, 30),
  sos('SOS', Color(0xFFFF0E0E), Color(0xFFFF383C),
      'assets/icons/icon_pin_sos.svg', 30, 14.2);

  const MapPinCategory(
    this.label,
    this.background,
    this.tail,
    this.icon,
    this.iconWidth,
    this.iconHeight,
  );

  final String label;
  final Color background;
  final Color tail;
  final String icon;
  final double iconWidth;
  final double iconHeight;
}

/// 카테고리별 지도 핀 (피그마 39:796)
/// 카테고리 색 원 + 흰 테두리 원 + 흰 아이콘, 아래에 뾰족한 꼬리가 붙는다.
class CategoryMapPin extends StatelessWidget {
  const CategoryMapPin({super.key, required this.category});

  final MapPinCategory category;

  /// 꼬리를 포함한 전체 크기
  static const double pinWidth = 60;
  static const double pinHeight = 65.5;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: pinWidth,
      height: pinHeight,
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
              colorFilter: ColorFilter.mode(category.tail, BlendMode.srcIn),
            ),
          ),
          Container(
            width: 60,
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: category.background,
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
                category.icon,
                width: category.iconWidth,
                height: category.iconHeight,
                colorFilter:
                    const ColorFilter.mode(Colors.white, BlendMode.srcIn),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
