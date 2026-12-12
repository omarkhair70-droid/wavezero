import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'analog198x_glyphs.dart';
export 'analog198x_glyphs.dart';
import 'aperture_copy.dart';
export 'aperture_copy.dart';

/// The 198X edition is deliberately analog, not a neon/synthwave skin.
/// All playback information comes from the caller's existing player state.
class Wz198x extends ThemeExtension<Wz198x> {
  const Wz198x({this.graphiteControls = false});
  final bool graphiteControls;

  static bool night(BuildContext context) =>
      Theme.of(context).extension<Wz198x>()?.graphiteControls ?? false;

  static const phosphor = Color(0xFFDCE8BC);
  static const nightFace = Color(0xFF343A31);
  static const nightControl = Color(0xFF41473C);
  static const nightRule = Color(0xFF737C6E);
  static const nightGlass = Color(0xFF171F1B);
  static const nightInk = Color(0xFFF3EFDF);
  static const nightMuted = Color(0xFFC2C5B6);

  static Color controlInk(BuildContext context) => night(context) ? nightInk : ink;
  static Color controlLabel(BuildContext context) => night(context) ? nightMuted : muted;
  static BoxDecoration console(BuildContext context) => night(context)
      ? BoxDecoration(
          color: nightFace,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: nightRule),
        )
      : chassis();
  static BoxDecoration readout(BuildContext context) =>
      screen().copyWith(color: night(context) ? nightGlass : glass);

  static const paper = Color(0xFFDDD8CB);
  static const metal = Color(0xFFE7E1D3);
  static const face = Color(0xFFF4EFE1);
  static const ink = Color(0xFF252923);
  static const graphite = Color(0xFF252B27);
  static const glass = Color(0xFF242E27);
  static const amber = Color(0xFFEDB66C);
  static const oxide = Color(0xFF9B402C);
  static const rule = Color(0xFFAAA89B);
  static const muted = Color(0xFF585E54);

  static bool active(BuildContext context) =>
      Theme.of(context).extension<Wz198x>() != null;

  static const label = TextStyle(
    fontSize: 11,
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
        borderRadius: BorderRadius.circular(12),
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
                    blurRadius: 8),
              ]
            : const [],
      );
  static BoxDecoration screen() => BoxDecoration(
        color: glass,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFF494C3C), width: 2),
      );

  static BoxDecoration indexRow({bool selected = false}) => BoxDecoration(
        color: selected ? const Color(0xFFF4D8B2) : face,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(
            color: selected ? oxide : rule, width: selected ? 1.5 : .7),
      );

  static BoxDecoration plate({bool selected = false}) => BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: selected
              ? const [Color(0xFFF6E4C9), Color(0xFFE2C9A9)]
              : const [face, metal],
        ),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: selected ? oxide : rule),
        boxShadow: const [
          BoxShadow(color: Color(0x22000000), offset: Offset(0, 2))
        ],
      );

  @override
  Wz198x copyWith({bool? graphiteControls}) =>
      Wz198x(graphiteControls: graphiteControls ?? this.graphiteControls);
  @override
  Wz198x lerp(covariant Wz198x? other, double t) => t < .5 ? this : other ?? this;
}

class Wz198xMark extends StatelessWidget {
  const Wz198xMark({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    label: 'WaveZero Aperture',
    excludeSemantics: true,
    child: Row(children: [
      const CustomPaint(size: Size.square(36), painter: _ApertureMark()),
      const SizedBox(width: 10),
      Flexible(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('WaveZero', maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Wz198x.ink, fontSize: 22,
                fontWeight: FontWeight.w800, letterSpacing: -.8, height: 1.08)),
            const SizedBox(height: 2),
            Text('APERTURE', style: Wz198x.display.copyWith(
              fontSize: 11, color: Wz198x.muted, letterSpacing: 2)),
          ],
        ),
      ),
    ]),
  );
}

class _ApertureMark extends CustomPainter {
  const _ApertureMark();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 108, size.height / 108);
    canvas.drawRRect(RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, 108, 108), const Radius.circular(23)),
      Paint()..color = Wz198x.glass);
    canvas.drawPath(Path()..moveTo(23, 32)..lineTo(36, 32)..lineTo(51, 61)
      ..lineTo(43, 76)..close(), Paint()..color = Wz198x.amber);
    canvas.drawPath(Path()..moveTo(43, 32)..lineTo(56, 32)..lineTo(61, 42)
      ..lineTo(66, 32)..lineTo(85, 32)..lineTo(61, 76)..lineTo(53, 76)
      ..lineTo(60, 62)..close(), Paint()..color = Wz198x.face);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ApertureMark oldDelegate) => false;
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
    this.compact = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool selected;
  final bool primary;
  final bool showLabel;
  final bool compact;

  @override
  Widget build(BuildContext context) => Wz198xMechanicalKey(
        label: wzCopy(context, label),
        onPressed: onPressed,
        selected: selected,
        primary: primary,
        haptic: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            padding: EdgeInsets.symmetric(
                vertical: compact ? 4 : (showLabel ? 7 : 9), horizontal: 3),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Wz198xGlyph(
                      icon: icon,
                      size: primary ? 27 : (compact ? 18 : 20),
                      color: onPressed == null
                          ? Wz198x.rule
                          : selected || primary
                              ? Wz198x.amber
                              : Wz198x.controlInk(context)),
                  if (showLabel) ...[
                    const SizedBox(height: 3),
                    Text(wzCopy(context, label),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: Wz198x.label.copyWith(
                            letterSpacing: .1,
                            fontSize: 11,
                            color: selected || primary
                                ? Wz198x.amber
                                : Wz198x.controlInk(context))),
                  ],
                ]),
          ),
        ),
      );
}

/// Home stays usable with no session. Actions are supplied by the root so
/// the same permission and navigation rules apply as in the main library.
class Wz198xHomePanel extends StatelessWidget {
  const Wz198xHomePanel({
    super.key,
    this.hasTrack = false,
    this.onDevice,
    this.onLibrary,
  });
  final bool hasTrack;
  final VoidCallback? onDevice;
  final VoidCallback? onLibrary;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: Wz198x.console(context),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text('FIELD', style: Wz198x.display.copyWith(
          color: Wz198x.controlLabel(context)))),
        const _Wz198xStripes(),
      ]),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: Wz198x.readout(context),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(wzCopy(context, 'THE ART OF LISTENING'), style: Wz198x.display),
          const SizedBox(height: 8),
          Text(wzCopy(context, hasTrack ? 'Now playing' : 'Your music. Your space.'),
            style: const TextStyle(color: Wz198x.phosphor, fontSize: 28,
              fontWeight: FontWeight.w700, height: 1.2)),
          if (!hasTrack) ...[
            const SizedBox(height: 10),
            Text(wzCopy(context, 'Open your library or browse music on this device.'),
              style: const TextStyle(color: Wz198x.face, fontSize: 15, height: 1.35)),
          ],
        ]),
      ),
      if (!hasTrack) ...[
        if (onLibrary != null) _action(context, 'Open library', Icons.library_music, onLibrary!),
        if (onDevice != null) _action(context, 'Browse device music', Icons.phone_android_rounded, onDevice!),
      ],
    ]),
  );

  Widget _action(BuildContext context, String label, IconData icon, VoidCallback tap) =>
    Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Wz198xMechanicalKey(
        label: wzCopy(context, label), onPressed: tap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Row(children: [
            Wz198xGlyph(icon: icon, color: Wz198x.controlInk(context)),
            const SizedBox(width: 12),
            Expanded(child: Text(wzCopy(context, label), style: TextStyle(
              color: Wz198x.controlInk(context), fontWeight: FontWeight.w600))),
          ]),
        ),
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
    this.knownDuration = true,
    this.hasError = false,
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
  final bool knownDuration;
  final bool hasError;
  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.all(compact ? 8 : 12),
        decoration: Wz198x.console(context),
        child: Row(
          children: [
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onOpen,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: Wz198x.readout(context),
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
                              wzCopy(context, hasError ? 'PLAYBACK ERROR' : hasTrack
                                  ? (isPlaying ? 'PLAYING' : 'PAUSED')
                                  : 'STANDBY'),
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
                          if (hasTrack && knownDuration) ...[
                            const SizedBox(height: 6),
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: LinearProgressIndicator(
                              value: progress.clamp(0.0, 1.0).toDouble(),
                              minHeight: 3,
                              backgroundColor: const Color(0xFF424638),
                              valueColor:
                                  const AlwaysStoppedAnimation(Wz198x.amber),
                            )),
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
  const Wz198xTapeFrame({
    super.key,
    required this.artwork,
    required this.playing,
    this.positionMs = 0,
    this.durationMs,
    this.source,
  });
  final Widget artwork;
  final String? source;
  final bool playing;
  final int positionMs;
  final int? durationMs;
  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(maxWidth: 340),
        padding: const EdgeInsets.all(10),
        decoration: Wz198x.console(context),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              Expanded(child: Text('FIELD  /  ${wzCopy(context, 'TRANSPORT')}',
                style: Wz198x.label.copyWith(color: Wz198x.controlLabel(context)))),
              const _Wz198xStripes(),
            ]),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: Wz198x.readout(context),
              child: Row(children: [
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: ClipRRect(borderRadius: BorderRadius.circular(2), child: artwork),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(width: 64, child: Column(mainAxisSize: MainAxisSize.min, children: [
                  if (source != null && source!.trim().isNotEmpty)
                    Text(source!, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: Wz198x.display.copyWith(letterSpacing: 0)),
                  const SizedBox(height: 10),
                  for (final takeUp in [false, true]) ...[
                    Wz198xReel(positionMs: positionMs, durationMs: durationMs,
                      playing: playing, takeUp: takeUp),
                    const SizedBox(height: 8),
                  ],
                ])),
              ]),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                  child: Text(
                      wzCopy(context, playing ? 'TRANSPORT / PLAY' : 'TRANSPORT / NOT PLAYING'),
                      style: Wz198x.label.copyWith(color: Wz198x.controlLabel(context)))),
              const SizedBox(width: 8),
              Wz198xGlyph(icon: playing ? Icons.play_arrow_rounded : Icons.pause_rounded,
                color: Wz198x.controlInk(context)),
            ]),
          ],
        ),
      );
}

/// Engraved section title with an optional real datum on a phosphor display.
class Wz198xModule extends StatelessWidget {
  const Wz198xModule(
      {super.key,
      required this.code,
      required this.title,
      required this.subtitle,
      this.datum,
      this.icon});
  final String code;
  final String title;
  final String subtitle;
  final String? datum;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        decoration: Wz198x.chassis(raised: false),
        padding: const EdgeInsets.fromLTRB(13, 12, 13, 13),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(wzCopy(context, code), style: Wz198x.label)),
            if (icon != null)
              Wz198xGlyph(icon: icon!, color: Wz198x.oxide, size: 19),
          ]),
          const SizedBox(height: 7),
          Text(wzCopy(context, title),
              style: const TextStyle(
                  color: Wz198x.ink,
                  fontSize: 27,
                  letterSpacing: -1.0,
                  fontWeight: FontWeight.w800,
                  height: 1.12)),
          const SizedBox(height: 5),
          Text(wzCopy(context, subtitle),
              style: const TextStyle(
                  color: Wz198x.muted, fontSize: 12, height: 1.35)),
          if (datum != null) ...[
            const SizedBox(height: 10),
            Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: Wz198x.screen(),
                child: Text(datum!, style: Wz198x.display)),
          ],
        ]),
      );
}

/// A compact archive/finder header, with optional caller-owned actions.
/// Unlike a feature card, this keeps the working content above the fold.
class Wz198xIndexHeading extends StatelessWidget {
  const Wz198xIndexHeading({super.key, required this.code,
    required this.title, this.datum, this.actions = const []});
  final String code;
  final String title;
  final String? datum;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: Wz198x.console(context),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text(wzCopy(context, code),
          style: Wz198x.label.copyWith(color: Wz198x.controlLabel(context)))),
        const _Wz198xStripes(),
      ]),
      const SizedBox(height: 6),
      Text(wzCopy(context, title), style: TextStyle(
        color: Wz198x.controlInk(context), fontSize: 27,
        fontWeight: FontWeight.w800, height: 1.12)),
      if (datum != null || actions.isNotEmpty) ...[
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (datum != null)
              Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: Wz198x.readout(context),
                child: Text(datum!, style: Wz198x.display.copyWith(letterSpacing: .2))),
            ...actions,
          ]),
      ],
    ]),
  );
}

/// A no-data message is a calm instrument readout, not a simulated fault.
class Wz198xEmptyReadout extends StatelessWidget {
  const Wz198xEmptyReadout({super.key, required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: Wz198x.screen(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(wzCopy(context, 'STATUS / STANDBY'), style: Wz198x.display),
          const SizedBox(height: 8),
          Text(message,
              style: const TextStyle(
                  color: Color(0xFFF3E6CA), fontSize: 13, height: 1.4)),
        ]),
      );
}

/// Short, deliberate travel; system reduced motion takes precedence.
class Wz198xMotion {
  const Wz198xMotion._();
  static const keyTravel = Duration(milliseconds: 70);
  static const keyRelease = Duration(milliseconds: 110);
  static const pageEntry = Duration(milliseconds: 150);
  static const reelTracking = Duration(milliseconds: 170);
  static bool reduced(BuildContext context) {
    final media = MediaQuery.maybeOf(context);
    return (media?.disableAnimations ?? false) ||
        (media?.accessibleNavigation ?? false);
  }
}

/// A stable hit target with a physically travelling face. No playback logic.
class Wz198xMechanicalKey extends StatefulWidget {
  const Wz198xMechanicalKey({
    super.key,
    required this.child,
    required this.onPressed,
    this.label,
    this.selected = false,
    this.primary = false,
    this.haptic = false,
  });
  final Widget child;
  final VoidCallback? onPressed;
  final String? label;
  final bool selected;
  final bool primary;
  final bool haptic;

  @override
  State<Wz198xMechanicalKey> createState() => _Wz198xMechanicalKeyState();
}

class _Wz198xMechanicalKeyState extends State<Wz198xMechanicalKey> {
  bool _pressed = false;
  bool _focused = false;
  @override
  void didUpdateWidget(covariant Wz198xMechanicalKey oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onPressed == null) _pressed = false;
  }

  void _press(bool value) {
    if (!mounted || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final dark = widget.selected || widget.primary;
    final graphite = Wz198x.night(context);
    final reduced = Wz198xMotion.reduced(context);
    final sunk = enabled && _pressed;
    final control = Semantics(
      label: widget.label,
      button: true,
      enabled: enabled,
      selected: widget.selected,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(5),
          enableFeedback: false,
          onHighlightChanged: enabled ? _press : null,
          onFocusChange: (value) {
            if (mounted && _focused != value) setState(() => _focused = value);
          },
          onTap: enabled
              ? () {
                  if (widget.haptic) HapticFeedback.selectionClick();
                  widget.onPressed?.call();
                }
              : null,
          child: AnimatedContainer(
            key: const ValueKey('198x-key-face'),
            duration: reduced
                ? Duration.zero
                : sunk
                    ? Wz198xMotion.keyTravel
                    : Wz198xMotion.keyRelease,
            curve: Curves.easeOutCubic,
            transform:
                Matrix4.translationValues(0, !reduced && sunk ? 2.0 : 0.0, 0),
            decoration: BoxDecoration(
              color: dark
                  ? (sunk ? Wz198x.glass : Wz198x.graphite)
                  : graphite
                    ? (sunk ? Wz198x.nightFace : Wz198x.nightControl)
                    : (sunk ? Wz198x.metal : Wz198x.face),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                  color:
                      _focused || widget.selected
                        ? (graphite ? Wz198x.amber : Wz198x.oxide)
                        : (graphite ? Wz198x.nightRule : Wz198x.rule),
                  width: _focused ? 2 : 1),
              boxShadow: sunk
                  ? const []
                  : const [
                      BoxShadow(color: Color(0x39000000), offset: Offset(0, 2)),
                    ],
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: widget.label == null ? widget.child : ExcludeSemantics(child: widget.child),
            ),
          ),
        ),
      ),
    );
    return widget.label == null
        ? control
        : Tooltip(message: widget.label!, excludeFromSemantics: true, child: control);
  }
}

/// Decorative reel travel is derived from native position samples, not a free-running
/// clock or a claimed audio level. Seek discontinuities snap to the new position.
class Wz198xReel extends StatefulWidget {
  const Wz198xReel({
    super.key,
    required this.positionMs,
    required this.playing,
    required this.takeUp,
    this.durationMs,
  });
  final int positionMs;
  final int? durationMs;
  final bool playing;
  final bool takeUp;
  @override
  State<Wz198xReel> createState() => _Wz198xReelState();
}

class _Wz198xReelState extends State<Wz198xReel> {
  bool _smooth = false;
  @override
  void didUpdateWidget(covariant Wz198xReel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final delta = widget.positionMs - oldWidget.positionMs;
    _smooth = widget.playing && oldWidget.playing && delta > 0 && delta <= 1000;
  }

  @override
  Widget build(BuildContext context) {
    final reduced = Wz198xMotion.reduced(context);
    final duration = widget.durationMs;
    final fraction = duration != null && duration > 0
        ? (widget.positionMs / duration).clamp(0.0, 1.0).toDouble()
        : null;
    final spool = fraction == null
        ? .5
        : widget.takeUp
            ? fraction
            : 1 - fraction;
    final turns = math.max(0, widget.positionMs) / 2400.0;
    // Bounded angle increments are interpolated only when native playback advances.
    final angle = reduced ? 0.0 : turns * math.pi * 2;
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        key: ValueKey((widget.playing, reduced)),
        tween: Tween<double>(begin: angle, end: angle),
        duration: !reduced && widget.playing && _smooth
            ? Wz198xMotion.reelTracking
            : Duration.zero,
        curve: Curves.linear,
        builder: (context, value, child) => RepaintBoundary(
          child: CustomPaint(
            size: const Size.square(35),
            painter: Wz198xReelPainter(angle: value, fill: spool),
          ),
        ),
      ),
    );
  }
}

class Wz198xReelPainter extends CustomPainter {
  const Wz198xReelPainter({required this.angle, required this.fill});
  final double angle;
  final double fill;
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2;
    canvas.drawCircle(center, r, Paint()..color = Wz198x.rule);
    canvas.drawCircle(center, r - 1.5, Paint()..color = Wz198x.graphite);
    canvas.drawCircle(center, r * (.40 + .45 * fill),
        Paint()..color = const Color(0xFF68503A));
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final spokes = Paint()
      ..color = Wz198x.metal
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 6; i++) {
      canvas.drawLine(Offset(0, -r * .32), Offset(0, -r * .64), spokes);
      canvas.rotate(math.pi / 3);
    }
    canvas.drawCircle(Offset.zero, r * .28, Paint()..color = Wz198x.face);
    canvas.drawCircle(Offset.zero, r * .12, Paint()..color = Wz198x.ink);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant Wz198xReelPainter oldDelegate) =>
      oldDelegate.angle != angle || oldDelegate.fill != fill;
}

/// Native position and duration only; an unknown duration is not zero length.
class Wz198xTransportClock extends StatelessWidget {
  const Wz198xTransportClock(
      {super.key, required this.positionMs, required this.durationMs});
  final int positionMs;
  final int? durationMs;
  static String format(int? milliseconds) {
    if (milliseconds == null || milliseconds < 0) return '--:--';
    final seconds = milliseconds ~/ 1000;
    return '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: Wz198x.screen(),
        child:
            Row(textDirection: TextDirection.ltr, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(
              child: _readout(
                  wzCopy(context, 'ELAPSED'), format(math.max(0, positionMs)), TextAlign.start)),
          const SizedBox(width: 12),
          Expanded(
              child: _readout(
                  wzCopy(context, 'DURATION'),
                  format(durationMs != null && durationMs! > 0
                      ? durationMs
                      : null),
                  TextAlign.end)),
        ]),
      );
  Widget _readout(String label, String value, TextAlign align) => Column(
          crossAxisAlignment: align == TextAlign.start
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.end,
          children: [
            Text(label,
                style: Wz198x.display.copyWith(fontSize: 9), textAlign: align),
            Text(value, textDirection: TextDirection.ltr,
                style: Wz198x.display.copyWith(fontSize: 19, letterSpacing: .5),
                textAlign: align),
          ]);
}

/// A single child stays mounted through the entrance; no duplicate live players.
class Wz198xPageMotion extends StatefulWidget {
  const Wz198xPageMotion(
      {super.key, required this.destination, required this.child});
  final Object destination;
  final Widget child;
  @override
  State<Wz198xPageMotion> createState() => _Wz198xPageMotionState();
}

class _Wz198xPageMotionState extends State<Wz198xPageMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
      vsync: this, duration: Wz198xMotion.pageEntry, value: 1);
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Wz198xMotion.reduced(context)) _controller.value = 1;
  }

  @override
  void didUpdateWidget(covariant Wz198xPageMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.destination != widget.destination) {
      if (Wz198xMotion.reduced(context)) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween<double>(begin: .65, end: 1)
            .animate(_controller.drive(CurveTween(curve: Curves.easeOutCubic))),
        child: widget.child,
      );
}
