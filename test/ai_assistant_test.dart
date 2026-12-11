import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/ai_assistant_page.dart';
import 'package:hotel_reservation_app/ai_service.dart';

class _FakeSuccessAiService implements AiService {
  @override
  Future<String> ask(String prompt) async {
    return 'UNIMAS Inn is a quiet option close to campus.';
  }
}

class _FakeErrorAiService implements AiService {
  @override
  Future<String> ask(String prompt) async {
    throw AiException('Service temporarily unavailable.');
  }
}

void main() {
  testWidgets('AiAssistantPage shows initial prompt and returns AI reply', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: AiAssistantPage(service: _FakeSuccessAiService())),
    );

    expect(
      find.text('Ask Gemini about rooms, hotels, or Kota Samarahan.'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byType(TextField),
      'Suggest a quiet room near UNIMAS',
    );
    await tester.tap(find.text('Ask Gemini'));
    await tester.pumpAndSettle();

    expect(
      find.text('UNIMAS Inn is a quiet option close to campus.'),
      findsOneWidget,
    );
  });

  testWidgets('AiAssistantPage displays error and retry button on failure', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: AiAssistantPage(service: _FakeErrorAiService())),
    );

    await tester.enterText(find.byType(TextField), 'Any rooms available?');
    await tester.tap(find.text('Ask Gemini'));
    await tester.pumpAndSettle();

    expect(find.text('Service temporarily unavailable.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
