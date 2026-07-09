import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/back_title_header.dart';
import 'widgets/survival_info_sheet.dart';

/// 정보 등록 카테고리 (피그마 21:316)
class _Category {
  const _Category(this.label, this.icon, this.iconWidth, this.iconHeight);

  final String label;
  final String icon;
  final double iconWidth;
  final double iconHeight;
}

/// 정보 등록 화면 (피그마 Frame 34, node 21:284)
/// 지도 + 버튼에서 진입해 카테고리/제목/설명/상태를 입력한다.
/// [editItem]을 주면 수정 모드로 동작해 기존 값을 채우고,
/// 완료 시 수정된 [SurvivalSheetItem]을 pop 결과로 돌려준다.
class InfoRegisterScreen extends StatefulWidget {
  const InfoRegisterScreen({super.key, this.editItem});

  final SurvivalSheetItem? editItem;

  @override
  State<InfoRegisterScreen> createState() => _InfoRegisterScreenState();
}

class _InfoRegisterScreenState extends State<InfoRegisterScreen> {
  static const List<_Category> _categories = [
    _Category('식수', 'assets/icons/icon_cat_water.svg', 30, 30),
    _Category('식량', 'assets/icons/icon_cat_food.svg', 27.5, 27.5),
    _Category('의료', 'assets/icons/icon_cat_medical.svg', 25, 25),
    _Category('전력', 'assets/icons/icon_cat_power.svg', 16.25, 25),
    _Category('숙박', 'assets/icons/icon_cat_lodging.svg', 20, 22.5),
    _Category('기타', 'assets/icons/icon_cat_etc.svg', 20, 5),
  ];
  static const List<String> _statusLabels = ['좋음', '보통', '나쁨'];

  static const Color _border = Color(0xFFE5E5E5);
  static const Color _hintColor = Color(0x804C4546);

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  int _selectedCategory = 0;
  int _selectedStatus = 0;

  bool get _isEdit => widget.editItem != null;

  @override
  void initState() {
    super.initState();
    final item = widget.editItem;
    if (item != null) {
      _titleController.text = item.title;
      _descriptionController.text = item.description;
      final statusIndex = _statusLabels.indexOf(item.statusLabel);
      if (statusIndex != -1) _selectedStatus = statusIndex;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  // TODO: SurvivalRepository와 연결해 실제 저장한다. 지금은 화면만 동작.
  void _submit() {
    if (_isEdit) {
      final title = _titleController.text.trim();
      final updated = SurvivalSheetItem(
        title: title.isEmpty ? widget.editItem!.title : title,
        statusLabel: _statusLabels[_selectedStatus],
        address: widget.editItem!.address,
        description: _descriptionController.text.trim(),
      );
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('정보가 수정되었습니다')));
      Navigator.of(context).pop(updated);
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('정보가 등록되었습니다')));
    Navigator.of(context).pop();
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
    return Column(
      children: [
        for (var row = 0; row < 2; row++) ...[
          if (row > 0) const SizedBox(height: 16),
          Row(
            children: [
              for (var col = 0; col < 3; col++) ...[
                if (col > 0) const SizedBox(width: 16),
                Expanded(child: _buildCategoryTile(row * 3 + col)),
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
                  colorFilter: selected
                      ? const ColorFilter.mode(Colors.white, BlendMode.srcIn)
                      : null,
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
    // TODO: 등록 위치 선택과 연동한다. 지금은 데모 지도와 고정 주소.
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
                    '서울특별시 중구 세종대로 110',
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
      onTap: _submit,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.navCenterActive,
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: Alignment.center,
        child: Text(
          _isEdit ? '수정' : '등록',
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
}
