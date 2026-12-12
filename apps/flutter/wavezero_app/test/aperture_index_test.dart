import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wavezero_app/features/search/search_page.dart';
import 'package:wavezero_app/features/search/search_results.dart';
import 'package:wavezero_app/features/search/search_controls.dart';
import 'package:wavezero_app/app/theme/wavezero_theme.dart';
import 'package:wavezero_app/catalog/catalog_track_manifest.dart';
import 'package:wavezero_app/design/analog198x.dart';
import 'package:wavezero_app/features/library/library_catalog_items.dart';
import 'package:wavezero_app/features/library/library_source_overview.dart';
import 'package:wavezero_app/features/library/library_controls.dart';
import 'package:wavezero_app/features/search/search_controls.dart';
import 'package:wavezero_app/features/search/search_page.dart';
import 'package:wavezero_app/features/search/search_results.dart';

void main() {
  const analog = WzThemeConfig(themePreset: WzThemePreset.analog198x);
  Widget host(Widget child,
          {bool rtl = false, double scale = 1}) =>
      MaterialApp(
          theme: analog.toThemeData(),
          home: Scaffold(
              body: Directionality(
                  textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                  child: MediaQuery(
                      data:
                          MediaQueryData(textScaler: TextScaler.linear(scale)),
                      child: SingleChildScrollView(child: child)))));

  testWidgets('compact index keeps exact play, like and menu callbacks',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var plays = 0, likes = 0, queue = 0, collection = 0, downloads = 0;
    await tester.pumpWidget(host(WzLibraryCatalogRow(
      track: const CatalogTrackSummary(
          trackId: 'r02',
          title: 'After hours',
          artistName: 'Original artist',
          durationMs: 65000),
      selected: true,
      liked: false,
      addDisabled: false,
      onTap: () => plays++,
      onToggleLike: () => likes++,
      onAdd: () => queue++,
      onAddToCollection: () => collection++,
      onCache: () => downloads++,
      onDeleteCached: null,
    )));
    expect(find.text('1:05'), findsOneWidget);
    expect(tester.getSize(find.byKey(const ValueKey('media-index-r02'))).height,
        lessThan(110));
    await tester.tap(find.text('After hours'));
    await tester.tap(find.byTooltip('Like'));
    expect(plays, 1);
    expect(likes, 1);
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to queue'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to collection'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Download'));
    await tester.pumpAndSettle();
    expect(queue, 1);
    expect(collection, 1);
    expect(downloads, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('RTL index stays usable at 320dp and large type', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(host(
        WzLibraryCatalogRow(
          track: const CatalogTrackSummary(
              trackId: 'r02-rtl',
              title: 'تسجيل صوتي طويل جدا',
              artistName: 'فنان مستقل',
              durationMs: 65000),
          selected: false,
          liked: true,
          addDisabled: true,
          onTap: () {},
          onToggleLike: () {},
          onAdd: () => fail('disabled'),
          onAddToCollection: () {},
          onCache: null,
          onDeleteCached: null,
        ),
        rtl: true,
        scale: 2));
    expect(find.text('1:05'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('1:05'))),
        TextDirection.ltr);
    await tester.tap(find.byTooltip('المزيد'));
    await tester.pumpAndSettle();
    final queueItem = find.byWidgetPredicate(
        (w) => w is PopupMenuItem<String> && w.value == 'queue');
    expect(queueItem, findsOneWidget);
    expect(tester.widget<PopupMenuItem<String>>(queueItem).enabled, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('archive source keys use real filters and preserve import entry',
      (tester) async {
    var selected = WzLibrarySourceFilter.all;
    var imports = 0, refreshes = 0;
    await tester.pumpWidget(host(WzLibrarySourceOverview(
      apiTrackCount: 5,
      deviceTrackCount: 0,
      cachedTrackCount: 2,
      cloudTrackCount: 0,
      combinedTrackCount: 7,
      cacheBytes: 0,
      status: 'Ready',
      loading: false,
      refreshDisabled: false,
      librarySourceFilter: WzLibrarySourceFilter.all,
      devicePermissionStatus: 'unknown',
      deviceScanStatus: 'idle',
      deviceLastError: null,
      onSourceFilterChanged: (v) => selected = v,
      onRefresh: () => refreshes++,
      onImportDeviceMusic: () async {
        imports++;
      },
      onOpenMusicInbox: () async {},
      onOpenCollections: () {},
      onOpenFullSearch: () {},
      onOpenCloudVault: () {},
    )));
    await tester.pumpAndSettle();
    expect(find.text('7 TRACKS'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('archive-source-device')));
    expect(selected, WzLibrarySourceFilter.device);
    expect(imports, 1);
    await tester.tap(find.byTooltip('Refresh Library'));
    expect(refreshes, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Signal Finder keeps real source and play actions',
      (tester) async {
    final controller = TextEditingController(text: 'Night');
    addTearDown(controller.dispose);
    var played = 0;
    WzSearchFilter? filtered;
    const result = WzSearchResult(
        id: 'night',
        title: 'Night recording',
        subtitle: 'Independent artist',
        type: WzSearchResultType.deviceTrack,
        source: WzSearchSource.deviceMusic,
        secondaryLabel: 'Local audio',
        searchText: 'night recording');
    await tester.pumpWidget(host(WzSearchPage(
      controller: controller,
      onBack: () {},
      filter: WzSearchFilter.all,
      results: const [result],
      allResultCount: 1,
      recentSearches: const [],
      history: const [],
      cachedTracks: const [],
      collections: const [],
      catalogTracks: const [],
      curatedPicks: const [],
      onFilterChanged: (f) => filtered = f,
      onClearQuery: () {},
      onRecentSearch: (_) {},
      onClearRecentSearches: null,
      onSubmitted: (_) {},
      onPlay: (_) => played++,
      onAddToQueue: (_) {},
      onAddToCollection: (_) {},
      onOpenCollection: (_) {},
      onImportDeviceMusic: () {},
      onLoadCatalog: () {},
      onPlayCuratedPick: (_) {},
    )));
    expect(find.text('1 RESULTS'), findsOneWidget);
    expect(find.text('Night recording'), findsOneWidget);
    expect(find.text('Device music'), findsAtLeastNWidgets(1));
    await tester.ensureVisible(find.text('Night recording'));
    await tester.tap(find.text('Night recording'));
    expect(played, 1);
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Songs'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Songs'));
    expect(filtered, WzSearchFilter.songs);
    expect(tester.takeException(), isNull);
  });
}
