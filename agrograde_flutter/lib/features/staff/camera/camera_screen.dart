import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:image/image.dart' as img;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/router/app_router.dart';
import '../../../core/localization/translations.dart';
import '../../../core/services/ai_service.dart';
import '../../../core/services/firestore_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../shared/models/inspection_model.dart';
import '../../../shared/models/supplier_model.dart';
import '../../../shared/models/incoming_inventory_model.dart';
import '../../../core/providers/inspection_providers.dart';
import '../../../core/providers/inventory_providers.dart';
import '../../../core/providers/supplier_providers.dart';
import '../../../core/repositories/inspection_repository.dart';
import '../../auth/auth_provider.dart';
import 'web_camera_flash.dart';

class _SupplierOption {
  final String id;
  final String name;
  final String location;

  const _SupplierOption({
    required this.id,
    required this.name,
    this.location = '',
  });
}

/// Simulated camera screen — ready to swap in real camera plugin later.
class CameraScreen extends ConsumerStatefulWidget {
  const CameraScreen({super.key});

  @override
  ConsumerState<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends ConsumerState<CameraScreen> with TickerProviderStateMixin {
  late final AnimationController _scanAnim;
  bool _showResult = false;
  bool _isAnalysing = false;
  bool _isSaving = false;
  FruitClassification? _result;
  String? _capturedImagePath;
  _SupplierOption? _selectedSupplier;
  final _picker = ImagePicker();
  bool _isCameraLoading = true;

  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  int _selectedCameraIndex = 0;
  double _minZoom = 1.0;
  double _maxZoom = 1.0;
  double _currentZoom = 1.0;
  double _baseZoom = 1.0;
  FlashMode _flashMode = FlashMode.off;
  bool _hardwareFlashSupported = true;
  bool _isScreenFlashActive = false;

  @override
  void initState() {
    super.initState();
    _scanAnim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isNotEmpty) {
        final backCameraIdx = _cameras.indexWhere(
          (c) => c.lensDirection == CameraLensDirection.back,
        );
        if (backCameraIdx != -1) {
          _selectedCameraIndex = backCameraIdx;
        } else {
          _selectedCameraIndex = 0;
        }
        await _setupCameraController(_cameras[_selectedCameraIndex]);
      } else {
        setState(() => _isCameraLoading = false);
      }
    } catch (e) {
      debugPrint('[CameraScreen] Error listing cameras: $e');
      setState(() => _isCameraLoading = false);
    }
  }

  Future<void> _setupCameraController(CameraDescription cameraDescription) async {
    final controller = CameraController(
      cameraDescription,
      ResolutionPreset.max, // Set to highest possible sensor quality
      enableAudio: false,
    );
    _cameraController = controller;

    try {
      await controller.initialize();
      _flashMode = FlashMode.off;
      if (kIsWeb) {
        _hardwareFlashSupported = await WebCameraFlash.isSupported();
        await WebCameraFlash.setTorch(false);
        debugPrint(
          '[CameraScreen] Web torch supported: $_hardwareFlashSupported',
        );
      } else {
        try {
          await controller.setFlashMode(FlashMode.off);
          _hardwareFlashSupported = true;
        } catch (flashError) {
          _hardwareFlashSupported = false;
          debugPrint('[CameraScreen] Flash not supported by device: $flashError');
        }
      }
      double minZ = 1.0;
      double maxZ = 1.0;
      try {
        minZ = await controller.getMinZoomLevel();
        maxZ = await controller.getMaxZoomLevel();
      } catch (zoomError) {
        debugPrint('[CameraScreen] Zoom levels not supported by device: $zoomError');
      }

      if (mounted) {
        setState(() {
          _minZoom = minZ;
          _maxZoom = maxZ > 4.0 ? 4.0 : maxZ;
          _currentZoom = minZ;
        });
        if (minZ > 1.0 || maxZ > minZ) {
          try {
            await controller.setZoomLevel(minZ);
          } catch (zoomError) {
            debugPrint('[CameraScreen] Error setting initial zoom level: $zoomError');
          }
        }
      }
    } catch (e) {
      debugPrint('[CameraScreen] Error initializing camera controller: $e');
    }
    if (mounted) {
      setState(() => _isCameraLoading = false);
    }
  }

  Future<void> _setZoom(double zoom) async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;
    try {
      double target = zoom.clamp(_minZoom, _maxZoom);
      await _cameraController!.setZoomLevel(target);
      setState(() {
        _currentZoom = target;
      });
      debugPrint('[CameraScreen] Zoom set to $target');
    } catch (e) {
      debugPrint('[CameraScreen] Error setting zoom level: $e');
    }
  }

  Future<void> _toggleFlash() async {
    final t = ref.read(translationsProvider);
    final FlashMode nextMode;
    switch (_flashMode) {
      case FlashMode.off:
        nextMode = FlashMode.torch;
        break;
      case FlashMode.torch:
        nextMode = FlashMode.always;
        break;
      case FlashMode.always:
      default:
        nextMode = FlashMode.off;
        break;
    }

    if (kIsWeb) {
      switch (nextMode) {
        case FlashMode.torch:
          _hardwareFlashSupported = await WebCameraFlash.setTorch(true);
          break;
        case FlashMode.always:
          await WebCameraFlash.setTorch(false);
          _hardwareFlashSupported = await WebCameraFlash.isSupported();
          break;
        case FlashMode.off:
        default:
          await WebCameraFlash.setTorch(false);
          break;
      }
    } else if (_cameraController != null &&
        _cameraController!.value.isInitialized) {
      try {
        await _cameraController!.setFlashMode(nextMode);
        _hardwareFlashSupported = true;
      } catch (e) {
        _hardwareFlashSupported = false;
        debugPrint('[CameraScreen] Flash mode fallback to screen flash: $e');
      }
    }

    if (!mounted) return;
    setState(() => _flashMode = nextMode);

    final String label;
    switch (nextMode) {
      case FlashMode.torch:
        label = _hardwareFlashSupported
            ? t.pick('Flash: On (Torch)', 'Lampu Kilat: Hidup')
            : t.pick(
                'Screen Flash: On (hardware LED unsupported by this browser)',
                'Lampu Kilat Skrin: Hidup (LED perkakasan tidak disokong pelayar ini)',
              );
        break;
      case FlashMode.always:
        label = _hardwareFlashSupported
            ? t.pick('Flash: On Snap', 'Lampu Kilat: Semasa Tangkap')
            : t.pick(
                'Screen Flash: On Snap (hardware LED unsupported by this browser)',
                'Lampu Kilat Skrin: Semasa Tangkap (LED perkakasan tidak disokong pelayar ini)',
              );
        break;
      case FlashMode.off:
      default:
        label = t.pick('Flash: Off', 'Lampu Kilat: Tutup');
        break;
    }

    final messenger = ScaffoldMessenger.of(context);
    messenger.removeCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(label, style: const TextStyle(color: Colors.white)),
        backgroundColor: nextMode == FlashMode.off
            ? const Color(0xFF374151)
            : AppColors.forest,
        duration: const Duration(milliseconds: 1600),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  void dispose() {
    _scanAnim.dispose();
    final controller = _cameraController;
    if (kIsWeb) {
      WebCameraFlash.setTorch(false);
    } else if (controller != null &&
        _flashMode != FlashMode.off &&
        controller.value.isInitialized) {
      controller.setFlashMode(FlashMode.off).catchError((_) {});
    }
    controller?.dispose();
    super.dispose();
  }

  Future<void> _captureAndAnalyse({required ImageSource source}) async {
    if (_selectedSupplier == null) {
      final t = ref.read(translationsProvider);
      debugPrint('[CameraScreen] Blocked capture/upload: no supplier selected.');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t.pick(
              'Please select a supplier before capturing or uploading an image.',
              'Sila pilih pembekal terlebih dahulu sebelum menangkap atau memuat naik gambar.',
            ),
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: const Color(0xFFD97706),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
        ),
      );
      await _showSupplierPickerSheet();
      return;
    }

    setState(() => _isAnalysing = true);
    try {
      XFile? xFile;
      if (source == ImageSource.camera &&
          _cameraController != null &&
          _cameraController!.value.isInitialized) {
        if (kIsWeb && _flashMode == FlashMode.always && _hardwareFlashSupported) {
          await WebCameraFlash.setTorch(true);
          await Future.delayed(const Duration(milliseconds: 350));
          try {
            xFile = await _cameraController!.takePicture();
          } finally {
            await WebCameraFlash.setTorch(false);
          }
        } else if (kIsWeb &&
            _flashMode == FlashMode.torch &&
            _hardwareFlashSupported) {
          await WebCameraFlash.setTorch(true);
          xFile = await _cameraController!.takePicture();
        } else if (_flashMode != FlashMode.off && !_hardwareFlashSupported) {
          setState(() => _isScreenFlashActive = true);
          await Future.delayed(const Duration(milliseconds: 150));
          try {
            xFile = await _cameraController!.takePicture();
          } finally {
            if (mounted) {
              setState(() => _isScreenFlashActive = false);
            }
          }
        } else {
          xFile = await _cameraController!.takePicture();
        }
      } else {
        xFile = await _picker.pickImage(
          source: source,
          imageQuality: 85,
          maxWidth: 640,
          maxHeight: 640,
        );
      }

      if (xFile == null) {
        setState(() => _isAnalysing = false);
        return;
      }

      var bytes = await xFile.readAsBytes();

      if (source == ImageSource.camera && _currentZoom > 1.0) {
        try {
          final decoded = img.decodeImage(bytes);
          if (decoded != null) {
            final double z = _currentZoom;
            final int cropWidth = (decoded.width / z).round();
            final int cropHeight = (decoded.height / z).round();
            final int cropX = ((decoded.width - cropWidth) / 2).round();
            final int cropY = ((decoded.height - cropHeight) / 2).round();

            final cropped = img.copyCrop(
              decoded,
              x: cropX,
              y: cropY,
              width: cropWidth,
              height: cropHeight,
            );

            bytes = Uint8List.fromList(img.encodeJpg(cropped, quality: 85));
            debugPrint('[CameraScreen] Digital zoom crop applied for zoom: $_currentZoom');
          }
        } catch (cropError) {
          debugPrint('[CameraScreen] Error applying digital zoom crop: $cropError');
        }
      }

      if (kIsWeb) {
        bytes = await _resizeAndCompressImage(bytes);
      }

      final result = await AiService.classifyBytes(bytes);

      String path;
      if (kIsWeb) {
        path = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      } else {
        if (source == ImageSource.camera && _currentZoom > 1.0) {
          try {
            final file = File(xFile.path);
            await file.writeAsBytes(bytes);
            path = file.path;
            debugPrint('[CameraScreen] Saved cropped image file back to disk: $path');
          } catch (e) {
            debugPrint('[CameraScreen] Error writing cropped image to disk: $e');
            path = xFile.path;
          }
        } else {
          path = xFile.path;
        }
      }

      setState(() {
        _result = result;
        _capturedImagePath = path;
        _isAnalysing = false;
        _showResult = true;
      });
    } catch (e) {
      debugPrint('[CameraScreen] Error in capture/classification: $e');
      final mock = await AiService.classifyBytes(Uint8List(0));
      setState(() {
        _result = mock;
        _capturedImagePath = null;
        _isAnalysing = false;
        _showResult = true;
      });
    }
  }

  FruitGrade _mapGrade(String g) {
    switch (g) {
      case 'A': return FruitGrade.a;
      case 'B': return FruitGrade.b;
      case 'C': return FruitGrade.c;
      case 'D': return FruitGrade.defective;
      default: return FruitGrade.defective;
    }
  }

  InspectionStatus _deriveInspectionStatus(FruitClassification result) {
    switch (result.statusLabel) {
      case 'Elok':
        return InspectionStatus.good;
      case 'Matang':
        return InspectionStatus.ripe;
      case 'Belum Matang':
        return InspectionStatus.unripe;
      case 'Rosak':
        return InspectionStatus.rotten;
      default:
        return result.isGood ? InspectionStatus.good : InspectionStatus.rotten;
    }
  }

  Future<void> _saveResult() async {
    final t = ref.read(translationsProvider);
    if (_result == null || _isSaving) return;
    if (!_result!.isFruit) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t.pick(
              'This object was detected as an invalid fruit. Please scan an actual fruit (Pisang or Oren).',
              'Objek ini dikesan bukan buah yang sah. Sila imbas buah sebenar (Pisang atau Oren).',
            ),
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final user = ref.read(currentUserProvider);
    final staffId = user?.uid ?? 'mock_staff_uid';
    final staffName = user?.name ?? 'Mock Inspector';
    final inspectionId = 'insp_${DateTime.now().millisecondsSinceEpoch}';

    String finalImageUrl = _capturedImagePath ?? '';

    if (!kIsWeb && FirestoreService.isFirebaseAvailable && _capturedImagePath != null && _capturedImagePath!.isNotEmpty) {
      try {
        finalImageUrl = await StorageService.uploadInspectionImage(
          uid: staffId,
          inspectionId: inspectionId,
          imageFile: File(_capturedImagePath!),
        );
      } catch (e) {
        debugPrint('[CameraScreen] Error uploading captured image: $e');
      }
    }

    final inspection = InspectionModel(
      id: inspectionId,
      staffId: staffId,
      staffName: staffName,
      supplierId: _selectedSupplier?.id ?? '',
      supplierName: _selectedSupplier?.name ?? '',
      fruit: _result!.fruitType[0].toUpperCase() + _result!.fruitType.substring(1),
      grade: _mapGrade(_result!.grade),
      status: _deriveInspectionStatus(_result!),
      aiConfidence: _result!.confidence,
      timestamp: DateTime.now(),
      imageUrl: finalImageUrl,
    );

    try {
      await ref.read(inspectionRepoProvider).addInspection(inspection);
      // Automatically synchronize fruit detection to real-time inventory (auto-deduct Part 1 -> Part 2)
      String? deductedBatchId;
      try {
        deductedBatchId = await ref.read(inventoryRepoProvider).syncFromScanInspection(inspection);
      } catch (e) {
        debugPrint('[CameraScreen] Inventory sync failed (non-critical): $e');
      }
      ref.invalidate(todayCountsProvider);

      if (mounted) {
        final successMsg = deductedBatchId != null
            ? t.pick(
                'Inspection saved! (-1 PCS from $deductedBatchId)',
                'Pemeriksaan disimpan! (-1 PCS dari $deductedBatchId)',
              )
            : t.pick(
                'Inspection saved successfully!',
                'Pemeriksaan berjaya disimpan!',
              );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              successMsg,
              style: const TextStyle(color: Colors.white),
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
          ),
        );
        setState(() {
          _isSaving = false;
          _showResult = false;
          _result = null;
          _capturedImagePath = null;
        });
        context.go(AppRoutes.history);
      }
    } catch (e) {
      debugPrint('[CameraScreen] Error saving inspection: $e');
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${t.pick('Failed to save inspection', 'Gagal menyimpan pemeriksaan')}: ${e.toString()}',
              style: const TextStyle(color: Colors.white),
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }

  Future<Uint8List> _resizeAndCompressImage(Uint8List bytes) async {
    try {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return bytes;

      img.Image resized;
      if (decoded.width > decoded.height) {
        if (decoded.width > 640) {
          resized = img.copyResize(decoded, width: 640);
        } else {
          resized = decoded;
        }
      } else {
        if (decoded.height > 640) {
          resized = img.copyResize(decoded, height: 640);
        } else {
          resized = decoded;
        }
      }

      return Uint8List.fromList(img.encodeJpg(resized, quality: 75));
    } catch (e) {
      debugPrint('[CameraScreen] Error resizing image: $e');
      return bytes;
    }
  }



  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationsProvider);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── Simulated viewfinder ─────────────────────────────────────
          GestureDetector(
            onScaleStart: (details) {
              _baseZoom = _currentZoom;
            },
            onScaleUpdate: (details) {
              if (_cameraController == null || !_cameraController!.value.isInitialized) return;
              final double targetZoom = (_baseZoom * details.scale).clamp(_minZoom, _maxZoom);
              _setZoom(targetZoom);
            },
            child: Listener(
              onPointerSignal: (pointerSignal) {
                if (pointerSignal is PointerScrollEvent) {
                  final double scrollDelta = pointerSignal.scrollDelta.dy;
                  // scrollDelta is positive scrolling down (zoom out), negative scrolling up (zoom in)
                  final double zoomIncrement = -scrollDelta / 200.0;
                  final double targetZoom = (_currentZoom + zoomIncrement).clamp(_minZoom, _maxZoom);
                  _setZoom(targetZoom);
                }
              },
              child: _Viewfinder(controller: _cameraController, isLoading: _isCameraLoading),
            ),
          ),

          if (_isScreenFlashActive)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(color: Colors.white.withValues(alpha: 0.9)),
              ),
            ),

          // ── Top bar ──────────────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _glassButton(
                        icon: Icons.arrow_back_ios_new_rounded,
                        onTap: () => context.go(AppRoutes.staffHome),
                      ),
                      _pill(t.pick('AI Vision · Active', 'Visi AI · Aktif'), isActive: true),
                      _glassButton(
                        key: const ValueKey('camera_flash_button'),
                        icon: _flashMode == FlashMode.torch
                            ? Icons.flash_on_rounded
                            : (_flashMode == FlashMode.always
                                ? Icons.flash_auto_rounded
                                : Icons.flash_off_rounded),
                        isActive: _flashMode != FlashMode.off,
                        activeColor: _flashMode == FlashMode.torch
                            ? const Color(0xFFFBBF24)
                            : AppColors.mint,
                        onTap: _toggleFlash,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildSupplierPill(t),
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
                    builder: (_, _) => Positioned(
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

          // ── Zoom controls ────────────────────────────────────────────
          Positioned(
            bottom: 150,
            left: 40,
            right: 40,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _zoomQuickButton('1x', 1.0),
                    if (_maxZoom > 1.0) ...[
                      const SizedBox(width: 16),
                      _zoomQuickButton('2x', 2.0.clamp(_minZoom, _maxZoom)),
                      const SizedBox(width: 16),
                      _zoomQuickButton('4x', 4.0.clamp(_minZoom, _maxZoom)),
                    ],
                  ],
                ),
                if (_maxZoom > _minZoom) ...[
                  const SizedBox(height: 6),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: AppColors.mint,
                      inactiveTrackColor: Colors.white24,
                      thumbColor: Colors.white,
                      overlayColor: AppColors.mint.withValues(alpha: 0.2),
                      valueIndicatorColor: AppColors.forest,
                      valueIndicatorTextStyle: const TextStyle(color: Colors.white, fontSize: 10),
                    ),
                    child: SizedBox(
                      height: 24,
                      child: Slider(
                        value: _currentZoom,
                        min: _minZoom,
                        max: _maxZoom,
                        divisions: 10,
                        label: '${_currentZoom.toStringAsFixed(1)}x',
                        onChanged: (val) {
                          _setZoom(val);
                        },
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // ── Helper label ─────────────────────────────────────────────
          Positioned(
            bottom: 220,
            left: 0, right: 0,
            child: Center(
              child: _pill(t.pick('Tap 📷 to capture · or 🖼 to upload', 'Ketik 📷 untuk tangkap · atau 🖼 untuk muat naik')),
            ),
          ),

          // ── Capture & Gallery buttons ─────────────────────────────────
          Positioned(
            bottom: 80,
            left: 0, right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Gallery button
                _glassButton(
                  icon: Icons.photo_library_rounded,
                  onTap: () => _captureAndAnalyse(source: ImageSource.gallery),
                ),
                const SizedBox(width: 24),
                // Main Camera button
                _isAnalysing
                    ? const CircularProgressIndicator(color: AppColors.mint)
                    : GestureDetector(
                        onTap: () => _captureAndAnalyse(source: ImageSource.camera),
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
                const SizedBox(width: 24),
                // Invisible dummy button to balance the layout centered
                Opacity(
                  opacity: 0,
                  child: IgnorePointer(
                    child: _glassButton(
                      icon: Icons.photo_library_rounded,
                      onTap: () {},
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Result bottom sheet ───────────────────────────────────────
          if (_showResult && _result != null)
            _ResultSheet(
              result: _result!,
              imagePath: _capturedImagePath,
              supplierName: _selectedSupplier?.name,
              isSaving: _isSaving,
              onClose: () {
                if (!_isSaving) {
                  setState(() { _showResult = false; _result = null; });
                }
              },
              onSave: _saveResult,
            ),
        ],
      ),
    );
  }

  Widget _pill(String text, {bool isActive = false}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isActive) ...[
              Container(width: 6, height: 6, decoration: const BoxDecoration(color: Color(0xFF7DD3A1), shape: BoxShape.circle)),
              const SizedBox(width: 6),
            ],
            Text(text, style: AppTextStyles.bodySmall.copyWith(color: Colors.white)),
          ],
        ),
      );

  Widget _glassButton({
    Key? key,
    required IconData icon,
    required VoidCallback onTap,
    bool isActive = false,
    Color? activeColor,
  }) {
    final tint = activeColor ?? AppColors.mint;
    return GestureDetector(
      key: key,
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: isActive
              ? tint.withValues(alpha: 0.25)
              : Colors.black.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive
                ? tint.withValues(alpha: 0.85)
                : Colors.white.withValues(alpha: 0.15),
          ),
        ),
        child: Icon(icon, color: isActive ? tint : Colors.white, size: 18),
      ),
    );
  }

  Widget _zoomQuickButton(String label, double value) {
    final isSelected = (_currentZoom - value).abs() < 0.1;
    return GestureDetector(
      onTap: () => _setZoom(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.mint : Colors.black.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? Colors.white : Colors.white24,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppColors.forest : Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Map<String, int> _pendingFruitSummary(
    _SupplierOption option,
    List<IncomingInventoryModel> incoming,
  ) {
    final lowerName = option.name.trim().toLowerCase();
    final Map<String, int> counts = {};
    for (final item in incoming) {
      if (item.remainingQty <= 0) continue;
      final idMatch = option.id.isNotEmpty && item.supplierId == option.id;
      final nameMatch =
          lowerName.isNotEmpty && item.supplierName.trim().toLowerCase() == lowerName;
      if (!idMatch && !nameMatch) continue;
      final normalizedFruit = InspectionRepository.normalizeFruit(item.fruit);
      counts[normalizedFruit] = (counts[normalizedFruit] ?? 0) + item.remainingQty;
    }
    return counts;
  }

  List<_SupplierOption> _buildSupplierOptions(
    List<SupplierModel> suppliers,
    List<IncomingInventoryModel> incoming,
  ) {
    final Map<String, _SupplierOption> merged = {};

    for (final s in suppliers) {
      if (!s.isActive || s.name.trim().isEmpty) continue;
      final key = s.name.trim().toLowerCase();
      merged[key] = _SupplierOption(
        id: s.id,
        name: s.name.trim(),
        location: s.location.trim(),
      );
    }

    for (final inc in incoming) {
      if (inc.remainingQty <= 0 || inc.supplierName.trim().isEmpty) continue;
      final key = inc.supplierName.trim().toLowerCase();
      merged.putIfAbsent(
        key,
        () => _SupplierOption(
          id: inc.supplierId,
          name: inc.supplierName.trim(),
          location: inc.location.trim(),
        ),
      );
    }

    final list = merged.values.toList();
    list.sort((a, b) {
      final aHasStock = _pendingFruitSummary(a, incoming).isNotEmpty;
      final bHasStock = _pendingFruitSummary(b, incoming).isNotEmpty;
      if (aHasStock != bHasStock) return aHasStock ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return list;
  }

  Widget _buildSupplierPill(AppTranslations t) {
    final hasSelection = _selectedSupplier != null;
    final incomingList = ref.watch(incomingInventoryProvider).value ?? [];
    final pendingMap = hasSelection
        ? _pendingFruitSummary(_selectedSupplier!, incomingList)
        : const <String, int>{};
    final totalPending = pendingMap.values.fold<int>(0, (a, b) => a + b);

    return GestureDetector(
      key: const ValueKey('camera_supplier_selector'),
      onTap: _showSupplierPickerSheet,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        constraints: const BoxConstraints(maxWidth: 320),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: hasSelection
                ? AppColors.mint.withValues(alpha: 0.75)
                : const Color(0xFFF59E0B).withValues(alpha: 0.75),
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.local_shipping_outlined,
              size: 16,
              color: hasSelection ? AppColors.mint : const Color(0xFFFBBF24),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                hasSelection
                    ? (totalPending > 0
                        ? '${_selectedSupplier!.name} ($totalPending)'
                        : _selectedSupplier!.name)
                    : t.pick('Select Supplier', 'Pilih Pembekal'),
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: Colors.white70,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showSupplierPickerSheet() async {
    debugPrint('[CameraScreen] Action: Opening supplier picker sheet.');
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Consumer(
          builder: (ctx, sheetRef, _) {
            final t = sheetRef.watch(translationsProvider);
            final isDark = Theme.of(ctx).brightness == Brightness.dark;
            final suppliersAsync = sheetRef.watch(suppliersProvider);
            final incomingList =
                sheetRef.watch(incomingInventoryProvider).value ?? [];
            final suppliers = suppliersAsync.value ?? [];
            final options = _buildSupplierOptions(suppliers, incomingList);

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.72,
              ),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF14241B) : AppColors.beigeSurface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(top: 12, bottom: 14),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white24 : AppColors.beigeDark,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.forest.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.local_shipping_outlined,
                              color: isDark ? AppColors.mint : AppColors.forest,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t.pick('Select Supplier', 'Pilih Pembekal'),
                                  style: AppTextStyles.titleMedium.copyWith(
                                    color: isDark ? Colors.white : AppColors.forest,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  t.pick(
                                    'Stock will auto-deduct from this supplier after saving each inspection.',
                                    'Stok akan ditolak automatik daripada pembekal ini selepas setiap pemeriksaan disimpan.',
                                  ),
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: isDark
                                        ? Colors.white70
                                        : AppColors.slate.withValues(alpha: 0.65),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Divider(height: 1),
                    if (suppliersAsync.isLoading && options.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (options.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(28),
                        child: Center(
                          child: Text(
                            t.pick(
                              'No active suppliers found. Please ask admin to add a supplier or incoming stock.',
                              'Tiada pembekal aktif dijumpai. Sila minta admin tambah pembekal atau stok masuk.',
                            ),
                            textAlign: TextAlign.center,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: isDark
                                  ? Colors.white70
                                  : AppColors.slate.withValues(alpha: 0.7),
                            ),
                          ),
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          itemCount: options.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, idx) {
                            final opt = options[idx];
                            final isSelected = _selectedSupplier != null &&
                                ((opt.id.isNotEmpty && _selectedSupplier!.id == opt.id) ||
                                    _selectedSupplier!.name.trim().toLowerCase() ==
                                        opt.name.trim().toLowerCase());
                            final pendingMap = _pendingFruitSummary(opt, incomingList);
                            final hasPending = pendingMap.isNotEmpty;
                            final pendingText = hasPending
                                ? pendingMap.entries
                                    .map((e) => '${e.key}: ${e.value}')
                                    .join(' · ')
                                : t.pick('No pending stock', 'Tiada stok tertunggak');

                            return Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () {
                                  setState(() => _selectedSupplier = opt);
                                  debugPrint(
                                    '[CameraScreen] Action: Selected supplier "${opt.name}" (${opt.id}).',
                                  );
                                  Navigator.of(ctx).pop();
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppColors.forest.withValues(alpha: isDark ? 0.35 : 0.08)
                                        : (isDark ? const Color(0xFF1A2E23) : Colors.white),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: isSelected
                                          ? (isDark ? AppColors.mint : AppColors.forest)
                                          : (isDark ? Colors.white12 : AppColors.beigeBorder),
                                      width: isSelected ? 1.5 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              opt.name,
                                              style: AppTextStyles.titleMedium.copyWith(
                                                fontSize: 15,
                                                color: isDark ? Colors.white : AppColors.slate,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            if (opt.location.isNotEmpty) ...[
                                              const SizedBox(height: 2),
                                              Text(
                                                opt.location,
                                                style: AppTextStyles.bodySmall.copyWith(
                                                  color: isDark
                                                      ? Colors.white60
                                                      : AppColors.slate.withValues(alpha: 0.6),
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                            const SizedBox(height: 6),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: hasPending
                                                    ? const Color(0xFF10B981)
                                                        .withValues(alpha: isDark ? 0.22 : 0.12)
                                                    : (isDark
                                                        ? Colors.white10
                                                        : AppColors.beigeDark.withValues(alpha: 0.5)),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                hasPending
                                                    ? '${t.pick('Pending', 'Tertunggak')}: $pendingText'
                                                    : pendingText,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: hasPending
                                                      ? (isDark
                                                          ? const Color(0xFF6EE7B7)
                                                          : const Color(0xFF047857))
                                                      : (isDark
                                                          ? Colors.white54
                                                          : AppColors.slate.withValues(alpha: 0.55)),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Icon(
                                        isSelected
                                            ? Icons.check_circle_rounded
                                            : Icons.radio_button_unchecked_rounded,
                                        color: isSelected
                                            ? (isDark ? AppColors.mint : AppColors.forest)
                                            : (isDark ? Colors.white30 : AppColors.beigeDark),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _Viewfinder extends StatelessWidget {
  final CameraController? controller;
  final bool isLoading;
  const _Viewfinder({this.controller, required this.isLoading});

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.mint),
          ),
        ),
      );
    }
    if (controller != null && controller!.value.isInitialized) {
      if (kIsWeb) {
        return SizedBox.expand(
          child: ClipRect(
            child: controller!.buildPreview(),
          ),
        );
      }

      return ClipRect(
        child: SizedBox(
          width: double.infinity,
          height: double.infinity,
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: controller!.value.previewSize!.height,
              height: controller!.value.previewSize!.width,
              child: CameraPreview(controller!),
            ),
          ),
        ),
      );
    }

    return Container(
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
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.03)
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

class _ResultSheet extends ConsumerWidget {
  final FruitClassification result;
  final String? imagePath;
  final String? supplierName;
  final bool isSaving;
  final VoidCallback onClose;
  final VoidCallback onSave;

  const _ResultSheet({
    required this.result,
    this.imagePath,
    this.supplierName,
    required this.isSaving,
    required this.onClose,
    required this.onSave,
  });

  String _translateScanStatus(String status, AppTranslations t) {
    switch (status) {
      case 'Elok':
        return t.good;
      case 'Matang':
        return t.ripe;
      case 'Belum Matang':
        return t.unripe;
      case 'Rosak':
        return t.rotten;
      case 'Objek Bukan Buah':
        return t.pick('Invalid Object', 'Objek Bukan Buah');
      default:
        return status;
    }
  }

  static Color _statusBgColor(String status) {
    switch (status) {
      case 'Elok':
        return const Color(0xFFE8F5E9);
      case 'Matang':
        return const Color(0xFFE0F2FE);
      case 'Belum Matang':
        return const Color(0xFFFEF3C7);
      case 'Rosak':
      case 'Objek Bukan Buah':
        return const Color(0xFFFEE2E2);
      default:
        return const Color(0xFFF1F5F9);
    }
  }

  static Color _statusFgColor(String status) {
    switch (status) {
      case 'Elok':
        return const Color(0xFF1B8755);
      case 'Matang':
        return const Color(0xFF0284C7);
      case 'Belum Matang':
        return const Color(0xFFD97706);
      case 'Rosak':
      case 'Objek Bukan Buah':
        return const Color(0xFFDC2626);
      default:
        return AppColors.slate;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth > 600;
    final t = ref.watch(translationsProvider);

    return Positioned(
      bottom: isWide ? 24 : 0,
      left: isWide ? (screenWidth - 480) / 2 : 0,
      right: isWide ? (screenWidth - 480) / 2 : 0,
      child: Container(
        padding: EdgeInsets.fromLTRB(24, 20, 24, isWide ? 24 : 40),
        decoration: BoxDecoration(
          color: AppColors.beigeSurface,
          borderRadius: isWide
              ? BorderRadius.circular(24)
              : const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: isWide
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  )
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isWide) ...[
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.beigeDark,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
            ],

              if (imagePath != null && imagePath!.isNotEmpty) ...[
                Center(
                  child: GestureDetector(
                    onTap: () => _showImagePreview(context, imagePath!),
                    child: Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: _buildResultImage(imagePath!),
                            ),
                            Positioned(
                              right: 6,
                              bottom: 6,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.5),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.fullscreen_rounded,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],

              Row(
                children: [
                  Container(
                    width: 52, height: 52,
                    decoration: BoxDecoration(
                      color: !result.isFruit
                          ? const Color(0xFFFEE2E2)
                          : _statusBgColor(result.statusLabel),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      !result.isFruit
                          ? Icons.block_rounded
                          : (result.statusLabel == 'Rosak'
                              ? Icons.warning_amber_rounded
                              : (result.statusLabel == 'Belum Matang'
                                  ? Icons.hourglass_top_rounded
                                  : Icons.check_circle_outline_rounded)),
                      color: !result.isFruit
                          ? const Color(0xFFDC2626)
                          : _statusFgColor(result.statusLabel),
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            !result.isFruit
                                ? t.pick('Not a Fruit', 'Bukan Buah')
                                : result.fruitType[0].toUpperCase() + result.fruitType.substring(1),
                            style: AppTextStyles.titleLarge.copyWith(
                              color: !result.isFruit
                                  ? const Color(0xFFDC2626)
                                  : AppColors.slate,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Text(
                            '${(result.confidence * 100).toStringAsFixed(1)}% ${t.pick('confidence', 'keyakinan')}',
                            style: AppTextStyles.bodySmall.copyWith(color: AppColors.slate.withValues(alpha: 0.55)),
                          ),
                        ],
                      ),
                      if (supplierName != null && supplierName!.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Icon(
                              Icons.local_shipping_outlined,
                              size: 13,
                              color: AppColors.forest.withValues(alpha: 0.8),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              supplierName!,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.forest,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: _ResultStat(
                    t.status,
                    _translateScanStatus(result.statusLabel, t),
                    _statusBgColor(result.statusLabel),
                    _statusFgColor(result.statusLabel),
                  )),
                  const SizedBox(width: 12),
                  Expanded(child: _ResultStat(
                    t.pick('Confidence', 'Keyakinan'),
                    '${(result.confidence * 100).toStringAsFixed(0)}%',
                    AppColors.surface,
                    AppColors.slate,
                  )),
                ],
              ),
              const SizedBox(height: 16),
              if (!result.isFruit) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFCA5A5)),
                  ),
                  child: Text(
                    t.pick(
                      'No banana or orange detected. Please scan a real banana or orange.',
                      'Tiada pisang atau oren dikesan. Sila imbas buah pisang atau oren sebenar.',
                    ),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: const Color(0xFF991B1B),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: isSaving ? null : onClose,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(
                      t.pick('Retake', 'Ambil Semula'),
                      style: AppTextStyles.titleMedium.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ] else
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: isSaving ? null : onClose,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.beigeBorder),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(t.pick('Retake', 'Ambil Semula'), style: const TextStyle(color: AppColors.slate)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: isSaving ? null : onSave,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.forest,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                            : Text(t.save, style: AppTextStyles.titleMedium.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      );
  }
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
            Text(label, style: AppTextStyles.bodySmall.copyWith(color: fg.withValues(alpha: 0.65))),
            const SizedBox(height: 4),
            Text(value, style: AppTextStyles.titleMedium.copyWith(color: fg)),
          ],
        ),
      );
}

Widget _buildResultImage(String path) {
  if (path.startsWith('data:image')) {
    try {
      final base64Str = path.split(',').last;
      final bytes = base64Decode(base64Str);
      return Image.memory(bytes, fit: BoxFit.cover);
    } catch (e) {
      return Container(color: const Color(0xFFF3F4F6), child: const Icon(Icons.broken_image_rounded, color: Colors.grey));
    }
  }
  if (path.startsWith('http') || path.startsWith('blob:')) {
    return Image.network(path, fit: BoxFit.cover);
  }
  if (kIsWeb) {
    return Container(color: const Color(0xFFF3F4F6), child: const Icon(Icons.image_rounded, color: Colors.grey));
  }
  return Image.file(File(path), fit: BoxFit.cover);
}

void _showImagePreview(BuildContext context, String imageUrl) {
  showDialog(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.9),
    builder: (context) => Stack(
      children: [
        Positioned.fill(
          child: Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: _buildResultImage(imageUrl),
            ),
          ),
        ),
        Positioned(
          top: 40,
          right: 20,
          child: Material(
            color: Colors.transparent,
            child: IconButton(
              icon: const Icon(Icons.close_rounded, color: Colors.white, size: 30),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
      ],
    ),
  );
}
