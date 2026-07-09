import '../core/utils/time_format.dart';
import '../data/models/survival_info.dart';

/// trustScore 초기값 출처 (docs/trust-score-policy.md 초기 점수)
enum TrustSource { userCreated, sos, received, fixture }

/// trustScore 계산과 상태 업데이트 버튼 동작 (docs/trust-score-policy.md)
class TrustScoreService {
  const TrustScoreService();

  static const int _userCreatedBase = 60;
  static const int _sosBase = 70;
  static const int _fixtureBase = 50;

  int initialScore(TrustSource source, {int? receivedScore}) {
    return switch (source) {
      TrustSource.userCreated => _userCreatedBase,
      TrustSource.sos => _sosBase,
      TrustSource.fixture => _fixtureBase,
      TrustSource.received => _clamp(receivedScore ?? _userCreatedBase),
    };
  }

  /// 정책 의사코드 그대로 재계산한다.
  /// baseScore는 type 기준(SOS=70, 그 외=60)이다.
  int recompute(SurvivalInfo info, {DateTime? now}) {
    var score =
        info.type == SurvivalInfoType.sos ? _sosBase : _userCreatedBase;

    final bonus = info.verificationCount * 2;
    score += bonus > 20 ? 20 : bonus;
    score -= daysSince(info.verifiedAt, now: now) * 3;

    switch (info.status) {
      case SurvivalStatus.depleted:
        score -= 25;
      case SurvivalStatus.falseInfo:
        score -= 50;
      case SurvivalStatus.resolved:
        score -= 10;
      case SurvivalStatus.available:
      case SurvivalStatus.needsCheck:
        break;
    }

    return _clamp(score);
  }

  /// 물자 있음: status=AVAILABLE, verifiedAt=now, verificationCount+1
  SurvivalInfo markAvailable(SurvivalInfo info, {DateTime? now}) {
    final updated = info.copyWithMeta(
      status: SurvivalStatus.available,
      verifiedAt: _iso(now),
      updatedAt: _iso(now),
      verificationCount: info.verificationCount + 1,
    );
    return updated.copyWithMeta(trustScore: recompute(updated, now: now));
  }

  /// 재확인: verifiedAt=now, verificationCount+1
  SurvivalInfo reconfirm(SurvivalInfo info, {DateTime? now}) {
    final updated = info.copyWithMeta(
      verifiedAt: _iso(now),
      updatedAt: _iso(now),
      verificationCount: info.verificationCount + 1,
    );
    return updated.copyWithMeta(trustScore: recompute(updated, now: now));
  }

  /// 물자 소진: status=DEPLETED, updatedAt=now
  SurvivalInfo markDepleted(SurvivalInfo info, {DateTime? now}) {
    final updated = info.copyWithMeta(
      status: SurvivalStatus.depleted,
      updatedAt: _iso(now),
    );
    return updated.copyWithMeta(trustScore: recompute(updated, now: now));
  }

  /// 허위 정보: status=FALSE_INFO, updatedAt=now
  SurvivalInfo markFalseInfo(SurvivalInfo info, {DateTime? now}) {
    final updated = info.copyWithMeta(
      status: SurvivalStatus.falseInfo,
      updatedAt: _iso(now),
    );
    return updated.copyWithMeta(trustScore: recompute(updated, now: now));
  }

  /// 해결됨(SOS): status=RESOLVED, updatedAt=now
  SurvivalInfo markResolved(SurvivalInfo info, {DateTime? now}) {
    final updated = info.copyWithMeta(
      status: SurvivalStatus.resolved,
      updatedAt: _iso(now),
    );
    return updated.copyWithMeta(trustScore: recompute(updated, now: now));
  }

  String _iso(DateTime? now) =>
      (now ?? DateTime.now()).toUtc().toIso8601String();

  int _clamp(int score) {
    if (score < 0) return 0;
    if (score > 100) return 100;
    return score;
  }
}
