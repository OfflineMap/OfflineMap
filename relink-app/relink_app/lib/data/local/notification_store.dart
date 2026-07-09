import 'package:hive/hive.dart';

/// 알림 종류. 아이콘/색 표시에 사용한다.
enum AppNotificationType {
  success,
  failure,
  sos;

  static AppNotificationType fromName(String? name) {
    for (final type in values) {
      if (type.name == name) return type;
    }
    return AppNotificationType.success;
  }
}

/// 프로필 패널 알림 한 건
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.message,
    this.detail,
    required this.createdAt,
    required this.read,
  });

  final String id;
  final AppNotificationType type;
  final String message;
  final String? detail;
  final DateTime createdAt;
  final bool read;
}

/// 교환/SOS 이벤트 알림을 Hive box에 저장/조회한다.
class NotificationStore {
  NotificationStore(this._box);

  final Box<Map<dynamic, dynamic>> _box;

  static const int _maxEntries = 50;

  Future<void> add({
    required AppNotificationType type,
    required String message,
    String? detail,
  }) async {
    final createdAt = DateTime.now().toUtc();
    final id = 'noti-${createdAt.microsecondsSinceEpoch}';
    await _box.put(id, {
      'id': id,
      'type': type.name,
      'message': message,
      'detail': ?detail,
      'createdAt': createdAt.toIso8601String(),
      'read': false,
    });

    // 오래된 알림은 정리해 무한히 쌓이지 않게 한다.
    if (_box.length > _maxEntries) {
      final entries = getAll();
      for (final old in entries.skip(_maxEntries)) {
        await _box.delete(old.id);
      }
    }
  }

  /// 최신순 정렬된 전체 알림
  List<AppNotification> getAll() {
    final items = <AppNotification>[];
    for (final raw in _box.values) {
      final map = Map<String, dynamic>.from(raw);
      final createdAt = DateTime.tryParse(map['createdAt'] as String? ?? '');
      if (map['id'] is! String || map['message'] is! String ||
          createdAt == null) {
        continue;
      }
      items.add(AppNotification(
        id: map['id'] as String,
        type: AppNotificationType.fromName(map['type'] as String?),
        message: map['message'] as String,
        detail: map['detail'] as String?,
        createdAt: createdAt,
        read: map['read'] == true,
      ));
    }
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  Future<void> markAllRead() async {
    for (final key in _box.keys) {
      final raw = _box.get(key);
      if (raw == null || raw['read'] == true) continue;
      await _box.put(key, {...raw, 'read': true});
    }
  }

  Stream<BoxEvent> watch() => _box.watch();
}
