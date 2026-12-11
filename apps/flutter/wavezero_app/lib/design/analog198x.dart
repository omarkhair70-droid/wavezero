import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The 198X edition is deliberately analog, not a neon/synthwave skin.
/// All playback information comes from the caller's existing player state.
class Wz198x extends ThemeExtension<Wz198x> {
  const Wz198x();

  static const paper = Color(0xFFE8E3D6);
  static const metal = Color(0xFFD4D1C6);
  static const face = Color(0xFFF3EFE4);
  static const ink = Color(0xFF242622);
  static const graphite = Color(0xFF262823);
  static const glass = Color(0xFF151C17);
  static const amber = Color(0xFFF5BD68);
  static const oxide = Color(0xFF9D3F2B);
  static const rule = Color(0xFF9F9C90);
  static const muted = Color(0xFF5E6057);

  static bool active(BuildContext context) =>
      Theme.of(context).extension<Wz198x>() != null;

  static const label = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.5,
    color: muted,
  );
  static const display = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.2,
    color: amber,
    fontFamily: 'monospace',
  );
  static BoxDecoration chassis({bool raised = true}) => BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [face, metal],
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: rule),
        boxShadow: raised
            ? const [
                BoxShadow(
                    color: Color(0x23000000),
                    offset: Offset(0, 3),
                    blurRadius: 0),
                BoxShadow(
                    color: Color(0x16000000),
                    offset: Offset(0, 8),
                    blurRadius: 15),
              ]
            : const [],
      );
  static BoxDecoration screen() => BoxDecoration(
        color: glass,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFF494C3C), width: 2),
      );

  @override
  Wz198x copyWith() => this;
  @override
  Wz198x lerp(covariant Wz198x? other, double t) => this;
}

class Wz198xMark extends StatelessWidget {
  const Wz198xMark({super.key});
  @override
  Widget build(BuildContext context) => const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('WAVEZERO',
              style: TextStyle(
                color: Wz198x.ink,
                fontSize: 25,
                fontWeight: FontWeight.w900,
                letterSpacing: -1.4,
                height: 1.0,
              )),
          SizedBox(height: 4),
          Text('PERSONAL AUDIO  /  198X', style: Wz198x.label),
        ],
      );
}

/// Raised rectangular mechanical key. A selected key uses an amber indicator,
/// never an invented sound-meter reading.
class Wz198xKey extends StatelessWidget {
  const Wz198xKey({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected = false,
    this.primary = false,
    this.showLabel = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool selected;
  final bool primary;
  final bool showLabel;

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        button: true,
        enabled: onPressed != null,
        child: Tooltip(
          message: label,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: selected || primary ? Wz198x.graphite : Wz198x.face,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: Wz198x.rule),
              boxShadow: const [
                BoxShadow(color: Color(0x39000000), offset: Offset(0, 2)),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(5),
              child: InkWell(
                borderRadius: BorderRadius.circular(5),
                onTap: onPressed == null
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        onPressed!();
                      },
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(minHeight: 48, minWidth: 48),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                        vertical: showLabel ? 7 : 9, horizontal: 3),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon,
                            size: primary ? 27 : 20,
                            color: onPressed == null
                                ? Wz198x.rule
                                : selected || primary
                                    ? Wz198x.amber
                                    : Wz198x.ink),
                        if (showLabel) ...[
                          const SizedBox(height: 3),
                          Text(label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: Wz198x.label.copyWith(
                                  letterSpacing: .1,
                                  fontSize: 9,
                                  color: selected || primary
                                      ? Wz198x.amber
                                      : Wz198x.ink)),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class Wz198xHomePanel extends StatelessWidget {
  const Wz198xHomePanel({super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: Wz198x.chassis(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(children: [
              Expanded(
                  child: Text('WZ-01 / HIGH FIDELITY', style: Wz198x.label)),
              Icon(Icons.album_outlined, size: 16, color: Wz198x.oxide),
            ]),
            const SizedBox(height: 11),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 15),
              decoration: Wz198x.screen(),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('THE ART OF LISTENING', style: Wz198x.display),
                  SizedBox(height: 12),
                  Text('A different\nfrequency.',
                      style: TextStyle(
                        color: Color(0xFFF3E6CA),
                        fontSize: 33,
                        fontWeight: FontWeight.w700,
                        height: 1.02,
                        letterSpacing: -1.6,
                      )),
                  SizedBox(height: 13),
                  Text('YOUR MUSIC. YOUR MACHINE.', style: Wz198x.display),
                  SizedBox(height: 4),
                  Text('LOCAL / OFFLINE AUDIO',
                      style: TextStyle(
                          color: Color(0xFFBEC4AE),
                          fontSize: 10,
                          letterSpacing: 1)),
                ],
              ),
            ),
            const SizedBox(height: 11),
            const Row(children: [
              Expanded(
                  child: Text('198X  /  THE NIGHT WE NEVER LIVED',
                      style: Wz198x.label)),
              SizedBox(width: 8),
              _Wz198xStripes(),
            ]),
          ],
        ),
      );
}

class _Wz198xStripes extends StatelessWidget {
  const _Wz198xStripes();
  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final c in [Wz198x.oxide, const Color(0xFFCE8A4D), Wz198x.ink])
            Container(
                width: 9,
                height: 13,
                margin: const EdgeInsets.only(left: 2),
                color: c),
        ],
      );
}

/// A playback card shared by Home and the persistent mini-player.
/// Progress is playback progress, not a decorative simulated waveform.
class Wz198xPlaybackCard extends StatelessWidget {
  const Wz198xPlaybackCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.artwork,
    required this.hasTrack,
    required this.isPlaying,
    required this.progress,
    required this.onOpen,
    required this.onPlayPause,
    this.compact = false,
  });
  final String title;
  final String subtitle;
  final Widget artwork;
  final bool hasTrack;
  final bool isPlaying;
  final double progress;
  final VoidCallback? onOpen;
  final VoidCallback? onPlayPause;
  final bool compact;
  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.all(compact ? 8 : 12),
        decoration: Wz198x.chassis(),
        child: Row(
          children: [
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onOpen,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: Wz198x.screen(),
                    child: Row(children: [
                      ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: SizedBox(
                              width: compact ? 42 : 52,
                              height: compact ? 42 : 52,
                              child: artwork)),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              hasTrack
                                  ? (isPlaying ? 'PLAYING' : 'PAUSED')
                                  : 'STANDBY',
                              style: Wz198x.display.copyWith(fontSize: 9)),
                          const SizedBox(height: 3),
                          Text(title,
                              maxLines: compact ? 1 : 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Color(0xFFF3E6CA),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700)),
                          Text(subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Color(0xFFBEC4AE), fontSize: 11)),
                          if (hasTrack) ...[
                            const SizedBox(height: 6),
                            LinearProgressIndicator(
                              value: progress.clamp(0.0, 1.0).toDouble(),
                              minHeight: 3,
                              backgroundColor: const Color(0xFF424638),
                              valueColor:
                                  const AlwaysStoppedAnimation(Wz198x.amber),
                            ),
                          ],
                        ],
                      )),
                    ]),
                  ),
                ),
              ),
            ),
            if (hasTrack) ...[
              const SizedBox(width: 8),
              Wz198xKey(
                  icon: isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  label: isPlaying ? 'Pause' : 'Play',
                  primary: true,
                  onPressed: onPlayPause),
            ],
          ],
        ),
      );
}

/// A cassette-deck-inspired artwork housing. The cover is still the real track cover.
class Wz198xTapeFrame extends StatelessWidget {
  const Wz198xTapeFrame(
      {super.key, required this.artwork, required this.playing});
  final Widget artwork;
  final bool playing;
  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(maxWidth: 420),
        padding: const EdgeInsets.all(12),
        decoration: Wz198x.chassis(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              const Expanded(
                  child:
                      Text('WZ-01  /  AUDIO TRANSPORT', style: Wz198x.label)),
              Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: playing ? Wz198x.oxide : Wz198x.rule)),
            ]),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: Wz198x.screen(),
              child: Row(children: [
                const _Reel(),
                const SizedBox(width: 8),
                Expanded(
                    child: AspectRatio(
                        aspectRatio: 1,
                        child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: artwork))),
                const SizedBox(width: 8),
                const _Reel(),
              ]),
            ),
            const SizedBox(height: 13),
            Row(children: [
              Expanded(
                  child: Text(
                      playing ? 'TRANSPORT / PLAY' : 'TRANSPORT / NOT PLAYING',
                      style: Wz198x.label)),
              const SizedBox(width: 8),
              const _Wz198xStripes(),
            ]),
          ],
        ),
      );
}

class _Reel extends StatelessWidget {
  const _Reel();
  @override
  Widget build(BuildContext context) => Container(
        width: 35,
        height: 35,
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Wz198x.graphite,
            border: Border.all(color: Wz198x.rule, width: 2)),
        child:
            const Icon(Icons.settings_rounded, size: 23, color: Wz198x.metal),
      );
}
