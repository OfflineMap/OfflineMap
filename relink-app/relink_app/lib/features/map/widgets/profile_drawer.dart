import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/local/hive_boxes.dart';
import '../../../data/local/notification_store.dart';

/// 햄버거 버튼으로 여는 프로필 패널 (피그마 32:796)
/// 프로필 요약 + 교환/SOS 알림 목록 + 로그아웃.
class ProfileDrawer extends StatefulWidget {
  const ProfileDrawer({super.key});

  @override
  State<ProfileDrawer> createState() => _ProfileDrawerState();
}

class _ProfileDrawerState extends State<ProfileDrawer> {
  late final NotificationStore _store;
  StreamSubscription<void>? _watchSubscription;
  List<AppNotification> _notifications = const [];

  @override
  void initState() {
    super.initState();
    _store = NotificationStore(HiveBoxes.notifications);
    _notifications = _store.getAll();
    _watchSubscription = _store.watch().listen((_) {
      if (!mounted) return;
      setState(() => _notifications = _store.getAll());
    });
  }

  @override
  void dispose() {
    _watchSubscription?.cancel();
    super.dispose();
  }

  /// 최근 10분/오늘/이전으로 묶는다 (피그마의 시간 그룹 라벨).
  Map<String, List<AppNotification>> get _notificationGroups {
    final now = DateTime.now();
    final groups = <String, List<AppNotification>>{};
    for (final notification in _notifications) {
      final createdAt = notification.createdAt.toLocal();
      final String group;
      if (now.difference(createdAt) < const Duration(minutes: 10)) {
        group = '방금 전';
      } else if (createdAt.year == now.year &&
          createdAt.month == now.month &&
          createdAt.day == now.day) {
        group = '오늘';
      } else {
        group = '이전';
      }
      groups.putIfAbsent(group, () => []).add(notification);
    }
    return groups;
  }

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
                child: _notifications.isEmpty
                    ? const Center(
                        child: Text(
                          '아직 알림이 없습니다',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textGuide,
                          ),
                        ),
                      )
                    : SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final entry
                                in _notificationGroups.entries) ...[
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
                                _NotificationCard(notification: notification),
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
          onTap: () => unawaited(_store.markAllRead()),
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
  const _NotificationCard({required this.notification});

  final AppNotification notification;

  String get _timeLabel {
    final elapsed = DateTime.now().difference(notification.createdAt.toLocal());
    if (elapsed < const Duration(minutes: 1)) return '방금 전';
    if (elapsed < const Duration(hours: 1)) return '${elapsed.inMinutes}분 전';
    if (elapsed < const Duration(days: 1)) return '${elapsed.inHours}시간 전';
    final local = notification.createdAt.toLocal();
    return '${local.month.toString().padLeft(2, '0')}/'
        '${local.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final detail = notification.detail;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: notification.read ? null : const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          SvgPicture.asset(
            notification.type == AppNotificationType.success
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
                  detail == null ? _timeLabel : '$_timeLabel · $detail',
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
