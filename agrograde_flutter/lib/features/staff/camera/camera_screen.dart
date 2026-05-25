import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/ai_service.dart';

/// Simulated camera screen — ready to swap in real camera plugin later.
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with TickerProviderStateMixin {
  late final AnimationController _scanAnim;
  bool _showResult = false;
  bool _isAnalysing = false;
  FruitClassification? _result;
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _scanAnim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _scanAnim.dispose();
    super.dispose();
  }

  Future<void> _captureAndAnalyse() async {
    setState(() => _isAnalysing = true);
    try {
      // Pick from gallery or use mock if camera unavailable (web)
      final xFile = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 640,
        maxHeight: 640,
      );
      if (xFile == null) {
        setState(() => _isAnalysing = false);
        return;
      }
      final result = await AiService.classifyFile(File(xFile.path));
      setState(() {
        _result = result;
        _isAnalysing = false;
        _showResult = true;
      });
    } catch (e) {
      // Fallback to mock result on error (e.g. web platform)
      final mock = await AiService.classifyBytes(Uint8List(0));
      setState(() {
        _result = mock;
        _isAnalysing = false;
        _showResult = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── Simulated viewfinder ─────────────────────────────────────
          _Viewfinder(),

          // ── Top bar ──────────────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _glassButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    onTap: () => context.go(AppRoutes.staffHome),
                  ),
                  _pill('AI Vision · Active'),
                  _glassButton(icon: Icons.flash_off_rounded, onTap: () {}),
                ],
              ),
            ),
          ),

          // ── Scanning bracket ─────────────────────────────────────────
          Center(
            child: SizedBox(
              width: 260,
              height: 260,
              child: Stack(
                children: [
                  _Corner(top: 0, left: 0, topLeft: true),
                  _Corner(top: 0, right: 0, topRight: true),
                  _Corner(bottom: 0, left: 0, bottomLeft: true),
                  _Corner(bottom: 0, right: 0, bottomRight: true),
                  // Animated scan line
                  AnimatedBuilder(
                    animation: _scanAnim,
                    builder: (_, __) => Positioned(
                      top: _scanAnim.value * 250,
                      left: 8,
                      right: 8,
                      child: Container(
                        height: 2,
                        decoration: BoxDecoration(
                          color: AppColors.mint,
                          boxShadow: [BoxShadow(color: AppColors.mint, blurRadius: 8)],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Helper label ─────────────────────────────────────────────
          Positioned(
            bottom: 220,
            left: 0, right: 0,
            child: Center(
              child: _pill('Tap 📷 to capture · or 🖼 to upload'),
            ),
          ),

          // ── Capture button ───────────────────────────────────────────
          Positioned(
            bottom: 80,
            left: 0, right: 0,
            child: Center(
              child: _isAnalysing
                  ? const CircularProgressIndicator(color: AppColors.mint)
                  : GestureDetector(
                      onTap: _captureAndAnalyse,
                      child: Container(
                        width: 80, height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(color: AppColors.mint, width: 4),
                          boxShadow: [
                            BoxShadow(color: AppColors.forest.withValues(alpha: 0.6), blurRadius: 20, spreadRadius: 4),
                          ],
                        ),
                        child: Center(
                          child: Container(
                            width: 56, height: 56,
                            decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.forest),
                            child: const Icon(Icons.camera_alt_rounded, color: AppColors.mint, size: 26),
                          ),
                        ),
                      ),
                    ),
            ),
          ),

          // ── Result bottom sheet ───────────────────────────────────────
          if (_showResult && _result != null)
            _ResultSheet(
              result: _result!,
              onClose: () => setState(() { _showResult = false; _result = null; }),
            ),
        ],
      ),
    );
  }

  Widget _pill(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (text.contains('Active')) ...[
              Container(width: 6, height: 6, decoration: const BoxDecoration(color: Color(0xFF7DD3A1), shape: BoxShape.circle)),
              const SizedBox(width: 6),
            ],
            Text(text, style: AppTextStyles.bodySmall.copyWith(color: Colors.white)),
          ],
        ),
      );

  Widget _glassButton({required IconData icon, required VoidCallback onTap}) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
          ),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
      );
}


class _Viewfinder extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            colors: [Color(0xFF2b3a36), Color(0xFF0f1a17), Color(0xFF060a09)],
            center: Alignment(0, -0.3),
            radius: 1.2,
          ),
        ),
        child: Stack(
          children: [
            // Grid overlay
            Positioned.fill(
              child: CustomPaint(painter: _GridPainter()),
            ),
            // Simulated fruit blob
            Positioned(
              top: MediaQuery.of(context).size.height * 0.28,
              left: MediaQuery.of(context).size.width * 0.5 - 100,
              child: Container(
                width: 200, height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    colors: [Color(0xFFC6402D), Color(0xFF8E2A1F), Colors.transparent],
                    stops: [0, 0.55, 1],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.03)
      ..strokeWidth = 1;
    for (double y = 0; y < size.height; y += 24) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    for (double x = 0; x < size.width; x += 24) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Corner extends StatelessWidget {
  final double? top, left, right, bottom;
  final bool topLeft, topRight, bottomLeft, bottomRight;
  const _Corner({this.top, this.left, this.right, this.bottom,
      this.topLeft = false, this.topRight = false, this.bottomLeft = false, this.bottomRight = false});

  @override
  Widget build(BuildContext context) => Positioned(
        top: top, left: left, right: right, bottom: bottom,
        child: Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            border: Border(
              top: (topLeft || topRight) ? const BorderSide(color: AppColors.mint, width: 3) : BorderSide.none,
              bottom: (bottomLeft || bottomRight) ? const BorderSide(color: AppColors.mint, width: 3) : BorderSide.none,
              left: (topLeft || bottomLeft) ? const BorderSide(color: AppColors.mint, width: 3) : BorderSide.none,
              right: (topRight || bottomRight) ? const BorderSide(color: AppColors.mint, width: 3) : BorderSide.none,
            ),
            borderRadius: BorderRadius.only(
              topLeft: topLeft ? const Radius.circular(10) : Radius.zero,
              topRight: topRight ? const Radius.circular(10) : Radius.zero,
              bottomLeft: bottomLeft ? const Radius.circular(10) : Radius.zero,
              bottomRight: bottomRight ? const Radius.circular(10) : Radius.zero,
            ),
          ),
        ),
      );
}

class _ResultSheet extends StatelessWidget {
  final FruitClassification result;
  final VoidCallback onClose;
  const _ResultSheet({required this.result, required this.onClose});

  @override
  Widget build(BuildContext context) => Positioned(
        bottom: 0, left: 0, right: 0,
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFFE5E7EB), borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 20),
              Row(
                children: [
                  Container(
                    width: 52, height: 52,
                    decoration: BoxDecoration(
                      color: result.isFresh ? AppColors.mint : const Color(0xFFFBE4E4),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      result.isFresh ? Icons.check_circle_outline_rounded : Icons.warning_amber_rounded,
                      color: result.isFresh ? AppColors.forest : const Color(0xFFB23A3A),
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        result.fruitType[0].toUpperCase() + result.fruitType.substring(1),
                        style: AppTextStyles.titleLarge.copyWith(color: AppColors.slate),
                      ),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: result.isFresh ? AppColors.forest : const Color(0xFFB23A3A),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text('Grade ${result.grade}', style: AppTextStyles.labelSmall.copyWith(color: Colors.white)),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${(result.confidence * 100).toStringAsFixed(1)}% confidence',
                            style: AppTextStyles.bodySmall.copyWith(color: AppColors.slate.withValues(alpha: 0.55)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: _ResultStat(
                    'Status', result.statusLabel,
                    result.isFresh ? AppColors.successLight : const Color(0xFFFEE2E2),
                    result.isFresh ? AppColors.success : const Color(0xFFDC2626),
                  )),
                  const SizedBox(width: 12),
                  Expanded(child: _ResultStat('Grade', result.grade, AppColors.mint, AppColors.forest)),
                  const SizedBox(width: 12),
                  Expanded(child: _ResultStat('Confidence', '${(result.confidence * 100).toStringAsFixed(0)}%', AppColors.surface, AppColors.slate)),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onClose,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Retake', style: TextStyle(color: AppColors.slate)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: onClose,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.forest,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text('Save', style: AppTextStyles.titleMedium.copyWith(color: AppColors.mint)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
}


class _ResultStat extends StatelessWidget {
  final String label, value;
  final Color bg, fg;
  const _ResultStat(this.label, this.value, this.bg, this.fg);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppTextStyles.bodySmall.copyWith(color: fg.withOpacity(0.65))),
            const SizedBox(height: 4),
            Text(value, style: AppTextStyles.titleMedium.copyWith(color: fg)),
          ],
        ),
      );
}
