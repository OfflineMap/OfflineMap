import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:latlong2/latlong.dart';

import '../../core/widgets/app_bottom_nav.dart';
import '../../core/theme/app_colors.dart';
import '../assistant/assistant_screen.dart';
import '../nearby/nearby_screen.dart';
import 'info_register_screen.dart';
import 'offline_tile_demo_page.dart';
import 'widgets/category_map_pin.dart';
import 'widgets/map_header.dart';
import 'widgets/profile_drawer.dart';
import 'widgets/survival_info_sheet.dart';

/// 지도 홈 화면 (피그마 Frame 1, node 1:1030)
/// 상단 검색/탭 + 오프라인 지도 + 위험 핀 + 정보 시트 + 플로팅 네비.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const List<String> _categories = ['식수', '식량', '의약품', '위험지역', '대피소'];

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();

  // TODO: prompts/04에서 SurvivalRepository와 연결한다. 지금은 피그마 데모 데이터.
  static const List<SurvivalSheetItem> _demoItems = [
    SurvivalSheetItem(
      title: '성수 대피소 급수지',
      statusLabel: '좋음',
      address: '서울특별시 성동구 성수동 123-45',
      description: '성수역 3번 출구에서 도보 5분 거리에 위치한 공식 대피소 내 급수지입니다. '
          '최신 여과 시스템을 도입하여 24시간 식수 적합 상태를 유지하고 있습니다. '
          '현재 대기 인원이 적어 즉시 이용이 가능합니다.',
    ),
    SurvivalSheetItem(
      title: '성수 대피소 급수지',
      statusLabel: '좋음',
      address: '서울특별시 성동구 성수동 123-45',
      description: '성수역 3번 출구에서 도보 5분 거리에 위치한 공식 대피소 내 급수지입니다. '
          '최신 여과 시스템을 도입하여 24시간 식수 적합 상태를 유지하고 있습니다. '
          '현재 대기 인원이 적어 즉시 이용이 가능합니다.',
    ),
  ];

  // TODO: SurvivalRepository의 x/y 좌표로 교체한다. 대구 도심 주변 더미 핀.
  static final List<(MapPinCategory, LatLng)> _demoPins = [
    (MapPinCategory.danger, const LatLng(35.8714, 128.6014)),
    (MapPinCategory.water, const LatLng(35.8762, 128.5945)),
    (MapPinCategory.medicine, const LatLng(35.8668, 128.6082)),
    (MapPinCategory.shelter, const LatLng(35.8788, 128.6086)),
    (MapPinCategory.food, const LatLng(35.8652, 128.5928)),
  ];

  final List<SurvivalSheetItem> _items = [..._demoItems];

  int _selectedCategory = 0;
  SurvivalSheetItem? _expandedItem;

  @override
  void dispose() {
    _sheetController.dispose();
    super.dispose();
  }

  /// 정보 수정 버튼: 등록 화면을 수정 모드로 열고 결과를 목록/상세에 반영한다.
  Future<void> _editItem(SurvivalSheetItem item) async {
    final updated = await Navigator.of(context).push<SurvivalSheetItem>(
      MaterialPageRoute(builder: (_) => InfoRegisterScreen(editItem: item)),
    );
    if (updated == null || !mounted) return;
    setState(() {
      final index = _items.indexOf(item);
      if (index != -1) _items[index] = updated;
      _expandedItem = updated;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      endDrawer: const ProfileDrawer(),
      drawerScrimColor: const Color(0x66000000),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            MapHeader(
              categories: _categories,
              selectedIndex: _selectedCategory,
              onCategorySelected: (index) =>
                  setState(() => _selectedCategory = index),
              onMenuTap: () => _scaffoldKey.currentState?.openEndDrawer(),
            ),
            Expanded(child: _buildMapArea()),
          ],
        ),
      ),
    );
  }

  Widget _buildMapArea() {
    return ClipRect(
      child: Stack(
        children: [
          // 오프라인 MBTiles 지도 (feature/offline-map-tile에서 가져옴)
          // 컨트롤은 바텀 시트와 + 버튼 위로 띄우고, 핀은 지도 좌표에 고정한다.
          Positioned.fill(
            child: OfflineTileDemoPage(
              controlsBottomInset: SurvivalInfoSheet.height + 73,
              markers: [
                for (final (category, point) in _demoPins)
                  Marker(
                    point: point,
                    width: CategoryMapPin.pinWidth,
                    height: CategoryMapPin.pinHeight,
                    alignment: Alignment.topCenter,
                    child: CategoryMapPin(category: category),
                  ),
              ],
            ),
          ),
          // + 버튼은 시트를 따라 움직이되 2행 높이까지만 올라간다.
          AnimatedBuilder(
            animation: _sheetController,
            builder: (context, child) {
              final sheetHeight = _sheetController.isAttached
                  ? _sheetController.pixels
                  : SurvivalInfoSheet.height;
              return Positioned(
                right: 20,
                bottom: min(sheetHeight, SurvivalInfoSheet.height) + 13,
                child: child!,
              );
            },
            child: _buildAddButton(),
          ),
          Positioned.fill(
            child: SurvivalInfoSheet(
              items: _items,
              controller: _sheetController,
              expandedItem: _expandedItem,
              onItemTap: (item) => setState(() => _expandedItem = item),
              onCollapse: () => setState(() => _expandedItem = null),
              onEdit: _editItem,
            ),
          ),
          // 상세 시트가 열리면 하단 네비를 숨겨 버튼이 가려지지 않게 한다.
          if (_expandedItem == null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 31,
              child: Center(
                child: AppBottomNav(
                  onCenterTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const NearbyScreen(),
                    ),
                  ),
                  onAssistantTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AssistantScreen(),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAddButton() {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const InfoRegisterScreen()),
      ),
      child: Container(
        width: 50,
        height: 50,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color(0x4D000000),
              offset: Offset(0, 6),
              blurRadius: 12,
            ),
          ],
        ),
        child: SvgPicture.asset(
          'assets/icons/icon_plus.svg',
          width: 24,
          height: 24,
        ),
      ),
    );
  }
}
