import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:techrive_academic/app/app.dart';

void main() {
  testWidgets('app boots into sign-in', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TechRiveApp()));
    await tester.pump();
    expect(find.textContaining('Sign In'), findsWidgets);
  });
}
