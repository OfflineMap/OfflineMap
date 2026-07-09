import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/relink_header.dart';
import '../../services/ai_rule_service.dart';
import '../../services/disaster_rag_service.dart';
import '../map/widgets/profile_drawer.dart';
import '../nearby/nearby_screen.dart';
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
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final AiRuleService _aiRuleService = const AiRuleService();
  final DisasterRagService _ragService = const DisasterRagService();
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _inputController = TextEditingController();

  final List<ChatMessage> _messages = [
    ChatMessage(
      text:
          '오프라인 재난 어시스턴트입니다. 식수 부족, 식량 부족, 부상, 정전, 침수, 화재, 대피소처럼 지금 겪는 상황을 문장으로 입력해 주세요.',
      isUser: false,
    ),
  ];

  /// 입력 패널(입력창+네비 영역) 높이 (피그마 21:521)
  static const double _bottomPanelHeight = 195;

  /// 입력창 높이
  static const double _inputRowHeight = 54;

  @override
  void dispose() {
    _scrollController.dispose();
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 키보드가 올라오면 입력 패널을 키보드 위로 올린다.
    // 네비게이션 바는 키보드 뒤에 가려지는 것이 자연스러워 그대로 둔다.
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final panelHeight = keyboardInset > 0
        ? _inputRowHeight + 28 + keyboardInset
        : _bottomPanelHeight;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      endDrawer: const ProfileDrawer(),
      drawerScrimColor: const Color(0x66000000),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            RelinkHeader(
              onMenuTap: () => _scaffoldKey.currentState?.openEndDrawer(),
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ListView.separated(
                      controller: _scrollController,
                      padding: EdgeInsets.fromLTRB(
                        20,
                        20,
                        20,
                        panelHeight + 20,
                      ),
                      itemCount: _messages.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final message = _messages[index];
                        return message.isUser
                            ? UserMessageBubble(
                                text: message.text,
                                time: message.time,
                              )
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
                        onMapTap: () => Navigator.of(
                          context,
                        ).popUntil((route) => route.isFirst),
                        onCenterTap: () =>
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => const NearbyScreen(),
                              ),
                            ),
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
                  textInputAction: TextInputAction.send,
                  minLines: 1,
                  maxLines: 3,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _sendMessage(),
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
          GestureDetector(
            onTap: _sendMessage,
            child: Container(
              width: 54,
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _inputController.text.trim().isEmpty
                    ? const Color(0xFF8F8F8F)
                    : const Color(0xFF0052FF),
                shape: BoxShape.circle,
              ),
              child: SvgPicture.asset(
                'assets/icons/icon_send.svg',
                width: 24,
                height: 24,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _sendMessage() {
    final input = _inputController.text.trim();
    if (input.isEmpty) return;

    final analysis = _aiRuleService.analyze(input);
    final result = _ragService.answer(input: input, analysis: analysis);

    setState(() {
      _messages.add(
        ChatMessage(
          text: input,
          isUser: true,
          time: _formatNow(TimeOfDay.now()),
        ),
      );
      _messages.add(ChatMessage(text: result.answer, isUser: false));
      _inputController.clear();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  String _formatNow(TimeOfDay time) {
    final period = time.period == DayPeriod.am ? '오전' : '오후';
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    return '$period $hour:$minute';
  }
}
