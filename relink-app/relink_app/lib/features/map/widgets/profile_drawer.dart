import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';

/// 알림 항목 데모 데이터
class _ProfileNotification {
  const _ProfileNotification({
    required this.accepted,
    required this.message,
    required this.timeLabel,
    this.detailLabel,
    this.unread = false,
  });

  final bool accepted;
  final String message;
  final String timeLabel;
  final String? detailLabel;

  /// 안 읽은 알림은 회색 배경 카드로 표시한다.
  final bool unread;
}

/// 햄버거 버튼으로 여는 프로필 패널 (피그마 32:796)
/// 프로필 요약 + 교환 요청 알림 목록 + 로그아웃.
class ProfileDrawer extends StatefulWidget {
  const ProfileDrawer({super.key});

  @override
  State<ProfileDrawer> createState() => _ProfileDrawerState();
}

class _ProfileDrawerState extends State<ProfileDrawer> {
  // TODO: 실제 알림 저장소와 연결한다. 지금은 피그마 데모 데이터.
  static const Map<String, List<_ProfileNotification>> _notificationGroups = {
    '방금 전': [
      _ProfileNotification(
        accepted: true,
        message: '유저 2님이 정보 교환 요청을 수락했습니다.',
        timeLabel: '2분 전',
        detailLabel: '생존 정보 14건 동기화됨',
        unread: true,
      ),
      _ProfileNotification(
        accepted: false,
        message: '유저 2님이 정보 교환 요청을 거절했습니다.',
        timeLabel: '2분 전',
        unread: true,
      ),
    ],
    '오늘': [
      _ProfileNotification(
        accepted: true,
        message: '유저 2님이 정보 교환 요청을 수락했습니다.',
        timeLabel: '2분 전',
        detailLabel: '생존 정보 14건 동기화됨',
      ),
      _ProfileNotification(
        accepted: false,
        message: '유저 2님이 정보 교환 요청을 거절했습니다.',
        timeLabel: '2분 전',
      ),
    ],
  };

  /// 모두 읽음을 누르면 안 읽은 알림 배경을 없앤다.
  bool _allRead = false;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: MediaQuery.sizeOf(context).width * 0.9,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 17, 20, 17),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              const SizedBox(height: 10),
              _buildProfileRow(),
              const SizedBox(height: 10),
              _buildNotificationHeader(),
              const SizedBox(height: 15),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final entry in _notificationGroups.entries) ...[
                        Text(
                          entry.key,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            height: 1.4,
                            color: AppColors.textGuide,
                          ),
                        ),
                        const SizedBox(height: 5),
                        for (final notification in entry.value) ...[
                          _NotificationCard(
                            notification: notification,
                            unread: notification.unread && !_allRead,
                          ),
                          const SizedBox(height: 5),
                        ],
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
                ),
              ),
              // TODO: 로그아웃 동작과 연결한다.
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '로그아웃',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                    color: Colors.red,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          '프로필',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w500,
            height: 1.4,
            color: Colors.black,
          ),
        ),
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            width: 62,
            height: 62,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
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
              ],
            ),
            child: SvgPicture.asset(
              'assets/icons/icon_close.svg',
              width: 24,
              height: 24,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileRow() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE9E9E9))),
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFF353535),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF969696)),
            ),
            child: SvgPicture.asset(
              'assets/icons/icon_person.svg',
              width: 40,
              height: 40,
            ),
          ),
          const SizedBox(width: 20),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '유저',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                  color: Color(0xFF434343),
                ),
              ),
              SizedBox(height: 2),
              Text(
                'SURA-990',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                  color: Color(0xFFA4A4A4),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          '알림',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            height: 1.4,
            color: Color(0xFF4C4C4C),
          ),
        ),
        GestureDetector(
          onTap: () => setState(() => _allRead = true),
          child: const Text(
            '모두 읽음',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              height: 1.4,
              color: Color(0xFF888686),
            ),
          ),
        ),
      ],
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.notification, required this.unread});

  final _ProfileNotification notification;
  final bool unread;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: unread ? const Color(0xFFFAFAFA) : null,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          SvgPicture.asset(
            notification.accepted
                ? 'assets/icons/icon_notify_accept.svg'
                : 'assets/icons/icon_notify_reject.svg',
            width: 30,
            height: 30,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notification.message,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF6C6876),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  notification.detailLabel == null
                      ? notification.timeLabel
                      : '${notification.timeLabel} · ${notification.detailLabel}',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFFA8A8A8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
