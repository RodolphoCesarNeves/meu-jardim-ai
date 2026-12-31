import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meu_jardim_ai/features/dashboard/presentation/plant_photo_comparison_page.dart';

void main() {
  testWidgets('comparison page displays two selected photos and selectors',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: PlantPhotoComparisonPage(
        photos: ['/missing/plant-1.jpg', '/missing/plant-2.jpg'],
      ),
    ));

    expect(find.text('Comparar fotos'), findsOneWidget);
    expect(find.text('Imagem A'), findsNWidgets(2));
    expect(find.text('Imagem B'), findsNWidgets(2));
    expect(find.text('Foto 1'), findsOneWidget);
    expect(find.text('Foto 2'), findsOneWidget);
    expect(find.byIcon(Icons.broken_image_outlined), findsNWidgets(2));
  });

  testWidgets('comparison warns when the same photo is selected twice',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: PlantPhotoComparisonPage(
        photos: ['/missing/plant-1.jpg'],
      ),
    ));

    await tester.scrollUntilVisible(
      find.text('Selecione fotos diferentes para comparar a evolução.'),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    expect(
      find.text('Selecione fotos diferentes para comparar a evolução.'),
      findsOneWidget,
    );
  });
}
