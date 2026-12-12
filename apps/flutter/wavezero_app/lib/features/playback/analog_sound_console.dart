import 'package:flutter/material.dart';

import '../../audio/audio_effects.dart';
import '../../design/analog198x.dart';
import '../../design/wavezero_design_system.dart';
import '../settings/crossfade_controls.dart';
import '../settings/settings_page.dart'
    show WzLoudnessNormalizationTile, WzChannelAudioControls;
import 'custom_equalizer_page.dart';

/// Consumer-facing interface over the existing native audio engine.
/// Requested profile and native result are deliberately separate.
class Wz198xSoundConsole extends StatefulWidget {
  const Wz198xSoundConsole({
    super.key,
    required this.initialProfile,
    required this.initialResult,
    required this.onProfileChanged,
    required this.onCustomResult,
    required this.onRefresh,
  });
  final AudioEffectProfile initialProfile;
  final AudioEffectApplyResult initialResult;
  final Future<AudioEffectApplyResult> Function(AudioEffectProfile)
      onProfileChanged;
  final Future<void> Function(AudioEffectApplyResult) onCustomResult;
  final Future<AudioEffectApplyResult> Function() onRefresh;
  @override
  State<Wz198xSoundConsole> createState() => _Wz198xSoundConsoleState();
}

class _Wz198xSoundConsoleState extends State<Wz198xSoundConsole> {
  late AudioEffectProfile _profile = widget.initialProfile;
  late AudioEffectApplyResult _result = widget.initialResult;
  bool _busy = false;

  Future<void> _select(AudioEffectProfile profile) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _profile = profile;
    });
    try {
      final result = await widget.onProfileChanged(profile);
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _result = result;
      });
    } catch (_) {
      if (mounted)
        setState(() => _result =
            AudioEffectApplyResult.failed('Could not change audio profile.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refresh() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final result = await widget.onRefresh();
      if (mounted) setState(() => _result = result);
    } catch (_) {
      if (mounted)
        setState(() => _result = AudioEffectApplyResult.failed(
            'Could not read native audio status.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openCustom() async {
    if (_busy) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => WzCustomEqualizerPage(
        onActivated: () {},
        onNativeResult: (result) async {
          await widget.onCustomResult(result);
          if (mounted)
            setState(() {
              _profile = AudioEffectProfile.custom;
              _result = result;
            });
        },
      ),
    ));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Wz198x.paper,
        appBar: AppBar(
            backgroundColor: Wz198x.paper,
            title: Text(wzCopy(context, 'Sound Console'))),
        body: SafeArea(
            child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
          children: [
            Wz198xIndexHeading(code: '09 / SOUND CONSOLE', title: 'SIGNAL'),
            const SizedBox(height: 8),
            Text(
                wzCopy(context,
                    'Playback adjustments leave the recording unchanged.'),
                style: WzText.caption),
            const SizedBox(height: 14),
            WzGlassCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  Row(children: [
                    Expanded(
                        child: Text(wzCopy(context, 'TONE / PROFILE'),
                            style: Wz198x.label)),
                    WzSculptedIconButton(
                        icon: Icons.refresh_rounded,
                        tooltip: wzCopy(context, 'Refresh native status'),
                        onPressed: _busy ? null : _refresh,
                        size: 44),
                  ]),
                  const SizedBox(height: 9),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: Wz198x.readout(context),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              '${wzCopy(context, 'REQUESTED')} / ${wzCopy(context, _profile.label).toUpperCase()}',
                              style: Wz198x.display),
                          const SizedBox(height: 7),
                          Semantics(
                              liveRegion: true,
                              child: Text(
                                '${wzCopy(context, 'ENGINE')} / ${wzCopy(context, _busy ? 'READING' : _result.status.label.toUpperCase())}',
                                style: Wz198x.display.copyWith(
                                    color: Wz198x.phosphor,
                                    fontSize: 16,
                                    letterSpacing: .4),
                              )),
                          const SizedBox(height: 6),
                          if (!_busy)
                            Text(wzCopy(context, _result.message),
                                style: const TextStyle(
                                    color: Color(0xFFF3E6CA),
                                    fontSize: 12,
                                    height: 1.35)),
                        ]),
                  ),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final p in AudioEffectProfile.values
                        .where((p) => p != AudioEffectProfile.custom))
                      ChoiceChip(
                          label: Text(wzCopy(context, p.shortLabel)),
                          selected: p == _profile,
                          onSelected: _busy ? null : (_) => _select(p)),
                  ]),
                  const SizedBox(height: 12),
                  Text(wzCopy(context, _profile.description),
                      style: const TextStyle(
                          color: Wz198x.muted, fontSize: 12, height: 1.4)),
                  const SizedBox(height: 12),
                  if (_profile != AudioEffectProfile.custom &&
                      _profile != AudioEffectProfile.off)
                    _ToneRegisters(profile: _profile),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                      onPressed: _busy ? null : _openCustom,
                      icon: const Icon(Icons.tune_rounded),
                      label: Text(wzCopy(context, 'Tune Custom EQ'))),
                  const SizedBox(height: 5),
                  if (_profile != AudioEffectProfile.off)
                    OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () => _select(AudioEffectProfile.off),
                        child: Text(wzCopy(context, 'Off / Original'))),
                  Text(
                      wzCopy(context,
                          'Off disables native EQ. Other output controls keep their own settings.'),
                      style:
                          const TextStyle(color: Wz198x.muted, fontSize: 11)),
                ])),
            const SizedBox(height: 16),
            WzGlassCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  Text(wzCopy(context, '10 / OUTPUT STAGE'),
                      style: Wz198x.label),
                  SizedBox(height: 12),
                  WzLoudnessNormalizationTile(),
                  Divider(height: 28),
                  WzChannelAudioControls(),
                ])),
            const SizedBox(height: 16),
            WzGlassCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  Text(wzCopy(context, '11 / TAPE HANDOFF'),
                      style: Wz198x.label),
                  SizedBox(height: 12),
                  WzCrossfadeControls(),
                ])),
          ],
        )),
      );
}

/// Requested preset registers are configuration, never measured audio levels.
class _ToneRegisters extends StatelessWidget {
  const _ToneRegisters({required this.profile});
  final AudioEffectProfile profile;
  @override
  Widget build(BuildContext context) => Container(
        key: const Key('sound.requestedRegisters'),
        decoration: Wz198x.readout(context),
        padding: const EdgeInsets.all(12),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(wzCopy(context, 'REQUESTED GAINS / dB'), style: Wz198x.display),
          const SizedBox(height: 7),
          Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final x in ['−6', '0', '+6'])
                      Flexible(
                          child: Text(x,
                              style: Wz198x.display
                                  .copyWith(color: Wz198x.phosphor))),
                  ])),
          for (final entry in <(String, double)>[
            ('LOW', profile.bassGainDb),
            ('MID', profile.midGainDb),
            ('HIGH', profile.trebleGainDb),
            ('PREAMP', profile.preampGainDb),
          ]) ...[
            const SizedBox(height: 9),
            Wrap(alignment: WrapAlignment.spaceBetween, spacing: 8, children: [
              Text(wzCopy(context, entry.$1),
                  style: Wz198x.display.copyWith(color: Wz198x.phosphor)),
              Text(
                  '${entry.$2 > 0 ? '+' : ''}${entry.$2.toStringAsFixed(1)} dB',
                  textDirection: TextDirection.ltr,
                  style: Wz198x.display),
            ]),
            const SizedBox(height: 4),
            ExcludeSemantics(child: LayoutBuilder(builder: (_, constraints) {
              final half = constraints.maxWidth / 2;
              final gain = entry.$2.clamp(-6.0, 6.0).toDouble();
              return Container(
                  height: 8,
                  color: const Color(0xFF3D4A40),
                  child: Stack(children: [
                    Positioned(
                        left: half,
                        top: 0,
                        bottom: 0,
                        width: 1,
                        child: const ColoredBox(color: Wz198x.phosphor)),
                    Positioned(
                        left: gain < 0 ? half + half * gain / 6 : half,
                        width: half * gain.abs() / 6,
                        top: 1,
                        bottom: 1,
                        child: const ColoredBox(color: Wz198x.amber)),
                  ]));
            })),
          ],
          const SizedBox(height: 9),
          Text(
              wzCopy(context, 'Requested settings, not measured audio levels.'),
              style: const TextStyle(color: Wz198x.phosphor, fontSize: 11)),
        ]),
      );
}
