import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf_toolbox/app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('search shows matching tools without unrelated headings', (
    tester,
  ) async {
    await tester.pumpWidget(const PdfToolboxApp());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'password');
    await tester.pumpAndSettle();

    expect(find.text('Secure'), findsOneWidget);
    expect(find.text('Add PDF password'), findsOneWidget);
    expect(find.text('Remove PDF password'), findsOneWidget);
    expect(find.text('Organize'), findsNothing);
    expect(find.text('Convert'), findsNothing);
  });

  testWidgets('search shows a useful empty state and can be cleared', (
    tester,
  ) async {
    await tester.pumpWidget(const PdfToolboxApp());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'nothing matches');
    await tester.pumpAndSettle();
    expect(find.text('No matching tools.'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Organize'), findsOneWidget);
    expect(find.text('No matching tools.'), findsNothing);
  });
}
