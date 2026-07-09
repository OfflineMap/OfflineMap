import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/widgets/app_bottom_nav.dart';
import 'widgets/chat_bubbles.dart';

/// 채팅 메시지 데이터
class ChatMessage {
  const ChatMessage({required this.text, required this.isUser, this.time});

  final String text;
  final bool isUser;
  final String? time;
}

/// AI 어시스턴트 채팅 화면 (피그마 Frame 36, node 21:454)
class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  // TODO: AssistantRepository와 연결해 룰 기반 응답을 생성한다. 지금은 피그마 데모 데이터.
  final List<ChatMessage> _messages = const [
    ChatMessage(
      text: '주변에 지금 바로 갈 수 있는 무료 배급소가 있나요?',
      isUser: true,
      time: '오후 2:45',
    ),
    ChatMessage(
      text: '현재 위치 주변에 강한 강우가 감지되었습니다. 2km 이내의 안전한 대피소를 확인했습니다. 즉시 이동을 권장합니다.',
      isUser: false,
    ),
  ];

  final TextEditingController _inputController = TextEditingController();

  /// 입력 패널(입력창+네비 영역) 높이 (피그마 21:521)
  static const double _bottomPanelHeight = 195;

  /// 입력창 높이
  static const double _inputRowHeight = 54;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 키보드가 올라오면 입력 패널을 키보드 위로 올린다.
    // 네비게이션 바는 키보드 뒤에 가려지는 것이 자연스러워 그대로 둔다.
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final panelHeight =
        keyboardInset > 0 ? _inputRowHeight + 28 + keyboardInset : _bottomPanelHeight;

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ListView.separated(
                      padding: EdgeInsets.fromLTRB(20, 20, 20, panelHeight + 20),
                      itemCount: _messages.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final message = _messages[index];
                        return message.isUser
                            ? UserMessageBubble(
                                text: message.text, time: message.time)
                            : AiMessageBubble(text: message.text);
                      },
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _buildBottomPanel(keyboardInset),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 30,
                    child: Center(
                      child: AppBottomNav(
                        activeTab: AppNavTab.assistant,
                        onMapTap: () => Navigator.of(context).pop(),
                      ),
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

  Widget _buildHeader() {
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

  Widget _buildBottomPanel(double keyboardInset) {
    // 키보드가 없으면 디자인 높이(195) 그대로, 있으면 입력창만 키보드 위 14px에 띄운다.
    final bottomPadding = keyboardInset > 0
        ? keyboardInset + 14
        : _bottomPanelHeight - 14 - _inputRowHeight;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottomPadding),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFEBEBEB))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              height: _inputRowHeight,
              padding: const EdgeInsets.symmetric(horizontal: 21),
              decoration: BoxDecoration(
                color: const Color(0xFFFAFAFA),
                border: Border.all(color: const Color(0xFFE5E5E5)),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Center(
                child: TextField(
                  controller: _inputController,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Color(0xFF4C4546),
                  ),
                  decoration: const InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: '질문을 입력하세요...',
                    hintStyle: TextStyle(
                      fontSize: 16,
                      color: Color(0x804C4546),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 54,
            height: 54,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0xFF8F8F8F),
              shape: BoxShape.circle,
            ),
            child: SvgPicture.asset(
              'assets/icons/icon_send.svg',
              width: 24,
              height: 24,
            ),
          ),
        ],
      ),
    );
  }
}
