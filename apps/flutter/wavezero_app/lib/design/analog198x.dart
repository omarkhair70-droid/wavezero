import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'analog198x_glyphs.dart';
export 'analog198x_glyphs.dart';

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
  Widget build(BuildContext context) => Wz198xMechanicalKey(
        label: label,
        onPressed: onPressed,
        selected: selected,
        primary: primary,
        haptic: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            padding: EdgeInsets.symmetric(
                vertical: showLabel ? 7 : 9, horizontal: 3),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Wz198xGlyph(
                      icon: icon,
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
                ]),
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
  const Wz198xTapeFrame({
    super.key,
    required this.artwork,
    required this.playing,
    this.positionMs = 0,
    this.durationMs,
  });
  final Widget artwork;
  final bool playing;
  final int positionMs;
  final int? durationMs;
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
                Wz198xReel(
                    positionMs: positionMs,
                    durationMs: durationMs,
                    playing: playing,
                    takeUp: false),
                const SizedBox(width: 8),
                Expanded(
                    child: AspectRatio(
                        aspectRatio: 1,
                        child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: artwork))),
                const SizedBox(width: 8),
                Wz198xReel(
                    positionMs: positionMs,
                    durationMs: durationMs,
                    playing: playing,
                    takeUp: true),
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
            Expanded(child: Text(code, style: Wz198x.label)),
            if (icon != null)
              Wz198xGlyph(icon: icon!, color: Wz198x.oxide, size: 19),
          ]),
          const SizedBox(height: 7),
          Text(title,
              style: const TextStyle(
                  color: Wz198x.ink,
                  fontSize: 27,
                  letterSpacing: -1.0,
                  fontWeight: FontWeight.w800,
                  height: 1.12)),
          const SizedBox(height: 5),
          Text(subtitle,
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

/// A no-data message is a calm instrument readout, not a simulated fault.
class Wz198xEmptyReadout extends StatelessWidget {
  const Wz198xEmptyReadout({super.key, required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: Wz198x.screen(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('STATUS / STANDBY', style: Wz198x.display),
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
  static const keyTravel = Duration(milliseconds: 72);
  static const keyRelease = Duration(milliseconds: 125);
  static const pageEntry = Duration(milliseconds: 210);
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
          enableFeedback: !widget.haptic,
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
                  : (sunk ? Wz198x.metal : Wz198x.face),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                  color:
                      _focused || widget.selected ? Wz198x.oxide : Wz198x.rule,
                  width: _focused ? 2 : 1),
              boxShadow: sunk
                  ? const []
                  : const [
                      BoxShadow(color: Color(0x39000000), offset: Offset(0, 2)),
                    ],
            ),
            child: widget.child,
          ),
        ),
      ),
    );
    return widget.label == null
        ? control
        : Tooltip(message: widget.label!, child: control);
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
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(
              child: _readout(
                  'ELAPSED', format(math.max(0, positionMs)), TextAlign.start)),
          const SizedBox(width: 12),
          Expanded(
              child: _readout(
                  'DURATION',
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
            Text(value,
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
        child: SlideTransition(
          position: Tween<Offset>(
                  begin: const Offset(0, .012), end: Offset.zero)
              .animate(
                  _controller.drive(CurveTween(curve: Curves.easeOutCubic))),
          child: widget.child,
        ),
      );
}
