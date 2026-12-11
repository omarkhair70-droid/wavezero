import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wavezero_app/app/theme/wavezero_theme.dart';
import 'package:wavezero_app/features/culture/experience_198x_page.dart';
import 'package:wavezero_app/features/culture/memory_tapes_store.dart';
import 'package:wavezero_app/features/culture/memory_tape_cover.dart';
import 'package:wavezero_app/features/culture/memory_cover_export.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const store = WzMemoryTapesStore();
  const theme = WzThemeConfig(themePreset: WzThemePreset.analog198x);
  const channel = MethodChannel('wavezero/playlist_files');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  WzMemoryTape tape(String title) => WzMemoryTape.create(
      title: title,
      note: 'Secret diary',
      palette: WzMemoryPalette.stillness,
      trackTitle: 'A real track',
      artist: 'A real artist',
      now: DateTime(2026, 12, 12));
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
      'memory archive persists exact selected labels and deletes only requested tape',
      () async {
    final first = tape('First');
    final second = tape('Second');
    await store.add(first);
    await store.add(second);
    final loaded = await const WzMemoryTapesStore().load();
    expect(loaded.map((t) => t.title), ['Second', 'First']);
    expect(loaded.first.note, 'Secret diary');
    expect(loaded.first.trackTitle, 'A real track');
    expect(loaded.first.publicCaption, contains('A real artist'));
    expect(loaded.first.publicCaption, isNot(contains('Secret diary')));
    expect(loaded.first.dateLabel, '2026.12.12');
    expect((await store.remove(first.id)).single.id, second.id);
  });

  test('corrupt data is preserved and cannot be overwritten by creation',
      () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(WzMemoryTapesStore.key, '{invalid');
    await expectLater(store.load(), throwsA(isA<FormatException>()));
    await expectLater(store.add(tape('New')), throwsA(isA<FormatException>()));
    expect(prefs.getString(WzMemoryTapesStore.key), '{invalid');
  });

  test('archive has explicit capacity and never evicts existing tapes',
      () async {
    final prefs = await SharedPreferences.getInstance();
    final tapes =
        List.generate(WzMemoryTapesStore.maxTapes, (i) => tape('Tape $i'));
    final raw = jsonEncode(tapes.map((t) => t.toJson()).toList());
    await prefs.setString(WzMemoryTapesStore.key, raw);
    await expectLater(store.add(tape('Overflow')), throwsStateError);
    expect(prefs.getString(WzMemoryTapesStore.key), raw);
  });

  test('export sends PNG bytes only and handles cancellation', () async {
    final bytes = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]);
    final t = tape('Export');
    var cancel = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'exportMemoryCover');
      final args = call.arguments as Map;
      expect(args.keys.toSet(), {'fileName', 'bytes'});
      expect(args['bytes'], bytes);
      expect(args['fileName'], '198X-${t.id}.png');
      return cancel ? null : {'uri': 'content://test/cover'};
    });
    expect(await const WzMemoryCoverExport().save(bytes, t.id), isTrue);
    cancel = true;
    expect(await const WzMemoryCoverExport().save(bytes, t.id), isFalse);
  });

  testWidgets(
      'cultural entry opens a real local creation flow without copying track by default',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
        theme: theme.toThemeData(),
        home: const Wz198xExperiencePage(
            currentTrack: 'Optional track', currentArtist: 'Optional artist')));
    await tester.pumpAndSettle();
    final create = find.text('Create a memory tape');
    await tester.ensureVisible(create);
    await tester.tap(create);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse);
    await tester.enterText(
        find.byType(TextFormField).first, 'A night in Cairo');
    await tester.enterText(find.byType(TextFormField).last, 'Private detail');
    FocusManager.instance.primaryFocus?.unfocus();
    final sleeve = find.text('Daylight');
    await tester.ensureVisible(sleeve);
    await tester.tap(sleeve);
    await tester.pumpAndSettle();
    final save = find.text('Save memory tape');
    await tester.scrollUntilVisible(save, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(save);
    await tester.pumpAndSettle();
    final saved = (await store.load()).single;
    expect(saved.title, 'A night in Cairo');
    expect(saved.note, 'Private detail');
    expect(saved.palette, WzMemoryPalette.daylight);
    expect(saved.trackTitle, isNull);
    expect(find.byType(WzMemoryTapeCover), findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(WzMemoryTapeCover),
            matching: find.text('Private detail')),
        findsNothing);
    expect(tester.takeException(), isNull);
    final delete = find.text('Delete memory tape');
    await tester.ensureVisible(delete);
    await tester.tap(delete);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(await store.load(), isEmpty);
  });

  testWidgets(
      'explicit track inclusion and narrow layout keep note outside cover',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
        theme: theme.toThemeData(),
        home: const WzMemoryComposer(
            store: store,
            currentTrack: 'Chosen track',
            currentArtist: 'Chosen artist')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byType(TextFormField).first, 'An original memory');
    await tester.enterText(find.byType(TextFormField).last, 'Not for export');
    FocusManager.instance.primaryFocus?.unfocus();
    final toggle = find.text('Include current track label');
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    final save = find.text('Save memory tape');
    await tester.scrollUntilVisible(save, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(save);
    await tester.pumpAndSettle();
    final saved = (await store.load()).single;
    expect(saved.trackTitle, 'Chosen track');
    expect(saved.artist, 'Chosen artist');
    expect(saved.publicCaption, isNot(contains('Not for export')));
    expect(tester.takeException(), isNull);
  });
  testWidgets('rendered sleeve produces a real PNG without the private note',
      (tester) async {
    final key = GlobalKey();
    final value = tape('Memory made now');
    await tester.pumpWidget(MaterialApp(
        theme: theme.toThemeData(),
        home: Scaffold(
            body: Center(
                child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child:
              RepaintBoundary(key: key, child: WzMemoryTapeCover(tape: value)),
        )))));
    await tester.pumpAndSettle();
    expect(find.text('Secret diary'), findsNothing);
    expect(find.text('Memory made now'), findsOneWidget);
    final png = await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final frame = await boundary.toImage(pixelRatio: 2);
      try {
        final data = await frame.toByteData(format: ui.ImageByteFormat.png);
        return data!.buffer.asUint8List();
      } finally {
        frame.dispose();
      }
    });
    expect(png, isNotNull);
    expect(png!.take(8), orderedEquals([137, 80, 78, 71, 13, 10, 26, 10]));
    expect(png.length, greaterThan(100));
    expect(tester.takeException(), isNull);
  });
}
