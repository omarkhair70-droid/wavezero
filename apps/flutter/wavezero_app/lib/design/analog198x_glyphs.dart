import 'package:flutter/material.dart';

/// Original line glyphs, designed for the 198X chassis rather than imported art.
/// Unsupported icons deliberately keep the original Flutter symbol.
class Wz198xGlyph extends StatelessWidget {
  const Wz198xGlyph(
      {super.key, required this.icon, required this.color, this.size = 20});
  final IconData icon;
  final Color color;
  final double size;

  static const _supported = <IconData>[
    Icons.search_rounded,
    Icons.library_music_rounded,
    Icons.play_arrow_rounded,
    Icons.pause_rounded,
    Icons.skip_previous_rounded,
    Icons.skip_next_rounded,
    Icons.queue_music_rounded,
    Icons.playlist_play_rounded,
    Icons.download_done_rounded,
    Icons.storage_rounded,
    Icons.phone_android_rounded,
    Icons.settings_outlined,
    Icons.tune_rounded,
    Icons.history_rounded,
    Icons.arrow_back_rounded,
    Icons.add_rounded,
    Icons.close_rounded,
    Icons.refresh_rounded,
  ];

  @override
  Widget build(BuildContext context) => _supported.contains(icon)
      ? ExcludeSemantics(
          child: CustomPaint(
              size: Size.square(size), painter: _GlyphPainter(icon, color)))
      : Icon(icon, color: color, size: size);
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.icon, this.color);
  final IconData icon;
  final Color color;

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.scale(size.width / 24, size.height / 24);
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square
      ..strokeJoin = StrokeJoin.round;
    void line(double x, double y, double xx, double yy) =>
        c.drawLine(Offset(x, y), Offset(xx, yy), p);
    void rect(double x, double y, double w, double h) =>
        c.drawRect(Rect.fromLTWH(x, y, w, h), p);
    void circle(double x, double y, double r) =>
        c.drawCircle(Offset(x, y), r, p);
    void triangle(bool reverse, double left, double right) {
      final path = Path()
        ..moveTo(reverse ? right : left, 5)
        ..lineTo(reverse ? left : right, 12)
        ..lineTo(reverse ? right : left, 19)
        ..close();
      c.drawPath(path, Paint()..color = color);
    }

    if (icon == Icons.play_arrow_rounded) {
      triangle(false, 7, 19);
    } else if (icon == Icons.pause_rounded) {
      final fill = Paint()..color = color;
      c.drawRect(const Rect.fromLTWH(6, 5, 4, 14), fill);
      c.drawRect(const Rect.fromLTWH(14, 5, 4, 14), fill);
    } else if (icon == Icons.skip_next_rounded ||
        icon == Icons.skip_previous_rounded) {
      final reverse = icon == Icons.skip_previous_rounded;
      triangle(reverse, reverse ? 7 : 4, reverse ? 20 : 17);
      line(reverse ? 4 : 20, 5, reverse ? 4 : 20, 19);
    } else if (icon == Icons.search_rounded) {
      circle(10, 10, 5.8);
      line(14.5, 14.5, 20.5, 20.5);
    } else if (icon == Icons.library_music_rounded) {
      rect(3, 5, 18, 14);
      line(3, 9, 21, 9);
      circle(8, 14, 2);
      circle(16, 14, 2);
      line(10, 14, 14, 14);
    } else if (icon == Icons.queue_music_rounded ||
        icon == Icons.playlist_play_rounded) {
      line(3, 6, 20, 6);
      line(3, 12, 13, 12);
      line(3, 18, 13, 18);
      c.drawPath(
          Path()
            ..moveTo(17, 11)
            ..lineTo(22, 15)
            ..lineTo(17, 19)
            ..close(),
          Paint()..color = color);
    } else if (icon == Icons.download_done_rounded) {
      line(12, 3, 12, 15);
      line(7, 10, 12, 15);
      line(12, 15, 17, 10);
      line(4, 16, 4, 21);
      line(4, 21, 20, 21);
      line(20, 21, 20, 16);
    } else if (icon == Icons.storage_rounded) {
      rect(3, 4, 18, 7);
      rect(3, 13, 18, 7);
      line(6, 7.5, 8, 7.5);
      line(6, 16.5, 8, 16.5);
    } else if (icon == Icons.phone_android_rounded) {
      rect(6, 2, 12, 20);
      line(9, 5, 15, 5);
      line(10, 19, 14, 19);
    } else if (icon == Icons.settings_outlined || icon == Icons.tune_rounded) {
      for (final x in [5.0, 12.0, 19.0]) {
        final y = x == 12 ? 16.0 : 8.0;
        line(x, 3, x, y - 2);
        line(x, y + 2, x, 21);
        rect(x - 2, y - 2, 4, 4);
      }
    } else if (icon == Icons.history_rounded) {
      circle(12, 12, 8);
      line(12, 7, 12, 12);
      line(12, 12, 16, 14);
    } else if (icon == Icons.arrow_back_rounded) {
      line(4, 12, 21, 12);
      line(4, 12, 10, 6);
      line(4, 12, 10, 18);
    } else if (icon == Icons.add_rounded) {
      line(12, 4, 12, 20);
      line(4, 12, 20, 12);
    } else if (icon == Icons.close_rounded) {
      line(5, 5, 19, 19);
      line(5, 19, 19, 5);
    } else if (icon == Icons.refresh_rounded) {
      c.drawArc(const Rect.fromLTWH(4, 4, 16, 16), .05, 5.4, false, p);
      line(20, 4, 20, 11);
      line(20, 11, 13, 11);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _GlyphPainter old) =>
      old.icon != icon || old.color != color;
}
