import 'dart:math';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:latlong2/latlong.dart';

import '../../core/widgets/app_bottom_nav.dart';
import '../../core/theme/app_colors.dart';
import '../../data/local/device_identity_store.dart';
import '../../data/local/hive_boxes.dart';
import '../../data/local/local_survival_store.dart';
import '../../data/models/survival_info.dart';
import '../../data/repositories/survival_repository.dart';
import '../../services/trust_score_service.dart';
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
  const MapScreen({super.key, this.repository, this.mapOverride});

  final SurvivalRepository? repository;
  final Widget? mapOverride;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const List<String> _categories = ['식수', '식량', '의약품', '위험지역', '대피소'];
  static const List<SurvivalInfoType> _categoryTypes = [
    SurvivalInfoType.water,
    SurvivalInfoType.food,
    SurvivalInfoType.medicine,
    SurvivalInfoType.danger,
    SurvivalInfoType.shelter,
  ];

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();

  SurvivalRepository? _repository;
  StreamSubscription<void>? _watchSubscription;
  List<SurvivalInfo> _infos = const [];
  int _selectedCategory = 0;
  SurvivalInfo? _expandedInfo;

  List<SurvivalInfo> get _filteredInfos {
    final selectedType = _categoryTypes[_selectedCategory];
    return _infos.where((info) {
      if (selectedType == SurvivalInfoType.danger) {
        return info.type == SurvivalInfoType.danger ||
            info.type == SurvivalInfoType.sos;
      }
      return info.type == selectedType;
    }).toList();
  }

  List<SurvivalSheetItem> get _sheetItems =>
      _filteredInfos.map(SurvivalSheetItem.fromInfo).toList();

  SurvivalSheetItem? get _expandedItem =>
      _expandedInfo == null ? null : SurvivalSheetItem.fromInfo(_expandedInfo!);

  @override
  void initState() {
    super.initState();
    _initRepository();
  }

  @override
  void dispose() {
    _watchSubscription?.cancel();
    _sheetController.dispose();
    super.dispose();
  }

  /// 정보 수정 버튼: 등록 화면을 수정 모드로 열고 결과를 목록/상세에 반영한다.
  Future<void> _editItem(SurvivalSheetItem item) async {
    final repository = _repository;
    if (repository == null) return;
    final source = repository.findById(item.id);
    if (source == null) return;
    final updated = await Navigator.of(context).push<SurvivalInfo>(
      MaterialPageRoute(
        builder: (_) =>
            InfoRegisterScreen(repository: repository, editInfo: source),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() {
      _reloadInfos();
      _expandedInfo = updated;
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
            child:
                widget.mapOverride ??
                OfflineTileDemoPage(
                  controlsBottomInset: SurvivalInfoSheet.height + 73,
                  markers: [
                    for (final info in _filteredInfos)
                      Marker(
                        point: _pointFor(info),
                        width: CategoryMapPin.pinWidth,
                        height: CategoryMapPin.pinHeight,
                        alignment: Alignment.topCenter,
                        child: CategoryMapPin(
                          category: SurvivalSheetItem.fromInfo(info).category,
                        ),
                      ),
                  ],
                ),
          ),
          if (widget.mapOverride != null)
            Positioned.fill(
              child: IgnorePointer(
                child: Stack(
                  children: [
                    for (final info in _filteredInfos)
                      Align(
                        alignment: Alignment(
                          (info.x * 2) - 1,
                          (info.y * 2) - 1,
                        ),
                        child: CategoryMapPin(
                          category: SurvivalSheetItem.fromInfo(info).category,
                        ),
                      ),
                  ],
                ),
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
              items: _sheetItems,
              controller: _sheetController,
              expandedItem: _expandedItem,
              onItemTap: _expandItem,
              onCollapse: () => setState(() => _expandedInfo = null),
              onEdit: _editItem,
              onReconfirm: _reconfirmItem,
              onDelete: _deleteItem,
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
                    MaterialPageRoute(builder: (_) => const NearbyScreen()),
                  ),
                  onAssistantTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AssistantScreen()),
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
      onTap: _openCreateScreen,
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

  Future<void> _initRepository() async {
    final injected = widget.repository;
    if (injected != null) {
      _repository = injected;
      _reloadInfos();
      _watchSubscription = injected.watch().listen((_) {
        if (!mounted) return;
        setState(_reloadInfos);
      });
      return;
    }

    final deviceId = await DeviceIdentityStore(
      HiveBoxes.appMeta,
    ).getOrCreateDeviceId();
    final repository = SurvivalRepository(
      store: LocalSurvivalStore(HiveBoxes.survivalInfos),
      trust: const TrustScoreService(),
      deviceId: deviceId,
    );
    if (!mounted) return;
    _repository = repository;
    _reloadInfos();
    _watchSubscription = repository.watch().listen((_) {
      if (!mounted) return;
      setState(_reloadInfos);
    });
  }

  void _reloadInfos() {
    final repository = _repository;
    if (repository == null) return;
    _infos = repository.getActive();
    if (_expandedInfo != null &&
        !_infos.any((info) => info.id == _expandedInfo!.id)) {
      _expandedInfo = null;
    } else if (_expandedInfo != null) {
      _expandedInfo = _infos.firstWhere((info) => info.id == _expandedInfo!.id);
    }
  }

  Future<void> _openCreateScreen() async {
    final repository = _repository;
    if (repository == null) return;
    final created = await Navigator.of(context).push<SurvivalInfo>(
      MaterialPageRoute(
        builder: (_) => InfoRegisterScreen(repository: repository),
      ),
    );
    if (created == null || !mounted) return;
    setState(() {
      final categoryIndex = _categoryTypes.indexOf(created.type);
      _selectedCategory = categoryIndex == -1 ? 0 : categoryIndex;
      _reloadInfos();
      _expandedInfo = created;
    });
  }

  void _expandItem(SurvivalSheetItem item) {
    final repository = _repository;
    final info = repository?.findById(item.id);
    if (info == null) return;
    setState(() => _expandedInfo = info);
  }

  Future<void> _reconfirmItem(SurvivalSheetItem item) async {
    final updated = await _repository?.reconfirm(item.id);
    if (updated == null || !mounted) return;
    setState(() {
      _reloadInfos();
      _expandedInfo = updated;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('정보를 재확인했습니다')));
  }

  Future<void> _deleteItem(SurvivalSheetItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('정보 삭제'),
        content: const Text('이 정보는 공유 동기화를 위해 삭제 상태로 기록됩니다. 계속할까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final deleted = await _repository?.delete(item.id);
    if (deleted == null || !mounted) return;
    setState(() {
      _reloadInfos();
      _expandedInfo = null;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('정보가 삭제 처리되었습니다')));
  }

  LatLng _pointFor(SurvivalInfo info) {
    const south = 35.84;
    const north = 35.90;
    const west = 128.56;
    const east = 128.65;
    return LatLng(
      south + (north - south) * info.y,
      west + (east - west) * info.x,
    );
  }
}
