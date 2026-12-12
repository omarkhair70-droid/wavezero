import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../audio/audio_effects.dart';
import '../studio/studio_desk.dart';
import 'app_config.dart';
import 'app_shell/wavezero_product_header.dart';
import 'app_shell/wavezero_bottom_navigation.dart';
import 'curated_demo_picks.dart';
import '../catalog/audio_quality.dart';
import '../catalog/catalog_client.dart';
import '../catalog/catalog_track_manifest.dart';
import '../playback/playback_bridge.dart';
import '../playback/playback_metrics.dart';
import '../playback/test_track.dart';
import '../features/playback/auto_advance_trigger.dart';
import '../features/playback/playback_modes.dart';
import '../features/library/library_controls.dart';
import '../features/library/library_manual_setup_card.dart';
import '../features/library/library_catalog_panel.dart';
import '../features/library/library_sort.dart';
import '../features/library/library_sources.dart';
import '../features/library/library_status_presentation.dart';
import '../features/search/search_controls.dart';
import '../features/search/recent_searches_store.dart';
import '../features/search/search_text.dart';
import '../features/search/search_results.dart';
import '../features/search/search_index.dart';
import '../features/search/search_page.dart';
import '../features/playback/playback_preferences.dart';
import '../features/playback/player_presentation.dart';
import '../features/playback/consumer_player.dart';
import '../features/playback/audio_effect_preferences.dart';
import '../features/downloads/cache_service.dart';
import '../features/downloads/downloads_presentation.dart';
import '../features/downloads/downloads_panel.dart';
import '../features/downloads/smart_download_policy.dart';
import '../features/downloads/storage_manager_page.dart';
import '../features/cloud_vault/cloud_vault_models.dart';
import '../features/cloud_vault/cloud_vault_service.dart';
import '../features/cloud_vault/cloud_vault_page.dart';
import '../design/wavezero_design_system.dart';
import '../design/analog198x.dart';
import '../features/playback/analog_sound_console.dart';
import '../features/culture/experience_198x_page.dart';
import '../features/device_music/device_music_service.dart';
import '../features/device_music/device_music_track.dart';
import '../features/device_music/device_music_projection.dart';
import '../features/device_music/device_music_recency.dart';
import '../features/developer/engine_diagnostics_page.dart';
import '../features/collections/collections_service.dart';
import '../features/collections/collection_resolution.dart';
import '../features/collections/collection_mutations.dart';
import '../features/collections/playlist_portability.dart';
import '../features/collections/collections_pages.dart';
import '../features/home/home_sections.dart';
import '../features/home/consumer_home.dart';
import '../features/home/home_device_recency.dart';
import '../features/history/listening_history_service.dart';
import '../features/history/history_selection.dart';
import '../features/history/history_resolution.dart';
import '../features/history/history_presentation.dart';
import '../features/history/listening_history_page.dart';
import '../features/settings/app_mode_preferences.dart';
import '../features/settings/consumer_settings_page.dart';
import '../shared/media/media_presentation.dart';
import '../shared/media/track_source.dart';
import '../features/playback/playback_operation_controller.dart';
import '../features/playback/player_operation_state.dart';
import '../features/playback/playback_status.dart';
import '../features/playback/sleep_timer_presentation.dart';
import '../features/queue/queue_session_store.dart';
import '../features/queue/queue_session_restore.dart';
import '../features/queue/queue_mutations.dart';
import '../features/queue/queue_position.dart';
import '../features/queue/queue_panel.dart';
import '../features/queue/playback_context.dart';
import '../features/queue/smart_queue_policy.dart';
import 'navigation/wavezero_navigation.dart';
import 'theme/wavezero_theme.dart';
import 'theme/wavezero_theme_preferences.dart';

const _preview = bool.fromEnvironment('WAVEZERO_198X_PREVIEW') && !kReleaseMode;

class WaveZeroApp extends StatefulWidget {
  const WaveZeroApp({
    super.key,
    PlaybackBridge? playbackBridge,
    QueueSessionStore? sessionStore,
  }) : _playbackBridge = playbackBridge,
       _sessionStore = sessionStore;

  final PlaybackBridge? _playbackBridge;
  final QueueSessionStore? _sessionStore;

  @override
  State<WaveZeroApp> createState() => _WaveZeroAppState();
}

class _WaveZeroAppState extends State<WaveZeroApp> {
  final WzThemePreferences _themePreferences = const WzThemePreferences();
  WzThemeConfig _themeConfig = const WzThemeConfig(
    themePreset: _preview ? WzThemePreset.analog198x : WzThemePreset.porcelain,
  );
  late final PlaybackBridge _sessionBridge = _defaultBridge();
  late final QueueSessionStore _queueStore = QueueSessionStore();
  bool _themeChanged = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadThemeConfig());
  }

  Future<void> _loadThemeConfig() async {
    final config = await _themePreferences.load();
    if (!mounted || _themeChanged) return;
    setState(() => _themeConfig = config);
  }

  Future<void> _setThemeConfig(WzThemeConfig config) async {
    _themeChanged = true;
    setState(() => _themeConfig = config);
    await _themePreferences.save(config);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WaveZero',
      debugShowCheckedModeBanner: false,
      theme: _themeConfig.toThemeData(),
      themeAnimationDuration: _themeConfig.isAnalog || (MediaQuery.maybeOf(context)?.disableAnimations ?? false)
          ? Duration.zero : kThemeAnimationDuration,
      builder: (context, child) {
        if (!_themeConfig.isAnalog || View.of(context).platformDispatcher.locale.languageCode != 'ar') {
          return child!;
        }
        return Directionality(textDirection: TextDirection.rtl, child: child!);
      },
      home: _PlayerScreen(
        playbackBridge: widget._playbackBridge ?? _sessionBridge,
        sessionStore: widget._sessionStore ?? _queueStore,
        appConfig: WaveZeroAppConfig.current,
        themeConfig: _themeConfig,
        onThemeConfigChanged: _setThemeConfig,
      ),
    );
  }

  PlaybackBridge _defaultBridge() {
    if (defaultTargetPlatform == TargetPlatform.android)
      return PlatformChannelPlaybackBridge();
    return MockPlaybackBridge();
  }
}

class _PlayerScreen extends StatefulWidget {
  const _PlayerScreen({
    required this.playbackBridge,
    required this.sessionStore,
    required this.appConfig,
    required this.themeConfig,
    required this.onThemeConfigChanged,
  });

  final PlaybackBridge playbackBridge;
  final QueueSessionStore sessionStore;
  final WaveZeroAppConfig appConfig;
  final WzThemeConfig themeConfig;
  final ValueChanged<WzThemeConfig> onThemeConfigChanged;

  @override
  State<_PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<_PlayerScreen> {
  static const _refreshInterval = Duration(milliseconds: 500);
  static const _autoAdvanceThresholdMs = 1200;
  static const int _defaultCatalogLimit = 300;
  static const int _initialVisibleTrackCount = 200;
  static const int _libraryPageSize = 100;
  static const int _searchResultLimit = 100;
  static const Duration _searchDebounce = Duration(milliseconds: 250);

  late final TextEditingController _titleController;
  late final TextEditingController _urlController;
  late final TextEditingController _apiBaseUrlController;
  late final TextEditingController _searchController;
  late final TextEditingController _fullSearchController;
  late final TextEditingController _cloudSeedTitleController;
  late final TextEditingController _cloudSeedArtistController;
  late final TextEditingController _cloudSeedUrlController;
  late final TextEditingController _cloudSeedProviderController;

  Timer? _poller;
  Timer? _sleepTimer;
  Timer? _librarySearchDebounce;
  Timer? _fullSearchDebounce;
  PlaybackMetrics _metrics = const PlaybackMetrics();
  CatalogTrackManifest? _manifest;
  List<CatalogTrackSummary> _catalog = const [];
  List<CatalogTrackSummary> _queue = const [];
  Set<String> _catalogTrackIds = const <String>{};
  int _visibleTrackCount = _initialVisibleTrackCount;
  int _filteredTrackCount = 0;
  String _debouncedFullSearchQuery = '';
  List<CatalogTrackSummary>? _filteredCatalogMemo;
  int _filteredCatalogMemoKey = 0;
  List<WzSearchResult>? _searchIndexMemo;
  int _searchIndexMemoKey = 0;
  List<WzSearchResult>? _filteredSearchMemo;
  int _filteredSearchMemoKey = 0;
  final DeviceMusicService _deviceMusicService = DeviceMusicService();
  DeviceMusicPermissionStatus _deviceMusicPermissionStatus =
      const DeviceMusicPermissionStatus(status: 'unknown');
  String _deviceMusicScanStatus = 'not_scanned';
  List<DeviceMusicTrack> _deviceMusicTracks = const [];
  final CloudVaultService _cloudVaultService = const CloudVaultService();
  List<CloudVaultTrack> _cloudVaultTracks = const [];
  int _deviceMusicLastScanCount = 0;
  String? _deviceMusicLastError;
  int? _deviceMusicImportedAtMs;
  WzLibrarySourceFilter _librarySourceFilter = WzLibrarySourceFilter.all;
  WzLibrarySortMode _librarySortMode = WzLibrarySortMode.recentlyAdded;

  final WzPlaybackPreferences _playbackPreferences =
      const WzPlaybackPreferences();
  final WzAudioEffectPreferences _audioEffectPreferences =
      const WzAudioEffectPreferences();
  final WzAppModePreferences _appModePreferences = const WzAppModePreferences();

  final WzPlaybackOperationController _operationController =
      WzPlaybackOperationController();
  PlayerOperation get _operation => _operationController.current;
  bool _refreshingMetrics = false;
  bool _showMetrics = false;
  WzAppMode _appMode = WzAppMode.consumer;
  WzAppTab _selectedTab = WzAppTab.home;
  final List<WzAppTab> _navigationHistory = <WzAppTab>[];
  bool _autoAdvanceEnabled = true;
  bool _shuffleEnabled = false;
  WzRepeatMode _repeatMode = WzRepeatMode.off;
  WzSleepTimerPreset _sleepTimerPreset = WzSleepTimerPreset.off;
  DateTime? _sleepTimerDeadline;
  bool _sessionRestored = false;
  int _autoAdvanceCount = 0;
  int _prefetchGeneration = 0;
  int _prefetchHitCount = 0;
  int _prefetchMissCount = 0;
  int? _nextTapStartedAtMs;
  int? _nextTapToAudioMs;
  int? _lastStopAtMs;
  int? _stopRecoveryPlayStartedAtMs;
  int? _stopToPlayRecoveryMs;
  int? _sessionRecoveryStartedAtMs;
  int? _sessionRecoveryMs;
  double? _dragPositionMs;

  bool _prefetchEnabled = true;
  bool _prefetchInFlight = false;
  bool? _lastPrefetchHit;
  bool _manifestPrefetched = false;
  bool _audioPreparedBeforeNext = false;
  bool _nextPreparedBeforePlay = false;

  bool _smartDownloadsEnabled = true;
  AudioQualityTier _preferredAudioQuality = AudioQualityTier.high;
  String _lastQualityFallbackReason = 'No catalog asset selected yet.';
  AudioEffectProfile _selectedAudioEffectProfile = AudioEffectProfile.off;
  NativeAudioEffectStatus _nativeAudioEffectStatus =
      NativeAudioEffectStatus.off;
  String _lastAudioEffectApplyResult =
      'Audio effects are off; original playback is preserved.';
  String? _currentAssetUrl;
  String? _currentCachedQuality;
  final Set<String> _autoCacheInFlight = <String>{};
  String? _lastSmartDownloadTrackId;
  String? _lastSmartDownloadTitle;
  String? _lastSmartDownloadReason;
  String? _lastSmartDownloadResult;
  int _smartDownloadStartedCount = 0;
  int _smartDownloadCompletedCount = 0;
  int _smartDownloadFailedCount = 0;
  int _smartDownloadSkippedCount = 0;
  static const int _maxSmartDownloadCachedTracks = 10;

  final CacheService _cacheService = CacheService();
  int _cachedTrackCount = 0;
  int _cacheBytes = 0;
  List<CachedTrackMetadata> _cachedLibrary = const [];
  Map<String, int> _cachedTrackBytes = const {};
  String? _lastCacheResult;
  String? _lastCacheDeleteResult;
  int _manualDownloadedCount = 0;
  int _smartDownloadedCount = 0;
  int _offlineCachedTrackCount = 0;
  bool _offlineLibraryAvailable = false;
  bool _offlineLibraryMode = false;
  String _lastOfflineLibraryStatus = 'Offline library not initialized.';

  String? _selectedTrackId;
  String? _queueCurrentTrackId;
  String? _lastAutoAdvanceTrackId;
  String? _lastError;
  String? _prefetchedTrackId;
  String? _prefetchedTrackTitle;
  String? _smartQueueCandidateTrackId;
  String _smartQueueReason = SmartQueueReason.queueEmpty;
  CatalogTrackManifest? _prefetchedManifest;
  ContentStatus? _contentStatus;
  String _catalogQuery = '';
  String _catalogStatus = 'Catalog not loaded yet.';
  WzSearchFilter _searchFilter = WzSearchFilter.all;
  final WzRecentSearchesStore _recentSearchesStore =
      const WzRecentSearchesStore();
  List<String> _recentSearches = const <String>[];
  String _queueStatus = 'Queue is ready.';
  String _sessionStatus = 'Session recovery pending.';

  final CollectionsService _collectionsService = CollectionsService();
  List<WzCollection> _collections = <WzCollection>[WzCollection.liked()];
  String? _selectedCollectionId = likedTracksCollectionId;

  final ListeningHistoryService _listeningHistoryService =
      ListeningHistoryService();
  List<WzListeningHistoryEntry> _listeningHistory =
      const <WzListeningHistoryEntry>[];

  WzCollection get _likedCollection => _collections.firstWhere(
    (collection) => collection.type == WzCollectionType.liked,
    orElse: () => WzCollection.liked(),
  );

  List<WzCollection> get _userCollections => _collections
      .where((collection) => collection.type == WzCollectionType.user)
      .toList(growable: false);

  WzListeningHistoryEntry? get _continueListeningEntry =>
      wzContinueListeningEntry(_listeningHistory);

  WzListeningHistoryEntry? get _mostPlayedHistoryEntry =>
      wzMostPlayedHistoryEntry(_listeningHistory);

  WzCollection? get _selectedCollection {
    final id = _selectedCollectionId;
    if (id == null) return null;
    for (final collection in _collections) {
      if (collection.id == id) return collection;
    }
    return null;
  }

  CatalogTrackSummary? get _currentKnownTrack {
    final id =
        _manifest?.trackId ??
        _metrics.currentTrackId ??
        _queueCurrentTrackId ??
        _selectedTrackId;
    if (id == null || id.isEmpty) return null;

    final candidates = <CatalogTrackSummary>[
      ..._queue,
      ..._catalog,
      ..._deviceCatalogTracks,
      ..._cachedCatalogTracks,
      if (_developerMode) ..._cloudCatalogTracks,
    ];
    for (final track in candidates) {
      if (track.trackId == id) return track;
    }

    final manifest = _manifest;
    if (manifest != null && manifest.trackId == id) {
      return CatalogTrackSummary(
        trackId: manifest.trackId,
        title: manifest.title,
        artistId: manifest.artistId,
        artistName: manifest.artistName,
        durationMs: manifest.durationMs,
        artworkUrl: manifest.artworkUrl,
        source: isWzDeviceTrackId(manifest.trackId) ? 'device' : 'api',
        license: manifest.license,
      );
    }
    return null;
  }

  List<CatalogTrackSummary> get _deviceCatalogTracks => _deviceMusicTracks
      .map(wzCatalogSummaryFromDeviceTrack)
      .toList(growable: false);

  List<CatalogTrackSummary> get _cachedCatalogTracks => _cachedLibrary
      .map(wzCatalogSummaryFromCachedTrack)
      .toList(growable: false);

  List<CatalogTrackSummary> get _cloudCatalogTracks => _cloudVaultTracks
      .map((track) => track.toCatalogSummary())
      .toList(growable: false);

  List<CatalogTrackSummary> get _libraryTracks => composeWzLibraryTracks(
    filter: _librarySourceFilter,
    catalogTracks: _catalog,
    deviceTracks: _deviceCatalogTracks,
    downloadedTracks: _cachedCatalogTracks,
    cloudTracks: _developerMode
        ? _cloudCatalogTracks
        : const <CatalogTrackSummary>[],
  );

  List<CatalogTrackSummary> get _resolvableLibraryTracks =>
      composeWzLibraryTracks(
        filter: WzLibrarySourceFilter.all,
        catalogTracks: _catalog,
        deviceTracks: _deviceCatalogTracks,
        downloadedTracks: _cachedCatalogTracks,
        cloudTracks: _developerMode
            ? _cloudCatalogTracks
            : const <CatalogTrackSummary>[],
      );

  int get _libraryTotalTrackCount => _libraryTracks.length;
  int get _libraryCombinedTrackCount =>
      _catalog.length +
      _deviceMusicTracks.length +
      _cachedLibrary.length +
      (_developerMode ? _cloudVaultTracks.length : 0);
  bool get _largeCatalogMode => _libraryCombinedTrackCount > _catalogLimit;
  int get _catalogLimit => _PlayerScreenState._defaultCatalogLimit;
  int get _effectiveVisibleTrackCount =>
      math.min(_visibleTrackCount, _filteredTrackCount);

  void _invalidateCatalogMemos() {
    _filteredCatalogMemo = null;
    _searchIndexMemo = null;
    _filteredSearchMemo = null;
  }

  int _libraryMemoKey() => Object.hash(
    _catalog.length,
    _deviceMusicTracks.length,
    _cachedLibrary.length,
    _cloudVaultTracks.length,
    _librarySourceFilter,
    _librarySortMode,
    _catalogQuery,
    _visibleTrackCount,
    _deviceMusicImportedAtMs,
  );

  List<CatalogTrackSummary> get _filteredCatalog {
    final key = _libraryMemoKey();
    final memo = _filteredCatalogMemo;
    if (memo != null && _filteredCatalogMemoKey == key) return memo;
    final query = _catalogQuery.trim();
    final List<CatalogTrackSummary> matching = query.isEmpty
        ? _libraryTracks
        : _libraryTracks
              .where((track) => track.matchesQuery(query))
              .toList(growable: false);
    _filteredTrackCount = matching.length;
    final sorted = sortWzLibraryTracks(
      matching,
      mode: _librarySortMode,
      addedRank: _libraryAddedRank,
    );
    final visible = sorted.take(_visibleTrackCount).toList(growable: false);
    _filteredCatalogMemoKey = key;
    _filteredCatalogMemo = visible;
    return visible;
  }

  List<CatalogTrackSummary> get _searchableCatalogTracks =>
      _catalog.take(_defaultCatalogLimit).toList(growable: false);
  List<ResolvedCuratedDemoShelf> get _resolvedCuratedShelves =>
      CuratedDemoPicks.resolveShelves(_catalog);
  List<ResolvedCuratedDemoPick> get _featuredCuratedPicks =>
      CuratedDemoPicks.resolveFeatured(_catalog, limit: 12);

  int _searchIndexKey() => Object.hash(
    _catalog.length,
    _deviceMusicTracks.length,
    _cachedLibrary.length,
    _cloudVaultTracks.length,
    _developerMode,
    _collections.length,
    _listeningHistory.length,
  );

  List<WzSearchResult> get _allSearchResults {
    final key = _searchIndexKey();
    final memo = _searchIndexMemo;
    if (memo != null && _searchIndexMemoKey == key) return memo;
    final results = buildWzSearchIndex(
      catalogTracks: _searchableCatalogTracks,
      deviceTracks: _deviceCatalogTracks,
      downloadedTracks: _cachedCatalogTracks,
      cloudTracks: _developerMode
          ? _cloudCatalogTracks
          : const <CatalogTrackSummary>[],
      collections: _collections,
      historyEntries: _listeningHistory,
      resolveHistoryEntry: _resolveHistoryEntry,
      isDeviceTrack: isWzDeviceCatalogTrack,
      historySourceLabel: wzHistorySourceLabel,
    );
    _searchIndexMemoKey = key;
    _searchIndexMemo = results;
    return results;
  }

  int _filteredSearchKey() =>
      Object.hash(_searchIndexKey(), _searchFilter, _debouncedFullSearchQuery);

  List<WzSearchResult> get _filteredSearchResults {
    final query = _debouncedFullSearchQuery;
    final normalized = normalizeWzSearch(query);
    if (normalized.isEmpty) return const <WzSearchResult>[];
    final key = _filteredSearchKey();
    final memo = _filteredSearchMemo;
    if (memo != null && _filteredSearchMemoKey == key) return memo;
    final matches = _allSearchResults
        .where(
          (result) =>
              wzSearchFilterAllows(_searchFilter, result) &&
              result.searchText.contains(normalized),
        )
        .toList(growable: false);
    final indexed = matches.indexed.toList(growable: false);
    indexed.sort((a, b) {
      final rank = wzSearchRank(
        a.$2,
        query,
      ).compareTo(wzSearchRank(b.$2, query));
      if (rank != 0) return rank;
      final title = a.$2.searchText.compareTo(b.$2.searchText);
      if (title != 0) return title;
      return a.$1.compareTo(b.$1);
    });
    final limited = indexed
        .map((item) => item.$2)
        .take(_searchResultLimit)
        .toList(growable: false);
    _filteredSearchMemoKey = key;
    _filteredSearchMemo = limited;
    return limited;
  }

  WzQueuePosition get _queuePosition => resolveWzQueuePosition(
    queue: _queue,
    currentTrackId: _queueCurrentTrackId,
    selectedTrackId: _selectedTrackId,
    shuffleEnabled: _shuffleEnabled,
  );

  int get _queueIndex => _queuePosition.index;
  CatalogTrackSummary? get _currentQueueTrack => _queuePosition.currentTrack;
  CatalogTrackSummary? get _upNextQueueTrack => _queuePosition.upNextTrack;

  SmartQueueDecision _smartQueueDecision() => decideSmartQueueCandidate(
    smartPreloadEnabled: _prefetchEnabled,
    queue: _queue,
    catalogTrackIds: _catalogTrackIds,
    currentTrackId: _queueCurrentTrackId,
    selectedTrackId: _selectedTrackId,
    previousCandidateTrackId: _smartQueueCandidateTrackId ?? _prefetchedTrackId,
    manifestPrefetched: _manifestPrefetched,
    metrics: _metrics,
  );

  bool get _canPrevious => _queuePosition.canPrevious;
  bool get _canNext => _queuePosition.canNext;
  bool get _canPlayNextControl => _queuePosition.canPlayNext;

  String get _sleepTimerStatusLabel => WzSleepTimerPresentation.statusLabel(
    deadline: _sleepTimerDeadline,
    now: DateTime.now(),
  );

  String get _sleepTimerSettingsLabel => WzSleepTimerPresentation.settingsLabel(
    deadline: _sleepTimerDeadline,
    now: DateTime.now(),
  );
  bool get _playerDisabled => _operation.disablesPlayerControls;
  bool get _catalogRefreshDisabled => _operation.disablesCatalogRefresh;
  bool get _queueDisabled => _operation.disablesQueueControls;
  bool get _manualDisabled => _operation.disablesManualTrackControls;
  bool get _developerMode => _appMode == WzAppMode.developer;
  bool get _showDeveloperControls =>
      widget.appConfig.showDeveloperEntry || _developerMode;
  bool get _allowManualApiSetup =>
      widget.appConfig.allowManualApiSetup && _developerMode;

  String get _consumerLibraryHeaderStatus {
    if (_offlineLibraryAvailable) return 'Offline Ready';
    if (_deviceMusicTracks.isNotEmpty) return 'Device music ready';
    if (_catalog.isNotEmpty)
      return _contentStatus?.friendlyLabel ?? 'Catalog ready';

    final normalized = _catalogStatus.toLowerCase();
    if (normalized.contains('loading')) return 'Loading library';
    if (normalized.contains('unavailable') ||
        normalized.contains('error') ||
        normalized.contains('exception') ||
        normalized.contains('failed')) {
      return 'Catalog unavailable';
    }
    return 'Library ready';
  }

  bool get _consumerLibraryHeaderWarning =>
      _consumerLibraryHeaderStatus == 'Catalog unavailable';
  bool get _consumerLibraryHeaderActive =>
      !_consumerLibraryHeaderWarning &&
      _consumerLibraryHeaderStatus != 'Loading library';

  String get _statusText => WzPlaybackStatusPresentation.headline(
    lastError: _lastError,
    playbackError: _metrics.playbackError,
    operation: _operation,
    isPlaying: _metrics.isPlaying,
    hasLoadedTrack: _manifest != null || _metrics.trackTitle != null,
  );

  String get _statusDetail => WzPlaybackStatusPresentation.detail(
    lastError: _lastError,
    playbackError: _metrics.playbackError,
    developerMode: _developerMode,
    refreshingMetrics: _refreshingMetrics,
    upNextTitle: _upNextQueueTrack?.title,
    queueStatus: _queueStatus,
    consumerError: friendlyWzLoadError,
  );

  @override
  void initState() {
    super.initState();
    _sessionRecoveryStartedAtMs = DateTime.now().millisecondsSinceEpoch;
    _titleController = TextEditingController(text: waveZeroTestTrack.title);
    _urlController = TextEditingController(text: waveZeroTestTrack.url);
    _apiBaseUrlController = TextEditingController(
      text: widget.appConfig.apiBaseUrl,
    );
    _searchController = TextEditingController();
    _fullSearchController = TextEditingController();
    _cloudSeedTitleController = TextEditingController();
    _cloudSeedArtistController = TextEditingController();
    _cloudSeedUrlController = TextEditingController();
    _cloudSeedProviderController = TextEditingController(
      text: CloudVaultProvider.manualUrl.label,
    );
    _searchController.addListener(() {
      _librarySearchDebounce?.cancel();
      _librarySearchDebounce = Timer(_searchDebounce, () {
        if (mounted) {
          setState(() {
            _catalogQuery = _searchController.text;
            _visibleTrackCount = _initialVisibleTrackCount;
            _invalidateCatalogMemos();
          });
        }
      });
    });
    _fullSearchController.addListener(() {
      _fullSearchDebounce?.cancel();
      _fullSearchDebounce = Timer(_searchDebounce, () {
        if (mounted) {
          setState(() {
            _debouncedFullSearchQuery = _fullSearchController.text;
            _filteredSearchMemo = null;
          });
        }
      });
    });
    _poller = Timer.periodic(_refreshInterval, (_) => _refreshMetrics());
    _loadCatalog(fallbackToDemo: false);
    unawaited(_initCache());
    unawaited(_initAudioEffects());
    unawaited(_refreshDeviceMusicPermissionStatus());
    unawaited(_loadAppMode());
    if (_studioAvailable) unawaited(_syncStudio());
    unawaited(_loadCollections());
    unawaited(_loadListeningHistory());
    unawaited(_loadRecentSearches());
    unawaited(_loadPlaybackModePrefs());
  }

  Future<void> _loadCloudVault() async {
    final tracks = await _cloudVaultService.listTracks();
    if (!mounted) return;
    setState(() {
      _cloudVaultTracks = tracks;
      _invalidateCatalogMemos();
    });
  }

  Future<void> _addDeveloperCloudSeed() async {
    final title = _cloudSeedTitleController.text.trim();
    final playableUrl = _cloudSeedUrlController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add a title for the developer preview track.'),
        ),
      );
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final track = CloudVaultTrack(
      cloudTrackId: 'cloud-manual-$now',
      title: title,
      artistName: _cloudSeedArtistController.text.trim().isEmpty
          ? null
          : _cloudSeedArtistController.text.trim(),
      provider: CloudVaultProvider.manualUrl,
      providerFileId: _cloudSeedProviderController.text.trim().isEmpty
          ? null
          : _cloudSeedProviderController.text.trim(),
      sourceUri: playableUrl.isEmpty ? null : playableUrl,
      playableUri: playableUrl.isEmpty ? null : playableUrl,
      importedAtMs: now,
      isAvailable: playableUrl.isNotEmpty,
      isLocalOnly: true,
      isPrivate: true,
      userOwned: true,
    );
    final next = await _cloudVaultService.addTrack(track);
    if (!mounted) return;
    setState(() => _cloudVaultTracks = next);
    _cloudSeedTitleController.clear();
    _cloudSeedArtistController.clear();
    _cloudSeedUrlController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Developer preview cloud track added locally.'),
      ),
    );
  }

  Future<void> _removeCloudVaultTrack(CloudVaultTrack track) async {
    final next = await _cloudVaultService.removeTrack(track.cloudTrackId);
    if (!mounted) return;
    setState(() => _cloudVaultTracks = next);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Removed from Cloud Vault.')));
  }

  Future<void> _clearCloudVaultTracks() async {
    await _cloudVaultService.clearTracks();
    if (!mounted) return;
    setState(() => _cloudVaultTracks = const <CloudVaultTrack>[]);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Cloud Vault entries cleared from this device.'),
      ),
    );
  }

  Future<void> _playCloudVaultTrack(
    CloudVaultTrack track, {
    bool autoPlay = true,
  }) async {
    _adoptPlaybackContextForTrackId(track.trackId);
    if (!track.isResolvable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cloud playback is not connected yet.')),
      );
      return;
    }
    final manifest = CatalogTrackManifest(
      trackId: track.cloudTrackId,
      title: track.title,
      streamUrl: track.playableUri!,
      artistName: track.artistName,
      durationMs: track.durationMs,
      artworkUrl: track.artworkUrl,
      assetId: 'cloud-vault-${track.cloudTrackId}',
      qualityLabel: 'Cloud',
      codec: track.mimeType,
      fileSizeBytes: track.fileSizeBytes,
      license: const LicenseMetadata(
        status: LicenseStatus.userDevice,
        sourceName: 'Cloud Vault',
        usageNotes: 'Private user-owned cloud source. Public redistribution is not supported.',
      ),
    );
    return _runOperation(PlayerOperation.loadingManualTrack, () async {
      await _clearNativeNextPrebuffer();
      await widget.playbackBridge.loadTrack(
        title: manifest.title,
        url: manifest.streamUrl,
      );
      await _pushNotificationMetadata(
        manifest,
        url: manifest.streamUrl,
        source: 'cloud_vault',
      );
      final next = await _cloudVaultService.markPlayed(
        track.cloudTrackId,
        DateTime.now().millisecondsSinceEpoch,
      );
      if (!mounted) return;
      setState(() {
        _cloudVaultTracks = next;
        _manifest = manifest;
        _selectedTrackId = manifest.trackId;
        _queueCurrentTrackId = manifest.trackId;
        _currentAssetUrl = manifest.streamUrl;
        _currentCachedQuality = null;
        _catalogStatus = 'Loaded Cloud Vault track: ${manifest.title}';
      });
      if (autoPlay) await widget.playbackBridge.play();
      unawaited(_saveSession());
    });
  }

  void _addCloudVaultTrackToQueue(CloudVaultTrack track) {
    if (!track.isResolvable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cloud playback is not connected yet.')),
      );
      return;
    }
    _addToQueue(track.toCatalogSummary());
  }

  Future<void> _openCloudVaultPage() async {
    if (!_developerMode) return;
    await _loadCloudVault();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WzCloudVaultPage(
          tracks: _cloudVaultTracks,
          developerMode: _developerMode,
          titleController: _cloudSeedTitleController,
          artistController: _cloudSeedArtistController,
          playableUrlController: _cloudSeedUrlController,
          providerLabelController: _cloudSeedProviderController,
          onAddDeveloperTrack: _addDeveloperCloudSeed,
          onPlay: _playCloudVaultTrack,
          onAddToQueue: _addCloudVaultTrackToQueue,
          onRemove: (track) => unawaited(_removeCloudVaultTrack(track)),
          onClearAll: _cloudVaultTracks.isEmpty
              ? null
              : () => unawaited(_clearCloudVaultTracks()),
        ),
      ),
    );
  }

  Future<void> _loadListeningHistory() async {
    final entries = await _listeningHistoryService.load();
    if (!mounted) return;
    setState(() => _listeningHistory = entries);
  }

  Future<void> _loadPlaybackModePrefs() async {
    final snapshot = await _playbackPreferences.load();
    if (!mounted) return;
    setState(() {
      _shuffleEnabled = snapshot.shuffleEnabled;
      _repeatMode = snapshot.repeatMode;
      _sleepTimerPreset = snapshot.sleepTimerPreset;
      _sleepTimerDeadline = null;
    });
  }

  Future<void> _loadRecentSearches() async {
    final searches = await _recentSearchesStore.load();
    if (!mounted) return;
    setState(() => _recentSearches = searches);
  }

  Future<void> _rememberSearchQuery(String query) async {
    final canonical = canonicalizeWzRecentSearch(query);
    if (canonical.isEmpty) return;
    final next = buildWzRecentSearches(
      current: _recentSearches,
      query: canonical,
    );
    setState(() => _recentSearches = next);
    await _recentSearchesStore.save(next);
  }

  Future<void> _clearRecentSearches() async {
    setState(() => _recentSearches = const <String>[]);
    await _recentSearchesStore.clear();
  }

  void _openSearch({String? query}) {
    if (query != null) _fullSearchController.text = query;
    _navigateTo(WzAppTab.search);
  }

  Future<void> _loadCollections() async {
    final collections = await _collectionsService.load();
    if (!mounted) return;
    setState(() {
      _collections = collections;
      _selectedCollectionId ??= _likedCollection.id;
    });
  }

  Future<void> _persistCollections(List<WzCollection> collections) async {
    setState(() => _collections = collections);
    await _collectionsService.save(collections);
  }

  bool _isLiked(String trackId) =>
      wzCollectionContainsTrack(_likedCollection, trackId);

  WzCollectionTrackSnapshot _snapshotForTrack(CatalogTrackSummary track) {
    final source = isWzDeviceCatalogTrack(track)
        ? WzCollectionTrackSource.device
        : isWzCachedCatalogTrack(track)
        ? WzCollectionTrackSource.cached
        : track.source == 'api'
        ? WzCollectionTrackSource.api
        : WzCollectionTrackSource.unknown;
    return WzCollectionTrackSnapshot(
      trackId: track.trackId,
      title: track.title,
      subtitle: track.subtitle,
      albumName: track.albumName,
      artworkUrl: track.artworkUrl,
      source: source,
      primaryUrl: track.primaryAsset?.manifestUrl,
      qualityLabel: track.primaryAsset?.qualityLabel,
      codec: track.primaryAsset?.codec,
      license: isWzDeviceCatalogTrack(track)
          ? LicenseMetadata.userDevice
          : track.license,
      addedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
  }

  CatalogTrackSummary? _resolveCollectionTrack(
    WzCollectionTrackSnapshot snapshot,
  ) => wzResolveCollectionTrack(
    libraryTracks: _resolvableLibraryTracks,
    snapshot: snapshot,
  );

  CatalogTrackSummary? _resolveHistoryEntry(WzListeningHistoryEntry entry) {
    final restoredDeviceTrack = _findDeviceTrack(entry.trackId);
    return wzResolveHistoryEntry(
      libraryTracks: _resolvableLibraryTracks,
      entry: entry,
      fallbackTrack: restoredDeviceTrack == null
          ? null
          : wzCatalogSummaryFromDeviceTrack(restoredDeviceTrack),
    );
  }

  WzListeningHistoryEntry _historySnapshotForManifest(
    CatalogTrackManifest manifest, {
    required WzListeningHistorySource source,
    required String? playableUrl,
  }) => wzHistorySnapshotForManifest(
    manifest,
    source: source,
    playableUrl: playableUrl,
    nowMs: DateTime.now().millisecondsSinceEpoch,
  );

  Future<void> _recordListeningHistory(WzListeningHistoryEntry snapshot) async {
    final next = await _listeningHistoryService.recordPlay(snapshot);
    if (!mounted) return;
    setState(() => _listeningHistory = next);
  }

  Future<void> _saveCurrentHistoryPosition() async {
    final trackId =
        _manifest?.trackId ?? _metrics.currentTrackId ?? _selectedTrackId;
    if (trackId == null || trackId.isEmpty) return;
    final position = (_dragPositionMs ?? _metrics.currentPositionMs.toDouble())
        .round();
    final duration = _metrics.durationMs ?? _manifest?.durationMs;
    final next = await _listeningHistoryService.updatePosition(
      trackId,
      positionMs: position,
      durationMs: duration,
    );
    if (!mounted) return;
    setState(() => _listeningHistory = next);
  }

  Future<void> _playHistoryEntry(
    WzListeningHistoryEntry entry, {
    bool autoPlay = true,
  }) async {
    final resolved = _resolveHistoryEntry(entry);
    if (resolved == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Track is not available right now.')),
      );
      return;
    }
    await _loadCatalogTrack(
      trackId: resolved.trackId,
      autoPlay: autoPlay,
      status: 'Loaded from listening history: ${resolved.title}',
    );
    if (entry.lastPositionMs > 0)
      await _seekTo(entry.lastPositionMs.toDouble());
  }

  Future<void> _addHistoryEntryToQueue(WzListeningHistoryEntry entry) async {
    final resolved = _resolveHistoryEntry(entry);
    if (resolved == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Track is not available right now.')),
      );
      return;
    }
    _addToQueue(resolved);
  }

  CatalogTrackSummary? _trackForSearchResult(WzSearchResult result) =>
      result.track ??
      (result.historyEntry == null
          ? null
          : _resolveHistoryEntry(result.historyEntry!));

  Future<void> _playSearchResult(WzSearchResult result) async {
    await _rememberSearchQuery(_fullSearchController.text);
    if (result.historyEntry != null) {
      await _playHistoryEntry(result.historyEntry!);
      return;
    }
    final track = _trackForSearchResult(result);
    if (track == null || !result.available) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Track is not available right now.')),
      );
      return;
    }
    await _loadCatalogTrack(
      trackId: track.trackId,
      autoPlay: true,
      status: 'Loaded from search: ${track.title}',
    );
  }

  Future<void> _queueSearchResult(WzSearchResult result) async {
    await _rememberSearchQuery(_fullSearchController.text);
    if (result.historyEntry != null) {
      await _addHistoryEntryToQueue(result.historyEntry!);
      return;
    }
    final track = _trackForSearchResult(result);
    if (track == null || !result.available) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Track is not available right now.')),
      );
      return;
    }
    _addToQueue(track);
  }

  Future<void> _collectSearchResult(WzSearchResult result) async {
    await _rememberSearchQuery(_fullSearchController.text);
    if (result.historyEntry != null) {
      await _addHistoryEntryToCollection(result.historyEntry!);
      return;
    }
    final track = _trackForSearchResult(result);
    if (track == null || !result.available) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Track is not available right now.')),
      );
      return;
    }
    await _showAddToCollectionSheet(track);
  }

  Future<void> _openSearchCollection(WzSearchResult result) async {
    await _rememberSearchQuery(_fullSearchController.text);
    final collection = result.collection;
    if (collection != null) _openCollection(collection);
  }

  Future<void> _addHistoryEntryToCollection(
    WzListeningHistoryEntry entry,
  ) async {
    final resolved = _resolveHistoryEntry(entry);
    if (resolved == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Track is not available right now.')),
      );
      return;
    }
    await _showAddToCollectionSheet(resolved);
  }

  Future<void> _removeHistoryEntry(WzListeningHistoryEntry entry) async {
    final next = await _listeningHistoryService.remove(entry.trackId);
    if (!mounted) return;
    setState(() => _listeningHistory = next);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Removed from Listening History')),
    );
  }

  Future<void> _clearListeningHistory() async {
    await _listeningHistoryService.clear();
    if (!mounted) return;
    setState(() => _listeningHistory = const <WzListeningHistoryEntry>[]);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Listening history cleared')));
  }

  Future<void> _toggleLikedTrack(CatalogTrackSummary track) async {
    final liked = _likedCollection;
    final exists = wzCollectionContainsTrack(liked, track.trackId);
    final nextCollections = wzToggleCollectionTrack(
      collections: _collections,
      collectionId: liked.id,
      snapshot: _snapshotForTrack(track),
      removeExisting: exists,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    await _persistCollections(nextCollections);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          exists ? 'Removed from Liked Tracks' : 'Added to Collection',
        ),
      ),
    );
  }

  Future<WzCollection> _createCollection({
    String name = 'New Collection',
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final collection = WzCollection(
      id: 'collection-$now',
      name: name.trim().isEmpty ? 'New Collection' : name.trim(),
      type: WzCollectionType.user,
      createdAtMs: now,
      updatedAtMs: now,
    );
    await _persistCollections([..._collections, collection]);
    return collection;
  }

  Future<void> _addTrackToCollection(
    WzCollection collection,
    CatalogTrackSummary track,
  ) async {
    final nextCollections = wzUpsertCollectionTrack(
      collections: _collections,
      collectionId: collection.id,
      snapshot: _snapshotForTrack(track),
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    await _persistCollections(nextCollections);
  }

  Future<void> _removeTrackFromCollection(
    WzCollection collection,
    WzCollectionTrackSnapshot track,
  ) async {
    final nextCollections = wzRemoveCollectionTrack(
      collections: _collections,
      collectionId: collection.id,
      trackId: track.trackId,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    await _persistCollections(nextCollections);
  }

  Future<void> _reorderCollectionTracks(
    WzCollection collection,
    int oldIndex,
    int newIndex,
  ) async {
    final nextCollections = wzReorderCollectionTrack(
      collections: _collections,
      collectionId: collection.id,
      oldIndex: oldIndex,
      newIndex: newIndex,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    await _persistCollections(nextCollections);
  }

  Future<void> _bulkRemoveCollectionTracks(
    WzCollection collection,
    List<WzCollectionTrackSnapshot> tracks,
  ) async {
    if (tracks.isEmpty) return;
    final ids = tracks.map((track) => track.trackId).toSet();
    final nextCollections = wzRemoveCollectionTracks(
      collections: _collections,
      collectionId: collection.id,
      trackIds: ids,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    await _persistCollections(nextCollections);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Removed ${tracks.length} tracks from ${collection.name}')),
    );
  }

  Future<void> _bulkAddCollectionTracks(
    WzCollection destination,
    List<WzCollectionTrackSnapshot> tracks,
  ) async {
    if (tracks.isEmpty) return;
    final nextCollections = wzUpsertCollectionTracks(
      collections: _collections,
      collectionId: destination.id,
      snapshots: tracks,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    await _persistCollections(nextCollections);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Added ${tracks.length} tracks to ${destination.name}')),
    );
  }

  Future<void> _bulkQueueCollectionTracks(
    WzCollection collection,
    List<WzCollectionTrackSnapshot> tracks,
  ) async {
    if (tracks.isEmpty) return;
    final nextQueue = _queue.toList(growable: true);
    final existing = nextQueue.map((track) => track.trackId).toSet();
    var added = 0;
    var unavailable = 0;
    for (final snapshot in tracks) {
      final resolved = _resolveCollectionTrack(snapshot);
      if (resolved == null) {
        unavailable += 1;
        continue;
      }
      if (existing.add(resolved.trackId)) {
        nextQueue.add(resolved);
        added += 1;
      }
    }
    if (added > 0) {
      setState(() {
        _queue = nextQueue;
        _queueCurrentTrackId ??= _queue.isEmpty ? null : _queue.first.trackId;
        _queueStatus = 'Added $added selected tracks. $unavailable unavailable.';
        _sessionStatus = 'Session saved.';
      });
      unawaited(_saveSession());
      unawaited(_pushNotificationQueueSnapshot());
      unawaited(_updatePredictivePreloadCandidate());
      unawaited(_maybeAutoCacheNextQueuedTrack());
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Queued $added tracks. $unavailable unavailable.')),
    );
  }

  Future<void> _importM3uCollection() async {
    try {
      if (_deviceMusicPermissionStatus.status == 'granted') {
        await _importDeviceMusic();
      }
      final payload = await const WzPlaylistFileService().importM3u();
      if (payload == null || !mounted) return;
      final entries = wzParseM3u(payload.content);
      if (entries.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('That playlist does not contain any tracks.')),
        );
        return;
      }
      final resolution = wzResolveM3uEntries(
        entries: entries,
        libraryTracks: _resolvableLibraryTracks,
      );
      if (resolution.matched.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No matching tracks found for ${entries.length} playlist entries.')),
        );
        return;
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      final collection = WzCollection(
        id: 'collection-m3u-$now',
        name: wzPlaylistNameFromFile(payload.name),
        type: WzCollectionType.user,
        createdAtMs: now,
        updatedAtMs: now,
        tracks: resolution.matched.map(_snapshotForTrack).toList(growable: false),
      );
      await _persistCollections([..._collections, collection]);
      if (!mounted) return;
      setState(() => _selectedCollectionId = collection.id);
      _navigateTo(WzAppTab.collectionDetail);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Imported ${resolution.matched.length} tracks'
            '${resolution.unmatched.isEmpty ? '' : ' • ${resolution.unmatched.length} unmatched'}',
          ),
        ),
      );
    } on PlatformException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'Could not import playlist.')),
      );
    }
  }

  Future<void> _exportCollectionM3u(WzCollection collection) async {
    if (collection.tracks.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add tracks before exporting this playlist.')),
      );
      return;
    }
    try {
      final uri = await const WzPlaylistFileService().exportM3u(
        fileName: wzPlaylistFileName(collection.name),
        content: wzSerializeM3u(collection),
      );
      if (uri == null || !mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Exported ${collection.name} as M3U')),
      );
    } on PlatformException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'Could not export playlist.')),
      );
    }
  }

  Future<void> _renameCollection(WzCollection collection, String name) async {
    if (collection.type == WzCollectionType.liked) return;
    final trimmed = name.trim().isEmpty ? 'My Collection' : name.trim();
    await _persistCollections(
      wzRenameCollection(
        collections: _collections,
        collectionId: collection.id,
        name: trimmed,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> _deleteCollection(WzCollection collection) async {
    if (collection.type == WzCollectionType.liked) return;
    final deletingOpenDetail =
        _selectedTab == WzAppTab.collectionDetail &&
        _selectedCollectionId == collection.id;
    await _persistCollections(
      wzDeleteCollection(
        collections: _collections,
        collectionId: collection.id,
      ),
    );
    if (!mounted) return;
    setState(() => _selectedCollectionId = likedTracksCollectionId);
    if (deletingOpenDetail) _navigateBack(fallback: WzAppTab.collections);
  }

  Future<void> _showRenameCollectionDialog(WzCollection collection) async {
    final controller = TextEditingController(text: collection.name);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename collection'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Collection name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name != null) await _renameCollection(collection, name);
  }

  Future<void> _showDeleteCollectionDialog(WzCollection collection) async {
    if (collection.type == WzCollectionType.liked) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${collection.name}?'),
        content: const Text(
          'This removes the collection only. Downloads, cache files, and device music stay on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) await _deleteCollection(collection);
  }

  Future<void> _showAddToCollectionSheet(CatalogTrackSummary track) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Add to collection', style: WzText.title),
              const SizedBox(height: WzSpacing.xs),
              Text(
                track.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: WzText.body,
              ),
              const SizedBox(height: WzSpacing.md),
              ..._collections.map(
                (collection) => ListTile(
                  leading: Icon(
                    collection.type == WzCollectionType.liked
                        ? Icons.favorite
                        : Icons.playlist_play,
                  ),
                  title: Text(
                    collection.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text('${collection.trackCount} tracks'),
                  onTap: () async {
                    Navigator.of(context).pop();
                    await _addTrackToCollection(collection, track);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Added to ${collection.name}')),
                    );
                  },
                ),
              ),
              ListTile(
                leading: const Icon(Icons.add),
                title: const Text('Create New Collection'),
                subtitle: const Text(
                  'Creates “New Collection” and adds this track.',
                ),
                onTap: () async {
                  Navigator.of(context).pop();
                  final collection = await _createCollection();
                  await _addTrackToCollection(collection, track);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Added to Collection')),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _createCollectionFromPage() async {
    final collection = await _createCollection(
      name: _userCollections.isEmpty ? 'My Collection' : 'New Collection',
    );
    if (!mounted) return;
    _selectedCollectionId = collection.id;
    _navigateTo(WzAppTab.collectionDetail);
  }

  void _openCollection(WzCollection collection) {
    _selectedCollectionId = collection.id;
    _navigateTo(WzAppTab.collectionDetail);
  }

  Future<void> _playCollectionSnapshot(
    WzCollectionTrackSnapshot snapshot, {
    bool autoPlay = true,
  }) async {
    final resolved = _resolveCollectionTrack(snapshot);
    if (resolved == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Track is not available right now.')),
      );
      return;
    }
    await _loadCatalogTrack(
      trackId: resolved.trackId,
      autoPlay: autoPlay,
      status: 'Loaded from collection: ${resolved.title}',
    );
  }

  Future<void> _addCollectionSnapshotToQueue(
    WzCollectionTrackSnapshot snapshot,
  ) async {
    final resolved = _resolveCollectionTrack(snapshot);
    if (resolved == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Track is not available right now.')),
      );
      return;
    }
    _addToQueue(resolved);
  }

  Future<void> _addCollectionToQueue(WzCollection collection) async {
    var added = 0;
    var unavailable = 0;
    for (final snapshot in collection.tracks) {
      final resolved = _resolveCollectionTrack(snapshot);
      if (resolved == null) {
        unavailable += 1;
      } else {
        final exists = _queue.any((item) => item.trackId == resolved.trackId);
        if (!exists) {
          _queue = [..._queue, resolved];
          added += 1;
        }
      }
    }
    if (added > 0) {
      setState(() {
        _queueCurrentTrackId ??= (_queue.isEmpty ? null : _queue.first.trackId);
        _queueStatus = 'Added $added tracks. $unavailable unavailable.';
        _sessionStatus = 'Session saved.';
      });
      unawaited(_saveSession());
      unawaited(_pushNotificationQueueSnapshot());
      unawaited(_updatePredictivePreloadCandidate());
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Added $added tracks. $unavailable unavailable.')),
    );
  }

  Future<void> _loadAppMode() async {
    final mode = await _appModePreferences.load(
      allowDeveloper: widget.appConfig.showDeveloperEntry,
    );
    if (!mounted) return;
    setState(() {
      _appMode = mode;
      if (_appMode == WzAppMode.consumer && _selectedTab == WzAppTab.engine)
        _selectedTab = WzAppTab.home;
    });
  }

  Future<void> _setAppMode(WzAppMode mode) async {
    if (mode == WzAppMode.developer && !widget.appConfig.showDeveloperEntry) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    await _appModePreferences.save(mode);
    if (!mounted) return;
    setState(() {
      _appMode = mode;
      if (mode == WzAppMode.consumer) {
        if (_selectedTab == WzAppTab.engine) _selectedTab = WzAppTab.home;
        if (_librarySourceFilter == WzLibrarySourceFilter.cloud)
          _librarySourceFilter = WzLibrarySourceFilter.all;
        _cloudVaultTracks = const <CloudVaultTrack>[];
        _invalidateCatalogMemos();
      }
    });
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          mode == WzAppMode.developer
              ? 'Developer mode enabled'
              : 'Consumer mode enabled',
        ),
      ),
    );
  }

  Future<void> _toggleAppMode() =>
      _setAppMode(_developerMode ? WzAppMode.consumer : WzAppMode.developer);

  Future<void> _setShuffleEnabled(bool enabled) async {
    await _playbackPreferences.setShuffleEnabled(enabled);
    if (!mounted) return;
    setState(() {
      _shuffleEnabled = enabled;
      _queueStatus = enabled ? 'Shuffle on.' : 'Shuffle off.';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(enabled ? 'Shuffle on' : 'Shuffle off')),
    );
    unawaited(_updatePredictivePreloadCandidate());
  }

  Future<void> _cycleRepeatMode() => _setRepeatMode(_repeatMode.next);

  Future<void> _setRepeatMode(WzRepeatMode mode) async {
    await _playbackPreferences.setRepeatMode(mode);
    if (!mounted) return;
    setState(() {
      _repeatMode = mode;
      _queueStatus = mode.label;
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mode.label)));
  }

  Future<void> _showSleepTimerPicker() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: WzColors.surface,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            WzSpacing.md,
            0,
            WzSpacing.md,
            WzSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Sleep timer', style: WzText.title),
              const SizedBox(height: WzSpacing.xs),
              Text(
                _sleepTimerDeadline == null
                    ? 'Pause playback after a selected time.'
                    : _sleepTimerStatusLabel,
                style: WzText.caption,
              ),
              const SizedBox(height: WzSpacing.md),
              ...WzSleepTimerPreset.values.map(
                (preset) => ListTile(
                  leading: Icon(
                    preset == WzSleepTimerPreset.off
                        ? Icons.timer_off
                        : Icons.bedtime,
                  ),
                  title: Text(
                    preset == WzSleepTimerPreset.off
                        ? 'Sleep timer off'
                        : preset.label,
                  ),
                  trailing:
                      _sleepTimerPreset == preset &&
                          (preset == WzSleepTimerPreset.off ||
                              _sleepTimerDeadline != null)
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    unawaited(_setSleepTimerPreset(preset));
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _setSleepTimerPreset(WzSleepTimerPreset preset) async {
    await _playbackPreferences.setSleepTimerPreset(preset);
    _sleepTimer?.cancel();
    final duration = preset.duration;
    if (!mounted) return;
    if (duration == null) {
      setState(() {
        _sleepTimerPreset = WzSleepTimerPreset.off;
        _sleepTimerDeadline = null;
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Sleep timer off')));
      return;
    }
    final deadline = DateTime.now().add(duration);
    setState(() {
      _sleepTimerPreset = preset;
      _sleepTimerDeadline = deadline;
    });
    _sleepTimer = Timer(duration, () => unawaited(_handleSleepTimerEnded()));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Sleep in ${duration.inMinutes}m')));
  }

  Future<void> _handleSleepTimerEnded() async {
    if (!mounted) return;
    setState(() {
      _sleepTimerPreset = WzSleepTimerPreset.off;
      _sleepTimerDeadline = null;
      _queueStatus = 'Sleep timer ended.';
    });
    if (_metrics.isPlaying) {
      await widget.playbackBridge.pause();
      unawaited(_saveCurrentHistoryPosition());
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Sleep timer ended')));
  }

  void _navigateTo(WzAppTab tab, {bool remember = true}) {
    if (tab == WzAppTab.engine && !_developerMode) return;
    if (tab == _selectedTab) return;
    setState(() {
      if (remember &&
          (_navigationHistory.isEmpty ||
              _navigationHistory.last != _selectedTab)) {
        _navigationHistory.add(_selectedTab);
      }
      _selectedTab = tab;
    });
  }

  void _navigateBack({WzAppTab fallback = WzAppTab.home}) {
    setState(() {
      while (_navigationHistory.isNotEmpty) {
        final previous = _navigationHistory.removeLast();
        if (previous == WzAppTab.engine && !_developerMode) continue;
        if (previous == _selectedTab) continue;
        _selectedTab = previous;
        return;
      }
      _selectedTab = fallback;
    });
  }

  bool get _hasInternalBack =>
      _navigationHistory.isNotEmpty || _selectedTab != WzAppTab.home;

  Future<void> _refreshDeviceMusicPermissionStatus() async {
    final status = await _deviceMusicService.getPermissionStatus();
    if (!mounted) return;
    setState(() {
      _deviceMusicPermissionStatus = status;
      if (status.message != null) _deviceMusicLastError = status.message;
    });
  }

  Future<void> _importDeviceMusic() async {
    if (!_operationController.tryBegin(PlayerOperation.loadingCatalog)) return;
    setState(() {
      _deviceMusicScanStatus = 'checking_permission';
      _deviceMusicLastError = null;
    });
    try {
      var permission = await _deviceMusicService.getPermissionStatus();
      if (!permission.isGranted)
        permission = await _deviceMusicService.requestPermission();
      if (!mounted) return;
      _deviceMusicPermissionStatus = permission;
      if (!permission.isGranted) {
        setState(() {
          _deviceMusicScanStatus = 'permission_denied';
          _deviceMusicLastError =
              permission.message ?? 'Audio permission is ${permission.status}.';
        });
        return;
      }

      setState(() => _deviceMusicScanStatus = 'scanning');
      final scan = await _deviceMusicService.scanDeviceAudioLibrary();
      if (!mounted) return;
      setState(() {
        _deviceMusicScanStatus = scan.status;
        _deviceMusicTracks = [
          ...scan.tracks,
          ..._deviceMusicTracks.where(_isStudio),
        ];
        _deviceMusicLastScanCount = scan.count;
        _deviceMusicLastError = scan.error;
        _deviceMusicImportedAtMs =
            scan.scannedAtMs ?? DateTime.now().millisecondsSinceEpoch;
        _visibleTrackCount = _initialVisibleTrackCount;
        _invalidateCatalogMemos();
        if (scan.tracks.isNotEmpty)
          _librarySourceFilter = WzLibrarySourceFilter.device;
        _catalogStatus = scan.status == 'success'
            ? 'Imported ${scan.tracks.length} device music tracks from Android MediaStore.'
            : 'Device music scan ${scan.status}${scan.error == null ? '' : ': ${scan.error}'}';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _deviceMusicScanStatus = 'error';
        _deviceMusicLastError = error.toString();
      });
    } finally {
      if (mounted) setState(_operationController.end);
    }
  }

  Future<void> _initCache() async {
    try {
      await _cacheService.init();
      await _refreshCacheStats();
    } catch (_) {}
  }

  Future<void> _initAudioEffects() async {
    try {
      final storedProfile = await _audioEffectPreferences.load();
      if (!mounted) return;
      setState(() {
        _selectedAudioEffectProfile = storedProfile;
        _nativeAudioEffectStatus = storedProfile == AudioEffectProfile.off
            ? NativeAudioEffectStatus.off
            : NativeAudioEffectStatus.pending;
        _lastAudioEffectApplyResult = storedProfile == AudioEffectProfile.off
            ? 'Audio effects are off; original playback is preserved.'
            : 'Restored ${storedProfile.label}; applying to native playback bridge.';
      });
      await _applyAudioEffectProfile(storedProfile, persist: false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _nativeAudioEffectStatus = NativeAudioEffectStatus.failed;
        _lastAudioEffectApplyResult =
            'Could not load audio effect preference: $error';
      });
    }
  }

  Future<void> _setAudioEffectProfile(AudioEffectProfile profile) async {
    if (_selectedAudioEffectProfile == profile &&
        _nativeAudioEffectStatus != NativeAudioEffectStatus.failed)
      return;
    await _applyAudioEffectProfile(profile, persist: true);
  }

  Future<void> _applyAudioEffectProfile(
    AudioEffectProfile profile, {
    required bool persist,
  }) async {
    if (!mounted) return;
    setState(() {
      _selectedAudioEffectProfile = profile;
      _nativeAudioEffectStatus = NativeAudioEffectStatus.pending;
      _lastAudioEffectApplyResult = profile == AudioEffectProfile.off
          ? 'Turning audio effects off to preserve original playback.'
          : 'Applying ${profile.label} to native playback bridge...';
    });

    if (persist) {
      try {
        await _audioEffectPreferences.save(profile);
      } catch (error) {
        if (mounted)
          setState(
            () => _lastAudioEffectApplyResult =
                'Effect selected but preference was not persisted: $error',
          );
      }
    }

    final applyResult = await widget.playbackBridge.setAudioEffectProfile(
      profile,
    );
    if (!mounted) return;
    setState(() {
      _nativeAudioEffectStatus = applyResult.status;
      _lastAudioEffectApplyResult = applyResult.message;
    });
  }

  @override
  void dispose() {
    _librarySearchDebounce?.cancel();
    _fullSearchDebounce?.cancel();
    _poller?.cancel();
    _sleepTimer?.cancel();
    _titleController.dispose();
    _urlController.dispose();
    _apiBaseUrlController.dispose();
    _searchController.dispose();
    _fullSearchController.dispose();
    _cloudSeedTitleController.dispose();
    _cloudSeedArtistController.dispose();
    _cloudSeedUrlController.dispose();
    _cloudSeedProviderController.dispose();
    super.dispose();
  }

  Future<void> _runOperation(
    PlayerOperation operation,
    Future<void> Function() body, {
    bool refreshAfter = true,
  }) async {
    if (!_operationController.tryBegin(operation)) return;
    setState(() => _lastError = null);
    try {
      await body();
      if (refreshAfter) await _refreshMetrics(allowAutoAdvance: false);
    } catch (error) {
      if (mounted) setState(() => _lastError = error.toString());
    } finally {
      if (mounted) setState(_operationController.end);
    }
  }

  Future<void> _refreshMetrics({bool allowAutoAdvance = true}) async {
    if (_refreshingMetrics) return;
    _refreshingMetrics = true;
    try {
      final next = await widget.playbackBridge.metricsSnapshot();
      if (!mounted) return;
      setState(() {
        _metrics = next;
        _capturePlaybackBaselineMetrics(next);
        _alignQueueWithNativeNotificationAction(next);
      });
      if (_selectedAudioEffectProfile != AudioEffectProfile.off &&
          _nativeAudioEffectStatus == NativeAudioEffectStatus.pending) {
        final effectStatus = await widget.playbackBridge.audioEffectStatus();
        if (mounted && effectStatus.status != NativeAudioEffectStatus.pending) {
          setState(() {
            _nativeAudioEffectStatus = effectStatus.status;
            _lastAudioEffectApplyResult = effectStatus.message;
          });
        }
      }
      if (allowAutoAdvance) await _maybeAutoAdvance(next);
    } finally {
      _refreshingMetrics = false;
    }
  }

  void _alignQueueWithNativeNotificationAction(PlaybackMetrics metrics) {
    final trackId =
        metrics.currentTrackId ?? metrics.lastNotificationActionTrackId;
    if (trackId == null || trackId.isEmpty) return;
    final existsInQueue = _queue.any((track) => track.trackId == trackId);
    final existsInLibrary =
        _catalog.any((track) => track.trackId == trackId) ||
        _cachedLibrary.any((track) => track.trackId == trackId) ||
        _deviceMusicTracks.any((track) => track.trackId == trackId);
    if (!existsInQueue && !existsInLibrary) return;
    _selectedTrackId = trackId;
    if (existsInQueue) _queueCurrentTrackId = trackId;
    if (metrics.lastNotificationAction == 'next' ||
        metrics.lastNotificationAction == 'previous') {
      _queueStatus =
          'Notification ${metrics.lastNotificationAction} selected native track $trackId.';
    }
  }

  Future<void> _pushNotificationMetadata(
    CatalogTrackManifest manifest, {
    required String url,
    required String source,
  }) async {
    await widget.playbackBridge.updateMediaNotificationMetadata(
      NotificationTrackSnapshot.fromManifest(
        manifest,
        url: url,
        source: source,
      ),
    );
    await _pushNotificationQueueSnapshot();
  }

  Future<void> _pushNotificationQueueSnapshot() {
    return widget.playbackBridge.updateNotificationQueueSnapshot(
      _queue
          .take(_initialVisibleTrackCount)
          .map(_notificationSnapshotForQueueTrack)
          .where((track) => track.url.isNotEmpty)
          .toList(growable: false),
    );
  }

  NotificationTrackSnapshot _notificationSnapshotForQueueTrack(
    CatalogTrackSummary track,
  ) {
    CachedTrackMetadata? cached;
    for (final entry in _cachedLibrary) {
      if (entry.trackId == track.trackId) {
        cached = entry;
        break;
      }
    }
    if (cached != null) {
      return NotificationTrackSnapshot(
        trackId: cached.trackId,
        title: cached.title,
        artistName: cached.artistName,
        url: cached.localFileUrl,
        artworkUrl: cached.artworkUrl,
        durationMs: cached.durationMs,
        source: 'cached',
        qualityLabel: cached.qualityLabel,
        codec: cached.codec,
      );
    }
    return NotificationTrackSnapshot.fromSummary(track);
  }

  Future<void> _refreshCacheStats() async {
    try {
      final bytes = await _cacheService.cacheBytes();
      final cachedLibrary = await _cacheService.cachedLibrary();
      if (!mounted) return;
      setState(() {
        _cachedTrackCount = _cacheService.cachedTrackCount();
        _cacheBytes = bytes;
        _cachedLibrary = cachedLibrary;
        _cachedTrackBytes = _cachedTrackSizeMap(cachedLibrary);
        _manualDownloadedCount = cachedLibrary
            .where((entry) => entry.downloadSource == 'manual')
            .length;
        _smartDownloadedCount = cachedLibrary
            .where((entry) => entry.downloadSource.startsWith('smart_'))
            .length;
        _offlineCachedTrackCount = cachedLibrary.length;
        _offlineLibraryAvailable = cachedLibrary.isNotEmpty;
        _invalidateCatalogMemos();
        _lastCacheResult = _cacheService.lastCacheResult;
        _lastOfflineLibraryStatus = cachedLibrary.isNotEmpty
            ? 'Offline cached library ready with ${cachedLibrary.length} tracks.'
            : 'Offline library is empty.';
      });
    } catch (_) {}
  }

  bool get _isOfflineLibraryMode => _offlineLibraryMode;

  void _capturePlaybackBaselineMetrics(PlaybackMetrics metrics) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final hasAudioSignal =
        metrics.isPlaying &&
        (metrics.tapToFirstAudioMs != null ||
            metrics.tapToPositionAdvanceMs != null ||
            metrics.currentPositionMs > 0);
    if (_nextTapStartedAtMs != null &&
        _nextTapToAudioMs == null &&
        hasAudioSignal)
      _nextTapToAudioMs = now - _nextTapStartedAtMs!;
    if (_stopRecoveryPlayStartedAtMs != null &&
        _stopToPlayRecoveryMs == null &&
        hasAudioSignal) {
      _stopToPlayRecoveryMs = now - _stopRecoveryPlayStartedAtMs!;
      _stopRecoveryPlayStartedAtMs = null;
      _lastStopAtMs = null;
    }
    _audioPreparedBeforeNext =
        _prefetchEnabled &&
        _prefetchedTrackId != null &&
        metrics.nativePrebufferTrackId == _prefetchedTrackId &&
        metrics.nativePrebufferReady;
    _nextPreparedBeforePlay = metrics.nextPreparedBeforePlay;
  }

  Future<void> _maybeAutoAdvance(PlaybackMetrics metrics) async {
    final trigger = evaluateWzAutoAdvanceTrigger(
      enabled: _autoAdvanceEnabled,
      operation: _operation,
      currentPositionMs: metrics.currentPositionMs,
      metricsDurationMs: metrics.durationMs,
      manifestDurationMs: _manifest?.durationMs,
      lastEvent: metrics.lastEvent,
      currentTrackId:
          _currentQueueTrack?.trackId ??
          _queueCurrentTrackId ??
          _selectedTrackId,
      lastAutoAdvanceTrackId: _lastAutoAdvanceTrackId,
      thresholdMs: _autoAdvanceThresholdMs,
    );
    if (trigger.clearLastTrackGuard) _lastAutoAdvanceTrackId = null;
    if (!trigger.shouldAdvance) return;

    if (_repeatMode == WzRepeatMode.one) {
      _lastAutoAdvanceTrackId = trigger.trackId;
      setState(() => _queueStatus = 'Repeat one: replaying current track.');
      await _seekTo(0);
      await widget.playbackBridge.play();
      return;
    }
    if (_shuffleEnabled) {
      final shuffled = await _playRandomQueueTrack(
        autoStart: true,
        source: QueueAdvanceSource.auto,
      );
      if (shuffled) {
        _lastAutoAdvanceTrackId = trigger.trackId;
        return;
      }
    }
    if (_canNext) {
      _lastAutoAdvanceTrackId = trigger.trackId;
      await _playNext(
        autoStart: true,
        source: QueueAdvanceSource.auto,
        allowShuffle: false,
      );
      return;
    }
    if (_repeatMode == WzRepeatMode.all && _queue.isNotEmpty) {
      _lastAutoAdvanceTrackId = trigger.trackId;
      await _playQueueTrack(
        _queue.first,
        autoStart: true,
        source: QueueAdvanceSource.auto,
      );
    }
  }

  void _recordSmartDownloadSkip(String reason) {
    _lastSmartDownloadReason = reason;
    if (mounted) setState(() => _smartDownloadSkippedCount += 1);
  }

  Future<void> _autoCacheTrack({
    required String trackId,
    required String url,
    required String title,
    String? artistName,
    int? durationMs,
    String? artworkUrl,
    String reason = 'auto',
    String downloadSource = 'unknown',
    String qualityLabel = 'unknown',
    String? codec,
    int? bitrateKbps,
  }) async {
    final preflight = evaluateWzSmartDownloadPreflight(
      enabled: _smartDownloadsEnabled,
      trackId: trackId,
      url: url,
      isDeviceTrack: isWzDeviceTrackId(trackId),
      isDeviceUrl: isWzDeviceUrl(url),
    );
    if (!preflight.allowed) {
      _recordSmartDownloadSkip(preflight.reason!);
      return;
    }

    await _cacheService.ensureInitialized();
    final cacheState = evaluateWzSmartDownloadCacheState(
      status: _cacheService.statusForTrack(trackId),
      alreadyInFlight: _autoCacheInFlight.contains(trackId),
    );
    if (!cacheState.allowed) {
      _recordSmartDownloadSkip(cacheState.reason!);
      return;
    }

    final cachedLibrary = await _cacheService.cachedLibrary();
    final capacity = evaluateWzSmartDownloadCapacity(
      cachedTrackCount: cachedLibrary.length,
      maxCachedTracks: _maxSmartDownloadCachedTracks,
    );
    if (!capacity.allowed) {
      _recordSmartDownloadSkip(capacity.reason!);
      return;
    }
    _autoCacheInFlight.add(trackId);
    _smartDownloadStartedCount += 1;
    _lastSmartDownloadTrackId = trackId;
    _lastSmartDownloadTitle = title;
    _lastSmartDownloadReason = reason;
    if (mounted) setState(() {});
    try {
      final ok = await _cacheService.downloadAndCache(
        trackId,
        url,
        metadata: CachedTrackMetadata(
          trackId: trackId,
          title: title,
          artistName: artistName,
          durationMs: durationMs,
          artworkUrl: artworkUrl,
          localFilePath: '',
          originalRemoteUrl: url,
          cachedAt: DateTime.now().millisecondsSinceEpoch,
          downloadSource: downloadSource,
          qualityLabel: qualityLabel,
          codec: codec,
          bitrateKbps: bitrateKbps,
        ),
      );
      _lastSmartDownloadResult = ok ? 'cached' : 'error';
      if (ok) {
        _smartDownloadCompletedCount += 1;
      } else {
        _smartDownloadFailedCount += 1;
      }
    } catch (error) {
      _lastSmartDownloadResult = 'error:${error.toString()}';
      _smartDownloadFailedCount += 1;
    } finally {
      _autoCacheInFlight.remove(trackId);
      unawaited(_refreshCacheStats());
      if (mounted) setState(() {});
    }
  }

  Future<void> _maybeAutoCacheCurrentTrack(
    CatalogTrackManifest manifest,
  ) async {
    if (manifest.trackId.isEmpty) return;
    if (isWzDeviceTrackId(manifest.trackId) ||
        isWzDeviceUrl(manifest.streamUrl)) {
      _lastSmartDownloadReason = 'device local track already local';
      if (mounted) setState(() => _smartDownloadSkippedCount += 1);
      return;
    }
    unawaited(
      _autoCacheTrack(
        trackId: manifest.trackId,
        url: manifest.streamUrl,
        title: manifest.title,
        artistName: manifest.artistName,
        durationMs: manifest.durationMs,
        artworkUrl: manifest.artworkUrl,
        qualityLabel: manifest.qualityLabel ?? 'unknown',
        codec: manifest.codec,
        bitrateKbps: manifest.bitrateKbps,
        reason: 'current_played',
        downloadSource: 'smart_current',
      ),
    );
  }

  Future<void> _maybeAutoCacheNextQueuedTrack() async {
    final next = _upNextQueueTrack;
    if (next == null) return;
    if (isWzDeviceCatalogTrack(next)) {
      _lastSmartDownloadReason = 'device local track already local';
      if (mounted) setState(() => _smartDownloadSkippedCount += 1);
      return;
    }
    final selection = choosePreferredAsset(next, _preferredAudioQuality);
    final selectedAsset = selection?.asset;
    final assetUrl = selectedAsset?.manifestUrl;
    if (assetUrl != null && assetUrl.isNotEmpty) {
      unawaited(
        _autoCacheTrack(
          trackId: next.trackId,
          url: assetUrl,
          title: next.title,
          artistName: next.artistName,
          durationMs: next.durationMs,
          artworkUrl: next.artworkUrl,
          reason: 'up_next: ${selection?.fallbackReason ?? 'quality unknown'}',
          downloadSource: 'smart_up_next',
          qualityLabel: selectedAsset?.qualityLabel ?? 'unknown',
          codec: selectedAsset?.codec,
          bitrateKbps: selectedAsset?.bitrateKbps,
        ),
      );
      return;
    }
    final client = CatalogClient(baseUrl: _apiBaseUrlController.text);
    try {
      final manifest = await client.fetchTrackManifest(trackId: next.trackId);
      final url2 = manifest.streamUrl;
      if (url2 != null && url2.isNotEmpty) {
        unawaited(
          _autoCacheTrack(
            trackId: manifest.trackId,
            url: url2,
            title: manifest.title,
            artistName: manifest.artistName,
            durationMs: manifest.durationMs,
            artworkUrl: manifest.artworkUrl,
            reason: 'up_next_fetched',
            downloadSource: 'smart_up_next',
            qualityLabel: manifest.qualityLabel ?? 'unknown',
            codec: manifest.codec,
            bitrateKbps: manifest.bitrateKbps,
          ),
        );
      }
    } catch (_) {
      _lastSmartDownloadReason = 'up-next manifest unavailable';
      if (mounted) setState(() => _smartDownloadSkippedCount += 1);
    } finally {
      client.close();
    }
  }

  CatalogTrackManifest? _qualityAwareManifestForTrack(
    String trackId,
    String fallbackReasonPrefix,
  ) {
    final track = _findTrack(_catalog, trackId);
    if (track == null) return null;
    final selection = choosePreferredAsset(track, _preferredAudioQuality);
    if (selection == null) return null;
    _lastQualityFallbackReason =
        '$fallbackReasonPrefix: ${selection.fallbackReason}';
    return CatalogTrackManifest(
      trackId: track.trackId,
      title: track.title,
      streamUrl: selection.asset.manifestUrl,
      artistId: track.artistId,
      artistName: track.artistName,
      durationMs: track.durationMs,
      artworkUrl: track.artworkUrl,
      assetId: selection.asset.assetId,
      qualityLabel: selection.asset.qualityLabel,
      codec: selection.asset.codec,
      bitrateKbps: selection.asset.bitrateKbps,
      sampleRateHz: selection.asset.sampleRateHz,
      bitDepth: selection.asset.bitDepth,
      fileSizeBytes: selection.asset.fileSizeBytes,
    );
  }

  Future<void> _loadCatalog({bool fallbackToDemo = false}) {
    return _runOperation(PlayerOperation.loadingCatalog, () async {
      final client = CatalogClient(baseUrl: _apiBaseUrlController.text);
      try {
        setState(() => _catalogStatus = 'Loading catalog...');
        ContentStatus? contentStatus;
        try {
          contentStatus = await client.fetchContentStatus();
        } catch (_) {
          contentStatus = null;
        }
        final catalog = await client.fetchCatalog();
        final restored = await _restoreSession(catalog.tracks);
        final preferred =
            _findTrack(catalog.tracks, restored?.currentTrackId) ??
            _findTrack(catalog.tracks, restored?.selectedTrackId) ??
            _findTrack(catalog.tracks, _selectedTrackId) ??
            (catalog.tracks.isEmpty ? null : catalog.tracks.first);
        final restoredQueue = restored == null
            ? const <CatalogTrackSummary>[]
            : resolveWzQueueFromSnapshot(
                catalogTracks: catalog.tracks,
                snapshot: restored,
              );
        final startupQueue = restoredQueue.isNotEmpty
            ? restoredQueue
                  .take(_initialVisibleTrackCount)
                  .toList(growable: false)
            : (preferred == null
                  ? const <CatalogTrackSummary>[]
                  : <CatalogTrackSummary>[preferred]);
        if (!mounted) return;
        setState(() {
          _catalog = catalog.tracks;
          _catalogTrackIds = catalog.tracks
              .map((track) => track.trackId)
              .toSet();
          _visibleTrackCount = _initialVisibleTrackCount;
          _filteredTrackCount = catalog.tracks.length;
          _invalidateCatalogMemos();
          _queue = _queue.isEmpty ? startupQueue : _queue;
          if (_queue.isEmpty && preferred != null)
            _queue = <CatalogTrackSummary>[preferred];
          _selectedTrackId = preferred?.trackId;
          _queueCurrentTrackId = restored?.currentTrackId ?? preferred?.trackId;
          _autoAdvanceEnabled =
              restored?.autoAdvanceEnabled ?? _autoAdvanceEnabled;
          _contentStatus = contentStatus;
          _catalogStatus = catalog.tracks.isEmpty
              ? 'Catalog is empty.'
              : (catalog.tracks.length > _defaultCatalogLimit
                    ? 'Large demo library loaded. Showing first $_initialVisibleTrackCount tracks.'
                    : contentStatus?.friendlyLabel ??
                          wzCatalogModeLabel(
                            catalog.contentMode,
                            catalog.tracks.length,
                          ));
          _queueStatus = restored == null
              ? 'Queue ready for selected track.'
              : 'Queue restored from previous session.';
          _sessionStatus = restored == null
              ? 'No saved queue yet.'
              : 'Recovered ${_queue.length} queued tracks.';
          _offlineLibraryMode = false;
        });
        if (preferred == null)
          throw const FormatException(
            'Catalog API returned no playable tracks',
          );
        await _loadManifestAndNativeTrack(preferred.trackId, client: client);
        unawaited(_saveSession());
      } catch (error) {
        if (!mounted) return;
        final offlineLibrary = await _cacheService.cachedLibrary();
        if (offlineLibrary.isNotEmpty) {
          final offlineTracks = offlineLibrary
              .map(
                (entry) => CatalogTrackSummary(
                  trackId: entry.trackId,
                  title: entry.title,
                  artistId: null,
                  artistName: entry.artistName,
                  durationMs: entry.durationMs,
                  artworkUrl: entry.artworkUrl,
                  primaryAsset: CatalogTrackAssetSummary(
                    assetId: 'cached-${entry.trackId}',
                    manifestUrl: entry.originalRemoteUrl,
                    qualityLabel: entry.qualityLabel,
                    codec: entry.codec,
                    bitrateKbps: entry.bitrateKbps,
                  ),
                ),
              )
              .toList(growable: false);
          setState(() {
            _lastError = null;
            _contentStatus = null;
            _catalog = offlineTracks;
            _catalogTrackIds = offlineTracks
                .map((track) => track.trackId)
                .toSet();
            _visibleTrackCount = _initialVisibleTrackCount;
            _filteredTrackCount = offlineTracks.length;
            _invalidateCatalogMemos();
            _queue = offlineTracks
                .take(_initialVisibleTrackCount)
                .toList(growable: false);
            _selectedTrackId = offlineTracks.first.trackId;
            _queueCurrentTrackId = offlineTracks.first.trackId;
            _catalogStatus =
                'Catalog unavailable. Showing offline cached library.';
            _queueStatus =
                'Offline cache available. Choose a cached track to play.';
            _sessionStatus =
                '${offlineTracks.length} cached tracks available offline.';
            _offlineCachedTrackCount = offlineLibrary.length;
            _offlineLibraryAvailable = true;
            _offlineLibraryMode = true;
            _lastOfflineLibraryStatus = 'Offline cached library loaded.';
          });
        } else {
          setState(() {
            _lastError = null;
            _catalogStatus = fallbackToDemo
                ? 'Catalog unavailable. Using local demo track.'
                : WaveZeroReleaseCopy.catalogUnavailable;
            _contentStatus = null;
            _offlineCachedTrackCount = 0;
            _offlineLibraryAvailable = false;
            _offlineLibraryMode = false;
            _lastOfflineLibraryStatus = 'Offline library empty.';
          });
          if (fallbackToDemo) {
            await widget.playbackBridge.loadTrack(
              title: waveZeroTestTrack.title,
              url: waveZeroTestTrack.url,
            );
            await widget.playbackBridge.updateMediaNotificationMetadata(
              NotificationTrackSnapshot(
                title: waveZeroTestTrack.title,
                artistName: 'WaveZero',
                url: waveZeroTestTrack.url,
                source: 'manual',
              ),
            );
          }
        }
      } finally {
        client.close();
      }
    });
  }

  Future<QueueSessionSnapshot?> _restoreSession(
    List<CatalogTrackSummary> catalogTracks,
  ) async {
    if (_sessionRestored) return null;
    _sessionRestored = true;
    final snapshot = await widget.sessionStore.load();
    _sessionRecoveryMs ??= _elapsedSince(_sessionRecoveryStartedAtMs);
    if (snapshot == null) return null;
    return sanitizeWzQueueSessionSnapshot(
      catalogTracks: catalogTracks,
      snapshot: snapshot,
    );
  }

  int? _elapsedSince(int? startedAtMs) {
    if (startedAtMs == null) return null;
    return DateTime.now().millisecondsSinceEpoch - startedAtMs;
  }

  int _libraryAddedRank(CatalogTrackSummary track) {
    final cached = _cachedMetadataForTrack(track);
    if (cached != null) return cached.cachedAt;
    if (isWzDeviceCatalogTrack(track)) {
      final deviceTrack = wzFindDeviceTrackById(_deviceMusicTracks, track.trackId);
      if (deviceTrack != null) return wzDeviceTrackAddedRank(deviceTrack);
      return _deviceMusicImportedAtMs ?? 0;
    }
    return 0;
  }

  CachedTrackMetadata? _cachedMetadataForTrack(CatalogTrackSummary track) {
    for (final entry in _cachedLibrary) {
      if (entry.trackId == track.trackId) return entry;
    }
    return null;
  }

  Future<void> _saveSession() {
    return widget.sessionStore.save(
      QueueSessionSnapshot(
        queueTrackIds: _queue
            .map((track) => track.trackId)
            .toList(growable: false),
        currentTrackId: _queueCurrentTrackId,
        selectedTrackId: _selectedTrackId,
        autoAdvanceEnabled: _autoAdvanceEnabled,
      ),
    );
  }

  DeviceMusicTrack? _findDeviceTrack(String? trackId) {
    if (trackId == null) return null;
    for (final track in _deviceMusicTracks) {
      if (track.trackId == trackId) return track;
    }

    for (final entry in _listeningHistory) {
      if (entry.trackId != trackId) continue;
      final restored = wzDeviceTrackFromHistory(entry);
      if (restored != null) return restored;
    }
    return null;
  }

  void _adoptPlaybackContextForTrackId(String trackId) {
    if (!mounted ||
        trackId.isEmpty ||
        _queue.any((track) => track.trackId == trackId)) {
      return;
    }

    final context = wzPlaybackContextForTrack(
      preferredTracks: _filteredCatalog,
      fallbackTracks: _resolvableLibraryTracks,
      currentTrackId: trackId,
      maxTracks: _initialVisibleTrackCount,
    );
    if (context.isEmpty) return;

    setState(() {
      _queue = context;
      _queueCurrentTrackId = trackId;
      _queueStatus = 'Playing from your music.';
      _sessionStatus = 'Session saved.';
    });
    unawaited(_saveSession());
    unawaited(_pushNotificationQueueSnapshot());
  }

  Future<void> _loadDeviceMusicTrack(
    DeviceMusicTrack track, {
    bool autoPlay = false,
    PlayerOperation operation = PlayerOperation.loadingTrack,
    String? status,
  }) {
    return _runOperation(operation, () async {
      _adoptPlaybackContextForTrackId(track.trackId);
      await _clearNativeNextPrebuffer();
      if (!mounted) return;
      final manifest = wzDeviceManifest(track);
      _titleController.text = manifest.title;
      _urlController.text = manifest.streamUrl;
      setState(() {
        _manifest = manifest;
        _selectedTrackId = manifest.trackId;
        _queueCurrentTrackId = manifest.trackId;
        _lastAutoAdvanceTrackId = manifest.trackId;
        _currentAssetUrl = manifest.streamUrl;
        _currentCachedQuality = null;
        _catalogStatus =
            status ?? 'Loaded device music track: ${manifest.title}';
        _lastQualityFallbackReason =
            'device music: using MediaStore ${manifest.qualityLabel ?? 'unknown'} metadata';
        _lastSmartDownloadReason = 'device local track already local';
      });
      await widget.playbackBridge.loadTrack(
        title: manifest.title,
        url: manifest.streamUrl,
      );
      await _pushNotificationMetadata(
        manifest,
        url: manifest.streamUrl,
        source: 'device',
      );
      unawaited(
        _recordListeningHistory(
          _historySnapshotForManifest(
            manifest,
            source: WzListeningHistorySource.device,
            playableUrl: manifest.streamUrl,
          ),
        ),
      );
      if (autoPlay) {
        await widget.playbackBridge.play();
        unawaited(_maybeAutoCacheNextQueuedTrack());
      }
      unawaited(_saveSession());
      unawaited(_updatePredictivePreloadCandidate());
    });
  }

  Future<void> _loadCatalogTrack({
    String? trackId,
    bool autoPlay = false,
    PlayerOperation operation = PlayerOperation.loadingTrack,
    String? status,
    CatalogTrackManifest? prefetchedManifest,
  }) {
    unawaited(_saveCurrentHistoryPosition());
    final id =
        trackId ??
        _selectedTrackId ??
        (_catalog.isNotEmpty ? _catalog.first.trackId : null);
    if (id == null) return Future<void>.value();
    _adoptPlaybackContextForTrackId(id);
    final deviceTrack = _findDeviceTrack(id);
    if (deviceTrack != null)
      return _loadDeviceMusicTrack(
        deviceTrack,
        autoPlay: autoPlay,
        operation: operation,
        status: status,
      );
    CloudVaultTrack? cloudTrack;
    for (final candidate in _cloudVaultTracks) {
      if (candidate.cloudTrackId == id) {
        cloudTrack = candidate;
        break;
      }
    }
    if (cloudTrack != null)
      return _playCloudVaultTrack(cloudTrack, autoPlay: autoPlay);
    return _runOperation(operation, () async {
      final client = CatalogClient(baseUrl: _apiBaseUrlController.text);
      try {
        await _loadManifestAndNativeTrack(
          id,
          client: client,
          autoPlay: autoPlay,
          status: status,
          prefetchedManifest: prefetchedManifest,
        );
        unawaited(_saveSession());
      } finally {
        client.close();
      }
    });
  }

  Future<void> _loadManifestAndNativeTrack(
    String trackId, {
    required CatalogClient client,
    bool autoPlay = false,
    String? status,
    CatalogTrackManifest? prefetchedManifest,
  }) async {
    if (!mounted) return;
    await _clearNativeNextPrebuffer();
    if (!mounted) return;
    setState(() {
      _catalogStatus = 'Loading catalog manifest...';
      _selectedTrackId = trackId;
      _queueCurrentTrackId = trackId;
      _lastAutoAdvanceTrackId = trackId;
    });
    CatalogTrackManifest manifest;
    final qualityAwareManifest = _qualityAwareManifestForTrack(
      trackId,
      'playback',
    );
    if (prefetchedManifest?.trackId == trackId) {
      manifest = prefetchedManifest!;
      _lastQualityFallbackReason =
          'playback: using prefetched ${manifest.qualityLabel ?? 'unknown'} asset';
    } else if (qualityAwareManifest != null) {
      manifest = qualityAwareManifest;
    } else {
      final cachedMetadata = await _cacheService.cachedTrackById(trackId);
      if (_isOfflineLibraryMode && cachedMetadata != null) {
        manifest = CatalogTrackManifest(
          trackId: cachedMetadata.trackId,
          title: cachedMetadata.title,
          streamUrl: cachedMetadata.originalRemoteUrl,
          artistId: null,
          artistName: cachedMetadata.artistName,
          durationMs: cachedMetadata.durationMs,
          artworkUrl: cachedMetadata.artworkUrl,
          qualityLabel: cachedMetadata.qualityLabel,
          codec: cachedMetadata.codec,
          bitrateKbps: cachedMetadata.bitrateKbps,
        );
        _lastQualityFallbackReason =
            'offline cache: using remembered ${cachedMetadata.qualityLabel} quality';
        if (mounted)
          setState(
            () => _catalogStatus =
                'Loaded offline cached track: ${manifest.title}',
          );
      } else {
        try {
          manifest = await client.fetchTrackManifest(trackId: trackId);
          _lastQualityFallbackReason =
              'catalog manifest: API primary asset used';
        } catch (error) {
          if (cachedMetadata != null) {
            manifest = CatalogTrackManifest(
              trackId: cachedMetadata.trackId,
              title: cachedMetadata.title,
              streamUrl: cachedMetadata.originalRemoteUrl,
              artistId: null,
              artistName: cachedMetadata.artistName,
              durationMs: cachedMetadata.durationMs,
              artworkUrl: cachedMetadata.artworkUrl,
              qualityLabel: cachedMetadata.qualityLabel,
              codec: cachedMetadata.codec,
              bitrateKbps: cachedMetadata.bitrateKbps,
            );
            _lastQualityFallbackReason =
                'offline cache fallback: using remembered ${cachedMetadata.qualityLabel} quality';
            if (mounted)
              setState(
                () => _catalogStatus =
                    'Loaded offline cached track: ${manifest.title}',
              );
          } else {
            rethrow;
          }
        }
      }
    }
    if (!mounted) return;
    _titleController.text = manifest.title;
    _urlController.text = manifest.streamUrl;
    setState(() {
      _manifest = manifest;
      _selectedTrackId = manifest.trackId;
      _queueCurrentTrackId = manifest.trackId;
      _currentAssetUrl = manifest.streamUrl;
      _currentCachedQuality = null;
      _catalogStatus =
          status ??
          (_catalogStatus.startsWith('Loaded offline')
              ? _catalogStatus
              : 'Loaded from catalog API: ${manifest.title}');
    });
    final cachedMetadata = await _cacheService.cachedTrackById(
      manifest.trackId,
    );
    final resolvedUrl = await _cacheService.cachedOrRemoteUrlForAsset(
      trackId: manifest.trackId,
      remoteUrl: manifest.streamUrl,
      qualityLabel: manifest.qualityLabel,
    );
    if (mounted && resolvedUrl.startsWith('file://'))
      setState(
        () => _currentCachedQuality = cachedMetadata?.qualityLabel ?? 'unknown',
      );
    await widget.playbackBridge.loadTrack(
      title: manifest.title,
      url: resolvedUrl,
    );
    final historySource = resolvedUrl.startsWith('file://')
        ? WzListeningHistorySource.cached
        : WzListeningHistorySource.api;
    await _pushNotificationMetadata(
      manifest,
      url: resolvedUrl,
      source: historySource.name,
    );
    unawaited(
      _recordListeningHistory(
        _historySnapshotForManifest(
          manifest,
          source: historySource,
          playableUrl: resolvedUrl,
        ),
      ),
    );
    unawaited(_refreshCacheStats());
    if (autoPlay) await widget.playbackBridge.play();
    if (_nextTapStartedAtMs != null &&
        _queueCurrentTrackId == manifest.trackId) {
      setState(() {
        _nextTapToAudioMs = null;
        _nextPreparedBeforePlay = false;
      });
    }
    unawaited(_updatePredictivePreloadCandidate());
    if (autoPlay || _metrics.isPlaying) {
      unawaited(_maybeAutoCacheCurrentTrack(manifest));
      unawaited(_maybeAutoCacheNextQueuedTrack());
    }
  }

  void _clearNextPlaybackAttemptMetrics() {
    _nextTapStartedAtMs = null;
    _nextTapToAudioMs = null;
    _nextPreparedBeforePlay = false;
  }

  void _clearFlutterPrebufferState({bool invalidateInFlight = true}) {
    if (invalidateInFlight) _prefetchGeneration++;
    _prefetchedTrackId = null;
    _prefetchedTrackTitle = null;
    _prefetchedManifest = null;
    _prefetchInFlight = false;
    _manifestPrefetched = false;
    _smartQueueCandidateTrackId = null;
    _smartQueueReason = SmartQueueReason.queueEmpty;
    _audioPreparedBeforeNext = false;
    _nextPreparedBeforePlay = false;
  }

  Future<void> _clearNativeNextPrebuffer({
    bool clearFlutterState = true,
  }) async {
    await widget.playbackBridge.clearNextTrackPrebuffer();
    if (!mounted || !clearFlutterState) return;
    setState(() => _clearFlutterPrebufferState());
  }

  void _setPrefetchEnabled(bool value) {
    setState(() {
      _prefetchEnabled = value;
      if (!value) {
        _clearFlutterPrebufferState();
        _smartQueueReason = SmartQueueReason.smartPreloadOff;
      }
      _queueStatus = value
          ? 'Smart preload enabled.'
          : 'Smart preload disabled.';
    });
    if (value) {
      unawaited(_updatePredictivePreloadCandidate());
    } else {
      unawaited(
        _clearNativeNextPrebuffer().then((_) {
          if (mounted)
            setState(
              () => _smartQueueReason = SmartQueueReason.smartPreloadOff,
            );
        }),
      );
    }
  }

  Future<void> _updatePredictivePreloadCandidate() async {
    final decision = _smartQueueDecision();
    final candidate = decision.candidate;
    if (!mounted) return;
    setState(() {
      _smartQueueCandidateTrackId = candidate?.trackId;
      _smartQueueReason = decision.reason;
    });

    if (candidate == null) {
      await _clearNativeNextPrebuffer();
      if (!mounted) return;
      setState(() {
        _smartQueueCandidateTrackId = null;
        _smartQueueReason = decision.reason;
      });
      return;
    }

    final nativeCandidateId = _metrics.nativePrebufferTrackId;
    final sameFlutterCandidate = _prefetchedTrackId == candidate.trackId;
    final sameNativeCandidate = nativeCandidateId == candidate.trackId;
    if (decision.reason == SmartQueueReason.alreadyPrepared ||
        (sameFlutterCandidate &&
            (_prefetchInFlight ||
                (_prefetchedManifest != null && sameNativeCandidate))))
      return;

    final previousNativeCandidateId = nativeCandidateId ?? _prefetchedTrackId;
    if (previousNativeCandidateId != null &&
        previousNativeCandidateId != candidate.trackId) {
      await _clearNativeNextPrebuffer();
      final nextDecision = _smartQueueDecision();
      if (!mounted ||
          !nextDecision.hasCandidate ||
          nextDecision.candidateTrackId != candidate.trackId)
        return;
      setState(() {
        _smartQueueCandidateTrackId = candidate.trackId;
        _smartQueueReason = SmartQueueReason.candidateChanged;
      });
    }

    final generation = ++_prefetchGeneration;
    setState(() {
      _prefetchInFlight = true;
      _prefetchedTrackId = candidate.trackId;
      _prefetchedTrackTitle = candidate.title;
      _prefetchedManifest = null;
      _manifestPrefetched = false;
      _smartQueueCandidateTrackId = candidate.trackId;
      _audioPreparedBeforeNext = false;
    });

    final client = CatalogClient(baseUrl: _apiBaseUrlController.text);
    try {
      final manifest =
          _qualityAwareManifestForTrack(candidate.trackId, 'preload') ??
          await client.fetchTrackManifest(trackId: candidate.trackId);
      final latestDecision = _smartQueueDecision();
      if (!mounted ||
          generation != _prefetchGeneration ||
          !latestDecision.hasCandidate ||
          latestDecision.candidateTrackId != candidate.trackId)
        return;
      setState(() {
        _prefetchedTrackId = manifest.trackId;
        _prefetchedTrackTitle = manifest.title;
        _prefetchedManifest = manifest;
        _prefetchInFlight = false;
        _manifestPrefetched = true;
        _smartQueueCandidateTrackId = manifest.trackId;
        _smartQueueReason = latestDecision.reason;
        _audioPreparedBeforeNext = false;
      });
      try {
        await widget.playbackBridge.prepareNextTrack(
          trackId: manifest.trackId,
          title: manifest.title,
          url: manifest.streamUrl,
        );
      } catch (error) {
        if (!mounted || generation != _prefetchGeneration) return;
        await _clearNativeNextPrebuffer();
      }
    } catch (error) {
      if (!mounted || generation != _prefetchGeneration) return;
      setState(() {
        _prefetchInFlight = false;
        _manifestPrefetched = false;
        _audioPreparedBeforeNext = false;
      });
      await _clearNativeNextPrebuffer();
    } finally {
      client.close();
    }
  }

  Future<void> _loadManualTrack() {
    return _runOperation(PlayerOperation.loadingManualTrack, () async {
      await _clearNativeNextPrebuffer();
      final title = _titleController.text.trim().isEmpty
          ? waveZeroTestTrack.title
          : _titleController.text.trim();
      final url = _urlController.text.trim();
      await widget.playbackBridge.loadTrack(title: title, url: url);
      await widget.playbackBridge.updateMediaNotificationMetadata(
        NotificationTrackSnapshot(
          title: title,
          artistName: 'WaveZero',
          url: url,
          source: 'manual',
        ),
      );
      if (mounted) setState(() => _catalogStatus = 'Manual track loaded.');
    });
  }

  Future<void> _playPause() {
    return _runOperation(PlayerOperation.playbackCommand, () async {
      if (_metrics.isPlaying) {
        await _saveCurrentHistoryPosition();
        await widget.playbackBridge.pause();
      } else {
        if (_lastStopAtMs != null) {
          setState(() {
            _stopRecoveryPlayStartedAtMs =
                DateTime.now().millisecondsSinceEpoch;
            _stopToPlayRecoveryMs = null;
          });
        }
        await widget.playbackBridge.play();
      }
    });
  }

  Future<void> _stop() =>
      _runOperation(PlayerOperation.playbackCommand, () async {
        await _saveCurrentHistoryPosition();
        await widget.playbackBridge.stop();
        if (!mounted) return;
        setState(() {
          _lastStopAtMs = DateTime.now().millisecondsSinceEpoch;
          _stopRecoveryPlayStartedAtMs = null;
          _stopToPlayRecoveryMs = null;
          _clearNextPlaybackAttemptMetrics();
          _clearFlutterPrebufferState();
        });
      });

  Future<void> _retry() =>
      _runOperation(PlayerOperation.playbackCommand, () async {
        await widget.playbackBridge.retry();
        if (!mounted) return;
        setState(() => _clearFlutterPrebufferState());
      });

  Future<void> _seekTo(double positionMs) =>
      _runOperation(PlayerOperation.seeking, () async {
        final target = positionMs.round();
        await widget.playbackBridge.seekTo(target);
        final trackId =
            _manifest?.trackId ?? _metrics.currentTrackId ?? _selectedTrackId;
        if (trackId != null && trackId.isNotEmpty) {
          final next = await _listeningHistoryService.updatePosition(
            trackId,
            positionMs: target,
            durationMs: _metrics.durationMs ?? _manifest?.durationMs,
          );
          if (mounted) setState(() => _listeningHistory = next);
        }
      });

  Future<void> _copyMetrics() {
    return _runOperation(PlayerOperation.copyingMetrics, () async {
      final latest = await widget.playbackBridge.metricsSnapshot();
      if (!mounted) return;
      setState(() => _metrics = latest);
      await Clipboard.setData(ClipboardData(text: latest.toDisplayText()));
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Metrics copied')));
    }, refreshAfter: false);
  }

  Future<void> _toggleCache(CatalogTrackSummary track) async {
    if (_operation != PlayerOperation.idle) return;
    final selection = choosePreferredAsset(track, _preferredAudioQuality);
    final selectedAsset = selection?.asset;
    final assetUrl = selectedAsset?.manifestUrl;
    if (assetUrl == null || assetUrl.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Track is not available right now')),
      );
      return;
    }
    if (!_operationController.tryBegin(PlayerOperation.loadingTrack)) return;
    setState(() {});
    try {
      final ok = await _cacheService.downloadAndCache(
        track.trackId,
        assetUrl,
        metadata: CachedTrackMetadata(
          trackId: track.trackId,
          title: track.title,
          artistName: track.artistName,
          durationMs: track.durationMs,
          artworkUrl: track.artworkUrl,
          localFilePath: '',
          originalRemoteUrl: assetUrl,
          cachedAt: DateTime.now().millisecondsSinceEpoch,
          downloadSource: 'manual',
          qualityLabel: selectedAsset?.qualityLabel ?? 'unknown',
          codec: selectedAsset?.codec,
          bitrateKbps: selectedAsset?.bitrateKbps,
          license: track.license,
        ),
      );
      await _refreshCacheStats();
      if (!mounted) return;
      _lastQualityFallbackReason =
          'manual cache: ${selection?.fallbackReason ?? 'quality unknown'}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Downloaded ${track.title} (${wzProductQualityLabel(selectedAsset?.qualityLabel ?? 'unknown')})'
                : 'Download failed for ${track.title}',
          ),
        ),
      );
    } finally {
      if (mounted) setState(_operationController.end);
    }
  }

  Future<void> _deleteCachedTrack(CachedTrackMetadata track) async {
    if (_operation != PlayerOperation.idle) return;
    final messenger = ScaffoldMessenger.of(context);
    if (!_operationController.tryBegin(PlayerOperation.loadingCatalog)) return;
    setState(() {});
    try {
      final ok = await _cacheService.deleteCachedTrack(track.trackId);
      _lastCacheDeleteResult = ok
          ? 'removed:${track.trackId}'
          : 'remove failed:${track.trackId}';
      await _refreshCacheStats();
      _refreshOfflineLibraryIfNeeded();
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            ok ? 'Removed from downloads' : 'Could not remove ${track.title}',
          ),
        ),
      );
    } finally {
      if (mounted) setState(_operationController.end);
    }
  }

  void _refreshOfflineLibraryIfNeeded() {
    if (!_offlineLibraryMode) return;
    final offlineTracks = _cachedLibrary
        .map(
          (entry) => CatalogTrackSummary(
            trackId: entry.trackId,
            title: entry.title,
            artistId: null,
            artistName: entry.artistName,
            durationMs: entry.durationMs,
            artworkUrl: entry.artworkUrl,
            primaryAsset: CatalogTrackAssetSummary(
              assetId: 'cached-${entry.trackId}',
              manifestUrl: entry.originalRemoteUrl,
              qualityLabel: entry.qualityLabel,
              codec: entry.codec,
              bitrateKbps: entry.bitrateKbps,
            ),
            license: entry.license,
          ),
        )
        .toList(growable: false);
    if (!mounted) return;
    setState(() {
      _catalog = offlineTracks;
      _catalogTrackIds = offlineTracks.map((track) => track.trackId).toSet();
      _visibleTrackCount = _initialVisibleTrackCount;
      _filteredTrackCount = offlineTracks.length;
      _invalidateCatalogMemos();
      _queue = offlineTracks
          .take(_initialVisibleTrackCount)
          .toList(growable: false);
      if (!offlineTracks.any((track) => track.trackId == _selectedTrackId))
        _selectedTrackId = offlineTracks.isEmpty
            ? null
            : offlineTracks.first.trackId;
      if (!offlineTracks.any((track) => track.trackId == _queueCurrentTrackId))
        _queueCurrentTrackId = _selectedTrackId;
      _catalogStatus = offlineTracks.isEmpty
          ? 'Offline library is empty.'
          : 'Offline cached library refreshed.';
      _queueStatus = offlineTracks.isEmpty
          ? 'Queue cleared.'
          : 'Offline cache available. Choose a cached track to play.';
    });
  }

  Future<void> _clearCache() async {
    if (_operation != PlayerOperation.idle) return;
    if (!_operationController.tryBegin(PlayerOperation.loadingCatalog)) return;
    setState(() {});
    try {
      await _cacheService.clearCache();
      _lastCacheDeleteResult = 'storage is clear';
      await _refreshCacheStats();
      _refreshOfflineLibraryIfNeeded();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Downloads cleared')));
    } finally {
      if (mounted) setState(_operationController.end);
    }
  }

  Future<void> _resetMetrics() => _runOperation(
    PlayerOperation.resettingMetrics,
    widget.playbackBridge.resetMetrics,
  );

  void _addToQueue(CatalogTrackSummary track) {
    final mutation = addWzQueueTrack(
      queue: _queue,
      track: track,
      currentTrackId: _queueCurrentTrackId,
    );
    setState(() {
      _queue = mutation.queue;
      _queueCurrentTrackId = mutation.currentTrackId;
      _queueStatus = mutation.alreadyPresent
          ? '${track.title} is already in queue.'
          : '${track.title} added to queue.';
      _sessionStatus = 'Session saved.';
    });
    unawaited(_saveSession());
    unawaited(_pushNotificationQueueSnapshot());
    unawaited(_updatePredictivePreloadCandidate());
    unawaited(_maybeAutoCacheNextQueuedTrack());
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          mutation.alreadyPresent ? 'Already in Queue' : 'Added to Queue',
        ),
      ),
    );
  }

  void _moveQueueTrack(CatalogTrackSummary track, int delta) {
    if (_queueDisabled) return;
    final mutation = moveWzQueueTrack(
      queue: _queue,
      trackId: track.trackId,
      delta: delta,
    );
    if (!mutation.changed) return;
    setState(() {
      _queue = mutation.queue;
      _queueStatus = '${track.title} moved ${delta < 0 ? 'up' : 'down'}.';
      _sessionStatus = 'Session saved.';
    });
    unawaited(_saveSession());
    unawaited(_pushNotificationQueueSnapshot());
    unawaited(_updatePredictivePreloadCandidate());
    unawaited(_maybeAutoCacheNextQueuedTrack());
  }

  void _playTrackNext(CatalogTrackSummary track) {
    if (_queueDisabled) return;
    final mutation = moveWzQueueTrackNext(
      queue: _queue,
      trackId: track.trackId,
      resolvedCurrentIndex: _queueIndex,
      currentTrackId: _queueCurrentTrackId,
    );
    if (!mutation.changed) return;
    setState(() {
      _queue = mutation.queue;
      _queueStatus = '${track.title} will play next.';
      _sessionStatus = 'Session saved.';
    });
    unawaited(_saveSession());
    unawaited(_pushNotificationQueueSnapshot());
    unawaited(_updatePredictivePreloadCandidate());
    unawaited(_maybeAutoCacheNextQueuedTrack());
  }

  void _removeFromQueue(CatalogTrackSummary track) {
    if (_queueDisabled) return;
    final mutation = removeWzQueueTrack(
      queue: _queue,
      trackId: track.trackId,
      currentTrackId: _queueCurrentTrackId,
    );
    setState(() {
      _queue = mutation.queue;
      _queueCurrentTrackId = mutation.currentTrackId;
      if (_queue.isEmpty) {
        _queueStatus = 'Queue cleared.';
      } else if (mutation.wasCurrent) {
        _queueStatus =
            'Removed current track. Queue moved to ${mutation.currentTrack!.title}.';
      } else {
        _queueStatus = '${track.title} removed from queue.';
      }
      _sessionStatus = 'Session saved.';
    });
    unawaited(_saveSession());
    unawaited(_pushNotificationQueueSnapshot());
    unawaited(_updatePredictivePreloadCandidate());
    unawaited(_maybeAutoCacheNextQueuedTrack());
  }

  void _clearQueue() {
    if (_queueDisabled) return;
    setState(() {
      _queue = const [];
      _queueCurrentTrackId = null;
      _lastAutoAdvanceTrackId = null;
      _queueStatus = 'Queue cleared.';
      _sessionStatus = 'Session cleared.';
    });
    unawaited(widget.sessionStore.clear());
    unawaited(_pushNotificationQueueSnapshot());
    unawaited(_updatePredictivePreloadCandidate());
    unawaited(_maybeAutoCacheNextQueuedTrack());
  }

  Future<void> _playQueueTrack(
    CatalogTrackSummary track, {
    bool autoStart = false,
    QueueAdvanceSource source = QueueAdvanceSource.manual,
  }) async {
    final operation = source == QueueAdvanceSource.auto
        ? PlayerOperation.autoAdvance
        : PlayerOperation.queueAdvance;
    final prefetchHit =
        _prefetchEnabled &&
        _prefetchedTrackId == track.trackId &&
        _prefetchedManifest != null;
    final prefetchedManifest = prefetchHit ? _prefetchedManifest : null;
    final status = switch (source) {
      QueueAdvanceSource.auto => 'Auto-advanced to ${track.title}.',
      QueueAdvanceSource.next =>
        prefetchHit
            ? 'Instant Next manifest hit: ${track.title}.'
            : 'Skipped to next: ${track.title}.',
      QueueAdvanceSource.previous => 'Returned to previous: ${track.title}.',
      QueueAdvanceSource.shuffle => 'Shuffle picked: ${track.title}.',
      QueueAdvanceSource.manual => 'Queue selected: ${track.title}.',
    };
    if (source == QueueAdvanceSource.auto)
      setState(() => _autoAdvanceCount += 1);
    if (source == QueueAdvanceSource.next ||
        source == QueueAdvanceSource.auto) {
      setState(() {
        _lastPrefetchHit = prefetchHit;
        if (prefetchHit) {
          _prefetchHitCount += 1;
        } else {
          _prefetchMissCount += 1;
        }
        _nextTapStartedAtMs = autoStart
            ? DateTime.now().millisecondsSinceEpoch
            : null;
        _nextTapToAudioMs = null;
        _audioPreparedBeforeNext =
            _metrics.nativePrebufferTrackId == track.trackId &&
            _metrics.nativePrebufferReady;
        _nextPreparedBeforePlay = false;
      });
    }
    setState(() {
      _queueCurrentTrackId = track.trackId;
      _queueStatus = status;
      _sessionStatus = 'Session saved.';
    });
    if (source == QueueAdvanceSource.next ||
        source == QueueAdvanceSource.auto) {
      final preparedManifest = prefetchedManifest;
      final canAttemptPreparedHandoff =
          autoStart &&
          _prefetchEnabled &&
          preparedManifest != null &&
          _metrics.nativePrebufferReady &&
          _metrics.nativePrebufferTrackId == track.trackId;
      if (canAttemptPreparedHandoff) {
        final usedPreparedPath = source == QueueAdvanceSource.auto
            ? await widget.playbackBridge.playPreparedAutoAdvanceTrackIfReady(
                trackId: preparedManifest.trackId,
                title: preparedManifest.title,
                url: preparedManifest.streamUrl,
              )
            : await widget.playbackBridge.playPreparedNextTrackIfReady(
                trackId: preparedManifest.trackId,
                title: preparedManifest.title,
                url: preparedManifest.streamUrl,
              );
        if (usedPreparedPath) {
          await _finishPreparedQueueHandoff(
            manifest: preparedManifest,
            status: source == QueueAdvanceSource.auto
                ? 'Prepared auto-advance handoff: ${preparedManifest.title}.'
                : 'Prepared Next handoff: ${preparedManifest.title}.',
          );
          return;
        }
      } else if (source == QueueAdvanceSource.auto) {
        await widget.playbackBridge.recordAutoAdvancePreparedFallback(
          trackId: track.trackId,
        );
      } else {
        await widget.playbackBridge.recordNextTrackPrebufferOutcome(
          trackId: track.trackId,
          usedPreparedPath: false,
        );
      }
    }
    await _loadCatalogTrack(
      trackId: track.trackId,
      autoPlay: autoStart,
      operation: operation,
      status: status,
      prefetchedManifest: prefetchedManifest,
    );
  }

  Future<void> _finishPreparedQueueHandoff({
    required CatalogTrackManifest manifest,
    required String status,
  }) async {
    if (!mounted) return;
    _titleController.text = manifest.title;
    _urlController.text = manifest.streamUrl;
    setState(() {
      _manifest = manifest;
      _selectedTrackId = manifest.trackId;
      _queueCurrentTrackId = manifest.trackId;
      _queueStatus = status;
      _prefetchedTrackId = null;
      _prefetchedTrackTitle = null;
      _prefetchedManifest = null;
      _manifestPrefetched = false;
      _audioPreparedBeforeNext = false;
      _nextPreparedBeforePlay = true;
    });
    final historySource = manifest.streamUrl.startsWith('file://')
        ? WzListeningHistorySource.cached
        : WzListeningHistorySource.api;
    await _pushNotificationMetadata(
      manifest,
      url: manifest.streamUrl,
      source: historySource.name,
    );
    unawaited(
      _recordListeningHistory(
        _historySnapshotForManifest(
          manifest,
          source: historySource,
          playableUrl: manifest.streamUrl,
        ),
      ),
    );
    await _refreshMetrics(allowAutoAdvance: false);
    unawaited(_saveSession());
    unawaited(_updatePredictivePreloadCandidate());
    unawaited(_maybeAutoCacheCurrentTrack(manifest));
    unawaited(_maybeAutoCacheNextQueuedTrack());
  }

  Future<bool> _playRandomQueueTrack({
    bool autoStart = false,
    QueueAdvanceSource source = QueueAdvanceSource.shuffle,
  }) async {
    if (_queue.length <= 1) return false;
    final currentId =
        _currentQueueTrack?.trackId ?? _queueCurrentTrackId ?? _selectedTrackId;
    final candidates = _queue
        .where((track) => track.trackId != currentId)
        .toList(growable: false);
    if (candidates.isEmpty) return false;
    final track = candidates[math.Random().nextInt(candidates.length)];
    await _playQueueTrack(track, autoStart: autoStart, source: source);
    if (mounted && source == QueueAdvanceSource.shuffle)
      setState(() => _queueStatus = 'Shuffle picked: ${track.title}.');
    return true;
  }

  Future<void> _playNext({
    bool autoStart = false,
    QueueAdvanceSource source = QueueAdvanceSource.next,
    bool allowShuffle = true,
  }) async {
    if (allowShuffle &&
        _shuffleEnabled &&
        await _playRandomQueueTrack(
          autoStart: autoStart,
          source: QueueAdvanceSource.shuffle,
        ))
      return;
    final index = _queueIndex;
    if (index < 0 || index >= _queue.length - 1) return;
    await _playQueueTrack(
      _queue[index + 1],
      autoStart: autoStart,
      source: source,
    );
  }

  Future<void> _playPrevious({bool autoStart = false}) async {
    final index = _queueIndex;
    if (index <= 0) return;
    await _playQueueTrack(
      _queue[index - 1],
      autoStart: autoStart,
      source: QueueAdvanceSource.previous,
    );
  }

  Future<void> _showQueueSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x55788792),
      builder: (sheetContext) => DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.42,
        maxChildSize: 0.94,
        expand: false,
        builder: (context, scrollController) => ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(38)),
          child: Material(
            color: const Color(0xFFF8FAFC),
            child: StatefulBuilder(
              builder: (context, refreshSheet) => ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: WzColors.border,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Text(
                        'Up next',
                        style: WzText.pageTitle.copyWith(fontSize: 24),
                      ),
                      const Spacer(),
                      Text('${_queue.length} tracks', style: WzText.caption),
                    ],
                  ),
                  const SizedBox(height: 16),
                  WzQueuePanel(
                    queue: _queue,
                    currentTrackId: _queueCurrentTrackId,
                    currentIndex: _queueIndex,
                    status: _queueStatus,
                    controlsDisabled: _queueDisabled,
                    autoAdvanceEnabled: _autoAdvanceEnabled,
                    autoAdvanceCount: _autoAdvanceCount,
                    smartQueueCandidateTrackId: _smartQueueCandidateTrackId,
                    smartQueueReason: _smartQueueReason,
                    showDeveloperDetails: false,
                    onToggleAutoAdvance: (value) {
                      setState(() {
                        _autoAdvanceEnabled = value;
                        _queueStatus = value
                            ? 'Auto-advance enabled.'
                            : 'Auto-advance disabled.';
                        _sessionStatus = 'Session saved.';
                      });
                      unawaited(_saveSession());
                      unawaited(_updatePredictivePreloadCandidate());
                      refreshSheet(() {});
                    },
                    onPlayTrack: (track) async {
                      await _playQueueTrack(
                        track,
                        autoStart: _metrics.isPlaying,
                      );
                      if (sheetContext.mounted) refreshSheet(() {});
                    },
                    onMoveUp: (track) {
                      _moveQueueTrack(track, -1);
                      refreshSheet(() {});
                    },
                    onMoveDown: (track) {
                      _moveQueueTrack(track, 1);
                      refreshSheet(() {});
                    },
                    onPlayNext: (track) {
                      _playTrackNext(track);
                      refreshSheet(() {});
                    },
                    onRemoveTrack: (track) {
                      _removeFromQueue(track);
                      refreshSheet(() {});
                    },
                    onClearQueue: () {
                      _clearQueue();
                      refreshSheet(() {});
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static const _studio = MethodChannel('wavezero/studio');
  bool get _studioAvailable =>
      _preview && !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool _isStudio(DeviceMusicTrack t) => t.trackId.startsWith('device-audio-studio-');

  Future<DeviceMusicTrack?> _syncStudio({String? audition}) async {
    try {
      final rows = await _studio.invokeListMethod<dynamic>('library', {
        'audition': audition,
      });
      if (!mounted) return null;
      final tracks = <DeviceMusicTrack>[];
      DeviceMusicTrack? selected;
      for (final row in rows ?? const []) {
        final data = Map<Object?, Object?>.from(row as Map);
        final track = DeviceMusicTrack.fromJson(data);
        if (data['path'] == audition) selected = track;
        if (!_isStudio(track)) continue;
        if ((data['path'] as String).endsWith('/source.wav') ||
            (data['path'] as String).contains('/output/')) {
          tracks.add(track);
        }
      }
      setState(() {
        _deviceMusicTracks = [
          ..._deviceMusicTracks.where((track) => !_isStudio(track)),
          ...tracks,
        ];
        _invalidateCatalogMemos();
      });
      return selected;
    } on PlatformException catch (e) {
      if (mounted) setState(() => _deviceMusicLastError = e.message);
      if (audition != null) rethrow;
    } on MissingPluginException {
      if (audition != null) rethrow;
    }
    return null;
  }

  Future<void> _openStudio() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (desk) => StudioDesk(
        beforeRecord: () async {
          if (_playerDisabled) throw StateError('Player busy');
          await _saveCurrentHistoryPosition();
          await widget.playbackBridge.pause();
          final current = await widget.playbackBridge.metricsSnapshot();
          if (current.isPlaying) throw StateError('Pause playback first');
        },
        onListen: (path, title) async {
          final track = await _syncStudio(audition: path);
          if (track == null || _playerDisabled) throw StateError('Track unavailable');
          await _loadDeviceMusicTrack(track, autoPlay: true);
          if (!mounted || !desk.mounted) return;
          if (_lastError != null || _manifest?.trackId != track.trackId) {
            throw StateError(_lastError ?? 'Unable to load this track');
          }
          Navigator.of(desk).pop();
          unawaited(_showPremiumPlayerSheet());
        },
      ),
    ));
    if (mounted) await _syncStudio();
  }

  Future<void> _open198xExperience(BuildContext routeContext) async {
    final track = _metrics.trackTitle ?? _manifest?.title;
    final artist = _manifest?.artistName;
    await Navigator.of(routeContext).push(MaterialPageRoute<void>(
      builder: (_) => Wz198xExperiencePage(currentTrack: track, currentArtist: artist),
    ));
  }

  Future<void> _open198xSoundConsole(BuildContext routeContext) async {
    await Navigator.of(routeContext).push(MaterialPageRoute<void>(
      builder: (_) => Wz198xSoundConsole(
        initialProfile: _selectedAudioEffectProfile,
        initialResult: AudioEffectApplyResult(status: _nativeAudioEffectStatus,
          message: _lastAudioEffectApplyResult),
        onProfileChanged: (profile) async {
          // The app owns the existing persisted profile and native bridge.
          await _applyAudioEffectProfile(profile, persist: true);
          return AudioEffectApplyResult(status: _nativeAudioEffectStatus,
            message: _lastAudioEffectApplyResult);
        },
        onCustomResult: (result) async {
          if (!mounted) return;
          setState(() {
            _selectedAudioEffectProfile = AudioEffectProfile.custom;
            _nativeAudioEffectStatus = result.status;
            _lastAudioEffectApplyResult = result.message;
          });
          await _persist198xCustomSelection();
        },
        onRefresh: () async {
          final result = await widget.playbackBridge.audioEffectStatus();
          if (mounted) setState(() {
            _nativeAudioEffectStatus = result.status;
            _lastAudioEffectApplyResult = result.message;
          });
          return result;
        },
      ),
    ));
  }

  Future<void> _persist198xCustomSelection() async {
    try {
      await _audioEffectPreferences.save(AudioEffectProfile.custom);
    } catch (_) {
      if (mounted) setState(() => _lastAudioEffectApplyResult =
        'Native custom curve selected; profile preference could not be saved.');
    }
  }

  Future<void> _showPremiumPlayerSheet() async {
    if (_manifest == null && _metrics.trackTitle == null) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x33788792),
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: 1,
        child: WzConsumerNowPlayingPage(
          onClose: () => Navigator.of(sheetContext).maybePop(),
          surfaceBuilder: (_) {
            final durationMs = _metrics.durationMs ?? _manifest?.durationMs;
            final displayedPositionMs =
                (_dragPositionMs ?? _metrics.currentPositionMs.toDouble())
                    .round();
            final progress = durationMs == null || durationMs <= 0
                ? 0.0
                : (displayedPositionMs / durationMs).clamp(0.0, 1.0).toDouble();
            final currentTrack = _currentKnownTrack;
            return WzConsumerPlayerSurface(
              metrics: _metrics,
              manifest: _manifest,
              nextTrack: _upNextQueueTrack,
              progressValue: progress,
              displayedPositionMs: displayedPositionMs,
              durationMs: durationMs,
              controlsDisabled: _playerDisabled,
              canPlayPrevious: _canPrevious,
              canPlayNext: _canPlayNextControl,
              onPlayPause: _playPause,
              onPrevious: () => _playPrevious(autoStart: _metrics.isPlaying),
              onNext: () => _playNext(autoStart: _metrics.isPlaying),
              onSeekChanged:
                  durationMs == null ||
                      durationMs <= 0 ||
                      _operation == PlayerOperation.seeking
                  ? null
                  : (value) =>
                        setState(() => _dragPositionMs = value * durationMs),
              onSeekEnd:
                  durationMs == null ||
                      durationMs <= 0 ||
                      _operation == PlayerOperation.seeking
                  ? null
                  : (value) async {
                      final target = value * durationMs;
                      setState(() => _dragPositionMs = null);
                      await _seekTo(target);
                    },
              canSaveTrack: currentTrack != null,
              liked: currentTrack == null
                  ? false
                  : _isLiked(currentTrack.trackId),
              onToggleLike: currentTrack == null
                  ? null
                  : () => _toggleLikedTrack(currentTrack),
              onAddToCollection: currentTrack == null
                  ? null
                  : () => _showAddToCollectionSheet(currentTrack),
              onAddToQueue: currentTrack == null
                  ? null
                  : () => _addToQueue(currentTrack),
              onOpenQueue: _showQueueSheet,
              onOpenSoundConsole: widget.themeConfig.isAnalog
                ? () => _open198xSoundConsole(sheetContext) : null,
              soundProfileLabel: _selectedAudioEffectProfile.label,
              soundStatusLabel: _nativeAudioEffectStatus.label,
              onOpen198xExperience: widget.themeConfig.isAnalog
                ? () => _open198xExperience(sheetContext) : null,
              shuffleEnabled: _shuffleEnabled,
              repeatMode: _repeatMode,
              sleepTimerActive: _sleepTimerDeadline != null,
              onShuffleChanged: _setShuffleEnabled,
              onCycleRepeatMode: _cycleRepeatMode,
              onOpenSleepTimer: _showSleepTimerPicker,
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final durationMs = _metrics.durationMs ?? _manifest?.durationMs;
    final displayedPositionMs =
        (_dragPositionMs ?? _metrics.currentPositionMs.toDouble()).round();
    final progress = durationMs == null || durationMs <= 0
        ? 0.0
        : (displayedPositionMs / durationMs).clamp(0.0, 1.0).toDouble();

    final hasPlayerTrack = _manifest != null || _metrics.trackTitle != null;
    final qualityLabel =
        _manifest?.qualityLabel ??
        _currentCachedQuality ??
        _preferredAudioQuality.label;
    final nowQualityLabel = hasPlayerTrack ? qualityLabel : 'unknown';
    final isDevicePlayback =
        isWzDeviceTrackId(_manifest?.trackId) ||
        isWzDeviceUrl(_currentAssetUrl);
    final isPlayingFromCache =
        !isDevicePlayback &&
        (_currentCachedQuality != null ||
            (_currentAssetUrl?.startsWith('file://') ?? false));
    final effectsSummary = _selectedAudioEffectProfile == AudioEffectProfile.off
        ? 'Off'
        : wzEffectStatusLabel(_nativeAudioEffectStatus);
    final engineSummary =
        '${_smartDownloadsEnabled ? 'Smart Downloads on' : 'Smart Downloads off'} • '
        '${_prefetchEnabled ? 'Instant Next on' : 'Instant Next off'} • '
        '${_offlineLibraryAvailable ? 'Offline Ready' : 'Offline empty'} • '
        'Library $_libraryCombinedTrackCount • Device ${_deviceMusicTracks.length} • Cached ${_cachedLibrary.length}';

    final pages = <Widget>[
      WzPageScaffold(
        padding: widget.themeConfig.isAnalog
            ? const EdgeInsets.fromLTRB(18, 8, 18, 20)
            : const EdgeInsets.fromLTRB(22, 20, 22, 28),
        children: [
          if (!widget.themeConfig.isAnalog || !hasPlayerTrack)
            WzConsumerHomeHero(
              themeConfig: widget.themeConfig,
              hasTrack: hasPlayerTrack,
              onLibrary: () => _navigateTo(WzAppTab.library),
              onDevice: _importDeviceMusic,
            ),
          if (widget.themeConfig.isAnalog && hasPlayerTrack)
            WzConsumerNowCard(
              metrics: _metrics,
              manifest: _manifest,
              progressValue: progress,
              onOpen: _showPremiumPlayerSheet,
              onPlayPause: _playPause,
              controlsDisabled: _playerDisabled,
            ),
          if (_studioAvailable) ...[
            const SizedBox(height: WzSpacing.sm),
            if (widget.themeConfig.isAnalog)
              Wz198xStudioEntry(onOpen: _openStudio)
            else Material(
              color: null,
              borderRadius: BorderRadius.circular(6),
              child: ListTile(
                minVerticalPadding: 12,
                textColor: widget.themeConfig.isAnalog ? const Color(0xffdce8bc) : null,
                iconColor: widget.themeConfig.isAnalog ? const Color(0xffedb66c) : null,
                leading: const Icon(Icons.multitrack_audio_rounded),
                title: const Text('WaveZero Studio'),
                subtitle: Text(Directionality.of(context) == TextDirection.rtl
                    ? 'استيراد جلسة أو ملف صوتي · مشروعاتك'
                    : 'Import a session or WAV · Your projects'),
                trailing: const Icon(Icons.arrow_forward),
                onTap: _openStudio,
              ),
            ),
          ],
          if (!widget.themeConfig.isAnalog) ...[
            const SizedBox(height: WzSpacing.xl),
            WzConsumerNowCard(
              metrics: _metrics,
              manifest: _manifest,
              progressValue: progress,
              onOpen: _showPremiumPlayerSheet,
              onPlayPause: _playPause,
              controlsDisabled: _playerDisabled,
            ),
          ],
          if (widget.themeConfig.isAnalog && !_developerMode) ...[
            const SizedBox(height: WzSpacing.sm),
            Wz198xCultureEntry(onOpen: () => _open198xExperience(context)),
          ],
          if (_deviceMusicTracks.isNotEmpty) ...[
            const SizedBox(height: WzSpacing.xl),
            WzHomeFreshDeviceSection(
              tracks: wzFreshDeviceTracks(_deviceMusicTracks, limit: 8),
              onPlay: (track) => _loadDeviceMusicTrack(track, autoPlay: true),
              onAddToQueue: (track) => _addToQueue(wzCatalogSummaryFromDeviceTrack(track)),
              onOpenDeviceMusic: () {
                setState(() {
                  _librarySourceFilter = WzLibrarySourceFilter.device;
                  _visibleTrackCount = _initialVisibleTrackCount;
                  _invalidateCatalogMemos();
                });
                _navigateTo(WzAppTab.library);
                unawaited(_importDeviceMusic());
              },
            ),
          ],
          if (_resolvedCuratedShelves.isNotEmpty)
            const SizedBox(height: WzSpacing.xl),
          WzHomeCuratedDemoSection(
            shelves: _resolvedCuratedShelves,
            onPlayPick: (pick) => _loadCatalogTrack(
              trackId: pick.track.trackId,
              autoPlay: true,
              status: 'Loaded WaveZero Pick: ${pick.track.title}',
            ),
            onAddToQueue: (pick) => _addToQueue(pick.track),
            onOpenLibrary: () => _navigateTo(WzAppTab.library),
          ),
          const SizedBox(height: WzSpacing.md),
          WzHomeHistorySection(
            entries: _listeningHistory,
            continueEntry: _continueListeningEntry,
            mostPlayedEntry: _mostPlayedHistoryEntry,
            resolver: _resolveHistoryEntry,
            onPlay: (entry) => unawaited(_playHistoryEntry(entry)),
            onAddToQueue: (entry) => unawaited(_addHistoryEntryToQueue(entry)),
            onAddToCollection: (entry) =>
                unawaited(_addHistoryEntryToCollection(entry)),
            onRemove: (entry) => unawaited(_removeHistoryEntry(entry)),
            onViewAll: () => _navigateTo(WzAppTab.history),
          ),
          if (_developerMode) ...[
            const SizedBox(height: WzSpacing.md),
            WzHomeSmartListeningCards(
              smartDownloadsEnabled: _smartDownloadsEnabled,
              smartDownloadsCompleted: _smartDownloadCompletedCount,
              prefetchEnabled: _prefetchEnabled,
              prefetchedTrackTitle: _prefetchedTrackTitle,
              offlineReady: _offlineLibraryAvailable,
              offlineTrackCount: _offlineCachedTrackCount,
              qualityLabel: qualityLabel,
            ),
            const SizedBox(height: WzSpacing.md),
            WzHomeQuickActions(
              onNavigate: _navigateTo,
              showDeveloperTools: true,
            ),
            const SizedBox(height: WzSpacing.md),
            WzDeveloperStatusStrip(
              status: _statusText,
              detail: _statusDetail,
              operation: _operation.label,
              refreshingMetrics: _refreshingMetrics,
            ),
            const SizedBox(height: WzSpacing.sm),
            WzDeveloperSessionStrip(status: _sessionStatus),
          ],
        ],
      ),
      WzPageScaffold(
        children: [
          const WzPageHeader(
            icon: Icons.play_circle_fill,
            title: 'Now Playing',
            subtitle: 'Your focused player for the current track and queue.',
          ),
          const SizedBox(height: WzSpacing.md),
          WzPremiumPlayerSurface(
            metrics: _metrics,
            manifest: _manifest,
            nextTrack: _upNextQueueTrack,
            qualityLabel: nowQualityLabel,
            effectsSummary: effectsSummary,
            sourceLabel: isDevicePlayback
                ? 'Device music'
                : wzPlayerSourceLabel(
                    isPlayingFromCache: isPlayingFromCache,
                    offlineReady: _offlineLibraryAvailable,
                    hasTrack: hasPlayerTrack,
                  ),
            progressValue: progress,
            displayedPositionMs: displayedPositionMs,
            durationMs: durationMs,
            controlsDisabled: _playerDisabled,
            canPlayPrevious: _canPrevious,
            canPlayNext: _canPlayNextControl,
            onPlayPause: _playPause,
            onStop: _stop,
            onRetry: _retry,
            onPrevious: () => _playPrevious(autoStart: _metrics.isPlaying),
            onNext: () => _playNext(autoStart: _metrics.isPlaying),
            onSeekChanged:
                durationMs == null ||
                    durationMs <= 0 ||
                    _operation == PlayerOperation.seeking
                ? null
                : (value) =>
                      setState(() => _dragPositionMs = value * durationMs),
            onSeekEnd:
                durationMs == null ||
                    durationMs <= 0 ||
                    _operation == PlayerOperation.seeking
                ? null
                : (value) async {
                    final target = value * durationMs;
                    setState(() => _dragPositionMs = null);
                    await _seekTo(target);
                  },
            canSaveTrack: _currentKnownTrack != null,
            liked: _currentKnownTrack == null
                ? false
                : _isLiked(_currentKnownTrack!.trackId),
            onToggleLike: _currentKnownTrack == null
                ? null
                : () => _toggleLikedTrack(_currentKnownTrack!),
            onAddToCollection: _currentKnownTrack == null
                ? null
                : () => _showAddToCollectionSheet(_currentKnownTrack!),
            onAddToQueue: _currentKnownTrack == null
                ? null
                : () => _addToQueue(_currentKnownTrack!),
            onOpenQueue: () => _navigateTo(WzAppTab.queue),
            offlineReady: _offlineLibraryAvailable,
            shuffleEnabled: _shuffleEnabled,
            repeatMode: _repeatMode,
            sleepTimerLabel: _sleepTimerStatusLabel,
            sleepTimerActive: _sleepTimerDeadline != null,
            onShuffleChanged: _setShuffleEnabled,
            onCycleRepeatMode: _cycleRepeatMode,
            onOpenSleepTimer: _showSleepTimerPicker,
          ),
          const SizedBox(height: WzSpacing.md),
          WzNowContextPanel(
            qualityLabel: nowQualityLabel,
            effectsSummary: effectsSummary,
            playingFromCache: isPlayingFromCache,
            devicePlayback: isDevicePlayback,
            offlineReady: _offlineLibraryAvailable,
            nextTrack: _upNextQueueTrack,
            manifest: _manifest,
            selectedEffectProfile: _selectedAudioEffectProfile,
            nativeAudioEffectStatus: _nativeAudioEffectStatus,
            queueIndex: _queueIndex,
            queueLength: _queue.length,
          ),
          const SizedBox(height: WzSpacing.md),
          if (_developerMode) ...[
            WzDeveloperMetricsToggle(
              showMetrics: _showMetrics,
              operationBusy: _operation != PlayerOperation.idle,
              onToggle: () => setState(() => _showMetrics = !_showMetrics),
              onCopyMetrics: _copyMetrics,
              onResetMetrics: _resetMetrics,
            ),
            if (_showMetrics) ...[
              const SizedBox(height: WzSpacing.md),
              WzDeveloperMetricsPanel(metrics: _metrics),
            ],
          ],
        ],
      ),
      WzPageScaffold(
        children: [
          const WzPageHeader(
            icon: Icons.queue_music,
            title: 'Queue',
            subtitle: 'What plays next.',
          ),
          const SizedBox(height: WzSpacing.md),
          WzQueuePanel(
            queue: _queue,
            currentTrackId: _queueCurrentTrackId,
            currentIndex: _queueIndex,
            status: _queueStatus,
            controlsDisabled: _queueDisabled,
            autoAdvanceEnabled: _autoAdvanceEnabled,
            autoAdvanceCount: _autoAdvanceCount,
            smartQueueCandidateTrackId: _smartQueueCandidateTrackId,
            smartQueueReason: _smartQueueReason,
            showDeveloperDetails: _developerMode,
            onToggleAutoAdvance: (value) {
              setState(() {
                _autoAdvanceEnabled = value;
                _queueStatus = value
                    ? 'Auto-advance enabled.'
                    : 'Auto-advance disabled.';
                _sessionStatus = 'Session saved.';
              });
              unawaited(_saveSession());
              unawaited(_updatePredictivePreloadCandidate());
            },
            onPlayTrack: (track) =>
                _playQueueTrack(track, autoStart: true),
            onMoveUp: (track) => _moveQueueTrack(track, -1),
            onMoveDown: (track) => _moveQueueTrack(track, 1),
            onPlayNext: _playTrackNext,
            onRemoveTrack: _removeFromQueue,
            onClearQueue: _clearQueue,
          ),
          if (_developerMode) ...[
            const SizedBox(height: WzSpacing.md),
            WzSmartPreloadDiagnosticsCard(
              metrics: _metrics,
              enabled: _prefetchEnabled,
              prefetchedTrackId: _prefetchedTrackId,
              prefetchedTrackTitle: _prefetchedTrackTitle,
              prefetchInFlight: _prefetchInFlight,
              manifestPrefetched: _manifestPrefetched,
              audioPreparedBeforeNext: _audioPreparedBeforeNext,
              lastPrefetchHit: _lastPrefetchHit,
              prefetchHitCount: _prefetchHitCount,
              prefetchMissCount: _prefetchMissCount,
              nextTapToAudioMs: _nextTapToAudioMs,
              nextPreparedBeforePlay: _nextPreparedBeforePlay,
              smartQueueCandidateTrackId: _smartQueueCandidateTrackId,
              smartQueueReason: _smartQueueReason,
              controlsDisabled: _queueDisabled,
              onToggle: _setPrefetchEnabled,
            ),
            const SizedBox(height: WzSpacing.sm),
            WzSmartDownloadsDiagnosticsCard(
              enabled: _smartDownloadsEnabled,
              lastTrackId: _lastSmartDownloadTrackId,
              lastTitle: _lastSmartDownloadTitle,
              lastReason: _lastSmartDownloadReason,
              lastResult: _lastSmartDownloadResult,
              startedCount: _smartDownloadStartedCount,
              completedCount: _smartDownloadCompletedCount,
              failedCount: _smartDownloadFailedCount,
              skippedCount: _smartDownloadSkippedCount,
              inFlight: _autoCacheInFlight.length,
              onToggle: (v) => setState(() => _smartDownloadsEnabled = v),
            ),
          ],
        ],
      ),
      WzPageScaffold(
        children: [
          WzLibraryCatalogPanel(
            tracks: _filteredCatalog,
            totalTrackCount: _libraryTotalTrackCount,
            apiTrackCount: _catalog.length,
            deviceTrackCount: _deviceMusicTracks.length,
            cachedTrackCount: _cachedLibrary.length,
            cloudTrackCount: _developerMode ? _cloudVaultTracks.length : 0,
            showCloudSource: _developerMode,
            combinedTrackCount: _libraryCombinedTrackCount,
            visibleTrackCount: _effectiveVisibleTrackCount,
            filteredTrackCount: _filteredTrackCount,
            catalogLimit: _defaultCatalogLimit,
            largeCatalogMode: _largeCatalogMode,
            onLoadMore: _effectiveVisibleTrackCount < _filteredTrackCount
                ? () => setState(() {
                    _visibleTrackCount = math.min(
                      _visibleTrackCount + _libraryPageSize,
                      _filteredTrackCount,
                    );
                    _filteredCatalogMemo = null;
                  })
                : null,
            cacheBytes: _cacheBytes,
            curatedPicks: _featuredCuratedPicks,
            selectedTrackId: _selectedTrackId,
            status: _developerMode
                ? _catalogStatus
                : wzConsumerCatalogStatus(_catalogStatus),
            loading: _operation == PlayerOperation.loadingCatalog,
            refreshDisabled: _catalogRefreshDisabled,
            addToQueueDisabled:
                _operation.isTrackLoading || _operation.isQueueAdvancing,
            searchController: _searchController,
            librarySourceFilter: _librarySourceFilter,
            librarySortMode: _librarySortMode,
            devicePermissionStatus: _deviceMusicPermissionStatus.status,
            deviceScanStatus: _deviceMusicScanStatus,
            deviceLastError: _developerMode
                ? _deviceMusicLastError
                : wzConsumerDeviceError(_deviceMusicLastError),
            onSourceFilterChanged: (filter) => setState(() {
              _librarySourceFilter = filter;
              _visibleTrackCount = _initialVisibleTrackCount;
              _invalidateCatalogMemos();
            }),
            onSortModeChanged: (mode) => setState(() {
              _librarySortMode = mode;
              _visibleTrackCount = _initialVisibleTrackCount;
              _invalidateCatalogMemos();
            }),
            onClearSearch: () => _searchController.clear(),
            onOpenFullSearch: () => _openSearch(query: _searchController.text),
            onOpenCloudVault: _openCloudVaultPage,
            onRefresh: () => _loadCatalog(),
            onImportDeviceMusic: _importDeviceMusic,
            onSelectTrack: (track) => _loadCatalogTrack(
              trackId: track.trackId,
              autoPlay: true,
            ),
            onPlayCuratedPick: (pick) => _loadCatalogTrack(
              trackId: pick.track.trackId,
              autoPlay: true,
              status: 'Loaded featured demo pick: ${pick.track.title}',
            ),
            onAddToQueue: _addToQueue,
            onToggleLike: _toggleLikedTrack,
            onAddToCollection: _showAddToCollectionSheet,
            isLiked: (track) => _isLiked(track.trackId),
            onOpenCollections: () => _navigateTo(WzAppTab.collections),
            onCache: (track) => _toggleCache(track),
            onDeleteCachedTrack: (track) {
              final cached = _cachedMetadataForTrack(track);
              if (cached != null) _deleteCachedTrack(cached);
            },
            offlineMode: _catalogStatus.toLowerCase().contains('offline'),
          ),
          if (_allowManualApiSetup) ...[
            const SizedBox(height: WzSpacing.md),
            WzLibraryManualSetupCard(
              titleController: _titleController,
              urlController: _urlController,
              apiBaseUrlController: _apiBaseUrlController,
              catalogStatus: _catalogStatus,
              loading: _manualDisabled,
              onLoadCatalog: () => _loadCatalogTrack(),
              onLoadTrack: _loadManualTrack,
            ),
          ],
        ],
      ),
      WzCollectionsPage(
        collections: _collections,
        onBack: () => _navigateBack(fallback: WzAppTab.library),
        onOpen: _openCollection,
        onCreate: _createCollectionFromPage,
        onImportM3u: () => unawaited(_importM3uCollection()),
        onRename: _showRenameCollectionDialog,
        onDelete: _showDeleteCollectionDialog,
      ),
      WzCollectionDetailPage(
        collection: _selectedCollection ?? _likedCollection,
        collections: _collections,
        onBack: () => _navigateBack(fallback: WzAppTab.collections),
        onPlayFirst: (collection) {
          if (collection.tracks.isNotEmpty)
            unawaited(_playCollectionSnapshot(collection.tracks.first));
        },
        onAddAllToQueue: (collection) =>
            unawaited(_addCollectionToQueue(collection)),
        onRename: _showRenameCollectionDialog,
        onDelete: _showDeleteCollectionDialog,
        onPlayTrack: (snapshot) => unawaited(_playCollectionSnapshot(snapshot)),
        onAddTrackToQueue: (snapshot) =>
            unawaited(_addCollectionSnapshotToQueue(snapshot)),
        onRemoveTrack: (collection, snapshot) =>
            unawaited(_removeTrackFromCollection(collection, snapshot)),
        onReorderTrack: (collection, oldIndex, newIndex) =>
            unawaited(_reorderCollectionTracks(collection, oldIndex, newIndex)),
        onBulkAddToQueue: (collection, tracks) =>
            unawaited(_bulkQueueCollectionTracks(collection, tracks)),
        onBulkRemove: (collection, tracks) =>
            unawaited(_bulkRemoveCollectionTracks(collection, tracks)),
        onBulkAddToCollection: (source, destination, tracks) =>
            unawaited(_bulkAddCollectionTracks(destination, tracks)),
        onExportM3u: (collection) => unawaited(_exportCollectionM3u(collection)),
        resolver: _resolveCollectionTrack,
      ),
      WzPageScaffold(
        children: [
          const WzPageHeader(
            icon: Icons.download_done,
            title: 'Downloads',
            subtitle: 'Music saved for when you are offline.',
          ),
          const SizedBox(height: WzSpacing.md),
          WzDownloadsPanel(
            downloads: _cachedLibrary,
            cacheBytes: _cacheBytes,
            controlsDisabled: _queueDisabled,
            onPlay: (track) =>
                _loadCatalogTrack(trackId: track.trackId, autoPlay: true),
            onDelete: _deleteCachedTrack,
            onClearAll: _clearCache,
            onManageStorage: () => _navigateTo(WzAppTab.storage),
  onRefreshDeviceMusic: _importDeviceMusic,
  onOpenDeviceMusic: () {
    setState(() => _librarySourceFilter = WzLibrarySourceFilter.device);
    _navigateTo(WzAppTab.library);
  },
          ),
        ],
      ),
      WzStorageManagerPage(
        downloads: _cachedLibrary,
        onBack: () => _navigateBack(fallback: WzAppTab.settings),
        cacheBytes: _cacheBytes,
        trackBytes: _cachedTrackBytes,
        manualDownloadedCount: _manualDownloadedCount,
        smartDownloadedCount: _smartDownloadedCount,
        offlineReadyCount: _offlineCachedTrackCount,
        smartDownloadsEnabled: _smartDownloadsEnabled,
        controlsDisabled: _queueDisabled,
        onSmartDownloadsChanged: (value) =>
            setState(() => _smartDownloadsEnabled = value),
        onPlay: (track) =>
            _loadCatalogTrack(trackId: track.trackId, autoPlay: true),
        onDelete: _deleteCachedTrack,
        onClearAll: _clearCache,
      ),
      WzSearchPage(
        controller: _fullSearchController,
        onBack: () => _navigateBack(fallback: WzAppTab.home),
        filter: _searchFilter,
        results: _filteredSearchResults,
        allResultCount: _allSearchResults.length,
        recentSearches: _recentSearches,
        history: _listeningHistory,
        cachedTracks: _cachedCatalogTracks,
        collections: _collections,
        catalogTracks: _searchableCatalogTracks,
        curatedPicks: _featuredCuratedPicks.take(8).toList(growable: false),
        onFilterChanged: (filter) => setState(() {
          _searchFilter = filter;
          _filteredSearchMemo = null;
        }),
        onClearQuery: () => _fullSearchController.clear(),
        onRecentSearch: (query) => _fullSearchController.text = query,
        onClearRecentSearches: _recentSearches.isEmpty
            ? null
            : () => unawaited(_clearRecentSearches()),
        onSubmitted: (query) => unawaited(_rememberSearchQuery(query)),
        onPlay: (result) => unawaited(_playSearchResult(result)),
        onAddToQueue: (result) => unawaited(_queueSearchResult(result)),
        onAddToCollection: (result) => unawaited(_collectSearchResult(result)),
        onOpenCollection: (result) => unawaited(_openSearchCollection(result)),
        onImportDeviceMusic: _importDeviceMusic,
        onLoadCatalog: () => _loadCatalog(),
        onPlayCuratedPick: (pick) => unawaited(
          _loadCatalogTrack(
            trackId: pick.track.trackId,
            autoPlay: true,
            status: 'Loaded search pick: ${pick.track.title}',
          ),
        ),
      ),
      WzListeningHistoryPage(
        entries: _listeningHistory,
        onBack: () => _navigateBack(fallback: WzAppTab.library),
        mostPlayedEntry: _mostPlayedHistoryEntry,
        resolver: _resolveHistoryEntry,
        onPlay: (entry) => unawaited(_playHistoryEntry(entry)),
        onAddToQueue: (entry) => unawaited(_addHistoryEntryToQueue(entry)),
        onAddToCollection: (entry) =>
            unawaited(_addHistoryEntryToCollection(entry)),
        onRemove: (entry) => unawaited(_removeHistoryEntry(entry)),
        onClearAll: _listeningHistory.isEmpty
            ? null
            : () => unawaited(_clearListeningHistory()),
      ),
      WzEngineDiagnosticsPage(
        developerMode: _developerMode,
        onDeveloperModeChanged: (enabled) =>
            _setAppMode(enabled ? WzAppMode.developer : WzAppMode.consumer),
        apiBaseUrl: _apiBaseUrlController.text,
        contentStatus: _contentStatus,
        catalogStatus: _catalogStatus,
        catalogTrackCount: _catalog.length,
        visibleTrackCount: _effectiveVisibleTrackCount,
        filteredTrackCount: _filteredTrackCount,
        catalogLimit: _defaultCatalogLimit,
        largeCatalogMode: _largeCatalogMode,
        playbackStatus: _statusText,
        playbackDetail: _statusDetail,
        operationLabel: _operation.label,
        refreshingMetrics: _refreshingMetrics,
        metrics: _metrics,
        prefetchEnabled: _prefetchEnabled,
        prefetchedTrackId: _prefetchedTrackId,
        prefetchedTrackTitle: _prefetchedTrackTitle,
        prefetchInFlight: _prefetchInFlight,
        manifestPrefetched: _manifestPrefetched,
        audioPreparedBeforeNext: _audioPreparedBeforeNext,
        lastPrefetchHit: _lastPrefetchHit,
        prefetchHitCount: _prefetchHitCount,
        prefetchMissCount: _prefetchMissCount,
        nextTapToAudioMs: _nextTapToAudioMs,
        nextPreparedBeforePlay: _nextPreparedBeforePlay,
        smartQueueCandidateTrackId: _smartQueueCandidateTrackId,
        smartQueueReason: _smartQueueReason,
        controlsDisabled: _queueDisabled,
        onPrefetchToggle: _setPrefetchEnabled,
        smartDownloadsEnabled: _smartDownloadsEnabled,
        lastSmartDownloadTrackId: _lastSmartDownloadTrackId,
        lastSmartDownloadTitle: _lastSmartDownloadTitle,
        lastSmartDownloadReason: _lastSmartDownloadReason,
        lastSmartDownloadResult: _lastSmartDownloadResult,
        smartDownloadStartedCount: _smartDownloadStartedCount,
        smartDownloadCompletedCount: _smartDownloadCompletedCount,
        smartDownloadFailedCount: _smartDownloadFailedCount,
        smartDownloadSkippedCount: _smartDownloadSkippedCount,
        smartDownloadInFlight: _autoCacheInFlight.length,
        onSmartDownloadsToggle: (value) =>
            setState(() => _smartDownloadsEnabled = value),
        preferredAudioQuality: _preferredAudioQuality,
        manifest: _manifest,
        currentAssetUrl: _currentAssetUrl,
        currentCachedQuality: _currentCachedQuality,
        lastQualityFallbackReason: _lastQualityFallbackReason,
        onAudioQualityChanged: (quality) => setState(() {
          _preferredAudioQuality = quality;
          _lastQualityFallbackReason =
              'preferred quality set to ${quality.label}';
        }),
        selectedAudioEffectProfile: _selectedAudioEffectProfile,
        nativeAudioEffectStatus: _nativeAudioEffectStatus,
        lastAudioEffectApplyResult: _lastAudioEffectApplyResult,
        onAudioEffectChanged: _setAudioEffectProfile,
        cachedTrackCount: _cachedTrackCount,
        cacheBytes: _cacheBytes,
        offlineLibraryAvailable: _offlineLibraryAvailable,
        offlineCachedTrackCount: _offlineCachedTrackCount,
        manualDownloadedCount: _manualDownloadedCount,
        smartDownloadedCount: _smartDownloadedCount,
        lastOfflineLibraryStatus: _lastOfflineLibraryStatus,
        lastCacheResult: _lastCacheResult,
        lastCacheDeleteResult: _lastCacheDeleteResult,
        onClearCache: _clearCache,
        devicePermissionStatus: _deviceMusicPermissionStatus.status,
        devicePlatformSupported: _deviceMusicPermissionStatus.platformSupported,
        importedDeviceTrackCount: _deviceMusicTracks.length,
        deviceScanStatus: _deviceMusicScanStatus,
        deviceLastError: _deviceMusicLastError,
        deviceImportedAtMs: _deviceMusicImportedAtMs,
        librarySourceLabel: _librarySourceFilter.label,
        libraryFilteredResultCount: _filteredCatalog.length,
        librarySortLabel: _librarySortMode.label,
        deviceImportCount: _deviceMusicTracks.length,
        cachedLibraryCount: _cachedLibrary.length,
        stopToPlayRecoveryMs: _stopToPlayRecoveryMs,
        sessionRecoveryMs: _sessionRecoveryMs,
        showMetrics: _showMetrics,
        operationBusy: _operation != PlayerOperation.idle,
        onToggleMetrics: () => setState(() => _showMetrics = !_showMetrics),
        onCopyMetrics: _copyMetrics,
        onResetMetrics: _resetMetrics,
      ),
    ];

    final settingsPage = WzConsumerSettingsPage(
      themeConfig: widget.themeConfig,
      onThemeConfigChanged: widget.onThemeConfigChanged,
      onOpenSoundConsole: widget.themeConfig.isAnalog ? () => _open198xSoundConsole(context) : null,
      onBack: () => _navigateBack(fallback: WzAppTab.home),
      preferredAudioQuality: _preferredAudioQuality,
      onQualityChanged: (quality) => setState(() {
        _preferredAudioQuality = quality;
        _lastQualityFallbackReason =
            'preferred quality set to ${quality.label}';
      }),
      smartDownloadsEnabled: _smartDownloadsEnabled,
      onSmartDownloadsChanged: (value) =>
          setState(() => _smartDownloadsEnabled = value),
      cachedTrackCount: _cachedTrackCount,
      cacheBytes: _cacheBytes,
      controlsDisabled: _queueDisabled,
      onClearCache: _clearCache,
      onManageStorage: () => _navigateTo(WzAppTab.storage),
      onClearRecentSearches: _recentSearches.isEmpty
          ? null
          : () => unawaited(_clearRecentSearches()),
      onClearListeningHistory: _listeningHistory.isEmpty
          ? null
          : () => unawaited(_clearListeningHistory()),
      legalTracks: _libraryTracks,
    );

    final destinations = _developerMode
        ? wzDeveloperShellDestinations
        : wzConsumerShellDestinations;
    final currentTab = _selectedTab == WzAppTab.engine && !_developerMode
        ? WzAppTab.home
        : _selectedTab;
    final currentIndex = destinations.indexWhere(
      (destination) => destination.tab == currentTab,
    );
    final selectedDestination =
        destinations[currentIndex < 0 ? 0 : currentIndex];
    final selectedTabLabel = switch (_selectedTab) {
      WzAppTab.settings => 'Settings',
      WzAppTab.storage => 'Storage Manager',
      WzAppTab.history => 'Listening History',
      WzAppTab.search => 'Search',
      WzAppTab.collections => 'Collections',
      WzAppTab.collectionDetail => _selectedCollection?.name ?? 'Collection',
      _ => selectedDestination.label,
    };
    final currentPage = switch (currentTab) {
      WzAppTab.home => pages[0],
      WzAppTab.now => pages[1],
      WzAppTab.queue => pages[2],
      WzAppTab.library => pages[3],
      WzAppTab.collections => pages[4],
      WzAppTab.collectionDetail => pages[5],
      WzAppTab.search => pages[8],
      WzAppTab.downloads => pages[6],
      WzAppTab.storage => pages[7],
      WzAppTab.history => pages[9],
      WzAppTab.settings => settingsPage,
      WzAppTab.engine => pages[10],
    };

    return PopScope(
      canPop: !_hasInternalBack,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _hasInternalBack) _navigateBack();
      },
      child: Scaffold(
        backgroundColor: widget.themeConfig.canvas,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                children: [
                  WaveZeroProductHeader(
                    selectedTabLabel: selectedTabLabel,
                    status: _statusText,
                    engineSummary: engineSummary,
                    libraryStatus: _consumerLibraryHeaderStatus,
                    libraryStatusActive: _consumerLibraryHeaderActive,
                    libraryStatusWarning: _consumerLibraryHeaderWarning,
                    appMode: _appMode,
                    themeConfig: widget.themeConfig,
                    onLogoLongPress: _toggleAppMode,
                    onOpenSettings: () => _navigateTo(WzAppTab.settings),
                  ),
                  Expanded(child: widget.themeConfig.isAnalog && !_developerMode
                      ? Wz198xPageMotion(destination: currentTab, child: currentPage)
                      : currentPage),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: currentIndex >= 0
            ? WaveZeroBottomShell(
                destinations: destinations,
                currentIndex: currentIndex,
                onDestinationSelected: (i) => _navigateTo(destinations[i].tab),
                accent: widget.themeConfig.accent,
                miniPlayer: hasPlayerTrack && (!widget.themeConfig.isAnalog || currentTab != WzAppTab.now)
                    ? WzConsumerMiniPlayer(
                        metrics: _metrics,
                        manifest: _manifest,
                        progressValue: progress,
                        controlsDisabled: _playerDisabled,
                        onTap: _showPremiumPlayerSheet,
                        onPlayPause: _playPause,
                      )
                    : null,
              )
            : null,
      ),
    );
  }
}

enum QueueAdvanceSource { manual, next, previous, auto, shuffle }

Map<String, int> _cachedTrackSizeMap(List<CachedTrackMetadata> tracks) {
  final sizes = <String, int>{};
  for (final track in tracks) {
    final path = track.localFilePath;
    if (path.isEmpty) continue;
    try {
      final file = File(path);
      if (file.existsSync()) sizes[track.trackId] = file.lengthSync();
    } catch (_) {}
  }
  return sizes;
}

CatalogTrackSummary? _findTrack(
  List<CatalogTrackSummary> tracks,
  String? trackId,
) {
  if (trackId == null) return null;
  for (final track in tracks) {
    if (track.trackId == trackId) return track;
  }
  return null;
}
