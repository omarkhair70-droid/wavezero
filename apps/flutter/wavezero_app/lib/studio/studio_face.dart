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

  Widget label(String text,
      {double size = 15,
      Color? color,
      bool bold = false,
      bool mono = false,
      bool ltr = false}) {
    return Text(
      text,
      textDirection: ltr ? TextDirection.ltr : null,
      style: TextStyle(
        height: 1.32,
        color: color ?? ink,
        fontSize: size,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
        fontFamily: mono ? 'monospace' : null,
        letterSpacing: ar ? 0 : (mono ? .55 : (size > 22 ? -.5 : 0)),
        fontFeatures: mono ? const [ui.FontFeature.tabularFigures()] : null,
      ),
    );
  }

  Widget tag(String text) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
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
    final color = warning
        ? (dark ? glass : face)
        : primary
            ? phosphor
            : ink;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: TextButton(
        key: id,
        onPressed: onPressed,
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          foregroundColor: color,
          backgroundColor: warning
              ? accent
              : primary
                  ? glass
                  : control,
          disabledForegroundColor: muted,
          disabledBackgroundColor: face,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(3),
            side: BorderSide(color: rule),
          ),
          animationDuration: Duration(milliseconds: reduce ? 0 : 110),
        ),
        child: Row(children: [
          Wz198xGlyph(
              icon: icon, color: onPressed == null ? muted : color, size: 21),
          const SizedBox(width: 12),
          Expanded(
              child: Text(text,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ))),
        ]),
      ),
    );
  }

  Widget actionBank(List<Widget> actions) => LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 360 &&
              MediaQuery.textScalerOf(context).scale(15) <= 18;
          final width =
              wide ? (constraints.maxWidth - 8) / 2 : constraints.maxWidth;
          return Wrap(spacing: 8, runSpacing: 2, children: [
            for (final action in actions) SizedBox(width: width, child: action),
          ]);
        },
      );

  Widget projectCard(_Data p, bool recent, VoidCallback open) => Semantics(
        button: true,
        child: Material(
          color: control,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
              side: BorderSide(color: rule)),
          child: InkWell(
            key: ValueKey('project-${p["id"]}'),
            onTap: open,
            borderRadius: BorderRadius.circular(4),
            child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (recent)
                      Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: label(t('RESUME PROJECT', 'متابعة المشروع'),
                              size: 11, mono: true, color: accent, bold: true)),
                    metadata(p),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(
                          child: label(t('Open project', 'فتح المشروع'),
                              size: 13, color: muted, bold: true)),
                      Wz198xGlyph(
                          icon: Icons.arrow_forward_rounded,
                          color: accent,
                          size: 20),
                    ]),
                  ],
                )),
          ),
        ),
      );

  /// This records elapsed sample time, not estimated microphone amplitude.
  Widget captureClock(int elapsed) => plate([
        Row(children: [
          Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: lamp, shape: BoxShape.circle)),
          const SizedBox(width: 9),
          Expanded(
              child: label(t('Recording', 'جارٍ التسجيل'),
                  color: lamp, bold: true, mono: true)),
        ]),
        const SizedBox(height: 12),
        label(_clock(elapsed),
            mono: true, size: 31, ltr: true, color: phosphor),
        const SizedBox(height: 10),
        Directionality(
            textDirection: TextDirection.ltr,
            child: LinearProgressIndicator(
              key: const Key('studio.captureProgress'),
              value: (elapsed / 60000).clamp(0.0, 1.0).toDouble(),
              backgroundColor: const Color(0xff495548),
              color: phosphor,
              minHeight: 5,
              semanticsLabel: t('Recording time used', 'زمن التسجيل المستخدم'),
            )),
        const SizedBox(height: 8),
        label(
            t('Native elapsed time / 60 s limit',
                'زمن التسجيل الفعلي / حد ٦٠ ثانية'),
            size: 12,
            color: phosphor),
      ], readout: true);

  Widget metadata(_Data p) {
    final cover = p['cover'];
    final kind = switch (p['kind']) {
      'BENCH_TEST' => t('Station  /  Bench test', 'المحطة  /  اختبار'),
      'EVENT_SESSION' => t('Station  /  Session', 'المحطة  /  جلسة'),
      _ => t('Selected file  /  WAV', 'ملف مختار  /  WAV'),
    };
    final details =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      label(kind, mono: true, size: 12, color: muted),
      label(p['title'] as String, size: 23, bold: true),
      label(_clock(p['duration'] as int), mono: true, ltr: true),
    ]);
    if (cover is! typed.Uint8List) return details;
    final art = ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: Image.memory(
        cover,
        width: 82,
        height: 82,
        cacheWidth: 246,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        errorBuilder: (_, __, ___) =>
            Icon(Icons.broken_image_outlined, color: muted),
      ),
    );
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth < MediaQuery.textScalerOf(context).scale(218)) {
        return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [art, const SizedBox(height: 8), details]);
      }
      return Row(children: [
        art,
        const SizedBox(width: 12),
        Expanded(child: details),
      ]);
    });
  }

  Widget timeline(_Data p) {
    final take = _chosen(p);
    final lanes = [
      _Span('source', t('Source', 'الأصل'), p, _asData(p['backing'])),
      if (take != null)
        _Span('take', t('Take', 'الصوت'), take, _asData(p['vocal'])),
    ];
    final length = math.max(1, lanes.map((lane) => lane.end).reduce(math.max));
    return KeyedSubtree(
        key: const Key('studio.timeline'),
        child: plate([
          Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              runSpacing: 4,
              children: [
                label(t('ARRANGEMENT', 'التوزيع'),
                    mono: true, size: 11, color: lamp, bold: true),
                label(
                    t('${lanes.length} active lanes',
                        'المسارات المختارة: ${lanes.length}'),
                    size: 12,
                    color: phosphor),
              ]),
          const SizedBox(height: 9),
          Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                      child:
                          label('0:00', mono: true, size: 12, color: phosphor)),
                  Flexible(
                      child: label(_clock(length),
                          mono: true, size: 12, color: phosphor)),
                ],
              )),
          const SizedBox(height: 3),
          for (final lane in lanes) ...[
            const SizedBox(height: 9),
            Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 7,
                runSpacing: 3,
                children: [
                  label(lane.name, color: phosphor, size: 13, bold: true),
                  label(lane.muted ? t('Muted', 'مكتوم') : '${lane.gain}%',
                      color: lamp, size: 12, mono: true, ltr: !lane.muted),
                ]),
            Semantics(
              label: t('Start ${lane.start} ms, end ${lane.end} ms',
                  'من ${lane.start} إلى ${lane.end} مللي ثانية'),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: LayoutBuilder(builder: (context, constraints) {
                  final scale =
                      math.max(0.0, constraints.maxWidth - 2) / length;
                  return Container(
                    key: ValueKey('studio.lane.${lane.id}'),
                    margin: const EdgeInsets.only(top: 5),
                    height: 32,
                    decoration: BoxDecoration(
                        color: const Color(0xff354136),
                        border: Border.all(color: const Color(0xff596759))),
                    child: Stack(clipBehavior: Clip.hardEdge, children: [
                      for (var tick = 1; tick < 8; tick++)
                        Positioned(
                            left: (constraints.maxWidth - 2) * tick / 8,
                            top: 0,
                            bottom: 0,
                            width: 1,
                            child: const ColoredBox(color: Color(0xff566557))),
                      Positioned(
                        left: scale * lane.start,
                        top: 3,
                        bottom: 3,
                        width: math.max(0.0, scale * (lane.end - lane.start)),
                        child: ColoredBox(
                            key: ValueKey('studio.span.${lane.id}'),
                            color: lane.muted
                                ? rule
                                : lane.id == 'source'
                                    ? phosphor
                                    : lamp),
                      ),
                    ]),
                  );
                }),
              ),
            ),
            const SizedBox(height: 4),
            label('${_clock(lane.start)} — ${_clock(lane.end)}',
                color: phosphor, size: 11, mono: true, ltr: true),
          ],
          const SizedBox(height: 8),
          label(
              t('Timeline shows trim and offset, not a waveform.',
                  'يعرض الخط الزمني الاقتطاع والإزاحة، وليس موجة صوتية.'),
              size: 11,
              color: phosphor),
        ], readout: true));
  }
}

class _Span {
  _Span(this.id, this.name, _Data track, _Data edit)
      : muted = edit['mute'] as bool,
        gain = ((edit['gain'] as num) * 100).round(),
        start = math.max(0, edit['offset'] as int),
        end = math.max(
            0,
            (edit['offset'] as int) +
                (track['duration'] as int) -
                (edit['start'] as int) -
                (edit['end'] as int));
  final String id;
  final String name;
  final int gain;
  final bool muted;
  final int start;
  final int end;
}

String _clock(int ms) {
  final seconds = ((ms ~/ 1000) % 60).toString().padLeft(2, '0');
  final fraction = (ms % 1000).toString().padLeft(3, '0');
  return '${ms ~/ 60000}:$seconds.$fraction';
}
