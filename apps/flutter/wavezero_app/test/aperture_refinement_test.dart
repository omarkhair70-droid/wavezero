import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wavezero_app/app/theme/wavezero_theme.dart';
import 'package:wavezero_app/shared/widgets/wavezero_artwork.dart';

void main() {
  const aperture = WzThemeConfig(themePreset: WzThemePreset.analog198x);

  testWidgets(
    'APERTURE uses authored fallback sleeves with real track metadata',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: aperture.toThemeData(),
          home: const Scaffold(
            body: Center(
              child: WzArtwork(
                size: 220,
                trackId: 'test-original',
                title: 'Original recording',
              ),
            ),
          ),
        ),
      );
      expect(find.text('WAVEZERO / INDEX'), findsOneWidget);
      expect(find.text('Original recording'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('index thumbnails stay compact at large text scale', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: aperture.toThemeData(),
        home: const Scaffold(
          body: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Center(child: WzArtwork(size: 42, title: 'Long recording')),
          ),
        ),
      ),
    );
    expect(find.text('WAVEZERO / INDEX'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('legacy finish remains unchanged', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: const WzThemeConfig().toThemeData(),
        home: const Scaffold(
          body: Center(
            child: WzArtwork(size: 200, title: 'Original recording'),
          ),
        ),
      ),
    );
    expect(find.text('WAVEZERO / INDEX'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
