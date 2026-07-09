import '../../core/utils/time_format.dart';
import '../models/survival_info.dart';

/// 병합 판정 결과
enum MergeAction { saved, updated, kept, skipped }

class MergeDecision {
  const MergeDecision(this.action, this.result, {this.conflictLog});

  final MergeAction action;

  /// 저장해야 할 최종 데이터. kept/skipped면 null.
  final SurvivalInfo? result;
  final String? conflictLog;
}

/// 수신 item과 로컬 item의 병합 규칙 (docs/sync-policy.md)
/// 삭제보다 보존을 우선한다.
class MergePolicy {
  const MergePolicy({required this.recomputeTrust});

  /// 신뢰도 재계산. TrustScoreService.recompute를 주입한다.
  final int Function(SurvivalInfo info) recomputeTrust;

  /// 더 위험한 status 우선 순서 (docs/sync-policy.md 동률 처리)
  static const List<SurvivalStatus> _dangerOrder = [
    SurvivalStatus.falseInfo,
    SurvivalStatus.depleted,
    SurvivalStatus.needsCheck,
    SurvivalStatus.available,
    SurvivalStatus.resolved,
  ];

  MergeDecision merge(SurvivalInfo? existing, SurvivalInfo incoming) {
    if (incoming.id.isEmpty) {
      return const MergeDecision(MergeAction.skipped, null);
    }

    if (existing == null) {
      return MergeDecision(MergeAction.saved, incoming);
    }

    final incomingTime = parseUtc(incoming.updatedAt);
    final existingTime = parseUtc(existing.updatedAt);
    if (incomingTime == null) {
      return const MergeDecision(MergeAction.skipped, null);
    }

    if (existingTime == null || incomingTime.isAfter(existingTime)) {
      final merged =
          incoming.copyWithMeta(trustScore: recomputeTrust(incoming));
      return MergeDecision(MergeAction.updated, merged);
    }

    if (incomingTime.isAtSameMomentAs(existingTime)) {
      final merged = _resolveTie(existing, incoming);
      return MergeDecision(MergeAction.updated, merged);
    }

    // 기존 데이터 유지. status나 trustScore가 다르면 충돌 로그만 남긴다.
    String? conflictLog;
    if (existing.status != incoming.status ||
        existing.trustScore != incoming.trustScore) {
      conflictLog = 'conflict on ${incoming.id}: '
          'incoming(status=${incoming.status.wire}, trust=${incoming.trustScore}) '
          'older than existing(status=${existing.status.wire}, trust=${existing.trustScore})';
    }
    return MergeDecision(MergeAction.kept, null, conflictLog: conflictLog);
  }

  /// updatedAt 동률 처리:
  /// 1. 더 위험한 status 보존
  /// 2. verificationCount 높은 값
  /// 3. trustScore 낮은 값 (보수적 표시)
  /// 4. 나머지 필드는 기존 데이터 유지
  SurvivalInfo _resolveTie(SurvivalInfo existing, SurvivalInfo incoming) {
    final status =
        _dangerOrder.indexOf(incoming.status) < _dangerOrder.indexOf(existing.status)
            ? incoming.status
            : existing.status;
    final verificationCount =
        incoming.verificationCount > existing.verificationCount
            ? incoming.verificationCount
            : existing.verificationCount;
    final trustScore = incoming.trustScore < existing.trustScore
        ? incoming.trustScore
        : existing.trustScore;

    return existing.copyWithMeta(
      status: status,
      verificationCount: verificationCount,
      trustScore: trustScore,
    );
  }
}
