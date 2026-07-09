/// ISO-8601 UTC 시간 처리 유틸. payload와 저장 모두 이 형식을 쓴다.
String nowUtcIso() => DateTime.now().toUtc().toIso8601String();

/// ISO-8601 문자열을 UTC DateTime으로 파싱한다. 실패하면 null.
DateTime? parseUtc(String? value) {
  if (value == null || value.isEmpty) return null;
  return DateTime.tryParse(value)?.toUtc();
}

/// verifiedAt 이후 경과한 일수. 파싱 실패 시 0으로 취급한다.
int daysSince(String isoString, {DateTime? now}) {
  final parsed = parseUtc(isoString);
  if (parsed == null) return 0;
  final base = (now ?? DateTime.now()).toUtc();
  final days = base.difference(parsed).inDays;
  return days < 0 ? 0 : days;
}
