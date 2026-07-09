import 'dart:math';

import '../../services/ai_rule_service.dart';
import '../../services/guide_service.dart';
import '../local/local_survival_store.dart';
import '../models/resource_info.dart';
import '../models/survival_info.dart';

/// 어시스턴트 추천 결과 한 건
class AssistantRecommendation {
  const AssistantRecommendation({required this.info, required this.distance});

  final SurvivalInfo info;

  /// 선택 위치와의 x/y 상대 좌표 거리
  final double distance;
}

/// 어시스턴트 응답: 분석 + 추천 + 생존 가이드
class AssistantResponse {
  const AssistantResponse({
    required this.analysis,
    required this.recommendations,
    required this.guides,
  });

  final SosAnalysis analysis;
  final List<AssistantRecommendation> recommendations;
  final List<String> guides;
}

/// 어시스턴트 추천 흐름 (docs/ai-rule-policy.md 어시스턴트 추천)
class AssistantRepository {
  AssistantRepository({
    required this._store,
    required this._ai,
    required this._guide,
  });

  final LocalSurvivalStore _store;
  final AiRuleService _ai;
  final GuideService _guide;

  /// 우선순위를 낮출 status (docs/ai-rule-policy.md 3번 규칙)
  static const Set<SurvivalStatus> _deprioritized = {
    SurvivalStatus.depleted,
    SurvivalStatus.falseInfo,
    SurvivalStatus.resolved,
  };

  /// 1. 입력에서 needs 추출 → 2. 일치 정보 검색 →
  /// 3. 비활성 status 후순위 → 4. 거리순 정렬 → 5. 가이드 포함 응답
  AssistantResponse recommend({
    required String input,
    required double x,
    required double y,
    int limit = 5,
  }) {
    final analysis = _ai.analyze(input);

    final matched = _store.getAll().where((info) {
      if (analysis.needs.contains(info.type.wire)) return true;
      if (info is ResourceInfo &&
          info.resourceType != null &&
          analysis.needs.contains(info.resourceType)) {
        return true;
      }
      return false;
    }).toList();

    final recommendations = matched
        .map((info) => AssistantRecommendation(
              info: info,
              distance: _distance(info, x, y),
            ))
        .toList()
      ..sort((a, b) {
        final aInactive = _deprioritized.contains(a.info.status);
        final bInactive = _deprioritized.contains(b.info.status);
        if (aInactive != bInactive) return aInactive ? 1 : -1;
        return a.distance.compareTo(b.distance);
      });

    return AssistantResponse(
      analysis: analysis,
      recommendations: recommendations.take(limit).toList(),
      guides: _guide.guidesFor(analysis.needs),
    );
  }

  double _distance(SurvivalInfo info, double x, double y) {
    final dx = info.x - x;
    final dy = info.y - y;
    return sqrt(dx * dx + dy * dy);
  }
}
