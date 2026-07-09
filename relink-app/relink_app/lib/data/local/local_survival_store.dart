import 'package:hive/hive.dart';

import '../models/survival_info.dart';

/// survival_infos box에 생존 정보를 JSON map으로 저장/조회한다.
/// 삭제 정책(docs/sync-policy.md)에 따라 삭제 API는 제공하지 않고
/// 상태 변경(FALSE_INFO/RESOLVED/DEPLETED)으로만 정리한다.
class LocalSurvivalStore {
  LocalSurvivalStore(this._box);

  final Box<Map<dynamic, dynamic>> _box;

  Future<void> save(SurvivalInfo info) async {
    await _box.put(info.id, info.toJson());
  }

  SurvivalInfo? findById(String id) {
    final raw = _box.get(id);
    if (raw == null) return null;
    return _decode(raw);
  }

  /// 저장된 모든 생존 정보. 파싱 불가능한 항목은 건너뛴다.
  List<SurvivalInfo> getAll() {
    final result = <SurvivalInfo>[];
    for (final raw in _box.values) {
      final info = _decode(raw);
      if (info != null) result.add(info);
    }
    return result;
  }

  /// box 변경 이벤트 스트림. 지도/목록 화면 갱신에 사용한다.
  Stream<BoxEvent> watch() => _box.watch();

  SurvivalInfo? _decode(Map<dynamic, dynamic> raw) {
    try {
      return SurvivalInfo.fromJson(Map<String, dynamic>.from(raw));
    } on FormatException {
      return null;
    }
  }
}
