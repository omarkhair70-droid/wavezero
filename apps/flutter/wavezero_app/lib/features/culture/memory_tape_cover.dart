import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../design/analog198x.dart';
import 'memory_tapes_store.dart';

Color wzMemoryAccent(WzMemoryPalette palette) => switch (palette) {
      WzMemoryPalette.afterHours => const Color(0xFF9D3F2B),
      WzMemoryPalette.daylight => const Color(0xFFB67535),
      WzMemoryPalette.stillness => const Color(0xFF435D58),
    };

/// Original editorial cassette sleeve. No private note, recording, or brand assets.
class WzMemoryTapeCover extends StatelessWidget {
  const WzMemoryTapeCover({super.key, required this.tape});
  final WzMemoryTape tape;
  @override
  Widget build(BuildContext context) {
    final accent = wzMemoryAccent(tape.palette);
    return Container(
      color: Wz198x.face,
      padding: const EdgeInsets.all(14),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              Expanded(
                  child: Text('WAVEZERO / CULTURAL SERIES',
                      style: Wz198x.label.copyWith(letterSpacing: .9))),
              const Text('198X',
                  style: TextStyle(
                      fontSize: 21,
                      color: Wz198x.ink,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1)),
            ]),
            const SizedBox(height: 8),
            const Divider(height: 1, color: Wz198x.ink),
            const SizedBox(height: 12),
            AspectRatio(
                aspectRatio: 1.65,
                child: CustomPaint(painter: _SleevePainter(accent))),
            const SizedBox(height: 12),
            Text('SIDE A / ${tape.palette.label.toUpperCase()}',
                style: Wz198x.label.copyWith(color: accent)),
            const SizedBox(height: 5),
            Text(tape.title,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.start,
                style: const TextStyle(
                    color: Wz198x.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 25,
                    height: 1.1,
                    letterSpacing: -.8)),
            if (tape.trackTitle != null) ...[
              const SizedBox(height: 9),
              Text(
                  [tape.trackTitle!, if (tape.artist != null) tape.artist!]
                      .join(' / '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Wz198x.muted, fontSize: 12, height: 1.25)),
            ],
            const SizedBox(height: 16),
            const Divider(height: 1, color: Wz198x.rule),
            const SizedBox(height: 9),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Expanded(
                  child: Text('THE NIGHT WE NEVER LIVED', style: Wz198x.label)),
              const SizedBox(width: 8),
              Text(tape.dateLabel,
                  style: Wz198x.label.copyWith(letterSpacing: .2)),
            ]),
            const SizedBox(height: 6),
            const Text('A MEMORY MADE NOW.',
                style: TextStyle(
                    color: Wz198x.muted, fontSize: 9, letterSpacing: 1.4)),
          ]),
    );
  }
}

class _SleevePainter extends CustomPainter {
  const _SleevePainter(this.accent);
  final Color accent;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = accent);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final ink = Paint()..color = Wz198x.graphite;
    final line = Paint()
      ..color = const Color(0xFFE8E3D6)
      ..strokeWidth = 1;
    // Original line engravings, offset discs and a cassette aperture.
    for (var i = 0; i < 9; i++) {
      final x = w * (.12 + i * .105);
      canvas.drawLine(Offset(x, 0), Offset(x - h * .6, h), line);
    }
    canvas.drawCircle(Offset(w * .77, h * .22), h * .40, ink);
    canvas.drawCircle(
        Offset(w * .77, h * .22), h * .33, Paint()..color = accent);
    final aperture = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * .12, h * .34, w * .76, h * .44),
        const Radius.circular(7));
    canvas.drawRRect(aperture, ink);
    canvas.drawRRect(
        aperture,
        Paint()
          ..color = Wz198x.metal
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2);
    for (final x in [w * .29, w * .71]) {
      final c = Offset(x, h * .56);
      canvas.drawCircle(c, h * .15, Paint()..color = Wz198x.paper);
      canvas.drawCircle(c, h * .095, ink);
      for (var j = 0; j < 6; j++) {
        final a = j * math.pi / 3;
        canvas.drawLine(c + Offset(math.cos(a), math.sin(a)) * h * .045,
            c + Offset(math.cos(a), math.sin(a)) * h * .085, line);
      }
    }
    canvas.drawRect(Rect.fromLTWH(w * .43, h * .52, w * .14, h * .08),
        Paint()..color = Wz198x.amber);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SleevePainter oldDelegate) =>
      oldDelegate.accent != accent;
}
