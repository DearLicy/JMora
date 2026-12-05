import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/jm_theme.dart';
import '../services/jm_web_relay.dart';
import '../utils/jm_format.dart';
import '../widgets/jm_browser_image.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_video_controller.dart';
import '../widgets/jm_widgets.dart';

class JmVideoPlayerPage extends StatefulWidget {
  const JmVideoPlayerPage({
    super.key,
    required this.url,
    required this.title,
    this.poster = '',
    this.fullUrl = '',
  });

  final String url;
  final String title;
  final String poster;
  final String fullUrl;

  @override
  State<JmVideoPlayerPage> createState() => _JmVideoPlayerPageState();
}

class _JmVideoPlayerPageState extends State<JmVideoPlayerPage> {
  static final _playerTheme = buildJmTheme(Brightness.dark);

  JmVideoController? _controller;
  Timer? _hideTimer;
  bool _loading = true;
  String? _error;
  bool _controlsVisible = true;
  bool _seeking = false;
  double _seekValue = 0;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _controller = _createController();
    unawaited(_initialize());
  }

  JmVideoController _createController() {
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
    if (recreate) {
      _dropController();
      _controller = _createController();
    }
    final controller = _controller;
    if (controller == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await controller.initialize();
      if (!mounted) return;
      setState(() => _loading = false);
      controller.addListener(_onVideoChanged);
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

  void _onVideoChanged() {
    if (!mounted) return;
    if (_controller?.hasError == true && _error == null) {
      setState(() => _error = _controller?.errorDescription ?? '视频加载失败');
    } else {
      setState(() {});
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
    await _controller?.toggle();
    _scheduleHide();
    if (mounted) setState(() {});
  }

  Future<void> _openFull() async {
    if (widget.fullUrl.isEmpty) return;
    final uri = Uri.tryParse(widget.fullUrl);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _showSpeedPicker() async {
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
    if (selected != null && mounted) {
      await _controller?.setPlaybackSpeed(selected);
      setState(() => _speed = selected);
    }
  }

  double _speed = 1;

  @override
  void dispose() {
    _hideTimer?.cancel();
    _dropController();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final progress = _seeking
        ? _seekValue
        : (controller?.progress ?? 0).clamp(0.0, 1.0);
    final duration = controller?.duration ?? Duration.zero;
    final position = _seeking
        ? Duration(milliseconds: (duration.inMilliseconds * progress).round())
        : controller?.position ?? Duration.zero;
    final ready = !_loading && _error == null && controller?.isReady == true;
    final readyController = ready ? controller : null;
    return Theme(
      data: _playerTheme,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggleControls,
          child: Stack(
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
              if (_loading ||
                  (!ready && _error == null && controller?.isReady != true))
                const Center(
                  child: CircularProgressIndicator(color: JmColors.accent),
                ),
              if (_error != null)
                JmEmptyState(
                  icon: Icons.video_file_outlined,
                  title: '视频暂时无法播放',
                  message: _error!,
                  action: OutlinedButton.icon(
                    onPressed: () => _initialize(recreate: true),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('重新加载'),
                  ),
                ),
              if (readyController != null)
                Center(
                  child: IgnorePointer(
                    ignoring: _controlsVisible,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 180),
                      opacity: _controlsVisible ? 0 : 1,
                      child: _BigPlayButton(
                        playing: readyController.isPlaying,
                        onTap: _togglePlay,
                      ),
                    ),
                  ),
                ),
              if (readyController != null)
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: _controlsVisible ? 1 : 0,
                  child: IgnorePointer(
                    ignoring: !_controlsVisible,
                    child: SafeArea(
                      child: Column(
                        children: [
                          _TopBar(
                            title: widget.title,
                            onBack: () => Navigator.maybePop(context),
                            onMore: _showSpeedPicker,
                          ),
                          const Spacer(),
                          _BottomControls(
                            progress: progress,
                            position: position,
                            duration: duration,
                            playing: readyController.isPlaying,
                            speed: _speed,
                            onPlay: _togglePlay,
                            onSpeed: _showSpeedPicker,
                            onChanged: (value) {
                              setState(() {
                                _seeking = true;
                                _seekValue = value;
                              });
                            },
                            onChangeEnd: (value) async {
                              await readyController.seekTo(
                                Duration(
                                  milliseconds:
                                      (duration.inMilliseconds * value).round(),
                                ),
                              );
                              if (mounted) setState(() => _seeking = false);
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
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.onBack,
    required this.onMore,
  });

  final String title;
  final VoidCallback onBack;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black54, Colors.transparent],
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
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
              ),
            ),
          ),
          IconButton(
            onPressed: onMore,
            icon: const Icon(Icons.more_horiz_rounded, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _BottomControls extends StatelessWidget {
  const _BottomControls({
    required this.progress,
    required this.position,
    required this.duration,
    required this.playing,
    required this.speed,
    required this.onPlay,
    required this.onSpeed,
    required this.onChanged,
    required this.onChangeEnd,
    required this.onOpenFull,
  });

  final double progress;
  final Duration position;
  final Duration duration;
  final bool playing;
  final double speed;
  final VoidCallback onPlay;
  final VoidCallback onSpeed;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;
  final VoidCallback? onOpenFull;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 26, 18, 12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Colors.black87, Colors.transparent],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              activeTrackColor: JmColors.accent,
              inactiveTrackColor: Colors.white24,
              thumbColor: Colors.white,
              overlayColor: JmColors.accent.withValues(alpha: 0.18),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            ),
            child: Slider(
              value: progress,
              onChangeStart: (_) {},
              onChanged: onChanged,
              onChangeEnd: onChangeEnd,
            ),
          ),
          Row(
            children: [
              IconButton(
                onPressed: onPlay,
                icon: Icon(
                  playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: Colors.white,
                ),
              ),
              Text(
                '${_time(position)}  /  ${_time(duration)}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: onSpeed,
                child: Text(
                  '${speed}x',
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ),
              if (onOpenFull != null)
                IconButton(
                  onPressed: onOpenFull,
                  icon: const Icon(
                    Icons.open_in_new_rounded,
                    color: Colors.white70,
                    size: 19,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BigPlayButton extends StatelessWidget {
  const _BigPlayButton({required this.playing, required this.onTap});

  final bool playing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.38),
      shape: const CircleBorder(),
      child: JmPressable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        semanticLabel: playing ? '暂停' : '播放',
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Icon(
            playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
            color: Colors.white,
            size: 30,
          ),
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
