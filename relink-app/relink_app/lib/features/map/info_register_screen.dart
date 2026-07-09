import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/back_title_header.dart';
import '../../data/models/survival_info.dart';
import '../../data/repositories/survival_repository.dart';
import '../../core/utils/geo_xy.dart';
import 'widgets/category_map_pin.dart';

/// 정보 등록 화면 (피그마 Frame 34, node 21:284)
/// 지도 + 버튼에서 진입해 카테고리/제목/설명/상태를 입력한다.
/// [editInfo]를 주면 수정 모드로 동작해 기존 값을 채우고,
/// 완료 시 저장된 [SurvivalInfo]를 pop 결과로 돌려준다.
class InfoRegisterScreen extends StatefulWidget {
  const InfoRegisterScreen({
    super.key,
    required this.repository,
    this.editInfo,
  });

  final SurvivalRepository repository;
  final SurvivalInfo? editInfo;

  @override
  State<InfoRegisterScreen> createState() => _InfoRegisterScreenState();
}

class _InfoRegisterScreenState extends State<InfoRegisterScreen> {
  // 지도 핀 컴포넌트(MapPinCategory)와 같은 카테고리를 쓴다.
  static const List<MapPinCategory> _categories = [
    MapPinCategory.water,
    MapPinCategory.food,
    MapPinCategory.medicine,
    MapPinCategory.danger,
    MapPinCategory.shelter,
  ];
  static const List<String> _statusLabels = ['좋음', '보통', '나쁨'];
  static const List<SurvivalStatus> _statuses = [
    SurvivalStatus.available,
    SurvivalStatus.needsCheck,
    SurvivalStatus.depleted,
  ];

  static const Color _border = Color(0xFFE5E5E5);
  static const Color _hintColor = Color(0x804C4546);

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  int _selectedCategory = 0;
  int _selectedStatus = 0;

  bool _submitting = false;

  bool get _isEdit => widget.editInfo != null;

  @override
  void initState() {
    super.initState();
    final info = widget.editInfo;
    if (info != null) {
      _titleController.text = info.title;
      _descriptionController.text = info.description;
      _selectedCategory = _categoryIndexFor(info.type);
      final statusIndex = _statuses.indexOf(info.status);
      if (statusIndex != -1) _selectedStatus = statusIndex;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  /// 현재 GPS 위치를 정규화 좌표로 바꾼다. 위치를 얻지 못하면 지도 중앙을 쓴다.
  Future<(double, double)> _currentXY() async {
    try {
      final position = await Geolocator.getLastKnownPosition() ??
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 5),
            ),
          );
      final xy = xyFromLatLng(position.latitude, position.longitude);
      return (xy.x, xy.y);
    } on Object {
      return (0.5, 0.5);
    }
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('정보 제목을 입력해주세요')));
      return;
    }
    if (_submitting) return;
    setState(() => _submitting = true);

    final type = _typeFor(_categories[_selectedCategory]);
    final status = _statuses[_selectedStatus];
    final existing = widget.editInfo;
    // 새 정보는 현재 GPS 위치에 핀이 고정되도록 좌표를 저장한다.
    final (x, y) = existing != null
        ? (existing.x, existing.y)
        : await _currentXY();

    final saved = existing == null
        ? await widget.repository.createInfo(
            type: type,
            title: title,
            description: description,
            x: x,
            y: y,
            status: status,
          )
        : await widget.repository.updateInfo(
            id: existing.id,
            type: type,
            title: title,
            description: description,
            x: x,
            y: y,
            status: status,
          );

    if (!mounted) return;
    setState(() => _submitting = false);
    if (saved == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('저장할 정보를 찾지 못했습니다')));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_isEdit ? '정보가 수정되었습니다' : '정보가 등록되었습니다')),
    );
    Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            BackTitleHeader(title: _isEdit ? '정보 수정' : '정보 등록'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLabel('카테고리 선택'),
                    const SizedBox(height: 16),
                    _buildCategoryGrid(),
                    const SizedBox(height: 30),
                    _buildLabel('정보 제목'),
                    const SizedBox(height: 10),
                    _buildTitleInput(),
                    const SizedBox(height: 30),
                    _buildLabel('상세 설명'),
                    const SizedBox(height: 10),
                    _buildDescriptionInput(),
                    const SizedBox(height: 30),
                    _buildLabel('현재 상태'),
                    const SizedBox(height: 10),
                    _buildStatusRow(),
                    const SizedBox(height: 30),
                    _buildMapPreviewCard(),
                    const SizedBox(height: 30),
                    _buildSubmitButton(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 1.4,
        color: AppColors.textGuide,
      ),
    );
  }

  Widget _buildCategoryGrid() {
    final rowCount = (_categories.length / 3).ceil();
    return Column(
      children: [
        for (var row = 0; row < rowCount; row++) ...[
          if (row > 0) const SizedBox(height: 16),
          Row(
            children: [
              for (var col = 0; col < 3; col++) ...[
                if (col > 0) const SizedBox(width: 16),
                Expanded(
                  child: row * 3 + col < _categories.length
                      ? _buildCategoryTile(row * 3 + col)
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildCategoryTile(int index) {
    final category = _categories[index];
    final selected = index == _selectedCategory;

    return GestureDetector(
      onTap: () => setState(() => _selectedCategory = index),
      child: Container(
        height: 102,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? AppColors.primary : _border),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x1A000000),
                    offset: Offset(0, 10),
                    blurRadius: 15,
                    spreadRadius: -3,
                  ),
                  BoxShadow(
                    color: Color(0x1A000000),
                    offset: Offset(0, 4),
                    blurRadius: 6,
                    spreadRadius: -4,
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 30,
              child: Center(
                child: SvgPicture.asset(
                  category.icon,
                  width: category.iconWidth,
                  height: category.iconHeight,
                  // 카테고리 타일에서는 핀 색과 무관하게 파란색으로 통일한다.
                  colorFilter: ColorFilter.mode(
                    selected ? Colors.white : const Color(0xFF256DF0),
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              category.label,
              style: TextStyle(
                fontSize: 12,
                height: 16 / 12,
                letterSpacing: 0.24,
                color: selected ? Colors.white : Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitleInput() {
    return _buildInputBox(
      child: TextField(
        controller: _titleController,
        style: const TextStyle(fontSize: 16, color: Colors.black),
        decoration: const InputDecoration(
          isDense: true,
          border: InputBorder.none,
          contentPadding: EdgeInsets.fromLTRB(17, 18, 17, 17),
          hintText: '예: 시청 광장 식수대 가동 중',
          hintStyle: TextStyle(fontSize: 16, color: _hintColor),
        ),
      ),
    );
  }

  Widget _buildDescriptionInput() {
    return _buildInputBox(
      child: TextField(
        controller: _descriptionController,
        minLines: 5,
        maxLines: 5,
        style: const TextStyle(fontSize: 16, height: 1.5, color: Colors.black),
        decoration: const InputDecoration(
          isDense: true,
          border: InputBorder.none,
          contentPadding: EdgeInsets.all(17),
          hintText: '상세한 위치나 현재 상황을 적어주세요.',
          hintStyle: TextStyle(fontSize: 16, height: 1.5, color: _hintColor),
        ),
      ),
    );
  }

  Widget _buildInputBox({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _border),
      ),
      child: child,
    );
  }

  Widget _buildStatusRow() {
    return Row(
      children: [
        for (var i = 0; i < _statusLabels.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          _buildStatusPill(i),
        ],
      ],
    );
  }

  Widget _buildStatusPill(int index) {
    final selected = index == _selectedStatus;

    return GestureDetector(
      onTap: () => setState(() => _selectedStatus = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.primary : const Color(0xFFF0F0F0),
          ),
        ),
        child: Text(
          _statusLabels[index],
          style: TextStyle(
            fontSize: 16,
            height: 1.5,
            fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
            color: selected ? Colors.white : const Color(0xFF4E4D4D),
          ),
        ),
      ),
    );
  }

  Widget _buildMapPreviewCard() {
    // TODO: 다음 단계에서 지도 탭/현재 GPS 좌표 선택과 연동한다.
    return Container(
      height: 224,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            offset: Offset(0, 4),
            blurRadius: 20,
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset('assets/maps/demo_map.png', fit: BoxFit.cover),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0x33000000)],
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            bottom: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0x33E5E5E5)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1A000000),
                    offset: Offset(0, 10),
                    blurRadius: 15,
                    spreadRadius: -3,
                  ),
                ],
              ),
              child: Row(
                children: [
                  SvgPicture.asset(
                    'assets/icons/icon_pin_small.svg',
                    width: 9.33,
                    height: 11.67,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    '현재 지도 중심 근처',
                    style: TextStyle(
                      fontSize: 12,
                      height: 18 / 12,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    return GestureDetector(
      onTap: _submitting ? null : _submit,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.navCenterActive,
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: Alignment.center,
        child: Text(
          _submitting ? '저장 중...' : (_isEdit ? '수정' : '등록'),
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w500,
            height: 1.4,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  int _categoryIndexFor(SurvivalInfoType type) {
    final category = switch (type) {
      SurvivalInfoType.water => MapPinCategory.water,
      SurvivalInfoType.food => MapPinCategory.food,
      SurvivalInfoType.medicine => MapPinCategory.medicine,
      SurvivalInfoType.shelter => MapPinCategory.shelter,
      SurvivalInfoType.danger || SurvivalInfoType.sos => MapPinCategory.danger,
    };
    return _categories.indexOf(category);
  }

  SurvivalInfoType _typeFor(MapPinCategory category) {
    return switch (category) {
      MapPinCategory.water => SurvivalInfoType.water,
      MapPinCategory.food => SurvivalInfoType.food,
      MapPinCategory.medicine => SurvivalInfoType.medicine,
      MapPinCategory.shelter => SurvivalInfoType.shelter,
      // SOS는 등록 화면 카테고리에 없지만 enum 매칭을 위해 danger로 처리한다.
      MapPinCategory.danger || MapPinCategory.sos => SurvivalInfoType.danger,
    };
  }
}
