import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wavezero_app/app/theme/wavezero_theme.dart';
import 'package:wavezero_app/app/app_shell/wavezero_bottom_navigation.dart';
import 'package:wavezero_app/app/navigation/wavezero_navigation.dart';
import 'package:wavezero_app/features/culture/experience_198x_page.dart';

void main() {
  final theme = const WzThemeConfig(themePreset: WzThemePreset.analog198x).toThemeData();
  for (final rtl in [false, true]) {
    testWidgets('compact access cards remain tappable at narrow width, rtl=$rtl', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 680));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var studio = 0, culture = 0, destination = -1;
      await tester.pumpWidget(MaterialApp(
        theme: theme,
        home: Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(size: Size(320, 680), textScaler: TextScaler.linear(1.4)),
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Wz198xStudioEntry(onOpen: () => studio++),
                  const SizedBox(height: 12),
                  Wz198xCultureEntry(onOpen: () => culture++),
                ]),
              ),
              bottomNavigationBar: WaveZeroBottomShell(
                destinations: wzConsumerShellDestinations,
                currentIndex: 0,
                onDestinationSelected: (i) => destination = i,
                accent: Colors.orange,
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Wz198xStudioEntry));
      await tester.tap(find.byType(Wz198xCultureEntry));
      await tester.tap(find.byTooltip(rtl ? 'البحث' : 'Search'));
      await tester.pumpAndSettle();
      expect(studio, 1);
      expect(culture, 1);
      expect(destination, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
