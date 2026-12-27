import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkleaf/app/presentation/modules/privacy/privacy_policy_screen.dart';
import 'package:inkleaf/app/presentation/modules/help/help_support_screen.dart';
import 'package:inkleaf/app/presentation/modules/help/model/faq_item.dart';

Future<void> _pump(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: screen));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  test('a question matches when every word is in it or its answer', () {
    const item =
        FaqItem(question: 'How do I add a book?', answer: 'Pick a PDF.');
    expect(item.matches('add pdf'), isTrue);
    expect(item.matches('ADD'), isTrue);
    expect(item.matches('delete'), isFalse);
    expect(item.matches('   '), isTrue);
  });

  testWidgets('Help & Support opens an answer and filters by search',
      (tester) async {
    await _pump(tester, const HelpSupportScreen());

    expect(find.text('Help & Support'), findsOneWidget);
    expect(find.text('How do I add a book?'), findsOneWidget);
    expect(find.textContaining('uploads it and opens it'), findsNothing);

    await tester.tap(find.text('How do I add a book?'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('uploads it and opens it'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'password');
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('I forgot my password.'), findsOneWidget);
    expect(find.text('How do I add a book?'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzzzqq');
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('No answers for'), findsOneWidget);
  });

  testWidgets('Privacy Policy lists its topics', (tester) async {
    await _pump(tester, const PrivacyPolicyScreen());

    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.text('What we collect'), findsOneWidget);
    expect(find.text('Ask AI'), findsOneWidget);
    expect(find.textContaining('Last updated'), findsOneWidget);
  });
}
