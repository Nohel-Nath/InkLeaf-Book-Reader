import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkleaf/app/presentation/shared/widget/motion/rise_in.dart';

double _opacity(WidgetTester tester) =>
    tester.widget<Opacity>(find.byType(Opacity)).opacity;

class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  static int created = 0;

  @override
  void initState() {
    super.initState();
    created++;
  }

  @override
  Widget build(BuildContext context) => const Text('x');
}

void main() {
  testWidgets('the default entrance starts invisible', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: RiseIn(child: Text('x'))));
    expect(_opacity(tester), 0);
  });

  testWidgets('a smooth entrance is visible on the first frame and settles',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: RiseIn(immediate: true, startOpacity: 0.6, child: Text('x')),
      ),
    );
    expect(_opacity(tester), greaterThanOrEqualTo(0.6));

    await tester.pump(const Duration(milliseconds: 300));
    expect(_opacity(tester), greaterThan(0.6));

    await tester.pump(const Duration(seconds: 1));
    expect(_opacity(tester), 1);
    expect(find.text('x'), findsOneWidget);
  });

  testWidgets('the child is built once, not rebuilt when the entrance ends',
      (tester) async {
    _CounterState.created = 0;
    await tester.pumpWidget(
      const MaterialApp(
        home: RiseIn(immediate: true, startOpacity: 0.6, child: _Counter()),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(_CounterState.created, 1);
  });
}
