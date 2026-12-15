import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/prediction/presentation/widgets/durasi_tidur_widget.dart';
import 'package:frontend/features/prediction/presentation/widgets/tingkat_stres_widget.dart';

void main() {
  testWidgets('sleep and stress slider thumbs align with their custom tracks', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              DurasiTidurWidget(value: 7, onChanged: (_) {}),
              TingkatStresWidget(value: 5, onChanged: (_) {}),
            ],
          ),
        ),
      ),
    );

    for (final (trackKey, sliderIndex) in [
      (const Key('sleep-duration-track'), 0),
      (const Key('stress-level-track'), 1),
    ]) {
      final trackCenter = tester.getRect(find.byKey(trackKey)).center;
      final sliderCenter = tester
          .getRect(find.byType(Slider).at(sliderIndex))
          .center;

      expect(sliderCenter.dx, closeTo(trackCenter.dx, 0.1));
      expect(sliderCenter.dy, closeTo(trackCenter.dy, 0.1));
    }
  });
}
