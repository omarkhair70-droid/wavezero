import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wavezero_app/app/theme/wavezero_theme.dart';
import 'package:wavezero_app/app/theme/wavezero_theme_preferences.dart';
import 'package:wavezero_app/design/analog198x.dart';
import 'package:wavezero_app/features/playback/consumer_player.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const analog = WzThemeConfig(themePreset: WzThemePreset.analog198x);

  test('restore Graphite independently of edition and accent', () async {
    SharedPreferences.setMockInitialValues({});
    const prefs = WzThemePreferences();
    await prefs.save(analog.copyWith(graphiteControls: true));
    final next = await prefs.load();
    expect(next.isAnalog, isTrue);
    expect(next.graphiteControls, isTrue);
    await prefs.save(next.copyWith(themePreset: WzThemePreset.softBlue));
    expect((await prefs.load()).isAnalog, isFalse);
  });

  Widget host(Widget child) => MaterialApp(
    theme: analog.toThemeData(),
    home: Scaffold(body: Directionality(
      textDirection: TextDirection.rtl, child: SingleChildScrollView(child: child))),
  );

  testWidgets('RTL clock stays LTR, unknown duration disables seek', (tester) async {
    await tester.pumpWidget(host(ApertureSeek(
      positionMs: 9000, durationMs: null,
      onChanged: (_) => fail('Unknown duration'), onEnd: (_) => fail('Unknown duration'),
    )));
    final slider = find.byType(Slider);
    expect(tester.widget<Slider>(slider).onChanged, isNull);
    expect(Directionality.of(tester.element(slider)), TextDirection.ltr);
    expect(find.text('--:--'), findsOneWidget);
    expect(tester.getCenter(find.text('00:09')).dx, lessThan(tester.getCenter(find.text('--:--')).dx));
  });

  testWidgets('seek requests cannot advance the confirmed transport clock', (tester) async {
    double? requested;
    await tester.pumpWidget(host(ApertureSeek(
      positionMs: 3000, durationMs: 60000,
      onChanged: (_) {}, onEnd: (v) => requested = v,
    )));
    await tester.tap(find.byType(Slider));
    await tester.pumpAndSettle();
    expect(requested, closeTo(.5, .05));
    expect(find.text('00:03'), findsOneWidget);
    expect(tester.widget<Slider>(find.byType(Slider)).value, .05);
  });

  testWidgets('first-use actions at 320dp RTL and 200 percent type', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var taps = 0;
    await tester.pumpWidget(host(MediaQuery(
      data: const MediaQueryData(textScaler: TextScaler.linear(2)),
      child: Wz198xHomePanel(onLibrary: () => taps++, onDevice: () {}),
    )));
    final library = find.byTooltip('افتح المكتبة');
    await tester.ensureVisible(library);
    expect(tester.getSize(library).height, greaterThanOrEqualTo(48));
    await tester.tap(library);
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });
}
