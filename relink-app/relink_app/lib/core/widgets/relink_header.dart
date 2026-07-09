import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// ReLink 로고 + 햄버거 메뉴 헤더 (피그마 32:445, 2:1325)
class RelinkHeader extends StatelessWidget {
  const RelinkHeader({super.key});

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
          SvgPicture.asset(
            'assets/icons/icon_hamburger.svg',
            width: 14,
            height: 10,
          ),
        ],
      ),
    );
  }
}
