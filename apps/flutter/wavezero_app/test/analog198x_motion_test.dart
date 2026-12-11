import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wavezero_app/design/analog198x.dart';
import 'package:wavezero_app/app/theme/wavezero_theme.dart';
import 'package:wavezero_app/features/playback/consumer_player.dart';
import 'package:wavezero_app/features/playback/playback_modes.dart';
import 'package:wavezero_app/playback/playback_metrics.dart';

void main() {
  const config = WzThemeConfig(themePreset: WzThemePreset.analog198x);
  Widget host(Widget child, {bool reduced = false}) => MaterialApp(
        theme: config.toThemeData(),
        home: Scaffold(
            body: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Center(child: child),
        )),
      );

  double travel(WidgetTester tester) => tester
      .widget<AnimatedContainer>(find.byKey(const ValueKey('198x-key-face')))
      .transform!
      .storage[13];

  testWidgets(
      'mechanical key presses, releases and cancels without duplicate actions',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(host(Wz198xKey(
      icon: Icons.play_arrow_rounded,
      label: 'Play',
      onPressed: () => taps++,
    )));
    final gesture =
        await tester.startGesture(tester.getCenter(find.byTooltip('Play')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(travel(tester), 2.0);
    expect(taps, 0);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(travel(tester), 0.0);
    expect(taps, 1);
    final cancelled =
        await tester.startGesture(tester.getCenter(find.byTooltip('Play')));
    await tester.pump(const Duration(milliseconds: 100));
    await cancelled.cancel();
    await tester.pumpAndSettle();
    expect(travel(tester), 0.0);
    expect(taps, 1);
  });

  testWidgets('disabled and reduced-motion keys remain truthful',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(host(
        Wz198xKey(
            icon: Icons.play_arrow_rounded,
            label: 'Play',
            onPressed: () => taps++),
        reduced: true));
    final gesture =
        await tester.startGesture(tester.getCenter(find.byTooltip('Play')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(travel(tester), 0);
    expect(
        tester
            .widget<AnimatedContainer>(
                find.byKey(const ValueKey('198x-key-face')))
            .duration,
        Duration.zero);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
    await tester.pumpWidget(host(const Wz198xKey(
        icon: Icons.play_arrow_rounded, label: 'Play', onPressed: null)));
    await tester.tap(find.byTooltip('Play'));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  Wz198xReelPainter painter(WidgetTester tester) => tester
      .widget<CustomPaint>(find
          .descendant(
              of: find.byType(Wz198xReel), matching: find.byType(CustomPaint))
          .first)
      .painter! as Wz198xReelPainter;

  Widget reel(int ms, bool playing, {bool reduced = false}) => host(
        Wz198xReel(
            positionMs: ms, durationMs: 10000, playing: playing, takeUp: true),
        reduced: reduced,
      );

  testWidgets('reels track real position; pause freezes and seek snaps',
      (tester) async {
    await tester.pumpWidget(reel(0, true));
    final initial = painter(tester).angle;
    await tester.pump(const Duration(seconds: 1));
    expect(painter(tester).angle,
        initial); // no native progress, no invented motion
    await tester.pumpWidget(reel(400, true));
    await tester.pumpAndSettle();
    final advanced = painter(tester).angle;
    expect(advanced, greaterThan(initial));
    expect(painter(tester).fill, closeTo(.04, .001));
    await tester.pumpWidget(reel(800, true));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(reel(800, false));
    final paused = painter(tester).angle;
    await tester.pump(const Duration(seconds: 2));
    expect(painter(tester).angle, paused);
    await tester.pumpWidget(reel(8500, false));
    expect(painter(tester).fill, closeTo(.85, .001));
    expect(painter(tester).angle, greaterThan(paused));
    await tester.pumpWidget(reel(8500, true, reduced: true));
    expect(painter(tester).angle, 0);
    await tester.pumpWidget(reel(9000, true, reduced: true));
    await tester.pumpAndSettle();
    expect(painter(tester).angle, 0);
  });

  testWidgets('transport clock reads real elapsed and unknown duration',
      (tester) async {
    await tester.pumpWidget(
        host(const Wz198xTransportClock(positionMs: 65000, durationMs: null)));
    expect(find.text('01:05'), findsOneWidget);
    expect(find.text('--:--'), findsOneWidget);
    await tester.pumpWidget(host(
        const Wz198xTransportClock(positionMs: 65000, durationMs: 180000)));
    expect(find.text('03:00'), findsOneWidget);
  });

  testWidgets('page choreography keeps one child and honors reduced motion',
      (tester) async {
    Widget page(String destination, {bool reduced = false}) => host(
          Wz198xPageMotion(destination: destination, child: Text(destination)),
          reduced: reduced,
        );
    await tester.pumpWidget(page('Library'));
    await tester.pumpWidget(page('Search'));
    expect(find.text('Library'), findsNothing);
    expect(find.text('Search'), findsOneWidget);
    expect(
        tester
            .widget<FadeTransition>(find
                .descendant(
                    of: find.byType(Wz198xPageMotion),
                    matching: find.byType(FadeTransition))
                .first)
            .opacity
            .value,
        lessThan(1));
    await tester.pumpAndSettle();
    await tester.pumpWidget(page('Queue', reduced: true));
    expect(
        tester
            .widget<FadeTransition>(find
                .descendant(
                    of: find.byType(Wz198xPageMotion),
                    matching: find.byType(FadeTransition))
                .first)
            .opacity
            .value,
        1);
  });
  testWidgets('actual 198X player displays native timing and forwards seek',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    double? seeking;
    double? committed;
    var presses = 0;
    await tester.pumpWidget(MaterialApp(
      theme: config.toThemeData(),
      home: Scaffold(
          body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: WzConsumerPlayerSurface(
          metrics: const PlaybackMetrics(
              trackTitle: 'Test recording',
              currentPositionMs: 45000,
              durationMs: 180000),
          manifest: null,
          nextTrack: null,
          progressValue: .25,
          displayedPositionMs: 45000,
          durationMs: 180000,
          controlsDisabled: false,
          canPlayPrevious: true,
          canPlayNext: true,
          onPlayPause: () => presses++,
          onPrevious: () {},
          onNext: () {},
          onSeekChanged: (v) => seeking = v,
          onSeekEnd: (v) => committed = v,
          canSaveTrack: false,
          liked: false,
          onToggleLike: null,
          onAddToCollection: null,
          onAddToQueue: null,
          onOpenQueue: () {},
          shuffleEnabled: false,
          repeatMode: WzRepeatMode.off,
          sleepTimerActive: false,
          onShuffleChanged: (_) {},
          onCycleRepeatMode: () {},
          onOpenSleepTimer: () {},
        ),
      )),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(Wz198xReel), findsNWidgets(2));
    expect(find.text('00:45'), findsOneWidget);
    expect(find.text('03:00'), findsOneWidget);
    final slider = find.byType(Slider);
    await tester.ensureVisible(slider);
    await tester.tapAt(tester.getCenter(slider));
    await tester.pumpAndSettle();
    expect(seeking, isNotNull);
    expect(committed, closeTo(.5, .08));
    final play = find.byTooltip('Play');
    await tester.ensureVisible(play);
    await tester.tap(play);
    await tester.pumpAndSettle();
    expect(presses, 1);
    expect(tester.takeException(), isNull);
  });
}
