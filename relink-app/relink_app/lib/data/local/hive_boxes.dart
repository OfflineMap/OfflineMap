import 'package:hive_flutter/hive_flutter.dart';

import '../../core/constants/app_constants.dart';

/// Hive 초기화와 box 접근을 한곳에서 관리한다.
/// 초기 구현은 docs/data-schema.md 제안대로 JSON map 저장을 사용한다.
class HiveBoxes {
  HiveBoxes._();

  static Box<Map<dynamic, dynamic>>? _survivalInfos;
  static Box<String>? _appMeta;
  static Box<Map<dynamic, dynamic>>? _notifications;

  /// 앱 시작 시 1회 호출한다. (main에서 runApp 전에)
  static Future<void> init() async {
    await Hive.initFlutter();
    _survivalInfos =
        await Hive.openBox<Map<dynamic, dynamic>>(AppConstants.survivalInfoBox);
    _appMeta = await Hive.openBox<String>(AppConstants.appMetaBox);
    _notifications =
        await Hive.openBox<Map<dynamic, dynamic>>(AppConstants.notificationBox);
  }

  /// 테스트에서 Hive.init(tempDir) 후 box를 직접 주입할 때 사용한다.
  static Future<void> initForTest() async {
    _survivalInfos =
        await Hive.openBox<Map<dynamic, dynamic>>(AppConstants.survivalInfoBox);
    _appMeta = await Hive.openBox<String>(AppConstants.appMetaBox);
    _notifications =
        await Hive.openBox<Map<dynamic, dynamic>>(AppConstants.notificationBox);
  }

  static Box<Map<dynamic, dynamic>> get survivalInfos {
    final box = _survivalInfos;
    if (box == null) {
      throw StateError('HiveBoxes.init() must be called before use');
    }
    return box;
  }

  static Box<String> get appMeta {
    final box = _appMeta;
    if (box == null) {
      throw StateError('HiveBoxes.init() must be called before use');
    }
    return box;
  }

  static Box<Map<dynamic, dynamic>> get notifications {
    final box = _notifications;
    if (box == null) {
      throw StateError('HiveBoxes.init() must be called before use');
    }
    return box;
  }
}
