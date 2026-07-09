import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/time_format.dart';
import '../../../data/models/survival_info.dart';
import 'category_map_pin.dart';

/// 바텀시트에 표시할 항목 데이터
class SurvivalSheetItem {
  const SurvivalSheetItem({
    this.id = '',
    required this.title,
    required this.statusLabel,
    required this.address,
    this.description = '',
    this.category = MapPinCategory.water,
    this.trustScore = 0,
    this.updatedAt = '',
    this.x = 0.5,
    this.y = 0.5,
  });

  factory SurvivalSheetItem.fromInfo(SurvivalInfo info) {
    return SurvivalSheetItem(
      id: info.id,
      title: info.title,
      statusLabel: _statusLabel(info.status),
      address: _addressLabel(info.x, info.y),
      description: info.description,
      category: _categoryFor(info.type),
      trustScore: info.trustScore,
      updatedAt: info.updatedAt,
      x: info.x,
      y: info.y,
    );
  }

  final String id;
  final String title;
  final String statusLabel;
  final String address;
  final String description;
  final MapPinCategory category;
  final int trustScore;
  final String updatedAt;
  final double x;
  final double y;

  static String _statusLabel(SurvivalStatus status) {
    return switch (status) {
      SurvivalStatus.available => '좋음',
      SurvivalStatus.needsCheck => '보통',
      SurvivalStatus.depleted => '나쁨',
      SurvivalStatus.falseInfo => '삭제됨',
      SurvivalStatus.resolved => '해결됨',
    };
  }

  static String _addressLabel(double x, double y) {
    final xPercent = (x * 100).round();
    final yPercent = (y * 100).round();
    return '현재 지도 기준 x $xPercent%, y $yPercent%';
  }

  static MapPinCategory _categoryFor(SurvivalInfoType type) {
    return switch (type) {
      SurvivalInfoType.water => MapPinCategory.water,
      SurvivalInfoType.food => MapPinCategory.food,
      SurvivalInfoType.medicine => MapPinCategory.medicine,
      SurvivalInfoType.shelter => MapPinCategory.shelter,
      SurvivalInfoType.danger || SurvivalInfoType.sos => MapPinCategory.danger,
    };
  }
}

/// 지도 아래 생존 정보 시트 (목록: 피그마 2:1278, 상세: 43:324)
/// 목록은 드래그로 1행/2행/전체 화면에 스냅되고,
/// 항목을 탭하면 상세로 펼쳐지며 아래로 드래그하면 목록으로 돌아간다.
class SurvivalInfoSheet extends StatelessWidget {
  const SurvivalInfoSheet({
    super.key,
    required this.items,
    this.controller,
    this.expandedItem,
    this.onItemTap,
    this.onCollapse,
    this.onEdit,
    this.onReconfirm,
    this.onDelete,
  });

  final List<SurvivalSheetItem> items;

  /// 목록 시트의 드래그 위치를 밖에서 관찰/제어할 때 사용한다.
  final DraggableScrollableController? controller;

  /// null이면 목록, 값이 있으면 해당 항목의 상세를 보여준다.
  final SurvivalSheetItem? expandedItem;
  final ValueChanged<SurvivalSheetItem>? onItemTap;
  final VoidCallback? onCollapse;

  /// 상세 뷰의 정보 수정 버튼 동작
  final ValueChanged<SurvivalSheetItem>? onEdit;
  final ValueChanged<SurvivalSheetItem>? onReconfirm;
  final ValueChanged<SurvivalSheetItem>? onDelete;

  // 스냅 높이 계산용: 핸들 영역 + 타일/간격 + 하단 네비가 덮는 영역
  static const double _topArea = 8 + 3 + 25;
  static const double _tileHeight = 80;
  static const double _tileGap = 20;
  static const double _navZone = 31 + 75;

  /// 한 행이 보이는 높이
  static const double oneRowHeight = _topArea + _tileHeight + _navZone;

  /// 두 행이 보이는 높이 (기본)
  static const double height = _topArea + _tileHeight * 2 + _tileGap + _navZone;

  static const double expandedHeight = 480;

  @override
  Widget build(BuildContext context) {
    if (expandedItem != null) return _buildDetail();
    return _buildDraggableList();
  }

  Widget _buildDetail() {
    return Align(
      alignment: Alignment.bottomCenter,
      child: GestureDetector(
        onVerticalDragUpdate: (details) {
          if (details.delta.dy > 8) onCollapse?.call();
        },
        child: Container(
          height: expandedHeight,
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(30, 8, 30, 20),
          decoration: _sheetDecoration,
          child: Column(
            children: [
              _buildHandle(),
              const SizedBox(height: 25),
              Expanded(
                child: _SurvivalInfoDetail(
                  item: expandedItem!,
                  onEdit: onEdit,
                  onReconfirm: onReconfirm,
                  onDelete: onDelete,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDraggableList() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxHeight = constraints.maxHeight;
        double sizeOf(double height) => (height / maxHeight).clamp(0.0, 1.0);
        final oneRowSize = sizeOf(oneRowHeight);
        final twoRowSize = sizeOf(height);

        return DraggableScrollableSheet(
          controller: controller,
          initialChildSize: twoRowSize,
          minChildSize: oneRowSize,
          maxChildSize: 1,
          snap: true,
          snapSizes: [twoRowSize],
          builder: (context, scrollController) => Container(
            decoration: _sheetDecoration,
            child: ListView(
              controller: scrollController,
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(30, 8, 30, _navZone + 20),
              children: [
                Center(child: _buildHandle()),
                const SizedBox(height: 25),
                if (items.isEmpty)
                  const _EmptySurvivalInfoList()
                else
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) const SizedBox(height: _tileGap),
                    _SurvivalInfoTile(item: items[i], onTap: onItemTap),
                  ],
              ],
            ),
          ),
        );
      },
    );
  }

  static const BoxDecoration _sheetDecoration = BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.only(
      topLeft: Radius.circular(50),
      topRight: Radius.circular(50),
    ),
  );

  Widget _buildHandle() {
    return Container(
      width: 50,
      height: 3,
      decoration: BoxDecoration(
        color: AppColors.sheetHandle,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

/// 항목 상세 뷰 (피그마 43:324)
class _SurvivalInfoDetail extends StatelessWidget {
  const _SurvivalInfoDetail({
    required this.item,
    this.onEdit,
    this.onReconfirm,
    this.onDelete,
  });

  final SurvivalSheetItem item;
  final ValueChanged<SurvivalSheetItem>? onEdit;
  final ValueChanged<SurvivalSheetItem>? onReconfirm;
  final ValueChanged<SurvivalSheetItem>? onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _CategoryIconTile(category: item.category),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                            height: 24 / 18,
                            color: AppColors.textTitle,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _StatusChip(label: item.statusLabel),
                    ],
                  ),
                  Text(
                    item.address,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      height: 21 / 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '신뢰도 ${item.trustScore}% · ${_formatUpdatedAt(item.updatedAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      height: 18 / 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 25),
        const Text(
          '상세 설명',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            height: 1.4,
            color: AppColors.textGuide,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          item.description,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            height: 1.4,
            color: Color(0xFF4C4546),
          ),
        ),
        const Spacer(),
        Row(
          children: [
            Expanded(
              child: _SheetActionButton(
                label: '수정',
                onTap: onEdit == null ? null : () => onEdit!(item),
                outlined: true,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SheetActionButton(
                label: '재확인',
                onTap: onReconfirm == null ? null : () => onReconfirm!(item),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SheetActionButton(
                label: '삭제',
                onTap: onDelete == null ? null : () => onDelete!(item),
                destructive: true,
                outlined: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatUpdatedAt(String value) {
    final parsed = parseUtc(value)?.toLocal();
    if (parsed == null) return '업데이트 시간 없음';
    final month = parsed.month.toString().padLeft(2, '0');
    final day = parsed.day.toString().padLeft(2, '0');
    final hour = parsed.hour.toString().padLeft(2, '0');
    final minute = parsed.minute.toString().padLeft(2, '0');
    return '$month/$day $hour:$minute 업데이트';
  }
}

class _SurvivalInfoTile extends StatelessWidget {
  const _SurvivalInfoTile({required this.item, this.onTap});

  final SurvivalSheetItem item;
  final ValueChanged<SurvivalSheetItem>? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap == null ? null : () => onTap!(item),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            _CategoryIconTile(category: item.category),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            height: 24 / 16,
                            color: AppColors.textTitle,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _StatusChip(label: item.statusLabel),
                    ],
                  ),
                  Text(
                    item.address,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      height: 21 / 12,
                      color: AppColors.textSecondary,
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
}

class _CategoryIconTile extends StatelessWidget {
  const _CategoryIconTile({required this.category});

  final MapPinCategory category;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60,
      height: 60,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: SvgPicture.asset(
        category.icon,
        width: category.iconWidth * 0.72,
        height: category.iconHeight * 0.72,
        colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
      ),
    );
  }
}

class _SheetActionButton extends StatelessWidget {
  const _SheetActionButton({
    required this.label,
    this.onTap,
    this.outlined = false,
    this.destructive = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool outlined;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive
        ? const Color(0xFFE83D3D)
        : AppColors.navCenterActive;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: outlined ? Colors.white : color,
          border: Border.all(color: color),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 15,
            height: 22 / 15,
            color: outlined ? color : Colors.white,
          ),
        ),
      ),
    );
  }
}

class _EmptySurvivalInfoList extends StatelessWidget {
  const _EmptySurvivalInfoList();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 120,
      alignment: Alignment.center,
      child: const Text(
        '아직 등록된 생존 정보가 없습니다',
        style: TextStyle(
          fontSize: 15,
          height: 1.5,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.primary),
        borderRadius: BorderRadius.circular(9999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w500,
          color: AppColors.primary,
        ),
      ),
    );
  }
}
