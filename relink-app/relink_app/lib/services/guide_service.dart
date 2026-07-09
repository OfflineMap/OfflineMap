/// need별 생존 가이드 문구 (docs/ai-rule-policy.md 생존 가이드)
class GuideService {
  const GuideService();

  static const Map<String, List<String>> _guides = {
    'WATER': [
      '움직임을 최소화하세요.',
      '그늘에서 대기하세요.',
      '탈수 증상을 확인하세요.',
    ],
    'MEDICINE': [
      '출혈 부위를 압박하세요.',
      '불필요한 이동을 하지 마세요.',
      '구조 요청을 유지하세요.',
    ],
    'FOOD': [
      '에너지 소모를 줄이세요.',
      '식량을 나눠서 배분하세요.',
    ],
    'DANGER': [
      '위험 지역을 피하세요.',
      '다른 사용자에게 위험 정보를 전파하세요.',
    ],
    'SHELTER': [
      '가까운 대피소를 우선 확인하세요.',
    ],
  };

  /// need wire 문자열(WATER 등)에 해당하는 가이드. 없으면 빈 목록.
  List<String> guideFor(String need) => _guides[need] ?? const [];

  /// 여러 need에 대한 가이드를 중복 없이 합친다.
  List<String> guidesFor(List<String> needs) {
    final result = <String>[];
    for (final need in needs) {
      for (final tip in guideFor(need)) {
        if (!result.contains(tip)) result.add(tip);
      }
    }
    return result;
  }
}
