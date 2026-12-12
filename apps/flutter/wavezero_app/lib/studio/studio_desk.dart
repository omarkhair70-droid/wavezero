// Local WaveZero Studio. Normal playback always returns to the host player.
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data' as typed;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design/analog198x.dart' show Wz198x, Wz198xGlyph;

part 'studio_face.dart';
part 'studio_arrange.dart';

typedef _Data = Map<String, dynamic>;

_Data _asData(dynamic value) => Map<String, dynamic>.from(value as Map);
List<_Data> _takes(_Data p) => (p['takes'] as List).map(_asData).toList();
_Data? _chosen(_Data p) {
  for (final take in _takes(p)) {
    if (take['id'] == p['selected']) return take;
  }
  return null;
}

enum _Page { shelf, inspect, desk, arrange, booth, rename, discovery }

class StudioDesk extends StatefulWidget {
  const StudioDesk({super.key, required this.onListen, this.beforeRecord});

  /// Open a real saved file via the ordinary playback session, exiting Studio.
  final Future<void> Function(String path, String title) onListen;
  final Future<void> Function()? beforeRecord;

  @override
  State<StudioDesk> createState() => _StudioDeskState();
}

class _StudioDeskState extends State<StudioDesk> with WidgetsBindingObserver {
  static const _channel = MethodChannel('wavezero/studio');
  static String? _recent;
  static bool? _language;
  final _scroll = ScrollController();
  final _title = TextEditingController();
  final _credit = TextEditingController();
  List<_Data> _projects = [];
  _Data? _summary;
  _Data? _current;
  _Page _page = _Page.shelf;
  late _Face _f;
  bool _busy = false;
  String? _work;
  bool _recording = false;
  bool _polling = false;
  int _captureGeneration = 0;
  bool _rights = false;
  bool _exportConsent = false;
  int _elapsed = 0;
  Timer? _poll;
  String? _failure;
  String? _note;
  String? _renaming;
  _Data? _draft;
  bool _editingVoice = false;

  void _setDraft(String key, Object value) =>
      setState(() => _draft![key] = value);
  void _resetDraft() => setState(() => _draft = _cleanEdit());

  String t(String en, String arabic) => _f.t(en, arabic);
  String get _id => _current!['id'] as String;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Activity handles interruption, including when Dart is suspended.
    // Reconcile on resume without restarting record or picking any media.
    if (state == AppLifecycleState.resumed && _recording) _status();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    if (_recording) unawaited(_cleanup('cancelRecord', {'id': _id}));
    if (_page == _Page.inspect) unawaited(_cleanup('discard', {}));
    _scroll.dispose();
    _title.dispose();
    _credit.dispose();
    super.dispose();
  }

  Future<void> _cleanup(String method, _Data args) async {
    try {
      await _channel.invokeMethod<void>(method, args);
    } on PlatformException {
      // Activity teardown also closes pending imports and the microphone.
    } on MissingPluginException {
      // Host engine is already detached.
    }
  }

  Future<_Data?> _call(String method, [_Data args = const {}]) async {
    if (mounted && _busy) setState(() => _work = method);
    final value = await _channel.invokeMethod<dynamic>(method, args);
    return value == null ? null : _asData(value);
  }

  void _top() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  void _go(_Page page) {
    if (!mounted) return;
    setState(() {
      _page = page;
      _note = null;
      _failure = null;
      _rights = false;
      _exportConsent = false;
    });
    _top();
  }

  String _problem(String detail) {
    final message = detail.toLowerCase();
    if (message.contains('storage') || message.contains('space')) {
      return t('Check available storage, then retry.',
          'تحقق من المساحة المتاحة وأعد المحاولة.');
    }
    if (message.contains('focus')) {
      return t('Another app is using audio. Stop it and retry.',
          'يستخدم تطبيق آخر الصوت. أوقفه ثم أعد المحاولة.');
    }
    if (message.contains('route') || message.contains('disconnected')) {
      return t(
          'Audio route changed. Reconnect headphones and start a new take.',
          'تغيّر مخرج الصوت. أعد توصيل سماعات الرأس وابدأ تسجيلًا جديدًا.');
    }
    if (message.contains('background') || message.contains('return to')) {
      return t('Stay in Studio and tap Record again.',
          'ابق في الاستوديو واضغط زر التسجيل مجددًا.');
    }
    if (message.contains('silent') || message.contains('unmute')) {
      return t('No audible mix. Unmute a lane or increase its level.',
          'المزيج صامت. ألغِ كتم أحد المسارات أو ارفع مستواه.');
    }
    if (message.contains('missing') ||
        message.contains('damaged') ||
        message.contains('no such file')) {
      return t(
          'A project file is missing or damaged. Choose an intact original.',
          'أحد ملفات المشروع مفقود أو تالف. اختر نسخة سليمة من الأصل.');
    }
    if (message.contains('wav') ||
        message.contains('pcm') ||
        message.contains('44.1') ||
        message.contains('duration')) {
      return t(
          'Choose a PCM16 WAV up to 60 s, mono or stereo at 44.1 or 48 kHz.',
          'اختر ملف WAV بنظام PCM16 لمدة لا تتجاوز ٦٠ ثانية، أحادي أو ستيريو بتردد ٤٤٫١ أو ٤٨ كيلوهرتز.');
    }
    if (_work == 'inspect') {
      return t(
          'Check that the original session is complete, supported and under 32 MiB.',
          'تحقق من سلامة ملف الجلسة ودعم الإصدار وألا يتجاوز الحجم ٣٢ ميبي بايت.');
    }
    if (message.contains('/') ||
        message.contains('content:') ||
        detail.isEmpty) {
      return t('Check the selected file and retry.',
          'راجع الملف المختار وأعد المحاولة.');
    }
    return detail;
  }

  String _reason(Object e) {
    if (e is StateError) {
      return t('The player is unavailable. Pause playback and retry.',
          'المشغّل غير متاح حاليًا. أوقف التشغيل مؤقتًا وأعد المحاولة.');
    }
    if (e is MissingPluginException) {
      return t('Studio needs the Android preview build.',
          'يحتاج الاستوديو إلى نسخة المعاينة لنظام أندرويد.');
    }
    if (e is PlatformException) {
      final code = e.code.toUpperCase();
      if (code.contains('PERMISSION') || code.contains('DENIED')) {
        return t(
            'Microphone unavailable. Retry, check app permissions in Settings, or import a WAV take.',
            'تعذّر استخدام الميكروفون. راجع أذونات التطبيق في الإعدادات أو استورد تسجيل WAV.');
      }
      if (code.contains('CONFLICT')) {
        return t(
            'Session ID already belongs to a different recording. Choose the original file.',
            'معرّف الجلسة مرتبط بتسجيل مختلف. اختر الملف الأصلي.');
      }
      if (code.contains('STORAGE') || code.contains('SPACE')) {
        return t('Check available storage, then retry.',
            'تحقق من المساحة المتاحة وأعد المحاولة.');
      }
      return '${t("Could not complete the action", "تعذّر إكمال العملية")} · ${e.code}\n${_problem(e.message ?? "")}';
    }
    return t('Could not read the result. Reopen the project and retry.',
        'تعذّر قراءة النتيجة. افتح المشروع مرة أخرى وأعد المحاولة.');
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy || !mounted) return;
    setState(() {
      _busy = true;
      _work = null;
      _failure = null;
      _note = null;
    });
    try {
      await action();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (e is PlatformException &&
            e.code.toUpperCase().startsWith('CANCEL')) {
          _note = t('Cancelled', 'تم الإلغاء');
        } else {
          _failure = _reason(e);
        }
      });
      _top();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _load() => _run(() async {
        final items = (await _call('list'))!['projects'] as List;
        if (!mounted) return;
        _projects = items.map(_asData).toList();
        final index = _projects.indexWhere((p) => p['id'] == _recent);
        if (index > 0) _projects.insert(0, _projects.removeAt(index));
        _current = null;
        _go(_Page.shelf);
      });

  Future<void> _inspect() => _run(() async {
        final summary = await _call('inspect');
        if (summary == null) return;
        if (!mounted) return _cleanup('discard', {});
        _summary = summary;
        _go(_Page.inspect);
      });

  void _accept(_Data p) {
    if (!mounted) return;
    _current = p;
    _recent = _id;
    _summary = null;
    _go(_Page.desk);
  }

  String get _workText => switch (_work) {
        'inspect' =>
          t('Checking the selected recording…', 'جارٍ فحص التسجيل المختار…'),
        'open' ||
        'commit' =>
          t('Verifying project files…', 'جارٍ التحقق من ملفات المشروع…'),
        'record' => t('Preparing the microphone…', 'جارٍ تجهيز الميكروفون…'),
        'stop' => t('Saving the take…', 'جارٍ حفظ التسجيل…'),
        'render' =>
          t('Mixing and verifying WAV…', 'جارٍ مزج الصوت وفحص ملف WAV…'),
        'bundle' => t('Preparing a private ZIP…', 'جارٍ إنشاء حزمة خاصة…'),
        'export' => t('Export in progress…', 'جارٍ التصدير…'),
        _ => t('Working…', 'جارٍ التنفيذ…'),
      };

  String get _invalidateText => t(
        'Changing the arrangement removes this local mix and its review package. Save a copy first if you want to keep them.',
        'تغيير التوزيع يزيل المزيج المحلي وحزمة مراجعته. احفظ نسخة أولًا إذا أردت الاحتفاظ بهما.',
      );

  Future<bool> _allowNewMix() async {
    if ((_current!['mix'] as String?)?.isNotEmpty != true) return true;
    final f = _f;
    return await showDialog<bool>(
          context: context,
          builder: (context) => Directionality(
            textDirection: f.ar ? TextDirection.rtl : TextDirection.ltr,
            child: AlertDialog(
              backgroundColor: f.face,
              scrollable: true,
              title: f.label(t('Change this mix?', 'تغيير المزيج؟'),
                  bold: true, size: 20),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                f.label(_invalidateText),
                f.key(t('Cancel', 'إلغاء'), Icons.close_rounded,
                    () => Navigator.pop(context, false)),
                f.key(t('Continue', 'متابعة'), Icons.check_rounded,
                    () => Navigator.pop(context, true),
                    warning: true),
              ]),
            ),
          ),
        ) ??
        false;
  }

  Future<void> _change(String method, [_Data args = const {}]) =>
      _run(() async {
        if (method == 'edit' || method == 'importTake') {
          if (!await _allowNewMix() || !mounted) return;
        }
        final next = await _call(method, {'id': _id, ...args});
        if (mounted && next != null) _accept(next);
      });

  Future<void> _listen(_Data p, String key) => _run(() async {
        final title = key == 'mix'
            ? '${p["title"]} · ${t("Mix", "المزيج")}'
            : p['title'] as String;
        await widget.onListen(p[key] as String, title);
      });

  Future<void> _record() => _run(() async {
        final id = _id;
        if (!await _allowNewMix() || !mounted) return;
        await widget.beforeRecord?.call();
        if (!mounted) return;
        await _call('record', {'id': id});
        if (!mounted) return _cleanup('cancelRecord', {'id': id});
        _elapsed = 0;
        _recording = true;
        _captureGeneration++;
        _poll?.cancel();
        _poll =
            Timer.periodic(const Duration(milliseconds: 300), (_) => _status());
        _top();
      });

  Future<void> _status() async {
    if (!mounted || !_recording || _busy || _polling) return;
    _polling = true;
    final generation = _captureGeneration;
    try {
      final result = (await _call('status', {'id': _id}))!;
      if (!mounted || !_recording || _busy || generation != _captureGeneration)
        return;
      if (result['recording'] == true) {
        setState(() => _elapsed = result['elapsed'] as int);
        if (_elapsed >= 60000) await _finish(true);
      } else {
        _poll?.cancel();
        _recording = false;
        final error = result['error']?.toString() ?? '';
        await _run(() async {
          final p = (await _call('open', {'id': _id}))!;
          if (!mounted) return;
          _accept(p);
          if (error.isNotEmpty) {
            _failure =
                '${t("Recording interrupted", "انقطع التسجيل")} · ${_problem(error)}';
          } else {
            _note = t('Recording stopped. Check the saved takes.',
                'توقف التسجيل. راجع التسجيلات المحفوظة.');
          }
        });
      }
    } catch (e) {
      if (!mounted || !_recording || _busy || generation != _captureGeneration)
        return;
      // A failed read is not confirmation that the microphone stopped.
      setState(() => _failure = _reason(e));
    } finally {
      _polling = false;
    }
  }

  Future<void> _finish(bool save) => _run(() async {
        final p = await _call(save ? 'stop' : 'cancelRecord', {'id': _id});
        _poll?.cancel();
        _recording = false;
        if (!mounted) return;
        if (save) {
          _accept(p!);
        } else {
          _go(_Page.desk);
          _note = t('Take discarded', 'تم إلغاء التسجيل');
        }
      });

  void _back() {
    if (_busy || _recording) return;
    switch (_page) {
      case _Page.shelf:
        Navigator.of(context).maybePop();
      case _Page.inspect:
        _run(() async {
          await _call('discard');
          _summary = null;
          _go(_Page.shelf);
        });
      case _Page.desk:
        _load();
      case _Page.arrange:
      case _Page.booth:
      case _Page.rename:
      case _Page.discovery:
        _go(_Page.desk);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context)?.languageCode;
    final system = View.of(context).platformDispatcher.locale.languageCode;
    final ar = _language ??
        (locale == 'ar' ||
            system == 'ar' ||
            Directionality.of(context) == TextDirection.rtl);
    _f = _Face(
        Wz198x.night(context) ||
            Theme.of(context).brightness == Brightness.dark,
        ar,
        MediaQuery.disableAnimationsOf(context));
    final f = _f;
    final canExit = !_busy && !_recording && _page == _Page.shelf;
    return PopScope<Object?>(
      canPop: canExit,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !canExit) _back();
      },
      child: Directionality(
        textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: f.body,
          body: SafeArea(
            child: Center(
                child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: Container(
                margin: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: f.rule),
                  color: f.face,
                ),
                child: Material(
                  color: Colors.transparent,
                  child: Column(children: [
                    Padding(
                        padding: const EdgeInsets.all(4),
                        child: Row(children: [
                          IconButton(
                            tooltip: t('Back', 'رجوع'),
                            constraints: const BoxConstraints(
                                minWidth: 48, minHeight: 48),
                            onPressed: _busy || _recording ? null : _back,
                            icon: Wz198xGlyph(
                                icon: Icons.arrow_back_rounded,
                                color: _busy || _recording ? f.rule : f.ink),
                          ),
                          Expanded(
                              child: Center(
                                  child: f.label('WaveZero Studio',
                                      size: 17, bold: true, ltr: true))),
                          IconButton(
                            tooltip: ar ? 'English' : 'العربية',
                            constraints: const BoxConstraints(
                                minWidth: 48, minHeight: 48),
                            onPressed: () => setState(() => _language = !ar),
                            icon: Icon(Icons.translate, color: f.ink),
                          ),
                        ])),
                    Divider(height: 1, color: f.rule),
                    if (_busy)
                      Semantics(
                          liveRegion: true,
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: f.label(_workText,
                                mono: true, color: f.accent, size: 13),
                          )),
                    Expanded(
                        child: AbsorbPointer(
                      absorbing: _busy,
                      child: SingleChildScrollView(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_failure != null || _note != null)
                              Semantics(
                                  liveRegion: true,
                                  child: f.plate([
                                    f.label(_failure ?? _note!,
                                        color: _failure != null
                                            ? _Face.lamp
                                            : _Face.phosphor),
                                  ], readout: true)),
                            ...(switch (_page) {
                              _Page.shelf => _shelf(),
                              _Page.inspect => _inspection(_summary!),
                              _Page.desk => _desk(_current!),
                              _Page.arrange => _arrange(_current!),
                              _Page.booth => _booth(),
                              _Page.rename => _rename(),
                              _Page.discovery => _discovery(_current!),
                            }),
                          ],
                        ),
                      ),
                    )),
                  ]),
                ),
              ),
            )),
          ),
        ),
      ),
    );
  }

  List<Widget> _shelf() => [
        _f.tag(
            t('STUDIO   /   LOCAL FILES', 'الاستوديو   /   الملفات المحلية')),
        _f.plate([
          _f.label(t('Continue the memory.', 'أكمل الذكرى.'),
              size: 28, color: _Face.phosphor, bold: true),
          const SizedBox(height: 7),
          _f.label(
              t('Bring a recording. Add your own voice. Keep what you make.',
                  'ابدأ بتسجيل. أضف صوتك. واحتفظ بما تصنعه.'),
              color: _Face.phosphor,
              size: 15),
          const SizedBox(height: 10),
          _f.label(t('IMPORT  /  RECORD  /  MIX', 'استيراد  /  تسجيل  /  مزج'),
              mono: true, color: _Face.lamp, size: 11, bold: true),
        ], readout: true),
        _f.key(t('Choose a session or WAV', 'اختر جلسة أو ملف WAV'),
            Icons.move_to_inbox_rounded, _inspect,
            primary: true, id: const Key('studio.inspect')),
        _f.label(
            t('Offline · .wzsession or PCM16 WAV · 44.1 or 48 kHz · up to 60 s',
                'دون إنترنت · جلسة ‎.wzsession أو WAV بنظام PCM16 · ‏٤٤٫١ أو ٤٨ كيلوهرتز · حتى ٦٠ ثانية'),
            color: _f.muted,
            size: 13),
        if (_failure != null) ...[
          _f.label(t('If a source is missing, choose the original file again.',
              'إذا كان المصدر مفقودًا، اختر الملف الأصلي مرة أخرى.')),
          _f.key(t('Reload projects', 'إعادة تحميل المشروعات'),
              Icons.refresh_rounded, _load),
        ],
        _f.tag(t('SAVED HERE   /   ${_projects.length}',
            'المحفوظ هنا   /   ${_projects.length}')),
        _f.label(t('Your projects', 'مشروعاتك'), size: 23, bold: true),
        if (_projects.isEmpty && _failure == null && !_busy)
          _f.label(
              t('Start with a recording. Your original stays intact.',
                  'ابدأ بتسجيل. يظل التسجيل الأصلي كما هو.'),
              color: _f.muted),
        for (final p in _projects) ...[
          const SizedBox(height: 7),
          if (p['missing'] == true)
            _f.key(
                '${p["title"]} · ${t("Source unavailable. Choose original.", "المصدر غير متاح. اختر الأصل.")}',
                Icons.report_problem_outlined,
                _inspect)
          else
            _f.projectCard(
                p,
                p['id'] == _recent,
                () => _run(() async =>
                    _accept((await _call('open', {'id': p['id']}))!))),
        ],
      ];

  Widget _check(String label, bool value, ValueChanged<bool> update) =>
      CheckboxListTile(
        value: value,
        activeColor: _f.accent,
        checkColor: _f.face,
        side: BorderSide(color: _f.muted, width: 2),
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        title: _f.label(label, size: 14),
        onChanged: (v) => setState(() => update(v ?? false)),
      );

  Widget _provenance(_Data p) => _f.plate([
        _f.label(t('Original · SHA-256', 'الأصل · SHA-256'),
            size: 13, color: _f.muted),
        _f.label(p['hash'] as String, mono: true, size: 12, ltr: true),
        if (p['createdAt'] != null)
          _f.label(p['createdAt'] as String, mono: true, size: 12, ltr: true),
        _f.label(
            t('Private copy. Ownership stays with the rights holder.',
                'نسخة خاصة. تظل الملكية لصاحب الحقوق.'),
            size: 14),
      ]);

  List<Widget> _inspection(_Data p) {
    final duplicate = p['duplicate'] == true;
    return [
      _f.tag(t('IMPORT   /   REVIEW', 'استيراد   /   مراجعة')),
      _f.metadata(p),
      _provenance(p),
      if (duplicate)
        _f.label(t(
            'Already in Studio. Open the existing project without replacing any takes.',
            'المشروع موجود مسبقًا. افتحه دون استبدال أي تسجيلات.'))
      else
        _check(
            t('I have permission to use this recording.',
                'لديّ إذن باستخدام هذا التسجيل.'),
            _rights,
            (v) => _rights = v),
      _f.key(
          duplicate
              ? t('Open existing project', 'فتح المشروع الحالي')
              : t('Keep original and create project', 'حفظ الأصل وإنشاء مشروع'),
          Icons.check_rounded,
          !duplicate && !_rights
              ? null
              : () => _run(() async => _accept((await _call('commit'))!)),
          primary: true,
          id: const Key('studio.commit')),
      _f.key(t('Cancel import', 'إلغاء الاستيراد'), Icons.close_rounded, _back),
    ];
  }

  List<Widget> _desk(_Data p) {
    final selected = _chosen(p);
    final hasMix = (p['mix'] as String?)?.isNotEmpty ?? false;
    final review = (p['review'] as String?)?.isNotEmpty ?? false;
    return [
      _f.metadata(p),
      if (p['outputsRecovered'] == true)
        Semantics(
            liveRegion: true,
            child: _f.plate([
              _f.label(
                  t('Project recovered. An earlier output was unavailable. Recreate any missing mix or review package below.',
                      'استعدنا المشروع. أحد الملفات الناتجة لم يكن متاحًا. أعد إنشاء المزيج أو حزمة المراجعة المفقودة أدناه.'),
                  color: _Face.lamp),
            ], readout: true)),
      _f.timeline(p),
      _f.plate([
        _f.label(
            hasMix
                ? t('MIX READY', 'المزيج جاهز')
                : selected == null
                    ? t('SOURCE ONLY', 'الأصل فقط')
                    : t('TAKE SELECTED', 'تم اختيار التسجيل'),
            color: _f.accent,
            mono: true,
            size: 12,
            bold: true),
        _f.label(
            t('${_takes(p).length} saved takes · Original retained',
                'التسجيلات المحفوظة: ${_takes(p).length} · الأصل محفوظ'),
            size: 12,
            color: _f.muted),
      ]),
      _f.key(t('Play original in WaveZero', 'تشغيل الأصل في WaveZero'),
          Icons.play_arrow_rounded, () => _listen(p, 'source'),
          id: const Key('studio.listen')),
      _f.label(
          t('Listening returns to the player. Reopen Studio to resume this project.',
              'التشغيل يعيدك إلى المشغّل. افتح الاستوديو مرة أخرى للمتابعة.'),
          color: _f.muted,
          size: 13),
      _f.tag(t('01  /  ARRANGEMENT', '٠١  /  التوزيع')),
      _f.actionBank([
        _f.key(t('Edit source', 'ضبط الأصل'), Icons.tune_rounded,
            () => _beginEdit(false)),
        if (selected != null)
          _f.key('${t("Edit take", "ضبط التسجيل")}  ·  ${selected["title"]}',
              Icons.tune_rounded, () => _beginEdit(true)),
      ]),
      _f.actionBank([
        _f.key(t('Record a take', 'تسجيل صوت جديد'), Icons.mic_none,
            () => _go(_Page.booth),
            warning: true, id: const Key('studio.booth')),
        _f.key(t('Import a WAV take', 'استيراد تسجيل WAV'),
            Icons.move_to_inbox_rounded, () => _change('importTake')),
      ]),
      _f.tag(t('02  /  MIXDOWN', '٠٢  /  المزج')),
      if (!hasMix)
        _f.key(t('Render a WAV mix', 'إنشاء مزيج WAV'), Icons.multitrack_audio,
            () => _change('render'),
            primary: true, id: const Key('studio.render'))
      else ...[
        _f.plate([
          _f.label(
              t('Mix ready  /  Stereo PCM16  ·  48 kHz',
                  'المزيج جاهز  /  ستيريو PCM16  ·  ‏٤٨ كيلوهرتز'),
              color: _Face.phosphor,
              size: 14,
              mono: true),
        ], readout: true),
        _f.key(t('Play mix in WaveZero', 'تشغيل المزيج في WaveZero'),
            Icons.play_arrow_rounded, () => _listen(p, 'mix'),
            primary: true),
        ..._exports(false),
        if (!review)
          _f.key(
              t('Artist Discovery  /  Private review',
                  'اكتشاف المواهب  /  مراجعة خاصة'),
              Icons.inventory_2_outlined, () {
            _title.text = p['title'] as String;
            _credit.clear();
            _go(_Page.discovery);
          }),
      ],
      if (review) ..._package(p),
      _f.tag(t('03  /  TAKES', '٠٣  /  التسجيلات')),
      if (selected == null)
        _f.label(
            t('Source only. Record or select a take to include it.',
                'الأصل وحده. سجّل أو اختر تسجيلًا لإضافته.'),
            color: _f.muted)
      else
        _f.key(t('Use source only', 'استخدام الأصل فقط'),
            Icons.remove_circle_outline, () => _select('')),
      for (final take in _takes(p)) ..._take(take, take['id'] == p['selected']),
      _f.tag(t('04  /  PROVENANCE', '٠٤  /  المصدر')),
      _provenance(p),
    ];
  }

  Future<void> _select(String takeId) {
    final vocal = _cleanEdit();
    // Re-selecting a take restores its measured start, even after other takes.
    for (final track in _takes(_current!)) {
      if (track['id'] != takeId) continue;
      final micros = int.tryParse(track['timingUs']?.toString() ?? '') ?? 0;
      final low = math.max(-60000, 1 - (track['duration'] as int));
      vocal['offset'] = (micros / 1000).round().clamp(low, 60000).toInt();
    }
    return _change('edit', {
      'selected': takeId,
      'backing': _current!['backing'],
      'vocal': vocal,
    });
  }

  List<Widget> _take(_Data take, bool selected) => [
        _f.plate([
          _f.label(take['title'] as String, bold: true, size: 18),
          _f.label(_clock(take['duration'] as int), mono: true, ltr: true),
          if (selected)
            _f.label(t('Selected for the mix', 'التسجيل المختار للمزيج'),
                color: _f.accent)
          else
            _f.key(t('Select with fresh settings', 'اختيار بإعدادات جديدة'),
                Icons.check_rounded, () => _select(take['id'] as String)),
          _f.actionBank([
            _f.key(t('Play take', 'تشغيل التسجيل'), Icons.play_arrow_rounded,
                () => _listen(take, 'path')),
            _f.key(t('Rename', 'تغيير الاسم'), Icons.edit_outlined, () {
              _renaming = take['id'] as String;
              _title.text = take['title'] as String;
              _go(_Page.rename);
            }),
          ]),
          _f.key(t('Delete take…', 'حذف التسجيل…'), Icons.delete_outline,
              () => _confirm(take)),
        ]),
      ];

  Future<void> _confirm([_Data? take]) async {
    final f = _f;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: f.ar ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: f.face,
          scrollable: true,
          title: f.label(
              take == null
                  ? t('Delete local package?', 'حذف الحزمة المحلية؟')
                  : t('Delete this take?', 'حذف هذا التسجيل؟'),
              bold: true,
              size: 20),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            if (take != null) f.label(take['title'] as String, bold: true),
            if (take != null &&
                take['id'] == _current!['selected'] &&
                (_current!['mix'] as String?)?.isNotEmpty == true)
              f.label(_invalidateText),
            f.label(t(
                'This cannot be undone. The original and any exported copies remain.',
                'لا يمكن التراجع عن الحذف. سيظل الأصل والنسخ المصدّرة محفوظة.')),
            f.key(t('Cancel', 'إلغاء'), Icons.close_rounded,
                () => Navigator.pop(context, false)),
            f.key(t('Delete', 'حذف'), Icons.delete_outline,
                () => Navigator.pop(context, true),
                warning: true),
          ]),
        ),
      ),
    );
    if (yes == true && mounted) {
      if (take == null) {
        await _change('withdraw');
      } else {
        await _change('deleteTake', {'takeId': take['id']});
      }
    }
  }

  Widget _field(String text, TextEditingController controller) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: TextField(
          controller: controller,
          maxLength: 60,
          onChanged: (_) => setState(() => _exportConsent = false),
          cursorColor: _f.accent,
          style: TextStyle(color: _f.ink),
          decoration: InputDecoration(
            filled: true,
            fillColor: _f.face,
            labelText: text,
            labelStyle: TextStyle(color: _f.muted),
            counterStyle: TextStyle(color: _f.muted),
            enabledBorder:
                OutlineInputBorder(borderSide: BorderSide(color: _f.rule)),
            focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: _f.accent, width: 2)),
          ),
        ),
      );

  List<Widget> _rename() => [
        _f.tag(t('TAKE   /   RENAME', 'التسجيل   /   تغيير الاسم')),
        _field(t('Take name', 'اسم التسجيل'), _title),
        _f.key(
            t('Save name', 'حفظ الاسم'),
            Icons.check_rounded,
            _title.text.trim().isEmpty
                ? null
                : () => _change('renameTake',
                    {'takeId': _renaming, 'title': _title.text.trim()}),
            primary: true),
        _f.key(t('Cancel', 'إلغاء'), Icons.close_rounded, _back),
      ];

  List<Widget> _booth() => [
        _f.tag(t('VOICE   /   OVERDUB', 'صوت   /   تسجيل إضافي')),
        if (_recording) ...[
          _f.captureClock(_elapsed),
          _f.key(t('Stop and keep take', 'إيقاف وحفظ التسجيل'), Icons.stop,
              () => _finish(true),
              warning: true, id: const Key('studio.stop')),
          _f.key(t('Discard recording', 'إلغاء التسجيل'), Icons.close_rounded,
              () => _finish(false)),
        ] else ...[
          _f.metadata(_current!),
          _f.plate([
            _f.label(t('MIC / STANDBY', 'الميكروفون / جاهز للبدء'),
                color: _Face.lamp, mono: true, size: 12, bold: true),
            _f.label(t('0:00 / 60 s', '0:00 / 60 s'),
                color: _Face.phosphor, mono: true, size: 25, ltr: true),
          ], readout: true),
          _f.label(t(
              'Use headphones to keep the backing out of the microphone. Recording pauses the player. Stay here until you stop. Limit 60 s.',
              'استخدم سماعات الرأس لمنع تسرّب الموسيقى إلى الميكروفون. سيتوقف المشغّل مؤقتًا. ابق هنا حتى تنتهي. الحد الأقصى ٦٠ ثانية.')),
          _f.label(
              t('Allow microphone access only when you are ready. Adjust the take offset afterward if needed.',
                  'اسمح باستخدام الميكروفون عند الاستعداد. يمكنك ضبط توقيت التسجيل لاحقًا.'),
              color: _f.muted),
          _f.key(t('Start recording', 'بدء التسجيل'), Icons.fiber_manual_record,
              _record,
              warning: true, id: const Key('studio.record')),
          _f.key(t('Back to project', 'العودة للمشروع'), Icons.close_rounded,
              _back),
        ],
      ];

  List<Widget> _exports(bool review) => [
        _f.key(
            review
                ? t('Save ZIP as…', 'حفظ ZIP باسم…')
                : t('Save WAV as…', 'حفظ WAV باسم…'),
            Icons.save_alt,
            () => _run(() async {
                  await _call('export', {'id': _id, 'review': review});
                  if (!mounted) return;
                  _note = t('Export complete', 'اكتمل التصدير');
                  _top();
                })),
        _f.key(
            review
                ? t('Share ZIP…', 'مشاركة ZIP…')
                : t('Share WAV…', 'مشاركة WAV…'),
            Icons.share_outlined,
            () => _run(() async {
                  await _call('share', {'id': _id, 'review': review});
                })),
      ];

  List<Widget> _package(_Data p) => [
        _f.tag(t('LOCAL REVIEW PACKAGE', 'حزمة مراجعة محلية')),
        if (p['reviewTitle'] != null)
          _f.label(p['reviewTitle'] as String, bold: true),
        if ((p['reviewCredit'] as String?)?.isNotEmpty == true)
          _f.label(p['reviewCredit'] as String),
        _f.label(t(
            'Local package ready. Studio never sends it automatically. Deleting this package leaves exported copies untouched.',
            'الحزمة جاهزة محليًا. لا يرسلها الاستوديو تلقائيًا. حذف الحزمة لا يغيّر النسخ المصدّرة.')),
        ..._exports(true),
        _f.key(t('Delete local package…', 'حذف الحزمة المحلية…'),
            Icons.delete_outline, () => _confirm()),
      ];

  List<Widget> _discovery(_Data p) => [
        _f.tag(t(
            'ARTIST DISCOVERY   /   OPTIONAL', 'اكتشاف المواهب   /   اختياري')),
        _f.label(t('Review your package', 'راجع محتوى الحزمة'),
            size: 23, bold: true),
        _f.label(t(
            'The ZIP contains your finished WAV, title, optional credit, audio hashes, frame count, sample rate and rights statement. Only you decide whether to share it.',
            'يتضمن ملف ZIP المزيج النهائي والعنوان والاسم الاختياري وبصمات الصوت وعدد الإطارات ومعدل العينات وإقرار الحقوق. أنت فقط تقرر مشاركته.')),
        _provenance(p),
        _field(t('Title', 'العنوان'), _title),
        _field(t('Credit (optional)', 'الاسم الفني (اختياري)'), _credit),
        _check(
            t('I may include this work for private review. Creating the ZIP does not send it or grant publication rights.',
                'أملك حق تقديم هذا العمل لمراجعة خاصة. إنشاء الحزمة لا يرسلها ولا يمنح حقوق النشر.'),
            _exportConsent,
            (v) => _exportConsent = v),
        _f.key(
            t('Create local package', 'إنشاء حزمة محلية'),
            Icons.inventory_2_outlined,
            !_exportConsent || _title.text.trim().isEmpty
                ? null
                : () => _change('bundle', {
                      'title': _title.text.trim(),
                      'credit': _credit.text.trim(),
                      'consent': _exportConsent,
                    }),
            primary: true),
        _f.key(t('Cancel', 'إلغاء'), Icons.close_rounded, _back),
      ];
}
