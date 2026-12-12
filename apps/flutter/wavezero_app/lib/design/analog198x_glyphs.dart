import 'package:flutter/material.dart';

/// W05 drawings translated directly to 24-unit paths. No font or SVG runtime.
class Wz198xGlyph extends StatelessWidget {
  const Wz198xGlyph({
    super.key,
    required this.icon,
    required this.color,
    this.size = 20,
  });
  final IconData icon;
  final Color color;
  final double size;

  static final symbols = <IconData, String>{
    Icons.home_filled: 'listen',
    Icons.library_music: 'index',
    Icons.library_music_rounded: 'index',
    Icons.play_arrow_rounded: 'play',
    Icons.pause_rounded: 'pause',
    Icons.skip_previous_rounded: 'previous',
    Icons.skip_next_rounded: 'next',
    Icons.search_rounded: 'search',
    Icons.queue_music_rounded: 'queue',
    Icons.playlist_play_rounded: 'queue',
    Icons.repeat_rounded: 'repeat',
    Icons.favorite_border_rounded: 'heart',
    Icons.favorite_rounded: 'heart',
    Icons.keyboard_arrow_down_rounded: 'down',
    Icons.keyboard_arrow_up_rounded: 'up',
    Icons.close_rounded: 'close',
    Icons.check_rounded: 'check',
    Icons.volume_up_rounded: 'volume',
    Icons.album_outlined: 'memory',
    Icons.move_to_inbox_rounded: 'import',
    Icons.file_download_rounded: 'import',
    Icons.download_done_rounded: 'check',
    Icons.phone_android_rounded: 'device',
    Icons.settings_outlined: 'settings',
    Icons.tune_rounded: 'signal',
    Icons.history_rounded: 'history',
    Icons.wifi_off_rounded: 'offline',
    Icons.more_horiz_rounded: 'more',
    Icons.arrow_back_rounded: 'back',
    // Keep Stage 01 commands that do not have a W05 equivalent.
    Icons.storage_rounded: 'storage',
    Icons.add_rounded: 'add',
    Icons.refresh_rounded: 'refresh',
  };

  @override
  Widget build(BuildContext context) {
    final symbol = symbols[icon];
    if (symbol == null) return Icon(icon, color: color, size: size);
    final mirror = symbol == 'back' && Directionality.of(context) == TextDirection.rtl;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _GlyphPainter(symbol, color, mirror),
      ),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.symbol, this.color, this.mirror);
  final String symbol;
  final Color color;
  final bool mirror;

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.scale(size.width / 24, size.height / 24);
    if (mirror) {
      c.translate(24, 0);
      c.scale(-1, 1);
    }
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.7
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square
      ..strokeJoin = StrokeJoin.round;
    void line(double x, double y, double xx, double yy) =>
        c.drawLine(Offset(x, y), Offset(xx, yy), p);
    void rect(double x, double y, double w, double h, [double r = 0]) =>
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)), p);
    void circle(double x, double y, double r) =>
        c.drawCircle(Offset(x, y), r, p);
    void shape(Path path) => c.drawPath(path, p);
    switch (symbol) {
      case 'listen':
        shape(Path()..moveTo(3, 13)..lineTo(6, 13)..lineTo(9, 6)
          ..lineTo(13, 19)..lineTo(16, 10)..lineTo(18, 13)..lineTo(21, 13));
      case 'index':
        rect(4, 4, 16, 16, 1);
        line(8, 4, 8, 20);
        line(11, 8, 17, 8);
        line(11, 12, 17, 12);
        line(11, 16, 15, 16);
      case 'play':
        p.style = PaintingStyle.fill;
        shape(Path()..moveTo(9, 5)..lineTo(20, 12)..lineTo(9, 19)..close());
      case 'pause':
        p.strokeWidth = 4;
        line(8, 5, 8, 19);
        line(16, 5, 16, 19);
      case 'previous':
        line(5, 5, 5, 19);
        shape(Path()..moveTo(18, 5)..lineTo(8, 12)..lineTo(18, 19)..close());
      case 'next':
        line(19, 5, 19, 19);
        shape(Path()..moveTo(6, 5)..lineTo(16, 12)..lineTo(6, 19)..close());
      case 'search':
        circle(10, 10, 5.5);
        line(14.5, 14.5, 19.5, 19.5);
      case 'queue':
        line(4, 6, 20, 6);
        line(4, 12, 16, 12);
        line(4, 18, 12, 18);
        shape(Path()..moveTo(16, 15)..lineTo(20, 18)..lineTo(16, 21)..close());
      case 'repeat':
        shape(Path()..moveTo(4, 10)..lineTo(4, 7)..lineTo(18, 7)
          ..moveTo(15, 4)..lineTo(18, 7)..lineTo(15, 10)
          ..moveTo(20, 14)..lineTo(20, 17)..lineTo(6, 17)
          ..moveTo(9, 14)..lineTo(6, 17)..lineTo(9, 20));
      case 'heart':
        shape(Path()..moveTo(12, 20)..lineTo(5, 13)..cubicTo(0, 8, 7, 3, 12, 8)
          ..cubicTo(17, 3, 24, 8, 19, 13)..close());
      case 'down':
        shape(Path()..moveTo(6, 9)..lineTo(12, 15)..lineTo(18, 9));
      case 'up':
        shape(Path()..moveTo(6, 15)..lineTo(12, 9)..lineTo(18, 15));
      case 'close':
        line(6, 6, 18, 18);
        line(18, 6, 6, 18);
      case 'check':
        shape(Path()..moveTo(5, 12)..lineTo(10, 17)..lineTo(19, 7));
      case 'volume':
        shape(Path()..moveTo(4, 9)..lineTo(8, 9)..lineTo(13, 5)..lineTo(13, 19)
          ..lineTo(8, 15)..lineTo(4, 15)..close()
          ..moveTo(16, 9)..cubicTo(19, 11, 19, 13, 16, 15)
          ..moveTo(19, 6)..cubicTo(24, 10, 24, 14, 19, 18));
      case 'memory':
        rect(3, 6, 18, 12, 1);
        circle(8, 11, 2);
        circle(16, 11, 2);
        line(8, 13, 16, 13);
        shape(Path()..moveTo(6, 18)..lineTo(8, 15)..lineTo(16, 15)..lineTo(18, 18));
      case 'import':
        line(12, 3, 12, 15);
        shape(Path()..moveTo(7, 10)..lineTo(12, 15)..lineTo(17, 10)
          ..moveTo(4, 16)..lineTo(4, 21)..lineTo(20, 21)..lineTo(20, 16));
      case 'device':
        rect(7, 3, 10, 18, 2);
        line(10, 17, 14, 17);
      case 'settings':
        line(4, 7, 6, 7);
        line(12, 7, 20, 7);
        line(4, 17, 12, 17);
        line(18, 17, 20, 17);
        circle(9, 7, 3);
        circle(15, 17, 3);
      case 'signal':
        for (final (x, y) in const [(5.0, 9.0), (12.0, 14.0), (19.0, 6.0)]) {
          line(x, 4, x, y);
          line(x, y + 4, x, 20);
          rect(x - 2, y, 4, 4);
        }
      case 'history':
        shape(Path()..moveTo(4, 10)
          ..arcToPoint(const Offset(6, 18), radius: const Radius.circular(8), largeArc: true)
          ..moveTo(4, 4)..lineTo(4, 10)..lineTo(10, 10)
          ..moveTo(12, 7)..lineTo(12, 13)..lineTo(16, 15));
      case 'offline':
        shape(Path()..moveTo(4, 9)..arcToPoint(const Offset(20, 9), radius: const Radius.circular(13))
          ..moveTo(7, 13)..arcToPoint(const Offset(17, 13), radius: const Radius.circular(8))
          ..moveTo(10, 17)..arcToPoint(const Offset(14, 17), radius: const Radius.circular(3)));
        line(12, 20.9, 12, 21);
        line(3, 3, 21, 21);
      case 'more':
        for (final x in [5.0, 12.0, 19.0]) {
          circle(x, 12, 1);
        }
      case 'back':
        line(20, 12, 4, 12);
        shape(Path()..moveTo(10, 6)..lineTo(4, 12)..lineTo(10, 18));
      case 'storage':
        rect(3, 4, 18, 7);
        rect(3, 13, 18, 7);
        line(6, 7.5, 8, 7.5);
        line(6, 16.5, 8, 16.5);
      case 'add':
        line(12, 4, 12, 20);
        line(4, 12, 20, 12);
      case 'refresh':
        c.drawArc(const Rect.fromLTWH(4, 4, 16, 16), .05, 5.4, false, p);
        line(20, 4, 20, 11);
        line(20, 11, 13, 11);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _GlyphPainter old) =>
      old.symbol != symbol || old.color != color || old.mirror != mirror;
}
