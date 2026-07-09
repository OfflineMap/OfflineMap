import 'package:flutter_test/flutter_test.dart';
import 'package:relink_app/data/models/survival_info.dart';
import 'package:relink_app/data/sync/merge_policy.dart';

import '../../helpers/model_factory.dart';

void main() {
  // 재계산 영향을 분리하기 위해 trustScore를 그대로 돌려주는 정책으로 테스트
  final policy = MergePolicy(recomputeTrust: (info) => info.trustScore);

  test('로컬에 없는 id는 새로 저장한다', () {
    final decision = policy.merge(null, makeResource());
    expect(decision.action, MergeAction.saved);
    expect(decision.result, isNotNull);
  });

  test('updatedAt이 더 최신인 수신 데이터가 이긴다', () {
    final existing = makeResource(updatedAt: '2026-07-09T06:00:00.000Z');
    final incoming = makeResource(
      updatedAt: '2026-07-09T07:00:00.000Z',
      status: SurvivalStatus.depleted,
    );
    final decision = policy.merge(existing, incoming);
    expect(decision.action, MergeAction.updated);
    expect(decision.result!.status, SurvivalStatus.depleted);
  });

  test('수신 데이터가 더 오래되면 기존을 유지하고 충돌 로그를 남긴다', () {
    final existing = makeResource(updatedAt: '2026-07-09T07:00:00.000Z');
    final incoming = makeResource(
      updatedAt: '2026-07-09T06:00:00.000Z',
      status: SurvivalStatus.falseInfo,
    );
    final decision = policy.merge(existing, incoming);
    expect(decision.action, MergeAction.kept);
    expect(decision.conflictLog, isNotNull);
  });

  group('updatedAt 동률 처리', () {
    const sameTime = '2026-07-09T06:00:00.000Z';

    test('더 위험한 status를 보존한다', () {
      final existing = makeResource(
        updatedAt: sameTime,
        status: SurvivalStatus.available,
      );
      final incoming = makeResource(
        updatedAt: sameTime,
        status: SurvivalStatus.depleted,
      );
      final decision = policy.merge(existing, incoming);
      expect(decision.action, MergeAction.updated);
      expect(decision.result!.status, SurvivalStatus.depleted);
    });

    test('verificationCount는 높은 값, trustScore는 낮은 값을 쓴다', () {
      final existing = makeResource(
        updatedAt: sameTime,
        verificationCount: 3,
        trustScore: 80,
      );
      final incoming = makeResource(
        updatedAt: sameTime,
        verificationCount: 5,
        trustScore: 40,
      );
      final decision = policy.merge(existing, incoming);
      expect(decision.result!.verificationCount, 5);
      expect(decision.result!.trustScore, 40);
    });
  });

  test('id가 빈 item은 건너뛴다', () {
    final decision = policy.merge(null, makeResource(id: ''));
    expect(decision.action, MergeAction.skipped);
  });
}
