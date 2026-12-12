import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/curated_demo_picks.dart';
import '../../catalog/catalog_track_manifest.dart';
import '../../design/wavezero_design_system.dart';
import '../../design/analog198x.dart';
import '../../shared/media/track_source.dart';
import '../../shared/widgets/wavezero_artwork.dart';
import '../downloads/cache_service.dart';

class WzFeaturedDemoLibraryShelf extends StatelessWidget {
  const WzFeaturedDemoLibraryShelf({
    super.key,
    required this.picks,
    required this.onPlayPick,
  });

  final List<ResolvedCuratedDemoPick> picks;
  final ValueChanged<ResolvedCuratedDemoPick> onPlayPick;

  @override
  Widget build(BuildContext context) {
    if (picks.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('A few voices', style: WzText.title),
        const SizedBox(height: 4),
        const Text('Something to start with.', style: WzText.caption),
        const SizedBox(height: 10),
        SizedBox(
          height: 108,
          child: ListView.separated(
            physics: const BouncingScrollPhysics(),
            scrollDirection: Axis.horizontal,
            itemCount: math.min(8, picks.length),
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final pick = picks[index];
              return _LibraryCuratedPickCard(
                pick: pick,
                onPlay: () => onPlayPick(pick),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _LibraryCuratedPickCard extends StatelessWidget {
  const _LibraryCuratedPickCard({required this.pick, required this.onPlay});

  final ResolvedCuratedDemoPick pick;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final track = pick.track;
    return SizedBox(
      width: 225,
      child: WzPressableSurface(
        onTap: onPlay,
        radius: 30,
        decoration: Wz198x.active(context) ? Wz198x.plate() : WzSurface.sculpted(),
        padding: const EdgeInsets.all(9),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(27),
                bottomLeft: Radius.circular(25),
                bottomRight: Radius.circular(17),
              ),
              child: WzArtwork(
                artworkUrl: track.artworkUrl,
                size: 76,
                trackId: track.trackId,
                title: track.title,
                artist: track.artistName,
                mood: pick.pick.mood,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: WzText.sectionTitle.copyWith(fontSize: 13)),
                  const SizedBox(height: 3),
                  Text(track.artistName ?? track.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: WzText.caption),
                  const SizedBox(height: 7),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: WzSculptedIconButton(
                      tooltip: 'Play',
                      icon: Icons.play_arrow_rounded,
                      size: 34,
                      iconSize: 18,
                      onPressed: onPlay,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WzLibraryCatalogRow extends StatelessWidget {
  const WzLibraryCatalogRow({
    super.key,
    required this.track,
    required this.selected,
    required this.addDisabled,
    required this.onTap,
    required this.onAdd,
    required this.onToggleLike,
    required this.onAddToCollection,
    required this.liked,
    required this.onCache,
    required this.onDeleteCached,
    this.onFixInfo,
  });

  final CatalogTrackSummary track;
  final bool selected;
  final bool addDisabled;
  final VoidCallback onTap;
  final VoidCallback onAdd;
  final VoidCallback onToggleLike;
  final VoidCallback onAddToCollection;
  final bool liked;
  final VoidCallback? onCache;
  final VoidCallback? onDeleteCached;
  final VoidCallback? onFixInfo;

  @override
  Widget build(BuildContext context) {
    final cacheStatus = CacheService().statusForTrack(track.trackId);
    final isDevice = isWzDeviceCatalogTrack(track);
    final isCached = isWzCachedCatalogTrack(track);
    final subtitle = track.artistName ?? track.albumName ?? track.subtitle;
    final hasMoreActions = onFixInfo != null || onDeleteCached != null;

    if (Wz198x.active(context)) {
      final availability = isDevice ? 'On this device' : isCached ? 'Available offline' : null;
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(8),
        decoration: Wz198x.indexRow(selected: selected),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Material(
            color: Colors.transparent,
            child: Semantics(
              button: true,
              selected: selected,
              child: InkWell(onTap: onTap, child: Row(children: [
                WzArtwork(artworkUrl: track.artworkUrl, size: 58, trackId: track.trackId,
                  title: track.title, artist: track.artistName, fit: BoxFit.cover),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(track.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Wz198x.ink, fontSize: 16, fontWeight: FontWeight.bold)),
                    Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Wz198x.muted, fontSize: 13)),
                    if (availability != null)
                      Text(wzCopy(context, availability),
                        style: Wz198x.display.copyWith(color: Wz198x.oxide, letterSpacing: .2)),
                  ],
                )),
                if (selected)
                  const Wz198xGlyph(icon: Icons.check_rounded, color: Wz198x.oxide),
              ])),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            Wz198xKey(label: liked ? 'Unlike' : 'Like', icon: Icons.favorite_border_rounded,
              selected: liked, onPressed: onToggleLike),
            Wz198xKey(label: 'Add to queue', icon: Icons.queue_music_rounded,
              onPressed: addDisabled ? null : onAdd),
            Wz198xKey(label: 'Add to collection', icon: Icons.playlist_add_rounded,
              onPressed: onAddToCollection),
            if (onCache != null)
              Wz198xKey(
                label: cacheStatus == TrackCacheStatus.cached
                  ? 'Downloaded' : cacheStatus == TrackCacheStatus.caching ? 'Downloading' : 'Download',
                selected: cacheStatus == TrackCacheStatus.cached,
                icon: cacheStatus == TrackCacheStatus.cached ? Icons.check_rounded : Icons.file_download_rounded,
                onPressed: cacheStatus == TrackCacheStatus.caching ? null : onCache,
              ),
            if (hasMoreActions)
              PopupMenuButton<String>(
                tooltip: wzCopy(context, 'More'),
                icon: const Wz198xGlyph(icon: Icons.more_horiz_rounded, color: Wz198x.ink),
                onSelected: (value) {
                  if (value == 'fix_info') onFixInfo?.call();
                  if (value == 'remove') onDeleteCached?.call();
                },
                itemBuilder: (_) => [
                  if (onFixInfo != null)
                    PopupMenuItem(value: 'fix_info', child: Text(wzCopy(context, 'Fix track info'))),
                  if (onDeleteCached != null)
                    PopupMenuItem(value: 'remove', child: Text(wzCopy(context, 'Remove download'))),
                ],
              ),
          ]),
        ]),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: WzPressableSurface(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        radius: 28,
        decoration: Wz198x.active(context) ? Wz198x.indexRow(selected: selected) : selected
            ? WzSurface.sculpted(selected: true)
            : BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(28),
              ),
        padding: const EdgeInsets.fromLTRB(7, 7, 5, 7),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(24),
                bottomLeft: Radius.circular(23),
                bottomRight: Radius.circular(15),
              ),
              child: WzArtwork(
                artworkUrl: track.artworkUrl,
                size: 58,
                trackId: track.trackId,
                title: track.title,
                artist: track.artistName,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: WzText.sectionTitle.copyWith(fontSize: 14.5),
                  ),
                  const SizedBox(height: 3),
                  Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: WzText.caption),
                  if (isDevice || isCached) ...[
                    const SizedBox(height: 3),
                    Text(
                      isDevice ? 'On this device' : 'Available offline',
                      style: WzText.caption.copyWith(fontSize: 10.5, color: WzColors.accent),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
            _HeartButton(liked: liked, onTap: onToggleLike),
            WzSculptedIconButton(
              tooltip: 'Add to queue',
              icon: Icons.queue_music_rounded,
              size: 38,
              iconSize: 17,
              onPressed: addDisabled ? null : onAdd,
            ),
            WzSculptedIconButton(
              tooltip: 'Add to collection',
              icon: Icons.playlist_add_rounded,
              size: 38,
              iconSize: 17,
              onPressed: onAddToCollection,
            ),
            if (onCache != null)
              WzSculptedIconButton(
                tooltip: cacheStatus == TrackCacheStatus.cached ? 'Downloaded' : 'Download',
                icon: cacheStatus == TrackCacheStatus.caching
                    ? Icons.downloading_rounded
                    : cacheStatus == TrackCacheStatus.cached
                        ? Icons.check_rounded
                        : Icons.download_rounded,
                selected: cacheStatus == TrackCacheStatus.cached,
                size: 38,
                iconSize: 17,
                onPressed: onCache,
              )
            else if (hasMoreActions)
              PopupMenuButton<String>(
                tooltip: 'More',
                icon: const Icon(Icons.more_horiz_rounded, color: WzColors.textMuted),
                onSelected: (value) {
                  if (value == 'fix_info') onFixInfo?.call();
                  if (value == 'remove') onDeleteCached?.call();
                },
                itemBuilder: (_) => [
                  if (onFixInfo != null)
                    const PopupMenuItem(
                      value: 'fix_info',
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.edit_note_rounded),
                        title: Text('Fix track info'),
                      ),
                    ),
                  if (onDeleteCached != null)
                    const PopupMenuItem(
                      value: 'remove',
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.delete_outline_rounded),
                        title: Text('Remove download'),
                      ),
                    ),
                ],
              )
            else
              const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

class _HeartButton extends StatelessWidget {
  const _HeartButton({required this.liked, required this.onTap});

  final bool liked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => WzPressableSurface(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        radius: 19,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: liked ? const Color(0xFFFFF0F2) : Colors.transparent,
        ),
        padding: const EdgeInsets.all(9),
        child: Tooltip(
          message: liked ? 'Unlike' : 'Like',
          child: AnimatedSwitcher(
            duration: WzMotion.normal,
            transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
            child: Icon(
              liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              key: ValueKey(liked),
              size: 20,
              color: liked ? const Color(0xFFD85C6A) : WzColors.textMuted,
            ),
          ),
        ),
      );
}
