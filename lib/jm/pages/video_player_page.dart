import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/jm_theme.dart';
import '../services/jm_video_preferences_store.dart';
import '../services/jm_video_history_store.dart';
import '../services/jm_video_progress_store.dart';
import '../services/jm_web_relay.dart';
import '../utils/jm_format.dart';
import '../widgets/jm_browser_image.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_video_controller.dart';
import '../widgets/jm_widgets.dart';

enum JmVideoPlayerDecision { nextEpisode }

class JmVideoPlayerPage extends StatefulWidget {
  const JmVideoPlayerPage({
    super.key,
    required this.url,
    required this.title,
    this.poster = '',
    this.fullUrl = '',
    this.contentId = '',
    this.videoType = 'movie',
    this.nextEpisodeTitle = '',
    this.controllerFactory,
    this.progressStore = const JmVideoProgressStore(),
    this.preferencesStore = const JmVideoPreferencesStore(),
    this.historyStore = const JmVideoHistoryStore(),
  });

  final String url;
  final String title;
  final String poster;
  final String fullUrl;
  final String contentId;
  final String videoType;
  final String nextEpisodeTitle;
  final JmVideoController Function()? controllerFactory;
  final JmVideoProgressStore progressStore;
  final JmVideoPreferencesStore preferencesStore;
  final JmVideoHistoryStore historyStore;

  @override
  State<JmVideoPlayerPage> createState() => _JmVideoPlayerPageState();
}

class _JmVideoPlayerPageState extends State<JmVideoPlayerPage>
    with WidgetsBindingObserver {
  static final _playerTheme = buildJmTheme(Brightness.dark);

  JmVideoController? _controller;
  Timer? _hideTimer;
  Timer? _seekFeedbackTimer;
  Timer? _progressSaveTimer;
  Timer? _resumeFeedbackTimer;
  bool _loading = true;
  String? _error;
  bool _controlsVisible = true;
  bool _seeking = false;
  double _seekValue = 0;
  Offset? _doubleTapPosition;
  String? _seekFeedback;
  bool _seekFeedbackForward = true;
  String? _resumeFeedback;
  double _speed = 1;

  bool get _showOrientationControl =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _controller = _createController();
    unawaited(_initialize());
  }

  JmVideoController _createController() {
    final factory = widget.controllerFactory;
    if (factory != null) return factory();
    return JmVideoController(
      url: jmRelayUrl(jmSecureMediaUrl(widget.url)),
      headers: const {},
    );
  }

  void _dropController() {
    final controller = _controller;
    controller?.removeListener(_onVideoChanged);
    controller?.dispose();
    _controller = null;
  }

  Future<void> _initialize({bool recreate = false}) async {
    _progressSaveTimer?.cancel();
    _resumeFeedbackTimer?.cancel();
    if (recreate) {
      _dropController();
      _controller = _createController();
    }
    final controller = _controller;
    if (controller == null) return;
    setState(() {
      _loading = true;
      _error = null;
      _controlsVisible = true;
      _seekFeedback = null;
      _resumeFeedback = null;
    });
    try {
      await controller.initialize();
      if (!mounted) return;
      setState(() => _loading = false);
      controller.addListener(_onVideoChanged);
      await _restorePlaybackPreferences(controller);
      await _restoreProgress(controller);
      _progressSaveTimer = Timer.periodic(
        const Duration(seconds: 5),
        (_) => _saveProgress(),
      );
      _scheduleHide();
      await controller.play(userInitiated: false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _restorePlaybackPreferences(JmVideoController controller) async {
    final preferences = await widget.preferencesStore.read();
    _speed = preferences.speed;
    try {
      await controller.setPlaybackSpeed(preferences.speed);
    } catch (_) {}
    try {
      await controller.setVolume(preferences.muted ? 0 : 1);
    } catch (_) {}
    if (mounted) setState(() {});
  }

  void _onVideoChanged() {
    if (!mounted) return;
    if (_controller?.hasError == true && _error == null) {
      setState(() => _error = _controller?.errorDescription ?? '视频加载失败');
    } else {
      setState(() {});
    }
  }

  Future<void> _restoreProgress(JmVideoController controller) async {
    final contentId = widget.contentId.trim();
    if (contentId.isEmpty) return;
    Duration? saved;
    try {
      saved = await widget.progressStore.read(contentId);
    } catch (_) {
      return;
    }
    if (!mounted || saved == null) return;
    final total = controller.duration;
    final resumable =
        saved >= const Duration(seconds: 5) &&
        (total <= Duration.zero || saved <= total - const Duration(seconds: 8));
    if (!resumable) {
      unawaited(widget.progressStore.clear(contentId));
      return;
    }
    await controller.seekTo(saved);
    if (!mounted) return;
    _resumeFeedbackTimer?.cancel();
    setState(() => _resumeFeedback = '已从 ${_time(saved!)} 继续播放');
    _resumeFeedbackTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _resumeFeedback = null);
    });
  }

  void _saveProgress() {
    final contentId = widget.contentId.trim();
    final controller = _controller;
    if (contentId.isEmpty ||
        controller == null ||
        !controller.isReady ||
        controller.duration <= Duration.zero) {
      return;
    }
    unawaited(
      _persistProgress(contentId, controller.position, controller.duration),
    );
    unawaited(
      _persistHistory(contentId, controller.position, controller.duration),
    );
  }

  Future<void> _persistProgress(
    String contentId,
    Duration position,
    Duration duration,
  ) async {
    try {
      await widget.progressStore.save(contentId, position, duration);
    } catch (_) {
      // 播放进度保存失败不打断视频。
    }
  }

  Future<void> _persistHistory(
    String contentId,
    Duration position,
    Duration duration,
  ) async {
    try {
      final entry = JmVideoHistoryEntry(
        contentId: contentId,
        title: widget.title.trim().isEmpty ? contentId : widget.title.trim(),
        poster: widget.poster,
        videoType: widget.videoType,
        position: position,
        duration: duration,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );
      if (!entry.resumable) {
        await widget.historyStore.remove(contentId);
      } else {
        await widget.historyStore.save(entry);
      }
    } catch (_) {
      // 最近观看写入失败不打断视频播放。
    }
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && _controller?.isPlaying == true && !_seeking) {
        setState(() => _controlsVisible = false);
      }
    });
  }

  void _toggleControls() {
    setState(() => _controlsVisible = !_controlsVisible);
    if (_controlsVisible) _scheduleHide();
  }

  Future<void> _togglePlay() async {
    final controller = _controller;
    if (controller == null) return;
    if (controller.isCompleted) {
      await controller.seekTo(Duration.zero);
    }
    await controller.toggle();
    _saveProgress();
    _scheduleHide();
    if (mounted) setState(() {});
  }

  void _openNextEpisode() {
    if (!mounted || widget.nextEpisodeTitle.isEmpty) return;
    _saveProgress();
    Navigator.pop(context, JmVideoPlayerDecision.nextEpisode);
  }

  Future<void> _toggleMute() async {
    final controller = _controller;
    if (controller == null) return;
    final muted = controller.volume > 0.001;
    await controller.setVolume(muted ? 0 : 1);
    unawaited(_persistMuted(muted));
    _scheduleHide();
    if (mounted) setState(() {});
  }

  Future<void> _persistMuted(bool muted) async {
    try {
      await widget.preferencesStore.setMuted(muted);
    } catch (_) {}
  }

  void _handleDoubleTap() {
    final controller = _controller;
    if (controller == null || !controller.isReady) return;
    final width = context.size?.width ?? MediaQuery.sizeOf(context).width;
    final forward = (_doubleTapPosition?.dx ?? width / 2) >= width / 2;
    final delta = Duration(seconds: forward ? 10 : -10);
    final target = controller.position + delta;
    unawaited(controller.seekTo(target).whenComplete(_saveProgress));
    _seekFeedbackTimer?.cancel();
    setState(() {
      _controlsVisible = true;
      _seekFeedback = forward ? '快进 10 秒' : '快退 10 秒';
      _seekFeedbackForward = forward;
    });
    _scheduleHide();
    _seekFeedbackTimer = Timer(const Duration(milliseconds: 750), () {
      if (mounted) setState(() => _seekFeedback = null);
    });
  }

  Future<void> _openFull() async {
    _saveProgress();
    if (widget.fullUrl.isEmpty) return;
    final uri = Uri.tryParse(widget.fullUrl);
    if (uri == null) {
      if (mounted) showJmMessage(context, '完整版地址无效', error: true);
      return;
    }
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        showJmMessage(context, '无法打开完整版，请稍后重试', error: true);
      }
    } catch (_) {
      if (mounted) showJmMessage(context, '无法打开完整版，请稍后重试', error: true);
    }
  }

  Future<void> _showSpeedPicker() async {
    _hideTimer?.cancel();
    final selected = await showModalBottomSheet<double>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Theme(
        data: _playerTheme,
        child: SafeArea(
          top: false,
          child: Container(
            decoration: BoxDecoration(
              color: _playerTheme.scaffoldBackgroundColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '播放速度',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                ...<double>[0.75, 1, 1.25, 1.5, 2].map(
                  (speed) => ListTile(
                    dense: true,
                    title: Text('${speed}x'),
                    trailing: speed == _speed
                        ? const Icon(
                            Icons.check_rounded,
                            color: JmColors.accent,
                          )
                        : null,
                    onTap: () => Navigator.pop(sheetContext, speed),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!mounted) return;
    _scheduleHide();
    if (selected != null && mounted) {
      await _controller?.setPlaybackSpeed(selected);
      setState(() => _speed = selected);
      unawaited(_persistSpeed(selected));
    }
  }

  Future<void> _persistSpeed(double speed) async {
    try {
      await widget.preferencesStore.setSpeed(speed);
    } catch (_) {}
  }

  Future<void> _toggleOrientation() async {
    if (!_showOrientationControl) return;
    _hideTimer?.cancel();
    final enterLandscape =
        MediaQuery.orientationOf(context) != Orientation.landscape;
    try {
      await SystemChrome.setPreferredOrientations(
        enterLandscape
            ? const [
                DeviceOrientation.landscapeLeft,
                DeviceOrientation.landscapeRight,
              ]
            : const [DeviceOrientation.portraitUp],
      );
    } catch (_) {}
    _scheduleHide();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _saveProgress();
    }
  }

  @override
  void dispose() {
    _saveProgress();
    _hideTimer?.cancel();
    _seekFeedbackTimer?.cancel();
    _progressSaveTimer?.cancel();
    _resumeFeedbackTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _dropController();
    if (_showOrientationControl) {
      unawaited(
        SystemChrome.setPreferredOrientations(const <DeviceOrientation>[]),
      );
    }
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final progress = (_seeking ? _seekValue : (controller?.progress ?? 0))
        .clamp(0.0, 1.0)
        .toDouble();
    final duration = controller?.duration ?? Duration.zero;
    final position = _seeking
        ? Duration(milliseconds: (duration.inMilliseconds * progress).round())
        : controller?.position ?? Duration.zero;
    final ready = !_loading && _error == null && controller?.isReady == true;
    final readyController = ready ? controller : null;
    final playing = readyController?.isPlaying ?? false;
    final completed = readyController?.isCompleted ?? false;
    final buffering = readyController?.isBuffering ?? false;
    final muted = (readyController?.volume ?? 1) <= 0.001;
    final showCenterAction = readyController != null && !playing;
    var bufferedProgress = 0.0;
    if (readyController != null && duration.inMilliseconds > 0) {
      bufferedProgress =
          (readyController.bufferedPosition.inMilliseconds /
                  duration.inMilliseconds)
              .clamp(progress, 1.0)
              .toDouble();
    }
    return Theme(
      data: _playerTheme,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (controller != null && controller.isReady)
              Center(child: controller.buildView())
            else if (widget.poster.isNotEmpty)
              JmBrowserImage(
                url: widget.poster,
                fit: BoxFit.contain,
                placeholder: const ColoredBox(color: Colors.black),
                errorPlaceholder: const ColoredBox(color: Colors.black),
              )
            else
              const ColoredBox(color: Colors.black),
            Positioned.fill(
              child: GestureDetector(
                key: const ValueKey('jm-video-surface'),
                behavior: HitTestBehavior.opaque,
                onTap: _toggleControls,
                onDoubleTapDown: (details) {
                  _doubleTapPosition = details.localPosition;
                },
                onDoubleTap: _handleDoubleTap,
                child: const SizedBox.expand(),
              ),
            ),
            if (_loading ||
                (!ready && _error == null && controller?.isReady != true))
              const Center(
                child: CircularProgressIndicator(color: JmColors.accent),
              ),
            if (_error != null)
              JmEmptyState(
                key: const ValueKey('jm-video-error'),
                icon: Icons.video_file_outlined,
                title: '视频暂时无法播放',
                message: _error!,
                action: OutlinedButton.icon(
                  key: const ValueKey('jm-video-retry'),
                  onPressed: () => _initialize(recreate: true),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('重新加载'),
                ),
              ),
            if (readyController != null)
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(
                      excluding: !showCenterAction,
                      child: IgnorePointer(
                        ignoring: !showCenterAction,
                        child: AnimatedOpacity(
                          key: const ValueKey('jm-video-center-opacity'),
                          duration: const Duration(milliseconds: 180),
                          opacity: showCenterAction ? 1 : 0,
                          child: _CenterActionButton(
                            completed: completed,
                            playing: playing,
                            onTap: _togglePlay,
                          ),
                        ),
                      ),
                    ),
                    if (completed && widget.nextEpisodeTitle.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: _NextEpisodeButton(
                          title: widget.nextEpisodeTitle,
                          onTap: _openNextEpisode,
                        ),
                      ),
                  ],
                ),
              ),
            if (readyController != null && buffering && playing)
              const Center(child: _BufferingBadge()),
            if (_seekFeedback != null)
              Align(
                alignment: Alignment.center,
                child: IgnorePointer(
                  child: Container(
                    key: const ValueKey('jm-video-seek-feedback'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.66),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _seekFeedbackForward
                              ? Icons.fast_forward_rounded
                              : Icons.fast_rewind_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _seekFeedback!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (_resumeFeedback != null)
              Positioned(
                top: 82,
                left: 20,
                right: 20,
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      key: const ValueKey('jm-video-resume-feedback'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.66),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.history_rounded,
                            color: Colors.white70,
                            size: 18,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            _resumeFeedback!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (readyController != null)
              AnimatedOpacity(
                key: const ValueKey('jm-video-controls-opacity'),
                duration: const Duration(milliseconds: 180),
                opacity: _controlsVisible ? 1 : 0,
                child: ExcludeSemantics(
                  excluding: !_controlsVisible,
                  child: IgnorePointer(
                    ignoring: !_controlsVisible,
                    child: SafeArea(
                      child: Column(
                        key: const ValueKey('jm-video-controls'),
                        children: [
                          _TopBar(
                            title: widget.title,
                            onBack: () => Navigator.maybePop(context),
                            onOrientation: _showOrientationControl
                                ? _toggleOrientation
                                : null,
                            onMore: _showSpeedPicker,
                          ),
                          const Spacer(),
                          _BottomControls(
                            progress: progress,
                            bufferedProgress: bufferedProgress,
                            position: position,
                            duration: duration,
                            playing: playing,
                            completed: completed,
                            speed: _speed,
                            muted: muted,
                            onPlay: _togglePlay,
                            onSpeed: _showSpeedPicker,
                            onMute: _toggleMute,
                            onChangeStart: (value) {
                              _hideTimer?.cancel();
                              setState(() {
                                _seeking = true;
                                _seekValue = value;
                              });
                            },
                            onChanged: (value) {
                              setState(() => _seekValue = value);
                            },
                            onChangeEnd: (value) async {
                              await readyController.seekTo(
                                Duration(
                                  milliseconds:
                                      (duration.inMilliseconds * value).round(),
                                ),
                              );
                              if (!mounted) return;
                              setState(() => _seeking = false);
                              _saveProgress();
                              _scheduleHide();
                            },
                            onOpenFull: widget.fullUrl.isEmpty
                                ? null
                                : _openFull,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.onBack,
    this.onOrientation,
    required this.onMore,
  });

  final String title;
  final VoidCallback onBack;
  final VoidCallback? onOrientation;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black87, Colors.black38, Colors.transparent],
          stops: [0, 0.72, 1],
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Row(
            children: [
              IconButton(
                key: const ValueKey('jm-video-back'),
                onPressed: onBack,
                tooltip: '返回',
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.white,
                  size: 19,
                ),
              ),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    shadows: [Shadow(color: Color(0x8A000000), blurRadius: 10)],
                  ),
                ),
              ),
              if (onOrientation != null)
                IconButton(
                  key: const ValueKey('jm-video-orientation'),
                  onPressed: onOrientation,
                  tooltip: '切换横竖屏',
                  icon: const Icon(
                    Icons.screen_rotation_rounded,
                    color: Colors.white,
                  ),
                ),
              IconButton(
                key: const ValueKey('jm-video-more'),
                onPressed: onMore,
                tooltip: '播放设置',
                icon: const Icon(Icons.more_horiz_rounded, color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomControls extends StatelessWidget {
  const _BottomControls({
    required this.progress,
    required this.bufferedProgress,
    required this.position,
    required this.duration,
    required this.playing,
    required this.completed,
    required this.speed,
    required this.muted,
    required this.onPlay,
    required this.onSpeed,
    required this.onMute,
    required this.onChangeStart,
    required this.onChanged,
    required this.onChangeEnd,
    required this.onOpenFull,
  });

  final double progress;
  final double bufferedProgress;
  final Duration position;
  final Duration duration;
  final bool playing;
  final bool completed;
  final double speed;
  final bool muted;
  final VoidCallback onPlay;
  final VoidCallback onSpeed;
  final VoidCallback onMute;
  final ValueChanged<double> onChangeStart;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;
  final VoidCallback? onOpenFull;

  @override
  Widget build(BuildContext context) {
    final enabled = duration > Duration.zero;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 22, 14, 8),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Colors.black, Colors.black45, Colors.transparent],
          stops: [0, 0.68, 1],
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  activeTrackColor: JmColors.accent,
                  inactiveTrackColor: Colors.white24,
                  disabledActiveTrackColor: JmColors.accent.withValues(
                    alpha: 0.42,
                  ),
                  disabledInactiveTrackColor: Colors.white12,
                  thumbColor: Colors.white,
                  disabledThumbColor: Colors.white38,
                  overlayColor: JmColors.accent.withValues(alpha: 0.16),
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 5.5,
                    disabledThumbRadius: 4.5,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 18,
                  ),
                ),
                child: Slider(
                  key: const ValueKey('jm-video-progress'),
                  value: progress,
                  secondaryTrackValue: enabled
                      ? bufferedProgress.clamp(progress, 1.0)
                      : null,
                  secondaryActiveColor: Colors.white38,
                  onChangeStart: enabled ? onChangeStart : null,
                  onChanged: enabled ? onChanged : null,
                  onChangeEnd: enabled ? onChangeEnd : null,
                  semanticFormatterCallback: (value) {
                    final target = Duration(
                      milliseconds: (duration.inMilliseconds * value).round(),
                    );
                    return '${_time(target)} / ${_time(duration)}';
                  },
                ),
              ),
              Row(
                children: [
                  _PlayerIconButton(
                    key: const ValueKey('jm-video-play'),
                    icon: completed
                        ? Icons.replay_rounded
                        : playing
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    label: completed
                        ? '重播'
                        : playing
                        ? '暂停'
                        : '播放',
                    onTap: onPlay,
                  ),
                  const SizedBox(width: 3),
                  Expanded(
                    child: Text(
                      '${_time(position)}  /  ${_time(duration)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  _PlayerTextButton(
                    key: const ValueKey('jm-video-speed'),
                    label: '${speed}x',
                    semanticLabel: '播放速度 ${speed}x',
                    onTap: onSpeed,
                  ),
                  _PlayerIconButton(
                    key: const ValueKey('jm-video-mute'),
                    icon: muted
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
                    label: muted ? '取消静音' : '静音',
                    onTap: onMute,
                  ),
                  if (onOpenFull != null)
                    _PlayerIconButton(
                      key: const ValueKey('jm-video-open-full'),
                      icon: Icons.open_in_new_rounded,
                      label: '打开完整版页面',
                      onTap: onOpenFull!,
                      iconSize: 19,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlayerIconButton extends StatelessWidget {
  const _PlayerIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconSize = 22,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return JmPressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      pressedOpacity: 0.58,
      semanticLabel: label,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Icon(icon, color: Colors.white, size: iconSize),
      ),
    );
  }
}

class _PlayerTextButton extends StatelessWidget {
  const _PlayerTextButton({
    super.key,
    required this.label,
    required this.semanticLabel,
    required this.onTap,
  });

  final String label;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return JmPressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      pressedOpacity: 0.58,
      semanticLabel: semanticLabel,
      child: SizedBox(
        width: 42,
        height: 44,
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _CenterActionButton extends StatelessWidget {
  const _CenterActionButton({
    required this.completed,
    required this.playing,
    required this.onTap,
  });

  final bool completed;
  final bool playing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = completed
        ? Icons.replay_rounded
        : playing
        ? Icons.pause_rounded
        : Icons.play_arrow_rounded;
    final label = completed
        ? '重播'
        : playing
        ? '暂停'
        : '播放';
    return Material(
      color: Colors.black.withValues(alpha: 0.42),
      shape: const CircleBorder(),
      child: JmPressable(
        key: const ValueKey('jm-video-center-action'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        pressedOpacity: 0.62,
        semanticLabel: label,
        child: SizedBox(
          width: 58,
          height: 58,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            child: Icon(
              icon,
              key: ValueKey(icon),
              color: Colors.white,
              size: 32,
            ),
          ),
        ),
      ),
    );
  }
}

class _NextEpisodeButton extends StatelessWidget {
  const _NextEpisodeButton({required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xE61A1A1E),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: JmPressable(
        key: const ValueKey('jm-video-next-episode'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        pressedOpacity: 0.62,
        semanticLabel: '下一集，$title',
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.skip_next_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '下一集',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.68),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BufferingBadge extends StatelessWidget {
  const _BufferingBadge();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        key: const ValueKey('jm-video-buffering'),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.58),
          borderRadius: BorderRadius.circular(999),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 17,
              height: 17,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            ),
            SizedBox(width: 9),
            Text(
              '缓冲中',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _time(Duration value) {
  final seconds = value.inSeconds;
  final hours = seconds ~/ 3600;
  final minutes = (seconds % 3600) ~/ 60;
  final secs = seconds % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  return hours > 0
      ? '${two(hours)}:${two(minutes)}:${two(secs)}'
      : '${two(minutes)}:${two(secs)}';
}
