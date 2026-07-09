import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/back_title_header.dart';
import '../../data/local/hive_boxes.dart';
import '../../data/local/local_survival_store.dart';
import '../../data/sync/merge_policy.dart';
import '../../data/sync/payload_codec.dart';
import '../../data/sync/sync_manager.dart';
import '../../services/trust_score_service.dart';

/// QR 스캔 화면 (피그마 Frame 55, node 32:891 / 52:390)
/// 카메라에 QR이 잡히면 프레임과 셔터 버튼이 파란색으로 활성화되고,
/// 버튼을 누르면 payload를 병합한다.
class QrScanScreen extends StatefulWidget {
  const QrScanScreen({super.key});

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  final MobileScannerController _controller = MobileScannerController();
  static const PayloadCodec _codec = PayloadCodec();

  String? _detectedRaw;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw != null && raw.isNotEmpty) {
        if (_detectedRaw != raw) setState(() => _detectedRaw = raw);
        return;
      }
    }
  }

  /// 스캔 버튼 동작: 잡힌 QR payload를 decode해 로컬 DB에 병합한다.
  Future<void> _applyDetectedPayload() async {
    final raw = _detectedRaw;
    if (raw == null) return;

    switch (_codec.decode(raw)) {
      case HelloDecoded(:final senderDeviceId):
        _showMessage('연결 확인 QR을 받았습니다 ($senderDeviceId)');
        if (mounted) Navigator.of(context).pop();
      case SyncDecoded(:final payload, :final skippedItemCount):
        final store = LocalSurvivalStore(HiveBoxes.survivalInfos);
        const trust = TrustScoreService();
        final manager = SyncManager(
          store: store,
          mergePolicy: MergePolicy(recomputeTrust: trust.recompute),
          codec: _codec,
        );
        final result = await manager.applyIncoming(payload);
        _showMessage(
          '생존 정보 ${result.added + result.updated}건을 동기화했습니다'
          '${skippedItemCount > 0 ? ' (제외 $skippedItemCount건)' : ''}',
        );
        if (mounted) Navigator.of(context).pop();
      case DecodeFailure():
        _showMessage('유효하지 않은 QR입니다');
        setState(() => _detectedRaw = null);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final detected = _detectedRaw != null;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const BackTitleHeader(title: 'QR 스캔'),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(30),
                        topRight: Radius.circular(30),
                      ),
                      child: MobileScanner(
                        controller: _controller,
                        onDetect: _onDetect,
                        errorBuilder: (context, error) => const ColoredBox(
                          color: Color(0xFF040404),
                          child: Center(
                            child: Text(
                              '카메라를 사용할 수 없습니다\n권한을 확인해주세요',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // 스캔 창 밖을 어둡게 덮고 모서리 프레임을 그린다.
                  Positioned.fill(
                    bottom: 103,
                    child: _ScanWindowOverlay(active: detected),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 103 + 55,
                    child: Center(
                      child: Text(
                        detected ? '버튼을 눌러 스캔해주세요' : 'QR 코드를 카메라에 보여주세요',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _buildShutterBar(detected),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShutterBar(bool detected) {
    return Container(
      height: 103,
      alignment: Alignment.topCenter,
      padding: const EdgeInsets.only(top: 12),
      decoration: const BoxDecoration(
        color: Color(0xFFFDFCFD),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
      ),
      child: GestureDetector(
        onTap: detected ? _applyDetectedPayload : null,
        child: Container(
          width: 64,
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: detected ? const Color(0xFF9EB7FC) : const Color(0xFFDBDBDB),
            shape: BoxShape.circle,
          ),
          child: Container(
            width: 54,
            height: 54,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: detected
                    ? AppColors.navCenterActive
                    : const Color(0xFFB5B5B5),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 스캔 창 주변을 50% 어둡게 덮고 모서리 프레임을 그리는 오버레이
/// (피그마 52:397~52:409)
class _ScanWindowOverlay extends StatelessWidget {
  const _ScanWindowOverlay({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ScanWindowPainter(
        frameColor: active ? AppColors.navCenterActive : Colors.white,
      ),
    );
  }
}

class _ScanWindowPainter extends CustomPainter {
  const _ScanWindowPainter({required this.frameColor});

  final Color frameColor;

  @override
  void paint(Canvas canvas, Size size) {
    // 피그마 비율: 좌우 40, 위 60, 아래 캡션 영역 120을 어둡게 남긴다.
    final window = Rect.fromLTRB(40, 60, size.width - 40, size.height - 120);

    final dim = Paint()..color = const Color(0x80040404);
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & size),
        Path()..addRect(window),
      ),
      dim,
    );

    // 모서리 프레임: 40x40 크기, 4px 두께 (피그마 52:406)
    const cornerSize = 40.0;
    final frame = Paint()
      ..color = frameColor
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    void drawCorner(Offset corner, double dx, double dy) {
      final path = Path()
        ..moveTo(corner.dx + dx * cornerSize, corner.dy)
        ..lineTo(corner.dx, corner.dy)
        ..lineTo(corner.dx, corner.dy + dy * cornerSize);
      canvas.drawPath(path, frame);
    }

    drawCorner(window.topLeft.translate(-2, -2), 1, 1);
    drawCorner(window.topRight.translate(2, -2), -1, 1);
    drawCorner(window.bottomLeft.translate(-2, 2), 1, -1);
    drawCorner(window.bottomRight.translate(2, 2), -1, -1);
  }

  @override
  bool shouldRepaint(covariant _ScanWindowPainter oldDelegate) {
    return oldDelegate.frameColor != frameColor;
  }
}
