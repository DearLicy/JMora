import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jmora/jm/pages/video_player_page.dart';
import 'package:jmora/jm/services/jm_video_history_store.dart';
import 'package:jmora/jm/services/jm_video_preferences_store.dart';
import 'package:jmora/jm/services/jm_video_progress_store.dart';
import 'package:jmora/jm/theme/jm_theme.dart';
import 'package:jmora/jm/widgets/jm_video_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    debugDefaultTargetPlatformOverride = null;
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('playing video keeps controls and center action in sync', (
    tester,
  ) async {
    final controller = _FakeVideoController()
      ..currentPosition = const Duration(seconds: 30)
      ..totalDuration = const Duration(seconds: 120)
      ..buffered = const Duration(seconds: 90);
    await _pumpPlayer(tester, controller);

    expect(controller.playCalls, 1);
    expect(controller.isPlaying, isTrue);
    final slider = tester.widget<Slider>(
      find.byKey(const ValueKey('jm-video-progress')),
    );
    expect(slider.value, closeTo(0.25, 0.001));
    expect(slider.secondaryTrackValue, closeTo(0.75, 0.001));
    expect(
      tester
          .widget<AnimatedOpacity>(
            find.byKey(const ValueKey('jm-video-center-opacity')),
          )
          .opacity,
      0,
    );
    expect(
      tester
          .widget<AnimatedOpacity>(
            find.byKey(const ValueKey('jm-video-controls-opacity')),
          )
          .opacity,
      1,
    );

    controller
      ..buffering = true
      ..emit();
    await tester.pump();
    expect(find.byKey(const ValueKey('jm-video-buffering')), findsOneWidget);

    controller
      ..buffering = false
      ..emit();
    await tester.pump(const Duration(seconds: 4));
    expect(
      tester
          .widget<AnimatedOpacity>(
            find.byKey(const ValueKey('jm-video-controls-opacity')),
          )
          .opacity,
      0,
    );
    expect(
      tester
          .widget<AnimatedOpacity>(
            find.byKey(const ValueKey('jm-video-center-opacity')),
          )
          .opacity,
      0,
      reason: '播放中隐藏控制层后不应在画面中央残留暂停按钮',
    );

    await tester.tapAt(const Offset(100, 240));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 220));
    expect(
      tester
          .widget<AnimatedOpacity>(
            find.byKey(const ValueKey('jm-video-controls-opacity')),
          )
          .opacity,
      1,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('paused and completed video expose replayable center action', (
    tester,
  ) async {
    final controller = _FakeVideoController()
      ..currentPosition = const Duration(seconds: 40)
      ..totalDuration = const Duration(seconds: 120);
    await _pumpPlayer(tester, controller);

    await tester.tap(find.byKey(const ValueKey('jm-video-play')));
    await tester.pump(const Duration(milliseconds: 220));
    expect(controller.isPlaying, isFalse);
    expect(
      tester
          .widget<AnimatedOpacity>(
            find.byKey(const ValueKey('jm-video-center-opacity')),
          )
          .opacity,
      1,
    );

    await tester.tap(find.byKey(const ValueKey('jm-video-center-action')));
    await tester.pump(const Duration(milliseconds: 220));
    expect(controller.isPlaying, isTrue);

    controller
      ..completed = true
      ..playing = false
      ..emit();
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.byIcon(Icons.replay_rounded), findsWidgets);
    final seekCount = controller.seekCalls.length;
    await tester.tap(find.byKey(const ValueKey('jm-video-center-action')));
    await tester.pump(const Duration(milliseconds: 220));
    expect(controller.seekCalls.length, seekCount + 1);
    expect(controller.seekCalls.last, Duration.zero);
    expect(controller.isPlaying, isTrue);
    expect(controller.isCompleted, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('double tap seeks ten seconds with native feedback', (
    tester,
  ) async {
    final controller = _FakeVideoController()
      ..currentPosition = const Duration(seconds: 30)
      ..totalDuration = const Duration(seconds: 120)
      ..buffered = const Duration(seconds: 90);
    await _pumpPlayer(tester, controller);

    const left = Offset(70, 300);
    await tester.tapAt(left);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(left);
    await tester.pump(const Duration(milliseconds: 120));
    expect(controller.position, const Duration(seconds: 20));
    expect(find.text('快退 10 秒'), findsOneWidget);
    expect(find.byIcon(Icons.fast_rewind_rounded), findsOneWidget);

    const right = Offset(320, 300);
    await tester.tapAt(right);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(right);
    await tester.pump(const Duration(milliseconds: 120));
    expect(controller.position, const Duration(seconds: 30));
    expect(find.text('快进 10 秒'), findsOneWidget);
    expect(find.byIcon(Icons.fast_forward_rounded), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 800));
    expect(find.byKey(const ValueKey('jm-video-seek-feedback')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mute state remains muted across pause and resume', (
    tester,
  ) async {
    final controller = _FakeVideoController();
    await _pumpPlayer(tester, controller);

    await tester.tap(find.byKey(const ValueKey('jm-video-mute')));
    await tester.pump(const Duration(milliseconds: 220));
    expect(controller.volume, 0);
    expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('jm-video-play')));
    await tester.pump(const Duration(milliseconds: 220));
    expect(controller.isPlaying, isFalse);
    await tester.tap(find.byKey(const ValueKey('jm-video-play')));
    await tester.pump(const Duration(milliseconds: 220));
    expect(controller.isPlaying, isTrue);
    expect(controller.volume, 0);
    expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('speed selection and timeline scrubbing update the controller', (
    tester,
  ) async {
    final controller = _FakeVideoController()
      ..currentPosition = const Duration(seconds: 30)
      ..totalDuration = const Duration(seconds: 120);
    await _pumpPlayer(tester, controller);

    await tester.tap(find.byKey(const ValueKey('jm-video-speed')));
    await tester.pumpAndSettle();
    expect(find.text('播放速度'), findsOneWidget);
    await tester.tap(find.text('1.5x'));
    await tester.pumpAndSettle();
    expect(controller.speedCalls.last, 1.5);
    expect(find.text('1.5x'), findsOneWidget);

    final sliderRect = tester.getRect(
      find.byKey(const ValueKey('jm-video-progress')),
    );
    await tester.tapAt(
      Offset(sliderRect.left + sliderRect.width * 0.6, sliderRect.center.dy),
    );
    await tester.pump(const Duration(milliseconds: 220));
    expect(controller.seekCalls, isNotEmpty);
    expect(controller.seekCalls.last.inSeconds, inInclusiveRange(60, 80));
    expect(tester.takeException(), isNull);
  });

  testWidgets('video controls fit compact phone, landscape and desktop', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final size in const [
      Size(320, 568),
      Size(844, 390),
      Size(1440, 900),
    ]) {
      final controller = _FakeVideoController()
        ..currentPosition = const Duration(minutes: 2, seconds: 5)
        ..totalDuration = const Duration(minutes: 35);
      await _pumpPlayer(
        tester,
        controller,
        size: size,
        fullUrl: 'https://example.com/full',
      );
      expect(tester.takeException(), isNull, reason: '$size');
      for (final key in const [
        'jm-video-play',
        'jm-video-speed',
        'jm-video-mute',
        'jm-video-open-full',
      ]) {
        expect(
          tester.getSize(find.byKey(ValueKey(key))).height,
          greaterThanOrEqualTo(44),
          reason: '$size $key',
        );
      }
    }
  });

  testWidgets('compact video controls survive enlarged accessibility text', (
    tester,
  ) async {
    final controller = _FakeVideoController()
      ..currentPosition = const Duration(minutes: 2)
      ..totalDuration = const Duration(minutes: 35);
    await _pumpPlayer(
      tester,
      controller,
      size: const Size(320, 568),
      textScale: 1.6,
    );
    expect(find.byKey(const ValueKey('jm-video-play')), findsOneWidget);
    expect(find.byKey(const ValueKey('jm-video-mute')), findsOneWidget);
    expect(find.byKey(const ValueKey('jm-video-speed')), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byKey(const ValueKey('jm-video-play'))).height,
      greaterThanOrEqualTo(44),
    );
  });

  testWidgets('video initialization failure can recreate the controller', (
    tester,
  ) async {
    final failed = _FakeVideoController(initializeError: '网络中断');
    final recovered = _FakeVideoController();
    var index = 0;
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildJmTheme(Brightness.dark),
        home: JmVideoPlayerPage(
          url: 'https://example.com/video.m3u8',
          title: '测试影片',
          controllerFactory: () => index++ == 0 ? failed : recovered,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('jm-video-error')), findsOneWidget);
    expect(find.textContaining('网络中断'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('jm-video-retry')));
    await tester.pumpAndSettle();
    expect(recovered.playCalls, 1);
    expect(find.byKey(const ValueKey('jm-video-error')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saved video progress resumes and shows native feedback', (
    tester,
  ) async {
    final controller = _FakeVideoController()
      ..currentPosition = Duration.zero
      ..totalDuration = const Duration(seconds: 120);
    final store = _FakeVideoProgressStore(
      restored: const Duration(seconds: 45),
    );
    await _pumpPlayer(
      tester,
      controller,
      contentId: 'video-1',
      progressStore: store,
    );

    expect(controller.seekCalls, contains(const Duration(seconds: 45)));
    expect(
      find.byKey(const ValueKey('jm-video-resume-feedback')),
      findsOneWidget,
    );
    expect(find.text('已从 00:45 继续播放'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 220));
    expect(
      find.byKey(const ValueKey('jm-video-resume-feedback')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('stored playback speed and mute apply before autoplay', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      JmVideoPreferencesStore.speedKey: 1.5,
      JmVideoPreferencesStore.mutedKey: true,
    });
    final controller = _FakeVideoController()
      ..currentPosition = const Duration(seconds: 30)
      ..totalDuration = const Duration(seconds: 120);
    await _pumpPlayer(tester, controller);

    expect(controller.speedCalls, contains(1.5));
    expect(controller.volume, 0);
    expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);
    expect(find.text('1.5x'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('speed and mute changes persist into the next player session', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final first = _FakeVideoController();
    await _pumpPlayer(tester, first);
    await tester.tap(find.byKey(const ValueKey('jm-video-speed')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1.5x'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jm-video-mute')));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getDouble(JmVideoPreferencesStore.speedKey), 1.5);
    expect(preferences.getBool(JmVideoPreferencesStore.mutedKey), isTrue);

    final second = _FakeVideoController();
    await _pumpPlayer(tester, second);
    expect(second.speedCalls, contains(1.5));
    expect(second.volume, 0);
    expect(find.text('1.5x'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile player exposes a native orientation control', (
    tester,
  ) async {
    try {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final controller = _FakeVideoController();
      await _pumpPlayer(tester, controller);

      if (kIsWeb) {
        expect(
          find.byKey(const ValueKey('jm-video-orientation')),
          findsNothing,
        );
        return;
      }

      expect(
        find.byKey(const ValueKey('jm-video-orientation')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('jm-video-orientation')));
      await tester.pump(const Duration(milliseconds: 220));
      expect(find.byKey(const ValueKey('jm-video-controls')), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets(
    'completed video offers the next episode and returns a decision',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final controller = _FakeVideoController();
      JmVideoPlayerDecision? decision;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildJmTheme(Brightness.dark),
          home: Builder(
            builder: (context) => Center(
              child: FilledButton(
                key: const ValueKey('open-video'),
                onPressed: () async {
                  decision = await Navigator.of(context)
                      .push<JmVideoPlayerDecision>(
                        MaterialPageRoute<JmVideoPlayerDecision>(
                          builder: (_) => JmVideoPlayerPage(
                            url: 'https://example.com/video.m3u8',
                            title: '当前影片',
                            nextEpisodeTitle: '续作 A',
                            controllerFactory: () => controller,
                          ),
                        ),
                      );
                },
                child: const Text('打开视频'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('open-video')));
      await tester.pumpAndSettle();

      controller
        ..completed = true
        ..playing = false
        ..emit();
      await tester.pump(const Duration(milliseconds: 220));
      expect(
        find.byKey(const ValueKey('jm-video-next-episode')),
        findsOneWidget,
      );
      expect(find.text('续作 A'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('jm-video-next-episode')));
      await tester.pumpAndSettle();
      expect(decision, JmVideoPlayerDecision.nextEpisode);
      expect(find.byKey(const ValueKey('open-video')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('video progress is saved on pause and near-end progress clears', (
    tester,
  ) async {
    final controller = _FakeVideoController()
      ..currentPosition = const Duration(seconds: 50)
      ..totalDuration = const Duration(seconds: 120);
    final store = _FakeVideoProgressStore();
    await _pumpPlayer(
      tester,
      controller,
      contentId: 'video-1',
      progressStore: store,
    );
    await tester.tap(find.byKey(const ValueKey('jm-video-play')));
    await tester.pump(const Duration(milliseconds: 220));
    expect(store.saves, isNotEmpty);
    expect(store.saves.last.contentId, 'video-1');
    expect(store.saves.last.position, const Duration(seconds: 50));

    final nearEnd = _FakeVideoController()
      ..currentPosition = const Duration(seconds: 115)
      ..totalDuration = const Duration(seconds: 120);
    final clearStore = _FakeVideoProgressStore(
      restored: const Duration(seconds: 115),
    );
    await _pumpPlayer(
      tester,
      nearEnd,
      contentId: 'video-2',
      progressStore: clearStore,
    );
    await tester.pumpAndSettle();
    expect(nearEnd.seekCalls, isEmpty);
    expect(clearStore.clears, contains('video-2'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('video playback writes a resumable recent-history entry', (
    tester,
  ) async {
    final controller = _FakeVideoController()
      ..currentPosition = const Duration(seconds: 50)
      ..totalDuration = const Duration(seconds: 120);
    await _pumpPlayer(
      tester,
      controller,
      contentId: 'video-history-1',
      videoType: 'cos',
    );
    await tester.tap(find.byKey(const ValueKey('jm-video-play')));
    await tester.pumpAndSettle();

    final history = await const JmVideoHistoryStore().readAll();
    expect(history, hasLength(1));
    expect(history.single.contentId, 'video-history-1');
    expect(history.single.title, '测试影片');
    expect(history.single.videoType, 'cos');
    expect(history.single.position, const Duration(seconds: 50));
    expect(history.single.progress, closeTo(50 / 120, 0.001));
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pumpPlayer(
  WidgetTester tester,
  _FakeVideoController controller, {
  Size size = const Size(390, 844),
  String fullUrl = '',
  double textScale = 1,
  String contentId = '',
  String videoType = 'movie',
  JmVideoProgressStore progressStore = const JmVideoProgressStore(),
}) async {
  await tester.binding.setSurfaceSize(size);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildJmTheme(Brightness.dark),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: JmVideoPlayerPage(
        key: ObjectKey(controller),
        url: 'https://example.com/video.m3u8',
        title: '测试影片',
        fullUrl: fullUrl,
        contentId: contentId,
        videoType: videoType,
        progressStore: progressStore,
        controllerFactory: () => controller,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 220));
}

class _FakeVideoController extends JmVideoController {
  _FakeVideoController({this.initializeError})
    : super(url: 'https://example.com/video.m3u8', headers: const {});

  final String? initializeError;
  bool playing = false;
  bool completed = false;
  bool buffering = false;
  bool ready = true;
  Duration currentPosition = const Duration(seconds: 30);
  Duration totalDuration = const Duration(minutes: 2);
  Duration buffered = const Duration(seconds: 90);
  double currentVolume = 1;
  int playCalls = 0;
  final List<Duration> seekCalls = [];
  final List<double> speedCalls = [];

  @override
  bool get isReady => ready;

  @override
  bool get isPlaying => playing;

  @override
  bool get isCompleted => completed;

  @override
  bool get isBuffering => buffering;

  @override
  bool get hasError => false;

  @override
  String? get errorDescription => null;

  @override
  Duration get position => currentPosition;

  @override
  Duration get duration => totalDuration;

  @override
  Duration get bufferedPosition => buffered;

  @override
  double get volume => currentVolume;

  @override
  double get progress {
    if (totalDuration.inMilliseconds <= 0) return 0;
    return (currentPosition.inMilliseconds / totalDuration.inMilliseconds)
        .clamp(0.0, 1.0);
  }

  @override
  double get aspectRatio => 16 / 9;

  @override
  Future<void> initialize() async {
    final message = initializeError;
    if (message != null) throw Exception(message);
  }

  @override
  Future<void> play({bool userInitiated = false}) async {
    playCalls++;
    playing = true;
    completed = false;
    emit();
  }

  @override
  Future<void> pause() async {
    playing = false;
    emit();
  }

  @override
  Future<void> toggle() async {
    if (playing) {
      await pause();
    } else {
      await play(userInitiated: true);
    }
  }

  @override
  Future<void> seekTo(Duration value) async {
    seekCalls.add(value);
    currentPosition = value < Duration.zero
        ? Duration.zero
        : value > totalDuration
        ? totalDuration
        : value;
    if (currentPosition < totalDuration) completed = false;
    emit();
  }

  @override
  Future<void> setVolume(double value) async {
    currentVolume = value.clamp(0, 1);
    emit();
  }

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    speedCalls.add(speed);
  }

  @override
  Widget buildView() {
    return const ColoredBox(
      key: ValueKey('jm-video-fake-view'),
      color: Colors.black,
    );
  }

  void emit() => notifyListeners();
}

class _FakeVideoProgressStore extends JmVideoProgressStore {
  _FakeVideoProgressStore({this.restored});

  final Duration? restored;
  final List<({String contentId, Duration position, Duration duration})> saves =
      [];
  final List<String> clears = [];

  @override
  Future<Duration?> read(String contentId) async => restored;

  @override
  Future<void> save(
    String contentId,
    Duration position,
    Duration duration,
  ) async {
    saves.add((contentId: contentId, position: position, duration: duration));
  }

  @override
  Future<void> clear(String contentId) async {
    clears.add(contentId);
  }
}
