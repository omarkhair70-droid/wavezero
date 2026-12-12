import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../../design/analog198x.dart';
import 'memory_cover_export.dart';
import 'memory_tape_cover.dart';
import 'memory_tapes_store.dart';

/// A compact editorial invitation, not a second full-screen product hero.
class Wz198xCultureEntry extends StatelessWidget {
  const Wz198xCultureEntry({super.key, required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(8),
          child: Ink(
            decoration: Wz198x.chassis(raised: false),
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
                  child: Row(children: [
                    Expanded(child: Text(wzCopy(context, 'CULTURAL SERIES / 001'),
                        style: Wz198x.label.copyWith(fontSize: 10))),
                    Text('198X', style: Wz198x.label.copyWith(color: Wz198x.oxide)),
                  ]),
                ),
                const SizedBox(height: 5),
                Container(
                  decoration: Wz198x.screen(),
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                  child: Row(children: [
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(wzCopy(context, 'THE NIGHT WE NEVER LIVED'),
                            style: Wz198x.display.copyWith(fontSize: 10)),
                        const SizedBox(height: 4),
                        Text(wzCopy(context, 'A memory made now.'),
                            style: const TextStyle(fontSize: 20, height: 1.15,
                                fontWeight: FontWeight.w700, color: Wz198x.face,
                                letterSpacing: -.35)),
                        const SizedBox(height: 4),
                        Text(wzCopy(context, 'ENTER THE EXPERIENCE'),
                            style: Wz198x.display.copyWith(fontSize: 10)),
                      ],
                    )),
                    const SizedBox(width: 8),
                    Icon(Directionality.of(context) == TextDirection.rtl
                        ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded,
                        color: Wz198x.amber, size: 21),
                  ]),
                ),
              ],
            ),
          ),
        ),
      );
}

/// A studio access key with the same materials as the transport and index.
class Wz198xStudioEntry extends StatelessWidget {
  const Wz198xStudioEntry({super.key, required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'WaveZero Studio',
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(5),
        child: Ink(
          decoration: Wz198x.screen(),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(children: [
            const Wz198xGlyph(icon: Icons.multitrack_audio_rounded,
                color: Wz198x.amber, size: 23),
            const SizedBox(width: 12),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('WaveZero Studio', style: TextStyle(
                    color: Wz198x.phosphor, fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(wzCopy(context, 'Sessions · WAV · Projects'),
                    style: const TextStyle(color: Wz198x.face, fontSize: 12, height: 1.3)),
              ],
            )),
            const SizedBox(width: 8),
            Icon(Directionality.of(context) == TextDirection.rtl
                ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded,
                color: Wz198x.amber, size: 20),
          ]),
        ),
      ),
    ),
  );
}

/// Independent, optional cultural experience. No ticketing, live event claim,
/// sensor permissions, music duplication or sponsor endorsement.
class Wz198xExperiencePage extends StatefulWidget {
  const Wz198xExperiencePage(
      {super.key,
      this.currentTrack,
      this.currentArtist,
      this.store = const WzMemoryTapesStore(),
      this.exporter = const WzMemoryCoverExport()});
  final String? currentTrack;
  final String? currentArtist;
  final WzMemoryTapesStore store;
  final WzMemoryCoverExport exporter;
  @override
  State<Wz198xExperiencePage> createState() => _Wz198xExperiencePageState();
}

class _Wz198xExperiencePageState extends State<Wz198xExperiencePage> {
  List<WzMemoryTape> _tapes = [];
  bool _loading = true;
  bool _error = false;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted)
      setState(() {
        _loading = true;
        _error = false;
      });
    try {
      final tapes = await widget.store.load();
      if (mounted) setState(() => _tapes = tapes);
    } catch (_) {
      if (mounted) setState(() => _error = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _newTape() async {
    if (_opening ||
        _error ||
        _loading ||
        _tapes.length >= WzMemoryTapesStore.maxTapes) return;
    setState(() => _opening = true);
    try {
      final tape =
          await Navigator.of(context).push<WzMemoryTape>(MaterialPageRoute(
        builder: (_) => WzMemoryComposer(
            store: widget.store,
            currentTrack: widget.currentTrack,
            currentArtist: widget.currentArtist),
      ));
      if (!mounted || tape == null) return;
      await _load();
      if (mounted && !_error) await _detail(tape);
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _openExisting(WzMemoryTape tape) async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      await _detail(tape);
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _detail(WzMemoryTape tape) async {
    final removed = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => WzMemoryDetail(
          tape: tape, store: widget.store, exporter: widget.exporter),
    ));
    if (mounted && removed == true) await _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Wz198x.paper,
        appBar: AppBar(
            title: const Text('198X / Cultural series'),
            backgroundColor: Wz198x.paper),
        body: SafeArea(
            child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
          children: [
            Container(
              color: Wz198x.graphite,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('BADEEHI / WAVEZERO', style: Wz198x.display),
                    const SizedBox(height: 14),
                    const Text('THE NIGHT\nWE NEVER\nLIVED.',
                        style: TextStyle(
                            fontSize: 39,
                            height: .98,
                            letterSpacing: -2,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFF3E6CA))),
                    const SizedBox(height: 14),
                    Container(width: 56, height: 4, color: Wz198x.oxide),
                    const SizedBox(height: 13),
                    const Text(
                        'An imagined analog night. A real memory of your own.',
                        style: TextStyle(
                            color: Color(0xFFBEC4AE),
                            fontSize: 14,
                            height: 1.4)),
                    const SizedBox(height: 10),
                    const Text('IN-APP EXPERIENCE / NOT A LIVE EVENT',
                        style: Wz198x.display),
                  ]),
            ),
            const SizedBox(height: 18),
            const Text('01 / LISTEN     02 / NAME     03 / KEEP',
                style: Wz198x.label),
            const SizedBox(height: 9),
            const Text(
                'Think of a moment that music brings close. Give it a title, choose a sleeve and keep it as a personal memory tape. No audio is copied or recorded.',
                style:
                    TextStyle(color: Wz198x.ink, fontSize: 14, height: 1.45)),
            const SizedBox(height: 15),
            FilledButton.icon(
                onPressed: _loading ||
                        _error ||
                        _opening ||
                        _tapes.length >= WzMemoryTapesStore.maxTapes
                    ? null
                    : _newTape,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Create a memory tape')),
            const SizedBox(height: 8),
            const Text(
                'Saved on this device. The private note stays out of exported covers.',
                style: TextStyle(color: Wz198x.muted, fontSize: 12)),
            const SizedBox(height: 24),
            Row(children: [
              const Expanded(
                  child: Text('PERSONAL MEMORY ARCHIVE', style: Wz198x.label)),
              if (!_loading && !_error)
                Text('${_tapes.length} / ${WzMemoryTapesStore.maxTapes}',
                    style: Wz198x.label),
            ]),
            const SizedBox(height: 10),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_error) ...[
              const Wz198xEmptyReadout(
                  message:
                      'Archive could not be read. Existing data has not been replaced.'),
              TextButton(onPressed: _load, child: const Text('Retry archive')),
            ] else if (_tapes.isEmpty)
              const Wz198xEmptyReadout(
                  message: 'No memory tapes yet. The first side is yours.')
            else ...[
              if (_tapes.length >= WzMemoryTapesStore.maxTapes)
                const Text(
                    'Archive full. Delete a tape before creating another.'),
              for (final tape in _tapes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Material(
                      color: Colors.transparent,
                      child: Ink(
                        decoration: Wz198x.indexRow(),
                        child: ListTile(
                          enabled: !_opening,
                          leading: Container(
                              width: 39,
                              height: 39,
                              color: wzMemoryAccent(tape.palette),
                              child: const Icon(Icons.album_outlined,
                                  color: Wz198x.face)),
                          title: Text(tape.title,
                              maxLines: 2, overflow: TextOverflow.ellipsis),
                          subtitle:
                              Text('${tape.dateLabel} / ${tape.palette.label}'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: _opening ? null : () => _openExisting(tape),
                        ),
                      )),
                ),
            ],
          ],
        )),
      );
}

class WzMemoryComposer extends StatefulWidget {
  const WzMemoryComposer(
      {super.key, required this.store, this.currentTrack, this.currentArtist});
  final WzMemoryTapesStore store;
  final String? currentTrack;
  final String? currentArtist;
  @override
  State<WzMemoryComposer> createState() => _WzMemoryComposerState();
}

class _WzMemoryComposerState extends State<WzMemoryComposer> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _note = TextEditingController();
  WzMemoryPalette _palette = WzMemoryPalette.afterHours;
  bool _includeTrack = false;
  bool _saving = false;
  String? _error;
  late final int _previewTime = DateTime.now().millisecondsSinceEpoch;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  String? _limitTrack(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return String.fromCharCodes(value.trim().runes.take(140));
  }

  WzMemoryTape get _preview => WzMemoryTape(
      id: 'preview',
      createdAtMs: _previewTime,
      title:
          _title.text.trim().isEmpty ? 'Untitled moment' : _title.text.trim(),
      note: '',
      palette: _palette,
      trackTitle: _includeTrack ? _limitTrack(widget.currentTrack) : null,
      artist: _includeTrack ? _limitTrack(widget.currentArtist) : null);

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final tape = WzMemoryTape.create(
          title: _title.text,
          note: _note.text,
          palette: _palette,
          trackTitle: _includeTrack ? _limitTrack(widget.currentTrack) : null,
          artist: _includeTrack ? _limitTrack(widget.currentArtist) : null);
      await widget.store.add(tape);
      if (!mounted) return;
      setState(() => _saving = false);
      Navigator.of(context).pop(tape);
    } catch (_) {
      if (mounted)
        setState(() {
          _saving = false;
          _error = 'Could not save the tape. Your draft is still here.';
        });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: Wz198x.paper,
        appBar: AppBar(
            title: const Text('New memory tape'),
            backgroundColor: Wz198x.paper),
        body: SafeArea(
            child: Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
                  children: [
                    const Wz198xModule(
                        code: 'SIDE A / THE MOMENT',
                        title: 'Give it a name.',
                        subtitle:
                            'What would you call this moment if it were a recording?'),
                    const SizedBox(height: 15),
                    TextFormField(
                        controller: _title,
                        maxLength: 60,
                        enabled: !_saving,
                        decoration:
                            const InputDecoration(labelText: 'Memory title'),
                        textInputAction: TextInputAction.next,
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                                ? 'Enter a memory title.'
                                : value.trim().length > 180
                                    ? 'Use a shorter title.'
                                    : null,
                        onChanged: (_) => setState(() {})),
                    TextFormField(
                        controller: _note,
                        maxLength: 280,
                        maxLines: 3,
                        enabled: !_saving,
                        decoration: const InputDecoration(
                            labelText: 'Private note (optional)',
                            helperText:
                                'Not included in the cover or copied caption.',
                            helperMaxLines: 2),
                        validator: (value) => (value?.length ?? 0) > 1600
                            ? 'Use a shorter note.'
                            : null),
                    if (_limitTrack(widget.currentTrack) != null)
                      SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Include current track label'),
                          subtitle: Text([
                            _limitTrack(widget.currentTrack)!,
                            if (_limitTrack(widget.currentArtist) != null)
                              _limitTrack(widget.currentArtist)!
                          ].join(' / ')),
                          value: _includeTrack,
                          onChanged: _saving
                              ? null
                              : (v) => setState(() => _includeTrack = v)),
                    const SizedBox(height: 12),
                    const Text('SIDE B / CHOOSE YOUR SLEEVE',
                        style: Wz198x.label),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final palette in WzMemoryPalette.values)
                        ChoiceChip(
                            label: Text(palette.label),
                            selected: _palette == palette,
                            avatar: CircleAvatar(
                                radius: 8,
                                backgroundColor: wzMemoryAccent(palette)),
                            onSelected: _saving
                                ? null
                                : (_) => setState(() => _palette = palette)),
                    ]),
                    const SizedBox(height: 14),
                    Center(
                        child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            child: WzMemoryTapeCover(tape: _preview))),
                    const SizedBox(height: 15),
                    if (_error != null) ...[
                      Text(_error!,
                          style: const TextStyle(color: Wz198x.oxide)),
                      const SizedBox(height: 9),
                    ],
                    FilledButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: const Icon(Icons.save_outlined),
                        label:
                            Text(_saving ? 'Saving...' : 'Save memory tape')),
                    const SizedBox(height: 8),
                    const Text(
                        'Only title, selected sleeve, optional note and chosen track label are saved locally.',
                        style: TextStyle(color: Wz198x.muted, fontSize: 12)),
                  ],
                ))),
      ));
}

class WzMemoryDetail extends StatefulWidget {
  const WzMemoryDetail(
      {super.key,
      required this.tape,
      required this.store,
      required this.exporter});
  final WzMemoryTape tape;
  final WzMemoryTapesStore store;
  final WzMemoryCoverExport exporter;
  @override
  State<WzMemoryDetail> createState() => _WzMemoryDetailState();
}

class _WzMemoryDetailState extends State<WzMemoryDetail> {
  final _coverKey = GlobalKey();
  bool _busy = false;
  String? _status;

  Future<void> _export() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _status = null;
    });
    try {
      final boundary = _coverKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) throw StateError('Cover unavailable.');
      final frame = await boundary.toImage(pixelRatio: 2.5);
      try {
        final png = await frame.toByteData(format: ui.ImageByteFormat.png);
        if (png == null) throw StateError('Cover unavailable.');
        final saved = await widget.exporter
            .save(png.buffer.asUint8List(), widget.tape.id);
        if (mounted)
          setState(() => _status = saved
              ? 'Cover saved to your selected destination.'
              : 'Export cancelled. Your memory remains saved.');
      } finally {
        frame.dispose();
      }
    } catch (_) {
      if (mounted)
        setState(() => _status =
            'Cover could not be exported on this build. Your memory remains saved.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copy() async {
    if (_busy) return;
    try {
      await Clipboard.setData(ClipboardData(text: widget.tape.publicCaption));
      if (mounted)
        setState(() => _status = 'Caption copied. Private note excluded.');
    } catch (_) {
      if (mounted) setState(() => _status = 'Could not copy caption.');
    }
  }

  Future<void> _delete() async {
    if (_busy) return;
    final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('Delete memory tape?'),
              content: const Text(
                  'The saved memory and private note will be removed from WaveZero. Exported copies are not affected.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Keep')),
                TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Delete')),
              ],
            ));
    if (yes != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.store.remove(widget.tape.id);
      if (!mounted) return;
      setState(() => _busy = false);
      Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted)
        setState(() {
          _busy = false;
          _status = 'Could not delete the memory.';
        });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: Wz198x.paper,
        appBar: AppBar(
            title: const Text('Your memory tape'),
            backgroundColor: Wz198x.paper),
        body: SafeArea(
            child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('SAVED / PERSONAL ARCHIVE', style: Wz198x.label),
            const SizedBox(height: 10),
            Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: RepaintBoundary(
                        key: _coverKey,
                        child: WzMemoryTapeCover(tape: widget.tape)))),
            const SizedBox(height: 16),
            FilledButton.icon(
                onPressed: _busy ? null : _export,
                icon: const Icon(Icons.save_alt_rounded),
                label: Text(_busy ? 'Working...' : 'Save cover PNG')),
            OutlinedButton.icon(
                onPressed: _busy ? null : _copy,
                icon: const Icon(Icons.copy_rounded),
                label: const Text('Copy public caption')),
            const Text(
                'The cover and caption contain the title, date, sleeve and any track label you chose. No private note or audio.',
                style:
                    TextStyle(color: Wz198x.muted, fontSize: 12, height: 1.4)),
            if (_status != null) ...[
              const SizedBox(height: 10),
              Text(_status!, style: Wz198x.label)
            ],
            if (widget.tape.note.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text('PRIVATE NOTE / DEVICE ONLY', style: Wz198x.label),
              const SizedBox(height: 8),
              Container(
                  padding: const EdgeInsets.all(12),
                  decoration: Wz198x.chassis(raised: false),
                  child: Text(widget.tape.note,
                      style: const TextStyle(
                          fontSize: 14, height: 1.4, color: Wz198x.ink))),
            ],
            const SizedBox(height: 18),
            TextButton(
                onPressed: _busy ? null : _delete,
                child: const Text('Delete memory tape')),
          ]),
        )),
      ));
}
