import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/ai_service.dart';
import 'package:hotel_reservation_app/auth_page.dart';
import 'package:hotel_reservation_app/hotel_map_page.dart';

void main() {
  testWidgets('AuthPage toggles between Login and Sign Up modes', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AuthPage()));

    expect(find.text('Guest Login'), findsOneWidget);
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);

    await tester.tap(find.text('Need an account? Sign up'));
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Sign Up to Book'), findsOneWidget);
    expect(find.text('Sign Up'), findsOneWidget);

    await tester.tap(find.text('Already have an account? Login'));
    await tester.pumpAndSettle();

    expect(find.text('Guest Login'), findsOneWidget);
  });

  testWidgets('AuthPage validates empty or invalid email and short password', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AuthPage()));

    await tester.enterText(find.byType(TextFormField).first, 'not-an-email');
    await tester.enterText(find.byType(TextFormField).last, '123');
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Password must be at least 6 characters'), findsOneWidget);
  });

  test('AiException and RateLimitException return readable messages', () {
    final err = AiException('Timeout error');
    final rateErr = RateLimitException();

    expect(err.toString(), 'Timeout error');
    expect(rateErr.toString(), 'Too many requests. Wait and try again.');
  });

  test('HotelPin stores coordinates accurately', () {
    const pin = HotelPin(name: 'UNIMAS Inn', lat: 1.4656, lng: 110.4271);

    expect(pin.name, 'UNIMAS Inn');
    expect(pin.lat, 1.4656);
    expect(pin.lng, 110.4271);
  });
}
