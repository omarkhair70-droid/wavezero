import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wavezero_app/app/theme/wavezero_theme.dart';
import 'package:wavezero_app/audio/audio_effects.dart';
import 'package:wavezero_app/features/playback/analog_sound_console.dart';
import 'package:wavezero_app/features/playback/custom_equalizer_page.dart';
import 'package:wavezero_app/features/settings/settings_page.dart';
import 'package:wavezero_app/features/settings/crossfade_controls.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('wavezero/playback');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const theme = WzThemeConfig(themePreset: WzThemePreset.analog198x);
  Widget host(Widget child) =>
      MaterialApp(theme: theme.toThemeData(), home: child);

  final calls = <MethodCall>[];
  final bands = [31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]
      .map((f) => {'frequencyHz': f, 'gainDb': 0.0})
      .toList();
  var eqReply = 'pending';
  var failBalance = false;
  var unavailable = false;
  var invalidOutput = false;

  setUp(() {
    calls.clear();
    eqReply = 'pending';
    failBalance = false;
    unavailable = false;
    invalidOutput = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (unavailable) throw MissingPluginException();
      switch (call.method) {
        case 'customEqualizerSettings':
          return {'bands': bands, 'preampGainDb': 0.0};
        case 'setCustomEqualizer':
          return {
            'profileId': 'custom',
            'status': eqReply,
            'message': 'Native result: ' + eqReply
          };
        case 'loudnessNormalizationStatus':
          return {
            'loudnessNormalizationEnabled': false,
            'loudnessNormalizationMessage': 'Off'
          };
        case 'setLoudnessNormalizationEnabled':
          return {
            'loudnessNormalizationEnabled': call.arguments['enabled'],
            'loudnessNormalizationMessage': 'Confirmed'
          };
        case 'channelAudioStatus':
          return {
            'balance': invalidOutput ? double.nan : 0.0,
            'mono': false,
            'pcmStereoConfigured': true
          };
        case 'setChannelBalance':
          if (failBalance)
            throw PlatformException(
                code: 'rejected', message: 'Balance rejected');
          return {
            'balance': call.arguments['balance'],
            'mono': false,
            'pcmStereoConfigured': true
          };
        case 'setMonoOutput':
          return {
            'balance': 0.0,
            'mono': call.arguments['enabled'],
            'pcmStereoConfigured': true
          };
        case 'crossfadeStatus':
          return {'durationMs': invalidOutput ? 1234 : 0};
        case 'setCrossfadeDuration':
          return {'durationMs': call.arguments['durationMs']};
        default:
          throw MissingPluginException();
      }
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  testWidgets(
      'console presents requested profile separately from engine status',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final selected = <AudioEffectProfile>[];
    await tester.pumpWidget(host(Wz198xSoundConsole(
      initialProfile: AudioEffectProfile.off,
      initialResult: AudioEffectApplyResult.off(),
      onProfileChanged: (profile) async {
        selected.add(profile);
        return AudioEffectApplyResult.unsupported('No compatible EQ session.');
      },
      onCustomResult: (_) async {},
      onRefresh: () async => const AudioEffectApplyResult(
          status: NativeAudioEffectStatus.applied, message: 'Engine confirmed'),
    )));
    await tester.pumpAndSettle();
    expect(find.text('09 / SOUND CONSOLE'), findsOneWidget);
    expect(find.text('ENGINE / OFF'), findsOneWidget);
    await tester.tap(find.text('Warm'));
    await tester.pumpAndSettle();
    expect(selected, [AudioEffectProfile.warm]);
    expect(find.text('REQUESTED / WARM'), findsOneWidget);
    expect(find.text('ENGINE / UNSUPPORTED'), findsOneWidget);
    await tester.scrollUntilVisible(
        find.byKey(const Key('sound.requestedRegisters')), 180,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Requested settings, not measured audio levels.'),
        findsOneWidget);
    await tester.scrollUntilVisible(
        find.byTooltip('Refresh native status'), -180,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byTooltip('Refresh native status'));
    await tester.pumpAndSettle();
    expect(find.text('ENGINE / APPLIED'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'custom EQ edits are draft; apply sends one native payload with headroom',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final replies = <AudioEffectApplyResult>[];
    var legacyCalls = 0;
    await tester.pumpWidget(host(WzCustomEqualizerPage(
      onActivated: () => legacyCalls++,
      onNativeResult: (result) async => replies.add(result),
    )));
    await tester.pumpAndSettle();
    expect(find.byType(Wz198xCurveDisplay), findsOneWidget);
    expect(find.text('REQUESTED GAIN / dB'), findsOneWidget);
    final slider = find.byType(Slider).first;
    await tester.ensureVisible(slider);
    await tester.tapAt(tester.getCenter(slider) + const Offset(70, 0));
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).value, greaterThan(0));
    await tester.scrollUntilVisible(find.text('DRAFT / NOT APPLIED'), -250,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('DRAFT / NOT APPLIED'), findsOneWidget);
    expect(calls.where((c) => c.method == 'setCustomEqualizer'), isEmpty);
    final apply = find.text('Apply custom EQ');
    await tester.scrollUntilVisible(apply, 250,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(apply);
    await tester.pumpAndSettle();
    final write = calls.where((c) => c.method == 'setCustomEqualizer').single;
    final payload = write.arguments as Map;
    final sent = payload['bands'] as List;
    expect(sent.length, 10);
    final boost = (sent.first['gainDb'] as num).toDouble();
    expect(boost, greaterThan(0));
    expect(payload['preampGainDb'], -boost);
    expect(replies.single.status, NativeAudioEffectStatus.pending);
    expect(legacyCalls, 0);
    await tester.scrollUntilVisible(
        find.text('PENDING / Native result: pending'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('PENDING / Native result: pending'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('custom EQ unavailable is not editable or applied',
      (tester) async {
    unavailable = true;
    var activated = false;
    await tester.pumpWidget(
        host(WzCustomEqualizerPage(onActivated: () => activated = true)));
    await tester.pumpAndSettle();
    expect(find.byType(Wz198xCurveDisplay), findsNothing);
    final apply = find.text('Apply custom EQ');
    await tester.scrollUntilVisible(apply, 250,
        scrollable: find.byType(Scrollable).first);
    final button = tester.widget<FilledButton>(
        find.ancestor(of: apply, matching: find.byType(FilledButton)));
    expect(button.onPressed, isNull);
    expect(activated, isFalse);
    expect(calls.where((c) => c.method == 'setCustomEqualizer'), isEmpty);
  });

  testWidgets(
      'output controls reuse native bridge and rollback rejected balance',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(host(const Scaffold(
        body: SingleChildScrollView(
            child: Column(children: [
      WzLoudnessNormalizationTile(),
      WzChannelAudioControls(),
      WzCrossfadeControls(),
    ])))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Loudness normalization'));
    await tester.pumpAndSettle();
    expect(
        calls
            .where((c) => c.method == 'setLoudnessNormalizationEnabled')
            .single
            .arguments['enabled'],
        true);
    final balance = find.byType(Slider);
    failBalance = true;
    await tester.tapAt(tester.getCenter(balance) + const Offset(70, 0));
    await tester.pumpAndSettle();
    expect(calls.where((c) => c.method == 'setChannelBalance').length, 1);
    expect(tester.widget<Slider>(balance).value, 0);
    expect(find.text('Balance rejected'), findsOneWidget);
    await tester.tap(find.text('Mono output'));
    await tester.pumpAndSettle();
    expect(
        calls
            .where((c) => c.method == 'setMonoOutput')
            .single
            .arguments['enabled'],
        true);
    await tester.tap(find.text('4s'));
    await tester.pumpAndSettle();
    expect(
        calls
            .where((c) => c.method == 'setCrossfadeDuration')
            .single
            .arguments['durationMs'],
        4000);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unavailable output controls disable mutations', (tester) async {
    unavailable = true;
    await tester.pumpWidget(host(const Scaffold(
        body: SingleChildScrollView(
            child: Column(children: [
      WzLoudnessNormalizationTile(),
      WzChannelAudioControls(),
      WzCrossfadeControls(),
    ])))));
    await tester.pumpAndSettle();
    for (final tile
        in tester.widgetList<SwitchListTile>(find.byType(SwitchListTile))) {
      expect(tile.onChanged, isNull);
    }
    expect(tester.widget<Slider>(find.byType(Slider)).onChanged, isNull);
    for (final chip in tester.widgetList<ChoiceChip>(find.byType(ChoiceChip))) {
      expect(chip.onSelected, isNull);
    }
    expect(calls.where((c) => c.method.startsWith('set')), isEmpty);
  });
  testWidgets('invalid output data does not enable unsupported mutations',
      (tester) async {
    invalidOutput = true;
    await tester.pumpWidget(host(const Scaffold(
      body: SingleChildScrollView(
          child: Column(children: [
        WzChannelAudioControls(),
        WzCrossfadeControls(),
      ])),
    )));
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(find.byType(Slider)).onChanged, isNull);
    expect(find.text('Native channel status is unavailable.'), findsOneWidget);
    expect(
        find.text('Native crossfade status is unavailable.'), findsOneWidget);
    for (final chip in tester.widgetList<ChoiceChip>(find.byType(ChoiceChip))) {
      expect(chip.onSelected, isNull);
    }
    expect(calls.where((c) => c.method.startsWith('set')), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'native EQ retries after unavailable curve without applying a draft',
      (tester) async {
    unavailable = true;
    await tester.pumpWidget(host(WzCustomEqualizerPage(onActivated: () {})));
    await tester.pumpAndSettle();
    expect(find.byType(Wz198xCurveDisplay), findsNothing);
    unavailable = false;
    final retry = find.text('Retry native EQ');
    await tester.scrollUntilVisible(retry, 180,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(calls.where((c) => c.method == 'customEqualizerSettings').length, 2);
    expect(calls.where((c) => c.method == 'setCustomEqualizer'), isEmpty);
    expect(find.byType(Wz198xCurveDisplay), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Arabic EQ is usable at 320dp and 200 percent type',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      theme: const WzThemeConfig(
              themePreset: WzThemePreset.analog198x, graphiteControls: true)
          .toThemeData(),
      home: Directionality(
          textDirection: TextDirection.rtl,
          child: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2)),
              child: WzCustomEqualizerPage(onActivated: () {}))),
    ));
    await tester.pumpAndSettle();
    final first = find.byKey(const ValueKey('eq.band.31'));
    await tester.scrollUntilVisible(first, 180,
        scrollable: find.byType(Scrollable).first);
    expect(Directionality.of(tester.element(first)), TextDirection.ltr);
    expect(tester.takeException(), isNull);
    expect(calls.where((c) => c.method.startsWith('set')), isEmpty);
  });
}
