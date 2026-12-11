import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wavezero_app/app/theme/wavezero_theme.dart';
import 'package:wavezero_app/catalog/audio_quality.dart';
import 'package:wavezero_app/catalog/catalog_track_manifest.dart';
import 'package:wavezero_app/design/analog198x.dart';
import 'package:wavezero_app/design/wavezero_design_system.dart';
import 'package:wavezero_app/features/library/library_controls.dart';
import 'package:wavezero_app/features/library/library_source_overview.dart';
import 'package:wavezero_app/features/queue/queue_panel.dart';
import 'package:wavezero_app/features/search/search_controls.dart';
import 'package:wavezero_app/features/search/search_page.dart';
import 'package:wavezero_app/features/settings/consumer_settings_page.dart';
import 'package:wavezero_app/shared/widgets/wavezero_empty_message.dart';

const analog = WzThemeConfig(themePreset: WzThemePreset.analog198x);

Widget host(Widget child) => MaterialApp(
      theme: analog.toThemeData(),
      home: Scaffold(body: child),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
      '198X Library shows real archive count and retains source and search callbacks',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    WzLibrarySourceFilter? selected;
    var searches = 0;
    await tester.pumpWidget(host(SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: WzLibrarySourceOverview(
        apiTrackCount: 4,
        deviceTrackCount: 2,
        cachedTrackCount: 1,
        cloudTrackCount: 0,
        combinedTrackCount: 7,
        cacheBytes: 2048,
        status: 'Catalog ready',
        loading: false,
        refreshDisabled: false,
        librarySourceFilter: WzLibrarySourceFilter.all,
        devicePermissionStatus: 'granted',
        deviceScanStatus: 'Not scanned',
        deviceLastError: null,
        onSourceFilterChanged: (v) => selected = v,
        onRefresh: () {},
        onImportDeviceMusic: () async {},
        onOpenMusicInbox: () async {},
        onOpenCollections: () {},
        onOpenFullSearch: () => searches++,
        onOpenCloudVault: () {},
      ),
    )));
    await tester.pumpAndSettle();
    expect(find.text('7 TRACKS'), findsOneWidget);
    expect(find.text('Cloud preview'), findsNothing);
    await tester.tap(find.byTooltip('Search Library'));
    expect(searches, 1);
    await tester.tap(find.text('Device Music'));
    expect(selected, WzLibrarySourceFilter.device);
    expect(tester.takeException(), isNull);
  });

  testWidgets('198X search preserves real filtering and web entry',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = TextEditingController(text: 'No matching record');
    addTearDown(controller.dispose);
    var cleared = 0;
    await tester.pumpWidget(host(WzSearchPage(
      controller: controller,
      onBack: () {},
      filter: WzSearchFilter.all,
      results: const [],
      allResultCount: 0,
      recentSearches: const [],
      history: const [],
      cachedTracks: const [],
      collections: const [],
      catalogTracks: const [],
      curatedPicks: const [],
      onFilterChanged: (_) {},
      onClearQuery: () => cleared++,
      onRecentSearch: (_) {},
      onClearRecentSearches: null,
      onSubmitted: (_) {},
      onPlay: (_) {},
      onAddToQueue: (_) {},
      onAddToCollection: (_) {},
      onOpenCollection: (_) {},
      onImportDeviceMusic: () {},
      onLoadCatalog: () {},
      onPlayCuratedPick: (_) {},
    )));
    expect(find.text('0 RESULTS'), findsOneWidget);
    expect(find.text('Web'), findsOneWidget);
    expect(find.text('Nothing found on this device'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    expect(cleared, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('198X queue uses actual order and preserves remove callbacks',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final tracks = [
      CatalogTrackSummary(trackId: 'one', title: 'One'),
      CatalogTrackSummary(trackId: 'two', title: 'Two'),
    ];
    String? removed;
    await tester.pumpWidget(host(SingleChildScrollView(
      child: WzQueuePanel(
        queue: tracks,
        currentTrackId: 'one',
        currentIndex: 0,
        status: 'Queue ready.',
        controlsDisabled: false,
        autoAdvanceEnabled: true,
        autoAdvanceCount: 0,
        smartQueueCandidateTrackId: null,
        smartQueueReason: 'none',
        showDeveloperDetails: false,
        onToggleAutoAdvance: (_) {},
        onPlayTrack: (_) {},
        onMoveUp: (_) {},
        onMoveDown: (_) {},
        onPlayNext: (_) {},
        onRemoveTrack: (v) => removed = v.trackId,
        onClearQueue: () {},
      ),
    )));
    expect(find.text('2 TRACKS'), findsOneWidget);
    expect(find.text('01'), findsOneWidget);
    expect(find.text('02'), findsOneWidget);
    final target = find.byTooltip('Remove').last;
    await tester.ensureVisible(target);
    await tester.tap(target);
    expect(removed, 'two');
    expect(tester.takeException(), isNull);
  });

  testWidgets('198X Settings retains functional choices and edition switching',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    WzThemeConfig? next;
    await tester.pumpWidget(host(WzConsumerSettingsPage(
      themeConfig: analog,
      onThemeConfigChanged: (v) => next = v,
      onBack: () {},
      preferredAudioQuality: AudioQualityTier.high,
      onQualityChanged: (_) {},
      smartDownloadsEnabled: true,
      onSmartDownloadsChanged: (_) {},
      cachedTrackCount: 2,
      cacheBytes: 2048,
      controlsDisabled: false,
      onClearCache: () async {},
      onManageStorage: () {},
      onClearRecentSearches: null,
      onClearListeningHistory: null,
      legalTracks: const [],
    )));
    expect(find.text('08 / CONTROL PANEL'), findsOneWidget);
    final target = find.text('Pure White');
    await tester.ensureVisible(target);
    await tester.tap(target);
    expect(next?.themePreset, WzThemePreset.porcelain);
    expect(find.text('Audio'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty states remain truthful and controls retain disabled state',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(host(Column(children: [
      const WzEmptyCatalogMessage(message: 'No tracks yet.'),
      WzSculptedIconButton(
          icon: Icons.play_arrow_rounded,
          tooltip: 'Play',
          onPressed: () => taps++),
      const WzSculptedIconButton(
          icon: Icons.pause_rounded, tooltip: 'Pause', onPressed: null),
    ])));
    expect(find.text('STATUS / STANDBY'), findsOneWidget);
    expect(find.text('No tracks yet.'), findsOneWidget);
    expect(find.byType(Wz198xGlyph), findsNWidgets(2));
    await tester.tap(find.byTooltip('Play'));
    await tester.tap(find.byTooltip('Pause'));
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });
}
