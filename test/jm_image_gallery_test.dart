import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jmora/jm/pages/image_gallery_page.dart';
import 'package:jmora/jm/theme/jm_theme.dart';

void main() {
  testWidgets('gallery chrome auto-hides and restores without losing taps', (
    tester,
  ) async {
    await _pumpGallery(tester);

    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.byKey(const ValueKey('jm-gallery-back')), findsOneWidget);
    expect(find.byKey(const ValueKey('jm-gallery-fit')), findsOneWidget);
    expect(_opacity(tester, 'jm-gallery-controls-top'), 1);
    expect(_opacity(tester, 'jm-gallery-controls-bottom'), 1);

    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 220));
    expect(_opacity(tester, 'jm-gallery-controls-top'), 0);
    expect(_opacity(tester, 'jm-gallery-controls-bottom'), 0);

    await tester.tapAt(const Offset(195, 420));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 220));
    expect(_opacity(tester, 'jm-gallery-controls-top'), 1);
    expect(_opacity(tester, 'jm-gallery-controls-bottom'), 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('gallery swipes pages and resets the visible index', (
    tester,
  ) async {
    await _pumpGallery(tester, initialIndex: 1);
    expect(find.text('2 / 3'), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('jm-gallery-pages')),
      const Offset(-330, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('3 / 3'), findsOneWidget);
    expect(find.text('2.5x'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('gallery fit control changes the rendered image fit', (
    tester,
  ) async {
    await _pumpGallery(
      tester,
      imageBuilder: (context, url, fit) {
        return ColoredBox(
          key: ValueKey('fit-${fit.name}'),
          color: Colors.black,
        );
      },
    );

    expect(find.byKey(const ValueKey('fit-contain')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('jm-gallery-fit')));
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.byKey(const ValueKey('fit-cover')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('double tap zooms to native gallery scale and back', (
    tester,
  ) async {
    await _pumpGallery(tester);

    const point = Offset(195, 420);
    await tester.tapAt(point);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(point);
    await tester.pump(const Duration(milliseconds: 260));
    expect(find.byKey(const ValueKey('jm-gallery-zoom')), findsOneWidget);
    expect(find.text('2.5x'), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('jm-gallery-pages')),
      const Offset(-330, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
    expect(find.byKey(const ValueKey('jm-gallery-zoom')), findsNothing);
    await tester.drag(
      find.byKey(const ValueKey('jm-gallery-pages')),
      const Offset(330, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.byKey(const ValueKey('jm-gallery-zoom')), findsNothing);

    await tester.tapAt(point);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(point);
    await tester.pump(const Duration(milliseconds: 260));
    expect(find.text('2.5x'), findsOneWidget);
    await tester.tapAt(point);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(point);
    await tester.pump(const Duration(milliseconds: 260));
    expect(find.byKey(const ValueKey('jm-gallery-zoom')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop gallery exposes arrows and changes pages', (
    tester,
  ) async {
    await _pumpGallery(tester, size: const Size(1440, 900));

    expect(find.byKey(const ValueKey('jm-gallery-prev')), findsOneWidget);
    expect(find.byKey(const ValueKey('jm-gallery-next')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('jm-gallery-next')));
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('gallery back button pops through the controls layer', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildJmTheme(Brightness.dark),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                key: const ValueKey('open-gallery'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => JmImageGalleryPage(
                      images: const ['a', 'b'],
                      preloadImages: false,
                      imageBuilder: _testImage,
                    ),
                  ),
                ),
                child: const Text('打开图集'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('open-gallery')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jm-gallery-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('open-gallery')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty and enlarged-text galleries remain usable', (
    tester,
  ) async {
    await _pumpGallery(
      tester,
      size: const Size(320, 568),
      textScale: 1.6,
      images: const [],
    );
    expect(find.text('没有可浏览的图片'), findsOneWidget);
    expect(find.byKey(const ValueKey('jm-gallery-back')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _pumpGallery(tester, size: const Size(320, 568), textScale: 1.6);
    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.byKey(const ValueKey('jm-gallery-fit')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact gallery keeps 42dp controls at phone width', (
    tester,
  ) async {
    await _pumpGallery(tester, size: const Size(320, 568));
    for (final key in const ['jm-gallery-back', 'jm-gallery-fit']) {
      expect(
        tester.getSize(find.byKey(ValueKey(key))).height,
        greaterThanOrEqualTo(42),
      );
    }
    expect(tester.takeException(), isNull);
  });
}

double _opacity(WidgetTester tester, String key) {
  return tester.widget<AnimatedOpacity>(find.byKey(ValueKey(key))).opacity;
}

Widget _testImage(BuildContext context, String url, BoxFit fit) {
  return ColoredBox(key: ValueKey('gallery-image-$url'), color: Colors.black);
}

Future<void> _pumpGallery(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  int initialIndex = 0,
  double textScale = 1,
  List<String> images = const ['a', 'b', 'c'],
  JmGalleryImageBuilder? imageBuilder,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: buildJmTheme(Brightness.dark),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: JmImageGalleryPage(
        images: images,
        initialIndex: initialIndex,
        title: '沉浸式图集',
        preloadImages: false,
        imageBuilder: imageBuilder ?? _testImage,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 220));
}
