import 'package:hive/hive.dart';

import '../../core/utils/id_generator.dart';

/// sourceDeviceId를 앱 최초 실행 시 생성해 로컬에 보관한다.
/// (docs/data-schema.md 생성 기본값)
class DeviceIdentityStore {
  DeviceIdentityStore(this._box);

  static const _deviceIdKey = 'deviceId';

  final Box<String> _box;

  Future<String> getOrCreateDeviceId() async {
    final existing = _box.get(_deviceIdKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final created = newId('device');
    await _box.put(_deviceIdKey, created);
    return created;
  }
}
