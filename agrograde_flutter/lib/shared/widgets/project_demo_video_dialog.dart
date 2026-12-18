import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import '../../core/localization/translations.dart';
import '../../core/services/file_saver/file_saver.dart';
import '../../core/theme/app_theme.dart';

const String projectDemoVideoAssetPath = 'assets/videos/project_demo_en.mp4';
const String projectDemoVideoFileName = 'AgroGrade_Project_Demo_DI240084.mp4';

class _DemoChapter {
  final int index;
  final String title;
  final Duration startAt;

  const _DemoChapter({
    required this.index,
    required this.title,
    required this.startAt,
  });
}

Future<bool> downloadProjectDemoVideo(
  BuildContext context,
  AppTranslations t,
) async {
  try {
    final byteData = await rootBundle.load(projectDemoVideoAssetPath);
    final bytes = byteData.buffer.asUint8List();
    final saved = await FileSaver.saveBytes(
      bytes,
      projectDemoVideoFileName,
      'video/mp4',
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved
                ? t.pick(
                    'Demo video "$projectDemoVideoFileName" downloaded.',
                    'Video demonstrasi "$projectDemoVideoFileName" berjaya dimuat turun.',
                  )
                : t.pick(
                    'Failed to download project demonstration video.',
                    'Gagal memuat turun video demonstrasi projek.',
                  ),
          ),
          backgroundColor: saved ? AppColors.forest : AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    return saved;
  } catch (e) {
    debugPrint('[ProjectDemoVideo] Download error: $e');
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t.pick(
              'Unable to download video right now. Please try again.',
              'Tidak dapat memuat turun video buat masa ini. Sila cuba lagi.',
            ),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    return false;
  }
}

Future<void> showProjectDemoVideoDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => const _ProjectDemoVideoDialog(),
  );
}

class _ProjectDemoVideoDialog extends ConsumerStatefulWidget {
  const _ProjectDemoVideoDialog();

  @override
  ConsumerState<_ProjectDemoVideoDialog> createState() =>
      _ProjectDemoVideoDialogState();
}

class _ProjectDemoVideoDialogState
    extends ConsumerState<_ProjectDemoVideoDialog> {
  static const List<_DemoChapter> _chapters = [
    _DemoChapter(index: 0, title: 'Intro · Nur Ainina binti Mat Diyan (DI240084)', startAt: Duration.zero),
    _DemoChapter(index: 1, title: '1. Project Overview & AI Model', startAt: Duration(milliseconds: 16750)),
    _DemoChapter(index: 2, title: '2. Sign In, Role Access & Support', startAt: Duration(milliseconds: 43500)),
    _DemoChapter(index: 3, title: '3. Staff Demo: Home & AI Camera', startAt: Duration(milliseconds: 67417)),
    _DemoChapter(index: 4, title: '4. Staff Demo: History, Reports & Profile', startAt: Duration(milliseconds: 93250)),
    _DemoChapter(index: 5, title: '5. Admin Demo: Executive Overview', startAt: Duration(milliseconds: 116167)),
    _DemoChapter(index: 6, title: '6. Admin Demo: Inventory & Suppliers', startAt: Duration(milliseconds: 140667)),
    _DemoChapter(index: 7, title: '7. Admin Demo: Quotations & Settings', startAt: Duration(milliseconds: 166833)),
    _DemoChapter(index: 8, title: 'Closing · Thank You', startAt: Duration(milliseconds: 196083)),
  ];

  static const List<double> _speedOptions = [1.0, 1.25, 1.5];

  VideoPlayerController? _controller;
  bool _isInitializing = true;
  bool _hasError = false;
  bool _isMuted = false;
  bool _isDownloading = false;
  int _speedIndex = 0;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _initController();
  }

  Future<void> _initController() async {
    try {
      final ctrl = VideoPlayerController.asset(projectDemoVideoAssetPath);
      await ctrl.initialize();
      if (!mounted || _disposed) {
        await ctrl.dispose();
        return;
      }
      await ctrl.setVolume(_isMuted ? 0.0 : 1.0);
      await ctrl.setPlaybackSpeed(_speedOptions[_speedIndex]);
      if (!mounted || _disposed) {
        await ctrl.dispose();
        return;
      }
      ctrl.addListener(_onPlayerUpdate);
      setState(() {
        _controller = ctrl;
        _isInitializing = false;
        _hasError = false;
      });
    } catch (e) {
      debugPrint(
        '[ProjectDemoVideoDialog] Failed to initialize video ($projectDemoVideoAssetPath): $e',
      );
      if (!mounted || _disposed) return;
      setState(() {
        _controller = null;
        _isInitializing = false;
        _hasError = true;
      });
    }
  }

  void _onPlayerUpdate() {
    if (mounted && !_disposed) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _disposed = true;
    final ctrl = _controller;
    if (ctrl != null) {
      ctrl.removeListener(_onPlayerUpdate);
      ctrl.dispose();
    }
    super.dispose();
  }

  Future<void> _togglePlayPause() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    if (ctrl.value.isPlaying) {
      await ctrl.pause();
    } else {
      if (ctrl.value.position >= ctrl.value.duration &&
          ctrl.value.duration > Duration.zero) {
        await ctrl.seekTo(Duration.zero);
      }
      await ctrl.play();
    }
  }

  Future<void> _replay() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    await ctrl.seekTo(Duration.zero);
    await ctrl.play();
  }

  Future<void> _toggleMute() async {
    _isMuted = !_isMuted;
    final ctrl = _controller;
    if (ctrl != null && ctrl.value.isInitialized) {
      await ctrl.setVolume(_isMuted ? 0.0 : 1.0);
    }
    if (mounted) setState(() {});
  }

  Future<void> _cycleSpeed() async {
    _speedIndex = (_speedIndex + 1) % _speedOptions.length;
    final speed = _speedOptions[_speedIndex];
    final ctrl = _controller;
    if (ctrl != null && ctrl.value.isInitialized) {
      await ctrl.setPlaybackSpeed(speed);
    }
    if (mounted) setState(() {});
  }

  Future<void> _jumpToChapter(_DemoChapter chapter) async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    final maxDur = ctrl.value.duration;
    final target = chapter.startAt > maxDur ? Duration.zero : chapter.startAt;
    await ctrl.seekTo(target);
    if (!ctrl.value.isPlaying) {
      await ctrl.play();
    }
  }

  Future<void> _handleDownload(AppTranslations t) async {
    if (_isDownloading) return;
    setState(() => _isDownloading = true);
    await downloadProjectDemoVideo(context, t);
    if (mounted) setState(() => _isDownloading = false);
  }

  int _activeChapterIndex(Duration position) {
    int active = 0;
    for (final ch in _chapters) {
      if (position + const Duration(milliseconds: 250) >= ch.startAt) {
        active = ch.index;
      }
    }
    return active;
  }

  String _formatDuration(Duration d) {
    final totalSeconds = d.inSeconds;
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenSize = MediaQuery.of(context).size;

    final bgColor = isDark ? const Color(0xFF14241B) : AppColors.beigeSurface;
    final cardBg = isDark ? const Color(0xFF1A2E23) : Colors.white;
    final borderColor = isDark ? Colors.white12 : AppColors.beigeBorder;
    final headingColor = isDark ? Colors.white : AppColors.forest;
    final mutedColor =
        isDark ? Colors.white70 : AppColors.slate.withValues(alpha: 0.7);
    final accentColor = isDark ? AppColors.mint : AppColors.forest;

    final ctrl = _controller;
    final isReady = ctrl != null && ctrl.value.isInitialized;
    final isPlaying = isReady && ctrl.value.isPlaying;
    final position = isReady ? ctrl.value.position : Duration.zero;
    final duration = isReady ? ctrl.value.duration : Duration.zero;
    final maxMs =
        duration.inMilliseconds > 0 ? duration.inMilliseconds.toDouble() : 1.0;
    final posMs = position.inMilliseconds.clamp(0, maxMs.toInt()).toDouble();
    final activeChapter = isReady ? _activeChapterIndex(position) : -1;

    return Dialog(
      backgroundColor: bgColor,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 780,
          maxHeight: screenSize.height * 0.90,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Header ───────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 12, 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.mint.withValues(alpha: 0.16)
                          : AppColors.mintLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.ondemand_video_rounded,
                      color: accentColor,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.pick(
                            'Project Demonstration Video',
                            'Video Demonstrasi Projek',
                          ),
                          style: AppTextStyles.titleMedium.copyWith(
                            color: headingColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 16.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'MobileNet-Based Fruit Quality Inspection and Inventory Analytics Application (AgroGrade) · Nur Ainina binti Mat Diyan (DI240084)',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: mutedColor,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: t.pick('Close', 'Tutup'),
                    icon: Icon(Icons.close_rounded, color: mutedColor),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: borderColor),

            // ── Video Player + Controls + Chapters ───────────────────────────
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Container(
                          color: const Color(0xFF0F2A1E),
                          child: _buildVideoViewport(
                            isReady: isReady,
                            isPlaying: isPlaying,
                            ctrl: ctrl,
                            t: t,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // 2-row responsive playback bar
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Text(
                                _formatDuration(position),
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: headingColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Expanded(
                                child: SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    trackHeight: 4,
                                    thumbShape: const RoundSliderThumbShape(
                                      enabledThumbRadius: 7,
                                    ),
                                    overlayShape: const RoundSliderOverlayShape(
                                      overlayRadius: 14,
                                    ),
                                    activeTrackColor: accentColor,
                                    inactiveTrackColor: borderColor,
                                    thumbColor: accentColor,
                                  ),
                                  child: Slider(
                                    value: posMs,
                                    min: 0,
                                    max: maxMs,
                                    onChanged: isReady
                                        ? (v) => ctrl.seekTo(
                                              Duration(milliseconds: v.round()),
                                            )
                                        : null,
                                  ),
                                ),
                              ),
                              Text(
                                _formatDuration(duration),
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: mutedColor,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    key: const ValueKey('demo_play_pause_btn'),
                                    onPressed: isReady ? _togglePlayPause : null,
                                    constraints: const BoxConstraints(
                                      minWidth: 38,
                                      minHeight: 38,
                                    ),
                                    padding: EdgeInsets.zero,
                                    tooltip: isPlaying
                                        ? t.pick('Pause', 'Jeda')
                                        : t.pick('Play', 'Main'),
                                    icon: Icon(
                                      isPlaying
                                          ? Icons.pause_circle_filled_rounded
                                          : Icons.play_circle_fill_rounded,
                                      color: accentColor,
                                      size: 30,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    key: const ValueKey('demo_replay_btn'),
                                    onPressed: isReady ? _replay : null,
                                    constraints: const BoxConstraints(
                                      minWidth: 38,
                                      minHeight: 38,
                                    ),
                                    padding: EdgeInsets.zero,
                                    tooltip: t.pick('Replay', 'Ulang Semula'),
                                    icon: Icon(
                                      Icons.replay_rounded,
                                      color: mutedColor,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    key: const ValueKey('demo_mute_btn'),
                                    onPressed: isReady ? _toggleMute : null,
                                    constraints: const BoxConstraints(
                                      minWidth: 38,
                                      minHeight: 38,
                                    ),
                                    padding: EdgeInsets.zero,
                                    tooltip: _isMuted
                                        ? t.pick('Unmute', 'Bunyikan')
                                        : t.pick('Mute', 'Bisukan'),
                                    icon: Icon(
                                      _isMuted
                                          ? Icons.volume_off_rounded
                                          : Icons.volume_up_rounded,
                                      color: mutedColor,
                                      size: 20,
                                    ),
                                  ),
                                  TextButton(
                                    key: const ValueKey('demo_speed_btn'),
                                    onPressed: isReady ? _cycleSpeed : null,
                                    style: TextButton.styleFrom(
                                      foregroundColor: accentColor,
                                      minimumSize: const Size(44, 34),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                    ),
                                    child: Text(
                                      '${_speedOptions[_speedIndex]}x',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Chapters Header
                    Row(
                      children: [
                        Icon(
                          Icons.format_list_numbered_rounded,
                          size: 17,
                          color: accentColor,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            t.pick(
                              'Demo Chapters (Tap to Jump)',
                              'Bab Demonstrasi (Ketik untuk Lompat)',
                            ),
                            style: AppTextStyles.titleMedium.copyWith(
                              color: headingColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Chapters List
                    ..._chapters.map((chapter) {
                      final isActive = chapter.index == activeChapter;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: isActive
                              ? (isDark
                                  ? AppColors.mint.withValues(alpha: 0.16)
                                  : AppColors.mintLight)
                              : cardBg,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap:
                                isReady ? () => _jumpToChapter(chapter) : null,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isActive ? accentColor : borderColor,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isActive
                                        ? Icons.graphic_eq_rounded
                                        : Icons.play_arrow_rounded,
                                    color: accentColor,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      chapter.title,
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: headingColor,
                                        fontWeight: isActive
                                            ? FontWeight.bold
                                            : FontWeight.w600,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? Colors.white10
                                          : AppColors.forest
                                              .withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      _formatDuration(chapter.startAt),
                                      style: AppTextStyles.labelSmall.copyWith(
                                        color: accentColor,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),

            // ── Footer ───────────────────────────────────────────────────────
            Divider(height: 1, color: borderColor),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 10,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    key: const ValueKey('demo_dialog_download_button'),
                    onPressed:
                        _isDownloading ? null : () => _handleDownload(t),
                    icon: _isDownloading
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: accentColor,
                            ),
                          )
                        : const Icon(Icons.download_rounded, size: 18),
                    label: Text(
                      t.pick('Download MP4', 'Muat Turun MP4'),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: accentColor,
                      side: BorderSide(
                        color: accentColor.withValues(alpha: 0.45),
                      ),
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          isDark ? AppColors.mint : AppColors.forest,
                      foregroundColor:
                          isDark ? AppColors.forestDark : Colors.white,
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      t.pick('Close', 'Tutup'),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoViewport({
    required bool isReady,
    required bool isPlaying,
    required VideoPlayerController? ctrl,
    required AppTranslations t,
  }) {
    if (_isInitializing) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppColors.mint),
            const SizedBox(height: 10),
            Text(
              t.pick(
                'Loading project demonstration video...',
                'Memuatkan video demonstrasi projek...',
              ),
              style: AppTextStyles.bodySmall.copyWith(color: Colors.white70),
            ),
          ],
        ),
      );
    }

    if (_hasError || ctrl == null || !isReady) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.ondemand_video_rounded,
                color: AppColors.mint,
                size: 32,
              ),
              const SizedBox(height: 6),
              Text(
                t.pick(
                  'Video preview unavailable in this environment',
                  'Pratonton video tidak tersedia dalam persekitaran ini',
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.titleMedium.copyWith(
                  color: Colors.white,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                projectDemoVideoAssetPath,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(
                  color: Colors.white60,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: _togglePlayPause,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width:
                    ctrl.value.size.width > 0 ? ctrl.value.size.width : 1280,
                height:
                    ctrl.value.size.height > 0 ? ctrl.value.size.height : 720,
                child: VideoPlayer(ctrl),
              ),
            ),
          ),
          if (!isPlaying)
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.forest.withValues(alpha: 0.85),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.mint, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: const Icon(
                Icons.play_arrow_rounded,
                color: AppColors.mint,
                size: 38,
              ),
            ),
        ],
      ),
    );
  }
}

