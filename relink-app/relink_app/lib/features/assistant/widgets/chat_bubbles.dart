import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// 사용자 말풍선 (피그마 21:497)
/// 오른쪽 정렬, 진회색 배경, 오른쪽 위 모서리만 각지다.
class UserMessageBubble extends StatelessWidget {
  const UserMessageBubble({super.key, required this.text, this.time});

  final String text;
  final String? time;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 331.5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 20.5, 16),
              decoration: const BoxDecoration(
                color: Color(0xFF363434),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x0D000000),
                    offset: Offset(0, 4),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                  height: 1.5,
                  color: Colors.white,
                ),
              ),
            ),
            if (time != null) ...[
              const SizedBox(height: 8),
              Text(
                time!,
                style: const TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  height: 24 / 14,
                  color: Color(0x66555555),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// AI 말풍선 (피그마 21:502)
/// 라벨(번개 아이콘 + AI Link Assistant) 아래 연회색 카드, 왼쪽 위 모서리만 각지다.
class AiMessageBubble extends StatelessWidget {
  const AiMessageBubble({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 351),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Colors.black,
                      shape: BoxShape.circle,
                    ),
                    child: SvgPicture.asset(
                      'assets/icons/icon_bolt.svg',
                      width: 10.67,
                      height: 13.33,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'AI Link Assistant',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      height: 18 / 14,
                      color: Color(0xFF7D7A7A),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(17, 16, 17, 17),
              decoration: BoxDecoration(
                color: const Color(0xFFFAFAFA),
                border: Border.all(color: const Color(0xFFF0F0F0)),
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0D000000),
                    offset: Offset(0, 4),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                  height: 24.38 / 15,
                  color: Color(0xFF4D4D4D),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
