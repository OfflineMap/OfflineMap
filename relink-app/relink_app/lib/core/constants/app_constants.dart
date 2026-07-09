/// 앱 전역 상수. docs/data-schema.md, docs/nearby-policy.md 기준.
class AppConstants {
  AppConstants._();

  /// 생존 정보 Hive box 이름 (docs/data-schema.md)
  static const String survivalInfoBox = 'survival_infos';

  /// 기기 식별자 등 앱 메타데이터 Hive box 이름
  static const String appMetaBox = 'app_meta';

  /// 교환/SOS 이벤트 알림 Hive box 이름 (프로필 패널 알림 목록)
  static const String notificationBox = 'notifications';

  /// Nearby Connections serviceId. 같은 값끼리만 서로를 발견한다.
  static const String nearbyServiceId = 'com.example.relink_app';

  /// hello payload 메시지 (docs/payload-spec.md)
  static const String helloMessage = 'hello from RE:LINK';
}
