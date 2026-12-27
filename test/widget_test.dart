import 'package:flutter_test/flutter_test.dart';
import 'package:inkleaf/app/app.dart';
import 'package:inkleaf/app/di/service_locator.dart';

import 'helpers/fake_auth_repository.dart';

void main() {
  setUp(() async {
    await setUpDiWithFakeAuth(FakeAuthRepository());
  });

  tearDown(() async {
    await getIt.reset();
  });

  testWidgets('App renders with router without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const App());
    // The splash animates until it hands over to the login screen.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(find.byType(App), findsOneWidget);
  });
}
