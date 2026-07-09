import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';

/// 상단 검색바 + 햄버거 버튼 + 카테고리 탭 (피그마 Frame 2)
class MapHeader extends StatelessWidget {
  const MapHeader({
    super.key,
    required this.categories,
    required this.selectedIndex,
    required this.onCategorySelected,
    this.onMenuTap,
    this.onSearchChanged,
  });

  final List<String> categories;
  final int selectedIndex;
  final ValueChanged<int> onCategorySelected;
  final VoidCallback? onMenuTap;

  /// 검색어 입력 콜백. 목록/핀 필터링에 사용한다.
  final ValueChanged<String>? onSearchChanged;

  static const List<BoxShadow> _headerShadow = [
    BoxShadow(
      color: AppColors.shadowStrong,
      offset: Offset(0, 4),
      blurRadius: 4,
      spreadRadius: -1,
    ),
    BoxShadow(
      color: AppColors.shadowSoft,
      offset: Offset(0, 4),
      blurRadius: 4,
      spreadRadius: -1,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 20),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _buildSearchBar()),
              const SizedBox(width: 10),
              _buildHamburgerButton(),
            ],
          ),
          const SizedBox(height: 10),
          _buildCategoryTabs(),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 62,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.all(Radius.circular(999)),
        boxShadow: _headerShadow,
      ),
      child: Row(
        children: [
          SvgPicture.asset(
            'assets/icons/icon_search.svg',
            width: 22,
            height: 22,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: TextField(
              onChanged: onSearchChanged,
              textInputAction: TextInputAction.search,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                height: 1.2,
                color: Colors.black,
              ),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: '생존 정보를 입력해주세요',
                hintStyle: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  height: 1.2,
                  color: AppColors.textHint,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHamburgerButton() {
    return GestureDetector(
      onTap: onMenuTap,
      child: Container(
        width: 62,
        height: 62,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: _headerShadow,
        ),
        child: Center(
          child: SvgPicture.asset(
            'assets/icons/icon_hamburger.svg',
            width: 14,
            height: 10,
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryTabs() {
    // 탭이 늘어나 화면 폭을 넘을 수 있어 가로 스크롤을 허용한다.
    return SizedBox(
      height: 54,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (var i = 0; i < categories.length; i++)
            GestureDetector(
              onTap: () => onCategorySelected(i),
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: i == selectedIndex
                          ? AppColors.tabIndicator
                          : Colors.transparent,
                      width: 3,
                    ),
                  ),
                ),
                child: Center(
                  child: Text(
                    categories[i],
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.4,
                      fontWeight: i == selectedIndex
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: i == selectedIndex
                          ? AppColors.textTabActive
                          : AppColors.textTabInactive,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
