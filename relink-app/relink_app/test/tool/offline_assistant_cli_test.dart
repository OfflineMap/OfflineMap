import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('터미널 CLI는 질문을 받아 오프라인 답변을 출력한다', () async {
    final result = await Process.run('dart', [
      'run',
      'tool/offline_assistant_cli.dart',
      '정전이라 배터리가 없고 연락이 안돼요',
    ]);

    expect(result.exitCode, 0);
    expect(result.stdout.toString(), contains('상황 판단'));
    expect(result.stdout.toString(), contains('출처'));
  });
}
