import 'package:flutter/material.dart';

import '../../design/wavezero_design_system.dart';
import '../../design/analog198x.dart';
import '../imports/import_inbox_service.dart';
import 'library_controls.dart';

class WzLibrarySourceOverview extends StatelessWidget {
  const WzLibrarySourceOverview({
    super.key,
    required this.apiTrackCount,
    required this.deviceTrackCount,
    required this.cachedTrackCount,
    required this.cloudTrackCount,
    required this.combinedTrackCount,
    required this.cacheBytes,
    required this.status,
    required this.loading,
    required this.refreshDisabled,
    required this.librarySourceFilter,
    required this.devicePermissionStatus,
    required this.deviceScanStatus,
    required this.deviceLastError,
    required this.onSourceFilterChanged,
    required this.onRefresh,
    required this.onImportDeviceMusic,
    required this.onOpenMusicInbox,
    required this.onOpenCollections,
    required this.onOpenFullSearch,
    required this.onOpenCloudVault,
    this.showCloudSource = false,
  });

  final int apiTrackCount;
  final int deviceTrackCount;
  final int cachedTrackCount;
  final int cloudTrackCount;
  final int combinedTrackCount;
  final int cacheBytes;
  final String status;
  final bool loading;
  final bool refreshDisabled;
  final WzLibrarySourceFilter librarySourceFilter;
  final String devicePermissionStatus;
  final String deviceScanStatus;
  final String? deviceLastError;
  final ValueChanged<WzLibrarySourceFilter> onSourceFilterChanged;
  final VoidCallback onRefresh;
  final Future<void> Function() onImportDeviceMusic;
  final Future<void> Function() onOpenMusicInbox;
  final VoidCallback onOpenCollections;
  final VoidCallback onOpenFullSearch;
  final VoidCallback onOpenCloudVault;
  final bool showCloudSource;

  @override
  Widget build(BuildContext context) {
    final statusLower = status.toLowerCase();
    final catalogProblem = statusLower.contains('unavailable') || statusLower.contains('error') || statusLower.contains('failed');
    final scanningDevice = loading || deviceScanStatus == 'checking_permission' || deviceScanStatus == 'scanning';

    if (Wz198x.active(context)) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wz198xIndexHeading(
          code: '01 / MEDIA INDEX', title: 'Library',
          datum: wzTrackCount(context, combinedTrackCount),
          actions: [
            Wz198xKey(icon: Icons.search_rounded, label: 'Search Library',
              onPressed: onOpenFullSearch),
            Wz198xKey(icon: Icons.refresh_rounded, label: 'Refresh Library',
              onPressed: refreshDisabled ? null : onRefresh),
          ],
        ),
        if (loading) const LinearProgressIndicator(minHeight: 2),
        const SizedBox(height: 12),
        Wrap(spacing: 7, runSpacing: 6, children: [
          for (final source in WzLibrarySourceFilter.values)
            if (showCloudSource || source != WzLibrarySourceFilter.cloud)
              ChoiceChip(
                key: ValueKey('archive-source-${source.name}'),
                label: Text(wzCopy(context, wzLibrarySourceFilterShortLabel(source))),
                selected: librarySourceFilter == source,
                onSelected: (_) {
                  onSourceFilterChanged(source);
                  if (source == WzLibrarySourceFilter.device &&
                      deviceTrackCount == 0 && !refreshDisabled && !scanningDevice) {
                    onImportDeviceMusic();
                  }
                },
              ),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _MusicInboxTile(onOpen: onOpenMusicInbox, compact: true),
          OutlinedButton.icon(onPressed: onOpenCollections,
            icon: const Icon(Icons.playlist_play_rounded, size: 19),
            label: Text(wzCopy(context, 'Collections'))),
          if (showCloudSource)
            OutlinedButton.icon(onPressed: onOpenCloudVault,
              icon: const Icon(Icons.cloud_outlined, size: 19),
              label: Text(wzCopy(context, 'Cloud Vault'))),
          if (librarySourceFilter == WzLibrarySourceFilter.device)
            OutlinedButton.icon(
              onPressed: refreshDisabled || scanningDevice ? null : () => onImportDeviceMusic(),
              icon: const Icon(Icons.sync_rounded, size: 19),
              label: Text(wzCopy(context, 'Scan for new music'))),
        ]),
        if (catalogProblem && apiTrackCount == 0 &&
            deviceTrackCount == 0 && cachedTrackCount == 0)
          Padding(padding: const EdgeInsets.only(top: 10),
            child: Wz198xEmptyReadout(message: wzCopy(context,
              'Online music is unavailable right now. Device Music still works.'))),
        if (deviceLastError != null)
          Padding(padding: const EdgeInsets.only(top: 8),
            child: Text(deviceLastError!, style: WzText.caption.copyWith(color: WzColors.warning))),
      ]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Wz198x.active(context)
                ? Wz198xModule(code: '01 / MEDIA INDEX', title: 'Library',
                  subtitle: 'Your personal audio archive.',
                  datum: '$combinedTrackCount TRACKS')
                : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Library', style: WzText.pageTitle.copyWith(fontSize: 30)),
                  const SizedBox(height: 5),
                  Text(
                    combinedTrackCount == 0 ? 'Your music will collect here.' : '$combinedTrackCount tracks, all in one place.',
                    style: WzText.body,
                  ),
                ],
              ),
            ),
            WzSculptedIconButton(
              tooltip: 'Search Library',
              onPressed: onOpenFullSearch,
              icon: Icons.search_rounded,
              size: 46,
              iconSize: 20,
            ),
            const SizedBox(width: 8),
            WzSculptedIconButton(
              tooltip: 'Refresh Library',
              onPressed: refreshDisabled ? null : onRefresh,
              icon: Icons.refresh_rounded,
              size: 46,
              iconSize: 19,
            ),
          ],
        ),
        if (loading) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: const LinearProgressIndicator(minHeight: 2),
          ),
        ],
        const SizedBox(height: 22),
        _PrimaryLibraryTile(
          icon: Icons.library_music_rounded,
          title: 'All music',
          subtitle: combinedTrackCount == 0 ? 'Nothing here yet' : '$combinedTrackCount tracks',
          selected: librarySourceFilter == WzLibrarySourceFilter.all,
          onTap: () => onSourceFilterChanged(WzLibrarySourceFilter.all),
        ),
        const SizedBox(height: 10),
        _MusicInboxTile(onOpen: onOpenMusicInbox),
        const SizedBox(height: 10),
        _LibrarySourcePair(analog: Wz198x.active(context), children: [
            Expanded(
              child: _LibraryDestinationTile(
                icon: scanningDevice ? Icons.sync_rounded : Icons.phone_android_rounded,
                title: 'Device Music',
                subtitle: scanningDevice
                    ? 'Checking for new music…'
                    : deviceTrackCount == 0
                        ? 'Open and scan this phone'
                        : '$deviceTrackCount tracks · refreshes on open',
                selected: librarySourceFilter == WzLibrarySourceFilter.device,
                onTap: () {
                  onSourceFilterChanged(WzLibrarySourceFilter.device);
                  if (deviceTrackCount == 0 && !refreshDisabled) onImportDeviceMusic();
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _LibraryDestinationTile(
                icon: Icons.download_done_rounded,
                title: 'Downloads',
                subtitle: cachedTrackCount == 0 ? 'Nothing saved yet' : '$cachedTrackCount offline',
                selected: librarySourceFilter == WzLibrarySourceFilter.downloads,
                onTap: () => onSourceFilterChanged(WzLibrarySourceFilter.downloads),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _PrimaryLibraryTile(
          icon: Icons.playlist_play_rounded,
          title: 'Collections',
          subtitle: 'Liked tracks and playlists',
          selected: false,
          onTap: onOpenCollections,
        ),
        if (deviceTrackCount > 0 || librarySourceFilter == WzLibrarySourceFilter.device) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: refreshDisabled ? null : () => onImportDeviceMusic(),
              icon: Icon(scanningDevice ? Icons.hourglass_top_rounded : Icons.sync_rounded, size: 17),
              label: Text(scanningDevice ? 'Scanning device…' : 'Scan for new music'),
            ),
          ),
        ],
        if (catalogProblem && apiTrackCount == 0 && deviceTrackCount == 0 && cachedTrackCount == 0) ...[
          const SizedBox(height: 8),
          Text('Online music is unavailable right now. Device Music still works.', style: WzText.caption.copyWith(color: WzColors.warning)),
        ],
        if (deviceLastError != null) ...[
          const SizedBox(height: 6),
          Text(deviceLastError!, style: WzText.caption.copyWith(color: WzColors.warning)),
        ],
        if (showCloudSource) ...[
          const SizedBox(height: 10),
          _PrimaryLibraryTile(
            icon: Icons.cloud_outlined,
            title: 'Cloud preview',
            subtitle: '$cloudTrackCount developer entries',
            selected: librarySourceFilter == WzLibrarySourceFilter.cloud,
            onTap: onOpenCloudVault,
          ),
        ],
        const SizedBox(height: 18),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: WzLibrarySourceFilter.values
                .where((filter) => showCloudSource || filter != WzLibrarySourceFilter.cloud)
                .map(
                  (filter) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: Icon(wzLibrarySourceFilterIcon(filter), size: 15),
                      label: Text(wzLibrarySourceFilterShortLabel(filter)),
                      selected: librarySourceFilter == filter,
                      onSelected: (_) => onSourceFilterChanged(filter),
                    ),
                  ),
                )
                .toList(growable: false),
          ),
        ),
      ],
    );
  }
}

IconData wzLibrarySourceFilterIcon(WzLibrarySourceFilter filter) => switch (filter) {
      WzLibrarySourceFilter.all => Icons.library_music_rounded,
      WzLibrarySourceFilter.api => Icons.public_rounded,
      WzLibrarySourceFilter.device => Icons.phone_android_rounded,
      WzLibrarySourceFilter.downloads => Icons.download_done_rounded,
      WzLibrarySourceFilter.cloud => Icons.cloud_outlined,
    };

String wzLibrarySourceFilterShortLabel(WzLibrarySourceFilter filter) => switch (filter) {
      WzLibrarySourceFilter.all => 'All',
      WzLibrarySourceFilter.api => 'Online',
      WzLibrarySourceFilter.device => 'Device',
      WzLibrarySourceFilter.downloads => 'Downloads',
      WzLibrarySourceFilter.cloud => 'Cloud',
    };

class _MusicInboxTile extends StatefulWidget {
  const _MusicInboxTile({required this.onOpen, this.compact = false});

  final Future<void> Function() onOpen;
  final bool compact;

  @override
  State<_MusicInboxTile> createState() => _MusicInboxTileState();
}

class _MusicInboxTileState extends State<_MusicInboxTile> with WidgetsBindingObserver {
  final WzImportInboxService _service = const WzImportInboxService();
  int _count = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reload();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _reload();
  }

  Future<void> _reload() async {
    final entries = await _service.load();
    if (!mounted) return;
    setState(() => _count = entries.length);
  }

  Future<void> _open() async {
    await widget.onOpen();
    await _reload();
  }

  @override
  Widget build(BuildContext context) => widget.compact
      ? OutlinedButton.icon(onPressed: _open,
          icon: Icon(_count > 0 ? Icons.mark_email_unread_rounded : Icons.move_to_inbox_rounded, size: 19),
          label: Text(_count > 0 ? "${wzCopy(context, 'Music Inbox')} ($_count)" : wzCopy(context, 'Music Inbox')))
      : _PrimaryLibraryTile(
        icon: _count > 0 ? Icons.mark_email_unread_rounded : Icons.move_to_inbox_rounded,
        title: 'Music Inbox',
        subtitle: _count == 0
            ? 'Nothing waiting · share files or links here'
            : _count == 1
                ? '1 item waiting'
                : '$_count items waiting',
        selected: _count > 0,
        onTap: () {
          _open();
        },
      );
}

class _PrimaryLibraryTile extends StatelessWidget {
  const _PrimaryLibraryTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => WzPressableSurface(
        onTap: onTap,
        radius: 30,
        decoration: Wz198x.active(context) ? Wz198x.plate(selected: selected) : WzSurface.sculpted(selected: selected),
        padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
        child: Row(
          children: [
            WzSculptedIcon(icon: icon, size: 46, iconSize: 20, color: selected ? WzColors.accent : WzColors.textPrimary),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: WzText.sectionTitle),
                  const SizedBox(height: 3),
                  Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: Wz198x.active(context) ? WzText.caption.copyWith(color: Wz198x.muted) : WzText.caption),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 15, color: WzColors.textSubtle),
          ],
        ),
      );
}

class _LibraryDestinationTile extends StatelessWidget {
  const _LibraryDestinationTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => WzPressableSurface(
        onTap: onTap,
        radius: 28,
        decoration: Wz198x.active(context) ? Wz198x.plate(selected: selected) : WzSurface.sculpted(selected: selected),
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            WzSculptedIcon(icon: icon, size: 42, iconSize: 18, color: selected ? WzColors.accent : WzColors.textPrimary),
            const SizedBox(height: 12),
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: WzText.sectionTitle.copyWith(fontSize: 14)),
            const SizedBox(height: 3),
            Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: Wz198x.active(context) ? WzText.caption.copyWith(color: Wz198x.muted) : WzText.caption),
          ],
        ),
      );
}


class _LibrarySourcePair extends StatelessWidget {
  const _LibrarySourcePair({required this.analog, required this.children});
  final bool analog;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    if (!analog) return Row(children: children);
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth < 390 || MediaQuery.textScalerOf(context).scale(16) > 20) {
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final item in children)
            if (item is Expanded) item.child else const SizedBox(height: 8),
        ]);
      }
      return IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: children));
    });
  }
}
