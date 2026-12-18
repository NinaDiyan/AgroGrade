import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import '../../core/localization/language_provider.dart';
import '../../core/localization/translations.dart';
import '../../core/theme/app_theme.dart';
import 'user_manual_dialog.dart';

class _VideoChapter {
  final int index;
  final String title;
  final Duration startAt;

  const _VideoChapter({
    required this.index,
    required this.title,
    required this.startAt,
  });
}

Future<void> showVideoManualDialog(
  BuildContext context, {
  required UserManualRole role,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _VideoManualDialog(role: role),
  );
}

class _VideoManualDialog extends ConsumerStatefulWidget {
  final UserManualRole role;

  const _VideoManualDialog({required this.role});

  @override
  ConsumerState<_VideoManualDialog> createState() => _VideoManualDialogState();
}

class _VideoManualDialogState extends ConsumerState<_VideoManualDialog> {
  static const List<_VideoChapter> _staffChaptersMs = [
    _VideoChapter(index: 1, title: '1. Log Masuk & Tukar Bahasa', startAt: Duration(milliseconds: 12417)),
    _VideoChapter(index: 2, title: '2. Papan Pemuka Utama', startAt: Duration(milliseconds: 32000)),
    _VideoChapter(index: 3, title: '3. Imbasan & Pemeriksaan Buah', startAt: Duration(milliseconds: 50917)),
    _VideoChapter(index: 4, title: '4. Sejarah Pemeriksaan', startAt: Duration(milliseconds: 74750)),
    _VideoChapter(index: 5, title: '5. Analitik & Laporan', startAt: Duration(milliseconds: 92583)),
    _VideoChapter(index: 6, title: '6. Profil, Bahasa & Tema', startAt: Duration(milliseconds: 105333)),
  ];

  static const List<_VideoChapter> _staffChaptersEn = [
    _VideoChapter(index: 1, title: '1. Sign In & Language', startAt: Duration(milliseconds: 13250)),
    _VideoChapter(index: 2, title: '2. Home Dashboard', startAt: Duration(milliseconds: 28583)),
    _VideoChapter(index: 3, title: '3. Scanning & Inspecting Fruit', startAt: Duration(milliseconds: 41667)),
    _VideoChapter(index: 4, title: '4. Inspection History', startAt: Duration(milliseconds: 58583)),
    _VideoChapter(index: 5, title: '5. Analytics & Reports', startAt: Duration(milliseconds: 72250)),
    _VideoChapter(index: 6, title: '6. Profile, Language & Theme', startAt: Duration(milliseconds: 81583)),
  ];

  static const List<_VideoChapter> _adminChaptersMs = [
    _VideoChapter(index: 1, title: '1. Log Masuk & Akses Admin', startAt: Duration(milliseconds: 14750)),
    _VideoChapter(index: 2, title: '2. Paparan Eksekutif & Eksport', startAt: Duration(milliseconds: 28583)),
    _VideoChapter(index: 3, title: '3. Pengurusan Inventori Real-Time', startAt: Duration(milliseconds: 48000)),
    _VideoChapter(index: 4, title: '4. Pengurusan Pembekal', startAt: Duration(milliseconds: 67500)),
    _VideoChapter(index: 5, title: '5. Penjana Sebut Harga', startAt: Duration(milliseconds: 80333)),
    _VideoChapter(index: 6, title: '6. Kebenaran Pengguna', startAt: Duration(milliseconds: 100667)),
    _VideoChapter(index: 7, title: '7. Tetapan Sistem & Diagnostik', startAt: Duration(milliseconds: 112917)),
  ];

  static const List<_VideoChapter> _adminChaptersEn = [
    _VideoChapter(index: 1, title: '1. Sign In & Admin Access', startAt: Duration(milliseconds: 12750)),
    _VideoChapter(index: 2, title: '2. Executive Overview & Exports', startAt: Duration(milliseconds: 25000)),
    _VideoChapter(index: 3, title: '3. Real-Time Inventory Management', startAt: Duration(milliseconds: 40583)),
    _VideoChapter(index: 4, title: '4. Supplier Management', startAt: Duration(milliseconds: 55500)),
    _VideoChapter(index: 5, title: '5. Quotation Generator', startAt: Duration(milliseconds: 66500)),
    _VideoChapter(index: 6, title: '6. User Permissions', startAt: Duration(milliseconds: 80667)),
    _VideoChapter(index: 7, title: '7. System Settings & Diagnostics', startAt: Duration(milliseconds: 91250)),
  ];

  static const List<double> _speedOptions = [1.0, 1.25, 1.5];

  late bool _isMalay;
  VideoPlayerController? _controller;
  bool _isInitializing = true;
  bool _hasError = false;
  bool _isMuted = false;
  int _speedIndex = 0;
  bool _disposed = false;
  int _initGeneration = 0;

  @override
  void initState() {
    super.initState();
    _isMalay = ref.read(languageProvider) == AppLanguage.malay;
    _initController();
  }

  String get _assetPath {
    final rolePrefix = widget.role == UserManualRole.staff ? 'staff' : 'admin';
    final langSuffix = _isMalay ? 'ms' : 'en';
    return 'assets/videos/${rolePrefix}_manual_$langSuffix.mp4';
  }

  List<_VideoChapter> get _chapters {
    if (widget.role == UserManualRole.staff) {
      return _isMalay ? _staffChaptersMs : _staffChaptersEn;
    }
    return _isMalay ? _adminChaptersMs : _adminChaptersEn;
  }

  Future<void> _initController() async {
    final gen = ++_initGeneration;
    final oldController = _controller;
    if (oldController != null) {
      oldController.removeListener(_onPlayerUpdate);
      await oldController.dispose();
    }

    if (!mounted || _disposed || gen != _initGeneration) return;
    setState(() {
      _controller = null;
      _isInitializing = true;
      _hasError = false;
    });

    try {
      final ctrl = VideoPlayerController.asset(_assetPath);
      await ctrl.initialize();
      if (!mounted || _disposed || gen != _initGeneration) {
        await ctrl.dispose();
        return;
      }
      await ctrl.setVolume(_isMuted ? 0.0 : 1.0);
      await ctrl.setPlaybackSpeed(_speedOptions[_speedIndex]);
      if (!mounted || _disposed || gen != _initGeneration) {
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
      debugPrint('[VideoManualDialog] Failed to initialize video ($_assetPath): $e');
      if (!mounted || _disposed || gen != _initGeneration) return;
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
      if (ctrl.value.position >= ctrl.value.duration && ctrl.value.duration > Duration.zero) {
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

  Future<void> _jumpToChapter(_VideoChapter chapter) async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    final maxDur = ctrl.value.duration;
    final target = chapter.startAt > maxDur ? Duration.zero : chapter.startAt;
    await ctrl.seekTo(target);
    if (!ctrl.value.isPlaying) {
      await ctrl.play();
    }
  }

  void _switchVideoLanguage(bool malay) {
    if (_isMalay == malay) return;
    setState(() {
      _isMalay = malay;
    });
    _initController();
  }

  int _activeChapterIndex(Duration position) {
    final chapters = _chapters;
    int active = -1;
    for (final ch in chapters) {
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

    final title = widget.role == UserManualRole.staff
        ? t.pick('Staff Video User Manual', 'Video Manual Pengguna Staf')
        : t.pick('Admin Video User Manual', 'Video Manual Pengguna Admin');
    final subtitle = widget.role == UserManualRole.staff
        ? t.pick(
            'Narrated video tutorial for field quality inspectors',
            'Tutorial video bernarasi untuk pemeriksa kualiti lapangan',
          )
        : t.pick(
            'Narrated video walkthrough for admin controls & operations',
            'Tutorial video bernarasi untuk kawalan & operasi admin',
          );

    final bgColor = isDark ? const Color(0xFF14241B) : AppColors.beigeSurface;
    final cardBg = isDark ? const Color(0xFF1A2E23) : Colors.white;
    final borderColor = isDark ? Colors.white12 : AppColors.beigeBorder;
    final headingColor = isDark ? Colors.white : AppColors.forest;
    final mutedColor = isDark ? Colors.white70 : AppColors.slate.withValues(alpha: 0.7);
    final accentColor = isDark ? AppColors.mint : AppColors.forest;

    final ctrl = _controller;
    final isReady = ctrl != null && ctrl.value.isInitialized;
    final isPlaying = isReady && ctrl.value.isPlaying;
    final position = isReady ? ctrl.value.position : Duration.zero;
    final duration = isReady ? ctrl.value.duration : Duration.zero;
    final maxMs = duration.inMilliseconds > 0 ? duration.inMilliseconds.toDouble() : 1.0;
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
                      Icons.play_circle_fill_rounded,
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
                          title,
                          style: AppTextStyles.titleMedium.copyWith(
                            color: headingColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 16.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: mutedColor,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Language toggle for the video narration track
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: borderColor),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _LangChip(
                          key: const ValueKey('video_lang_ms'),
                          label: 'BM',
                          selected: _isMalay,
                          isDark: isDark,
                          onTap: () => _switchVideoLanguage(true),
                        ),
                        _LangChip(
                          key: const ValueKey('video_lang_en'),
                          label: 'EN',
                          selected: !_isMalay,
                          isDark: isDark,
                          onTap: () => _switchVideoLanguage(false),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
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
                    // 16:9 Viewport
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

                    // Playback Controls Bar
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
                                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                                    activeTrackColor: accentColor,
                                    inactiveTrackColor: borderColor,
                                    thumbColor: accentColor,
                                  ),
                                  child: Slider(
                                    value: posMs,
                                    min: 0,
                                    max: maxMs,
                                    onChanged: isReady
                                        ? (v) => ctrl.seekTo(Duration(milliseconds: v.round()))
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
                                    key: const ValueKey('video_play_pause_btn'),
                                    onPressed: isReady ? _togglePlayPause : null,
                                    constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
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
                                    key: const ValueKey('video_replay_btn'),
                                    onPressed: isReady ? _replay : null,
                                    constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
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
                                    key: const ValueKey('video_mute_btn'),
                                    onPressed: isReady ? _toggleMute : null,
                                    constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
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
                                    key: const ValueKey('video_speed_btn'),
                                    onPressed: isReady ? _cycleSpeed : null,
                                    style: TextButton.styleFrom(
                                      foregroundColor: accentColor,
                                      minimumSize: const Size(44, 34),
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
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
                        Icon(Icons.format_list_numbered_rounded, size: 17, color: accentColor),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            t.pick('Video Chapters (Tap to Jump)', 'Bab Video (Ketik untuk Lompat)'),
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
                            onTap: isReady ? () => _jumpToChapter(chapter) : null,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                                        fontWeight: isActive ? FontWeight.bold : FontWeight.w600,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? Colors.white10
                                          : AppColors.forest.withValues(alpha: 0.08),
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
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? AppColors.mint : AppColors.forest,
                      foregroundColor: isDark ? AppColors.forestDark : Colors.white,
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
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
              t.pick('Loading video tutorial...', 'Memuatkan video tutorial...'),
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
              const Icon(Icons.ondemand_video_rounded, color: AppColors.mint, size: 32),
              const SizedBox(height: 6),
              Text(
                t.pick(
                  'Video preview unavailable in this environment',
                  'Pratonton video tidak tersedia dalam persekitaran ini',
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.titleMedium.copyWith(color: Colors.white, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                _assetPath,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(color: Colors.white60, fontSize: 10.5),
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
                width: ctrl.value.size.width > 0 ? ctrl.value.size.width : 1280,
                height: ctrl.value.size.height > 0 ? ctrl.value.size.height : 720,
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

class _LangChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _LangChip({
    super.key,
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? (isDark ? AppColors.mint : AppColors.forest)
        : Colors.transparent;
    final fg = selected
        ? (isDark ? AppColors.forestDark : Colors.white)
        : (isDark ? Colors.white70 : AppColors.slate);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: fg,
            fontWeight: FontWeight.bold,
            fontSize: 11.5,
          ),
        ),
      ),
    );
  }
}
