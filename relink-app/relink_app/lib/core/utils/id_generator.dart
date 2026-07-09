import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// 병합 기준이 되는 로컬 고유 id를 생성한다.
/// prefix를 주면 `sos-xxxx` 형태로 payload 디버깅이 쉬워진다.
String newId([String? prefix]) {
  final id = _uuid.v4();
  return prefix == null || prefix.isEmpty ? id : '$prefix-$id';
}
