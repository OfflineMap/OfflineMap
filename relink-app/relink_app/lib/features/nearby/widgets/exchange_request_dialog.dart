import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// 정보 교환 요청 수신 다이얼로그 (피그마 36:639)
/// 수락하면 true, 거절하면 false를 pop 결과로 돌려준다.
class ExchangeRequestDialog extends StatelessWidget {
  const ExchangeRequestDialog({super.key, required this.requesterName});

  final String requesterName;

  static Future<bool?> show(
    BuildContext context, {
    required String requesterName,
  }) {
    return showDialog<bool>(
      context: context,
      barrierColor: const Color(0x66000000),
      builder: (_) => ExchangeRequestDialog(requesterName: requesterName),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '정보 교환 요청이 왔습니다!',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                height: 1.4,
                color: Color(0xFF555555),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '요청자: $requesterName님',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                height: 1.4,
                color: AppColors.textGuide,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: _buildButton(context, '수락', accept: true)),
                const SizedBox(width: 10),
                Expanded(child: _buildButton(context, '거절', accept: false)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildButton(BuildContext context, String label,
      {required bool accept}) {
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(accept),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: accept ? AppColors.navCenterActive : Colors.white,
          border: Border.all(color: AppColors.navCenterActive),
          borderRadius: BorderRadius.circular(28),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: 1.4,
            color: accept ? Colors.white : AppColors.navCenterActive,
          ),
        ),
      ),
    );
  }
}
