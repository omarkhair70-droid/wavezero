import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wavezero_app/app/theme/wavezero_theme.dart';
import 'package:wavezero_app/app/theme/wavezero_theme_preferences.dart';
import 'package:wavezero_app/design/analog198x.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const analog = WzThemeConfig(themePreset: WzThemePreset.analog198x);

  test(
      '198X is an explicit persisted edition; original themes remain available',
      () async {
    SharedPreferences.setMockInitialValues({});
    const prefs = WzThemePreferences();
    expect((await prefs.load()).themePreset, WzThemePreset.porcelain);
    await prefs.save(analog);
    final restored = await prefs.load();
    expect(restored.themePreset, WzThemePreset.analog198x);
    expect(restored.toThemeData().extension<Wz198x>(), isNotNull);
    expect(const WzThemeConfig().toThemeData().extension<Wz198x>(), isNull);
    expect(restored.canvas, Wz198x.paper);
  });

  testWidgets('physical play key invokes only the existing callback',
      (tester) async {
    var plays = 0;
    var opens = 0;
    await tester.pumpWidget(MaterialApp(
      theme: analog.toThemeData(),
      home: Scaffold(
          body: Wz198xPlaybackCard(
        title: 'Local track',
        subtitle: 'Local artist',
        hasTrack: true,
        isPlaying: false,
        progress: .25,
        artwork: const ColoredBox(color: Colors.brown),
        onOpen: () => opens++,
        onPlayPause: () => plays++,
      )),
    ));
    expect(find.text('PAUSED'), findsOneWidget);
    expect(
        tester
            .widget<LinearProgressIndicator>(
                find.byType(LinearProgressIndicator))
            .value,
        .25);
    await tester.tap(find.byTooltip('Play'));
    await tester.pump();
    expect(plays, 1);
    expect(opens, 0);
    await tester.tap(find.text('Local track'));
    expect(opens, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home panel and transport fit small phone at large text scale',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      theme: analog.toThemeData(),
      home: Scaffold(
          body: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.4)),
        child: const SingleChildScrollView(
            child: Padding(
          padding: EdgeInsets.all(18),
          child: Column(children: [
            Wz198xHomePanel(),
            SizedBox(height: 20),
            Wz198xTapeFrame(
                artwork: ColoredBox(color: Colors.brown), playing: false),
          ]),
        )),
      )),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('THE ART OF LISTENING'), findsOneWidget);
    expect(find.text('TRANSPORT / NOT PLAYING'), findsOneWidget);
  });
}
