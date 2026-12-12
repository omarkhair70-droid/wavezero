import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../audio/audio_effects.dart';
import '../../design/analog198x.dart';

class WzCustomEqBand {
  const WzCustomEqBand({
    required this.frequencyHz,
    required this.gainDb,
  });

  final int frequencyHz;
  final double gainDb;

  WzCustomEqBand copyWith({double? gainDb}) => WzCustomEqBand(
        frequencyHz: frequencyHz,
        gainDb: gainDb ?? this.gainDb,
      );

  Map<String, Object?> toJson() => <String, Object?>{
        'frequencyHz': frequencyHz,
        'gainDb': gainDb,
      };
}

class WzCustomEqualizerPage extends StatefulWidget {
  const WzCustomEqualizerPage({
    required this.onActivated,
    this.onNativeResult,
    super.key,
  });

  final VoidCallback onActivated;
  final Future<void> Function(AudioEffectApplyResult)? onNativeResult;

  @override
  State<WzCustomEqualizerPage> createState() => _WzCustomEqualizerPageState();
}

class _WzCustomEqualizerPageState extends State<WzCustomEqualizerPage> {
  static const MethodChannel _channel = MethodChannel('wavezero/playback');
  static const List<int> _frequencies = <int>[
    31,
    62,
    125,
    250,
    500,
    1000,
    2000,
    4000,
    8000,
    16000,
  ];

  List<WzCustomEqBand> _bands = _flatBands();
  bool _loading = true;
  bool _applying = false;
  bool _available = false;
  bool _dirty = false;
  String _status = 'Loading your custom curve…';

  static List<WzCustomEqBand> _flatBands() => _frequencies
      .map((frequencyHz) => WzCustomEqBand(frequencyHz: frequencyHz, gainDb: 0))
      .toList(growable: false);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _available = false;
      _status = 'Loading your custom curve…';
    });
    try {
      final result = await _channel.invokeMapMethod<Object?, Object?>(
        'customEqualizerSettings',
      );
      if (!mounted) return;
      final rawBands = result?['bands'];
      if (rawBands is List) {
        final byFrequency = <int, double>{};
        for (final raw in rawBands) {
          if (raw is! Map) continue;
          final frequency = raw['frequencyHz'];
          final gain = raw['gainDb'];
          if (frequency is num &&
              frequency.isFinite &&
              gain is num &&
              gain.isFinite) {
            byFrequency[frequency.toInt()] =
                gain.toDouble().clamp(-6.0, 6.0).toDouble();
          }
        }
        _available = _frequencies.every(byFrequency.containsKey);
        _bands = _frequencies
            .map(
              (frequencyHz) => WzCustomEqBand(
                frequencyHz: frequencyHz,
                gainDb: byFrequency[frequencyHz] ?? 0,
              ),
            )
            .toList(growable: false);
      }
      _status = _available
          ? 'Custom EQ is ready. Changes apply only when you tap Apply.'
          : 'Native EQ did not return a curve. Close and reopen to retry.';
    } on MissingPluginException {
      _status = 'Native custom EQ is unavailable on this build.';
    } on PlatformException catch (error) {
      _status = error.message ?? 'Could not load the custom EQ.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  double get _preampGainDb {
    final maxBoost = _bands.fold<double>(
      0,
      (value, band) => math.max(value, band.gainDb),
    );
    return -maxBoost;
  }

  Future<void> _apply() async {
    if (_loading || _applying || !_available) return;
    setState(() {
      _applying = true;
      _status = 'Applying custom EQ…';
    });
    try {
      final result = await _channel.invokeMapMethod<Object?, Object?>(
        'setCustomEqualizer',
        <String, Object?>{
          'bands': _bands.map((band) => band.toJson()).toList(growable: false),
          'preampGainDb': _preampGainDb,
        },
      );
      if (!mounted) return;
      final native = AudioEffectApplyResult.fromJson(result ?? const {});
      final sameProfile = result?['profileId'] == null ||
          result?['profileId'] == AudioEffectProfile.custom.id;
      final accepted = sameProfile &&
          (native.status == NativeAudioEffectStatus.applied ||
              native.status == NativeAudioEffectStatus.pending);
      // The native call already selects and saves the custom curve.
      // Forward its actual result instead of reapplying it a second time.
      if (accepted) {
        if (widget.onNativeResult != null) {
          await widget.onNativeResult!(native);
        } else if (native.status == NativeAudioEffectStatus.applied ||
            native.status == NativeAudioEffectStatus.pending) {
          widget.onActivated();
        }
      }
      if (!mounted) return;
      setState(() {
        _dirty = !accepted;
        _status = sameProfile
            ? '${native.status.label.toUpperCase()} / ${native.message}'
            : 'Unexpected profile. Check the current output before retrying.';
      });
    } on MissingPluginException {
      if (mounted)
        setState(
            () => _status = 'Native custom EQ is unavailable on this build.');
    } on PlatformException catch (error) {
      if (mounted)
        setState(
            () => _status = error.message ?? 'Custom EQ could not be applied.');
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  void _reset() {
    setState(() {
      _bands = _flatBands();
      _dirty = true;
      _status =
          'Curve reset to flat. Tap Apply to send it to the sound engine.';
    });
  }

  String _frequencyLabel(int frequencyHz) {
    if (frequencyHz >= 1000) {
      final value = frequencyHz / 1000;
      return value == value.roundToDouble()
          ? '${value.toInt()}k'
          : '${value.toStringAsFixed(1)}k';
    }
    return '$frequencyHz';
  }

  @override
  Widget build(BuildContext context) {
    final analog = Wz198x.active(context);
    return PopScope(
        canPop: !_applying,
        child: Scaffold(
          appBar: AppBar(
            title: Text(wzCopy(context, 'Custom EQ'),
                maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                tooltip: wzCopy(context, 'Reset'),
                onPressed: _loading || _applying || !_available ? null : _reset,
                icon: const Icon(Icons.restart_alt_rounded),
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                if (analog) ...[
                  Wz198xIndexHeading(
                      code: '09B / GRAPHIC EQUALIZER',
                      title: 'Tone shaping',
                      datum: wzCopy(
                          context,
                          _loading
                              ? 'READING'
                              : !_available
                                  ? 'UNAVAILABLE'
                                  : _dirty
                                      ? 'DRAFT / NOT APPLIED'
                                      : 'CURVE / LOCAL')),
                  const SizedBox(height: 8),
                  Text(
                      wzCopy(context,
                          'Ten requested control points. Android maps them to available native bands.'),
                      style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 12),
                  if (!_loading && _available)
                    Wz198xCurveDisplay(bands: _bands, preampDb: _preampGainDb),
                  const SizedBox(height: 18),
                ],
                Text(
                  wzCopy(context, 'Shape WaveZero’s native Android EQ'),
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  '${wzCopy(context, 'Preamp compensation for the strongest boost')}  ${_preampGainDb.toStringAsFixed(1)} dB',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 18),
                if (_loading)
                  const Center(
                      child: Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator()))
                else if (!_available && analog)
                  OutlinedButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(wzCopy(context, 'Retry native EQ')))
                else
                  ...List<Widget>.generate(_bands.length, (index) {
                    final band = _bands[index];
                    final gain =
                        '${band.gainDb >= 0 ? '+' : ''}${band.gainDb.toStringAsFixed(1)}';
                    final frequency = _frequencyLabel(band.frequencyHz);
                    final slider = Semantics(
                      label: '${band.frequencyHz} Hz',
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Slider(
                          key: ValueKey('eq.band.${band.frequencyHz}'),
                          semanticFormatterCallback: (v) =>
                              '${v.toStringAsFixed(1)} dB',
                          min: -6,
                          max: 6,
                          divisions: 24,
                          value: band.gainDb,
                          label: '$gain dB',
                          onChanged: _applying || !_available
                              ? null
                              : (value) {
                                  setState(() {
                                    final next =
                                        List<WzCustomEqBand>.of(_bands);
                                    next[index] = band.copyWith(gainDb: value);
                                    _bands = next;
                                    _dirty = true;
                                    _status =
                                        'Draft curve changed. Tap Apply to send it to the native engine.';
                                  });
                                },
                        ),
                      ),
                    );
                    final value = Text(gain,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                            fontFeatures: [FontFeature.tabularFigures()]));
                    final freq = Text(frequency,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(fontWeight: FontWeight.w800));
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: LayoutBuilder(builder: (context, constraints) {
                        final large =
                            MediaQuery.textScalerOf(context).scale(14) > 19 ||
                                constraints.maxWidth < 270;
                        final content = large
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                    Row(
                                        textDirection: TextDirection.ltr,
                                        children: [
                                          Expanded(child: freq),
                                          value,
                                        ]),
                                    slider,
                                  ])
                            : Row(textDirection: TextDirection.ltr, children: [
                                SizedBox(width: 48, child: freq),
                                Expanded(child: slider),
                                SizedBox(
                                    width: 58,
                                    child: Align(
                                        alignment: Alignment.centerRight,
                                        child: value)),
                              ]);
                        return analog
                            ? Container(
                                decoration: Wz198x.indexRow(),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2),
                                child: content)
                            : content;
                      }),
                    );
                  }),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed:
                      _loading || _applying || !_available ? null : _apply,
                  icon: _applying
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.graphic_eq),
                  label: Text(wzCopy(
                      context, _applying ? 'Applying…' : 'Apply custom EQ')),
                ),
                const SizedBox(height: 12),
                if (analog)
                  Container(
                      decoration: Wz198x.screen(),
                      padding: const EdgeInsets.all(12),
                      child: Semantics(
                          liveRegion: true,
                          child: Text(wzCopy(context, _status),
                              style:
                                  Wz198x.display.copyWith(letterSpacing: .3))))
                else
                  Text(_status, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 12),
                Text(
                  wzCopy(context,
                      'Flat sets all points to 0 dB. Off disables the equalizer.'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ));
  }
}

/// Requested EQ points, not a measured frequency response or live spectrum.
class Wz198xCurveDisplay extends StatelessWidget {
  const Wz198xCurveDisplay(
      {super.key, required this.bands, required this.preampDb});
  final List<WzCustomEqBand> bands;
  final double preampDb;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: Wz198x.screen(),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(wzCopy(context, 'REQUESTED GAIN / dB'), style: Wz198x.display),
          const SizedBox(height: 10),
          SizedBox(
              height: 110,
              child: CustomPaint(
                painter: _CurvePainter(
                    bands.map((b) => b.gainDb).toList(growable: false)),
              )),
          const SizedBox(height: 6),
          const Row(textDirection: TextDirection.ltr, children: [
            Expanded(
                child: Text('31 Hz',
                    textDirection: TextDirection.ltr, style: Wz198x.display)),
            Expanded(
                child: Text('1 kHz',
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: Wz198x.display)),
            Expanded(
                child: Text('16 kHz',
                    textAlign: TextAlign.end,
                    textDirection: TextDirection.ltr,
                    style: Wz198x.display)),
          ]),
          const SizedBox(height: 12),
          Text(
              '${wzCopy(context, 'PREAMP')}  ${preampDb.toStringAsFixed(1)} dB',
              style: Wz198x.display),
          const SizedBox(height: 4),
          Text(wzCopy(context, 'Control points, not live audio measurements.'),
              style: const TextStyle(color: Color(0xFFBEC4AE), fontSize: 11)),
        ]),
      );
}

class _CurvePainter extends CustomPainter {
  const _CurvePainter(this.gains);
  final List<double> gains;
  @override
  void paint(Canvas canvas, Size size) {
    if (gains.isEmpty) return;
    final grid = Paint()
      ..color = const Color(0xFF424638)
      ..strokeWidth = .8;
    final zero = Paint()
      ..color = const Color(0xFF858673)
      ..strokeWidth = 1.1;
    final line = Paint()
      ..color = Wz198x.amber
      ..strokeWidth = 1.7
      ..style = PaintingStyle.stroke;
    final fill = Paint()..color = Wz198x.amber;
    for (var i = 0; i <= 4; i++) {
      final y = 5 + (size.height - 10) * i / 4;
      canvas.drawLine(
          Offset(5, y), Offset(size.width - 5, y), i == 2 ? zero : grid);
    }
    final path = Path();
    for (var i = 0; i < gains.length; i++) {
      final x = 5 + (size.width - 10) * i / math.max(1, gains.length - 1);
      final y = 5 + (size.height - 10) * (6 - gains[i].clamp(-6, 6)) / 12;
      canvas.drawLine(Offset(x, 5), Offset(x, size.height - 5), grid);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, line);
    for (var i = 0; i < gains.length; i++) {
      final x = 5 + (size.width - 10) * i / math.max(1, gains.length - 1);
      final y = 5 + (size.height - 10) * (6 - gains[i].clamp(-6, 6)) / 12;
      canvas.drawCircle(Offset(x, y), 2.8, fill);
    }
  }

  @override
  bool shouldRepaint(covariant _CurvePainter oldDelegate) =>
      !listEquals(oldDelegate.gains, gains);
}
