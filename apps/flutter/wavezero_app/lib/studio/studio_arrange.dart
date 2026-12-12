part of 'studio_desk.dart';

_Data _cleanEdit() => {
      'start': 0,
      'end': 0,
      'offset': 0,
      'gain': 1.0,
      'mute': false,
    };

extension _Arrange on _StudioDeskState {
  void _beginEdit(bool voice) {
    _editingVoice = voice;
    _draft = _asData(_current![voice ? 'vocal' : 'backing']);
    _go(_Page.arrange);
  }

  _Data _draftState(_Data p) => {
        'selected': p['selected'],
        'backing': _editingVoice ? p['backing'] : _draft,
        'vocal': _editingVoice ? _draft : p['vocal'],
      };

  List<Widget> _arrange(_Data p) {
    final lane = _editingVoice ? _chosen(p)! : p;
    final duration = lane['duration'] as int;
    final draft = _draft!;
    final start = draft['start'] as int;
    final end = draft['end'] as int;
    final offset = draft['offset'] as int;
    final remaining = duration - start - end;
    final level = ((draft['gain'] as num) * 100).round();
    // Keep at least 1 ms audible, including any advance before timeline zero.
    final trimLimit = duration - 1 + math.min<int>(offset, 0);
    return [
      _f.tag(_editingVoice
          ? t('TAKE   /   DRAFT', 'التسجيل   /   مسودة')
          : t('SOURCE   /   DRAFT', 'الأصل   /   مسودة')),
      _f.label(lane['title'] as String, size: 22, bold: true),
      _f.timeline({...p, ..._draftState(p)}),
      _f.label(
          t('Trims remove time from each end. A negative offset starts earlier and skips audio before zero.',
              'يُقتطع الزمن من البداية والنهاية. الإزاحة السالبة تقدّم الصوت وتتجاوز ما يسبق الصفر.'),
          size: 14,
          color: _f.muted),
      _scale(t('Trim head', 'اقتطاع البداية'), start, 0, trimLimit - end,
          (v) => _setDraft('start', v)),
      _scale(t('Trim tail', 'اقتطاع النهاية'), end, 0, trimLimit - start,
          (v) => _setDraft('end', v)),
      _scale(t('Offset', 'الإزاحة'), offset, math.max(-60000, 1 - remaining),
          60000, (v) => _setDraft('offset', v)),
      _scale(t('Level', 'المستوى'), level, 0, 150,
          (v) => _setDraft('gain', v / 100),
          unit: '%'),
      _check(t('Mute lane', 'كتم المسار'), draft['mute'] as bool,
          (v) => draft['mute'] = v),
      _f.key(t('Save arrangement', 'حفظ التوزيع'), Icons.check_rounded,
          () => _change('edit', _draftState(p)),
          primary: true, id: const Key('studio.saveArrangement')),
      _f.actionBank([
        _f.key(t('Reset these controls', 'إعادة ضبط هذا المسار'),
            Icons.restart_alt, _resetDraft),
        _f.key(t('Discard changes', 'تجاهل التعديلات'), Icons.close_rounded,
            _back),
      ]),
    ];
  }

  Widget _scale(
      String name, int value, int min, int max, ValueChanged<int> update,
      {String unit = 'ms'}) {
    final low = math.min(min, value);
    final high = math.max(max, value);
    final enabled = low < high;
    String format(int n) => '$n $unit';
    final small = unit == '%' ? 1 : 5;
    return _f.plate([
      Wrap(alignment: WrapAlignment.spaceBetween, spacing: 8, children: [
        _f.label(name, bold: true),
        _f.label(format(value), mono: true, ltr: true, color: _f.accent),
      ]),
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(children: [
          IconButton(
            tooltip: '${t("Decrease", "خفض")} $name · ${format(small)}',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: const Icon(Icons.remove),
            color: _f.ink,
            onPressed:
                value > low ? () => update(math.max(low, value - small)) : null,
          ),
          Expanded(
              child: Semantics(
            label: name,
            child: SizedBox(
                height: 48,
                child: Slider(
                  min: low.toDouble(),
                  max: high.toDouble(),
                  value: value.toDouble(),
                  activeColor: _f.accent,
                  inactiveColor: _f.rule,
                  onChanged: enabled ? (v) => update(v.round()) : null,
                  semanticFormatterCallback: (v) => format(v.round()),
                )),
          )),
          IconButton(
            tooltip: '${t("Increase", "رفع")} $name · ${format(small)}',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: const Icon(Icons.add),
            color: _f.ink,
            onPressed: value < high
                ? () => update(math.min(high, value + small))
                : null,
          ),
        ]),
      ),
    ]);
  }
}
