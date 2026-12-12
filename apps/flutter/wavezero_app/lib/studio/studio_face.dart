part of 'studio_desk.dart';

/// APERTURE day/night surfaces. The glass carries only measured file data
/// and actual states. No inferred waveform or synthetic playhead.
class _Face {
  _Face(this.dark, this.ar, this.reduce);
  final bool dark;
  final bool ar;
  final bool reduce;
  Color get body => dark ? Wz198x.graphite : Wz198x.paper;
  Color get face => dark ? Wz198x.nightFace : Wz198x.face;
  Color get ink => dark ? Wz198x.nightInk : Wz198x.ink;
  Color get muted => dark ? Wz198x.nightMuted : Wz198x.muted;
  Color get rule => dark ? Wz198x.nightRule : Wz198x.rule;
  Color get control => dark ? Wz198x.nightControl : Wz198x.metal;
  Color get accent => dark ? Wz198x.amber : Wz198x.oxide;
  Color get glass => dark ? Wz198x.nightGlass : Wz198x.glass;
  static const lamp = Wz198x.amber;
  static const phosphor = Wz198x.phosphor;

  String t(String en, String arabic) => ar ? arabic : en;

  Widget label(String text, {double size = 15, Color? color,
      bool bold = false, bool mono = false, bool ltr = false}) {
    return Text(text,
      textDirection: ltr ? TextDirection.ltr : null,
      style: TextStyle(
        height: 1.32, color: color ?? ink, fontSize: size,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
        fontFamily: mono ? 'monospace' : null,
        letterSpacing: ar ? 0 : (mono ? .55 : (size > 22 ? -.5 : 0)),
        fontFeatures: mono ? const [ui.FontFeature.tabularFigures()] : null,
      ),
    );
  }

  Widget tag(String text) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 6),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Divider(height: 8, thickness: 1, color: rule),
      label(text, mono: true, size: 12, color: accent, bold: true),
    ]),
  );

  Widget plate(List<Widget> children, {bool readout = false}) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(top: 6),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: readout ? glass : control,
      borderRadius: BorderRadius.circular(4),
      border: Border.all(color: rule),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );

  Widget key(String text, IconData icon, VoidCallback? onPressed,
      {bool primary = false, bool warning = false, Key? id}) {
    final color = warning ? (dark ? glass : face) : primary ? phosphor : ink;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: TextButton(
        key: id,
        onPressed: onPressed,
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          foregroundColor: color,
          backgroundColor: warning ? accent : primary ? glass : control,
          disabledForegroundColor: muted,
          disabledBackgroundColor: face,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(3),
            side: BorderSide(color: rule),
          ),
          animationDuration: Duration(milliseconds: reduce ? 0 : 110),
        ),
        child: Row(children: [
          Wz198xGlyph(icon: icon, color: onPressed == null ? muted : color, size: 21),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(
            fontWeight: FontWeight.w600, fontSize: 15,
          ))),
        ]),
      ),
    );
  }

  Widget metadata(_Data p) {
    final cover = p['cover'];
    final kind = switch (p['kind']) {
      'BENCH_TEST' => t('Station  /  Bench test', 'المحطة  /  اختبار'),
      'EVENT_SESSION' => t('Station  /  Session', 'المحطة  /  جلسة'),
      _ => t('Selected file  /  WAV', 'ملف مختار  /  WAV'),
    };
    final details = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      label(kind, mono: true, size: 12, color: muted),
      label(p['title'] as String, size: 23, bold: true),
      label(_clock(p['duration'] as int), mono: true, ltr: true),
    ]);
    if (cover is! typed.Uint8List) return details;
    final art = ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: Image.memory(cover, width: 82, height: 82, cacheWidth: 246,
        fit: BoxFit.contain, excludeFromSemantics: true,
        errorBuilder: (_, __, ___) => Icon(Icons.broken_image_outlined, color: muted),
      ),
    );
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth < MediaQuery.textScalerOf(context).scale(218)) {
        return Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [art, const SizedBox(height: 8), details]);
      }
      return Row(children: [
        art, const SizedBox(width: 12), Expanded(child: details),
      ]);
    });
  }

  Widget timeline(_Data p) {
    final take = _chosen(p);
    final lanes = [
      _Span(t('Source', 'الأصل'), p, _asData(p['backing'])),
      if (take != null) _Span(t('Take', 'الصوت'), take, _asData(p['vocal'])),
    ];
    final length = lanes.map((lane) => lane.end).reduce(math.max);
    return plate([
      Directionality(
        textDirection: TextDirection.ltr,
        child: Wrap(alignment: WrapAlignment.spaceBetween, children: [
          label('0:00', mono: true, size: 12, color: phosphor),
          label(_clock(length), mono: true, size: 12, color: phosphor),
        ]),
      ),
      for (final lane in lanes) ...[
        const SizedBox(height: 8),
        label('${lane.name}   ${lane.muted ? t("Muted", "مكتوم") : ""}',
            color: lamp, size: 13, bold: true),
        Semantics(
          label: t('Start ${lane.start} ms, end ${lane.end} ms',
              'من ${lane.start} إلى ${lane.end} مللي ثانية'),
          child: LayoutBuilder(builder: (context, constraints) {
            final scale = constraints.maxWidth / math.max(1, length);
            return Container(
              margin: const EdgeInsets.only(top: 4),
              height: 12, color: const Color(0xff495548),
              child: Stack(children: [
                Positioned(left: scale * lane.start, top: 0, bottom: 0,
                  width: math.max(0.0, scale * (lane.end - lane.start)),
                  child: ColoredBox(color: lane.muted ? rule : phosphor),
                ),
              ]),
            );
          }),
        ),
      ],
    ], readout: true);
  }
}

class _Span {
  _Span(this.name, _Data track, _Data edit)
      : muted = edit['mute'] as bool,
        start = math.max(0, edit['offset'] as int),
        end = math.max(0, (edit['offset'] as int) + (track['duration'] as int)
            - (edit['start'] as int) - (edit['end'] as int));
  final String name;
  final bool muted;
  final int start;
  final int end;
}

String _clock(int ms) {
  final seconds = ((ms ~/ 1000) % 60).toString().padLeft(2, '0');
  final fraction = (ms % 1000).toString().padLeft(3, '0');
  return '${ms ~/ 60000}:$seconds.$fraction';
}
