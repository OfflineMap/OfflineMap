import 'package:flutter_test/flutter_test.dart';
import 'package:relink_app/data/models/survival_info.dart';
import 'package:relink_app/services/trust_score_service.dart';

import '../helpers/model_factory.dart';

void main() {
  const service = TrustScoreService();
  final now = DateTime.utc(2026, 7, 9, 6);

  group('초기 점수', () {
    test('사용자 등록 60, SOS 70, fixture 50', () {
      expect(service.initialScore(TrustSource.userCreated), 60);
      expect(service.initialScore(TrustSource.sos), 70);
      expect(service.initialScore(TrustSource.fixture), 50);
    });

    test('수신 점수는 0~100으로 clamp한다', () {
      expect(
        service.initialScore(TrustSource.received, receivedScore: 150),
        100,
      );
      expect(
        service.initialScore(TrustSource.received, receivedScore: -10),
        0,
      );
    });
  });

  group('재계산', () {
    test('기본 점수 + 재확인 보너스', () {
      // base 60 + min(1*2, 20) = 62, 경과일 0
      final info = makeResource(verifiedAt: now.toIso8601String());
      expect(service.recompute(info, now: now), 62);
    });

    test('verificationCount 보너스는 최대 20', () {
      final info = makeResource(
        verifiedAt: now.toIso8601String(),
        verificationCount: 50,
      );
      expect(service.recompute(info, now: now), 80);
    });

    test('오래된 verifiedAt은 일수당 -3', () {
      final info = makeResource(
        verifiedAt: now.subtract(const Duration(days: 5)).toIso8601String(),
      );
      expect(service.recompute(info, now: now), 62 - 15);
    });

    test('DEPLETED -25, FALSE_INFO -50, RESOLVED -10', () {
      final base = makeResource(verifiedAt: now.toIso8601String());
      expect(
        service.recompute(
          base.copyWithMeta(status: SurvivalStatus.depleted),
          now: now,
        ),
        62 - 25,
      );
      expect(
        service.recompute(
          base.copyWithMeta(status: SurvivalStatus.falseInfo),
          now: now,
        ),
        62 - 50,
      );
      expect(
        service.recompute(
          base.copyWithMeta(status: SurvivalStatus.resolved),
          now: now,
        ),
        62 - 10,
      );
    });

    test('점수는 0 아래로 내려가지 않는다', () {
      final info = makeResource(
        verifiedAt: now.subtract(const Duration(days: 60)).toIso8601String(),
        status: SurvivalStatus.falseInfo,
      );
      expect(service.recompute(info, now: now), 0);
    });
  });

  group('업데이트 버튼', () {
    test('재확인은 verificationCount와 verifiedAt을 갱신한다', () {
      final info = makeResource(
        verifiedAt: now.subtract(const Duration(days: 3)).toIso8601String(),
      );
      final updated = service.reconfirm(info, now: now);
      expect(updated.verificationCount, 2);
      expect(updated.verifiedAt, now.toIso8601String());
      expect(updated.trustScore, greaterThan(info.trustScore - 10));
    });

    test('물자 소진은 DEPLETED로 바꾸고 점수를 낮춘다', () {
      final info = makeResource(verifiedAt: now.toIso8601String());
      final updated = service.markDepleted(info, now: now);
      expect(updated.status, SurvivalStatus.depleted);
      expect(updated.trustScore, lessThan(info.trustScore));
    });

    test('허위 정보는 FALSE_INFO로 바꾸고 점수를 크게 낮춘다', () {
      final info = makeResource(verifiedAt: now.toIso8601String());
      final updated = service.markFalseInfo(info, now: now);
      expect(updated.status, SurvivalStatus.falseInfo);
      expect(updated.trustScore, 12);
    });
  });
}
