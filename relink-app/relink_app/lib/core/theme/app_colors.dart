import 'package:flutter/material.dart';

/// 피그마 디자인 색상 (Untitled / Frame 1)
class AppColors {
  AppColors._();

  /// 주요 파란색 (아이콘 배경, FAB, 상태 칩)
  static const Color primary = Color(0xFF0052FF);

  /// 탭 활성 밑줄
  static const Color tabIndicator = Color(0xFF507DF9);

  /// SOS/위험 핀
  static const Color danger = Color(0xFFFF0E0E);

  /// 핀 꼬리
  static const Color dangerTail = Color(0xFFFF383C);

  /// 본문 제목
  static const Color textTitle = Color(0xFF2E2E2E);

  /// 탭 활성 텍스트
  static const Color textTabActive = Color(0xFF504E4E);

  /// 탭 비활성 텍스트
  static const Color textTabInactive = Color(0xFFBDBABA);

  /// 보조 텍스트 (주소)
  static const Color textSecondary = Color(0xFF989898);

  /// 검색 placeholder
  static const Color textHint = Color(0xFFB3B3B3);

  /// 하단 네비 중앙 버튼
  static const Color navCenterButton = Color(0xFF222222);

  /// 하단 네비 중앙 버튼 활성 상태 / Nearby 탐색 버튼
  static const Color navCenterActive = Color(0xFF245CF7);

  /// BLT/QR 토글 비활성
  static const Color toggleInactive = Color(0xFFA3A3A3);

  /// 안내 문구
  static const Color textGuide = Color(0xFF8D8D8D);

  /// 바텀시트 핸들
  static const Color sheetHandle = Color(0xFFAAAAAA);

  /// 헤더 그림자 (rgba(12,12,13,0.1) / 0.05)
  static const Color shadowStrong = Color(0x1A0C0C0D);
  static const Color shadowSoft = Color(0x0D0C0C0D);
}
