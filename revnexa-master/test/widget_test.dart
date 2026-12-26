import 'package:flutter_test/flutter_test.dart';
import 'package:revnexa_flutter_app/main.dart';
import 'package:revnexa_flutter_app/models/models.dart';

void main() {
  testWidgets('Splash screen renders Revnexa branding', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const RevnexaApp());
    expect(find.text('Revnexa'), findsOneWidget);
    expect(find.text('AI-Powered Review Trust'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1300));
  });

  test('ReviewAnalysisModel parses backend payload', () {
    final model = ReviewAnalysisModel.fromJson({
      'id': 'abc123',
      'productName': 'Boat Airdopes 141 TWS Earbuds',
      'category': 'Electronics',
      'reviewText': 'Best product in the entire universe!!',
      'charCount': 37,
      'type': 'Fake',
      'statusLabel': 'Potentially Fake',
      'confidencePercent': 85,
      'alertTitle': 'Suspicious Pattern Alert',
      'alertMessage': 'Multiple promotional superlatives were detected.',
      'explanation': 'AI prediction indicates this review is potentially fake.',
      'highlightedPhrases': ['Best product in the entire universe!!'],
      'signals': [
        {
          'title': 'Extreme Superlatives',
          'subtitle': 'Unqualified praise without product specifics',
          'severityLabel': 'High',
          'isHigh': true,
        },
      ],
      'isSaved': true,
      'createdAt': '2026-12-26T05:00:00.000Z',
    });

    expect(model.id, 'abc123');
    expect(model.type, 'Fake');
    expect(model.confidencePercent, 85);
    expect(model.signals.length, 1);
    expect(model.signals.first.isHigh, isTrue);
    expect(model.isSaved, isTrue);
  });
}
