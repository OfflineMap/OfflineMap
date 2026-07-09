import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// 뒤로가기 화살표 + 제목 헤더 (피그마 32:622, 33:234, 52:391)
class BackTitleHeader extends StatelessWidget {
  const BackTitleHeader({super.key, required this.title, this.onBack});

  final String title;

  /// 지정하지 않으면 Navigator.pop을 호출한다.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          GestureDetector(
            onTap: onBack ?? () => Navigator.of(context).maybePop(),
            behavior: HitTestBehavior.opaque,
            child: SvgPicture.asset(
              'assets/icons/icon_back.svg',
              width: 18.67,
              height: 18.67,
            ),
          ),
          const SizedBox(width: 20),
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w500,
              height: 1.4,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
  }
}
