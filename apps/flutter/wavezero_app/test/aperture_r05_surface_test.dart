import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wavezero_app/app/theme/wavezero_theme.dart';
import 'package:wavezero_app/design/analog198x.dart';
import 'package:wavezero_app/design/wavezero_design_system.dart';
import 'package:wavezero_app/features/history/listening_history_service.dart';
import 'package:wavezero_app/features/home/home_sections.dart';

void main() {
  const title = 'Resume test track';
  final entry = WzListeningHistoryEntry(
    trackId: 'resume-test', title: title, subtitle: 'Test artist',
    source: WzListeningHistorySource.device, lastPlayedAtMs: 100,
    firstPlayedAtMs: 1, playCount: 1, lastPositionMs: 12000,
    durationMs: 180000,
  );
  for (final preset in [WzThemePreset.analog198x, WzThemePreset.porcelain]) {
    testWidgets('Resume card preserves the selected ${preset.name} visual language', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: WzThemeConfig(themePreset: preset).toThemeData(),
        home: Scaffold(body: SingleChildScrollView(child: WzHomeHistorySection(
          entries: [entry], continueEntry: entry, mostPlayedEntry: entry,
          resolver: (_) => null, onPlay: (_) {}, onAddToQueue: (_) {},
          onAddToCollection: (_) {}, onRemove: (_) {}, onViewAll: () {},
        ))),
      ));
      final card = tester.widget<WzPressableSurface>(find.ancestor(
        of: find.text(title), matching: find.byType(WzPressableSurface),
      ));
      final decoration = card.decoration! as BoxDecoration;
      final gradient = decoration.gradient! as LinearGradient;
      if (preset == WzThemePreset.analog198x) {
        expect(gradient.colors, [Wz198x.face, Wz198x.metal]);
        expect(card.radius, 5);
      } else {
        expect(gradient.colors.first, const Color(0xFCFFFFFF));
        expect(card.radius, 38);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
