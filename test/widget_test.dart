import 'package:flutter_test/flutter_test.dart';

import 'package:edu_insight/app.dart';

void main() {
  testWidgets('Splash shows app name then navigates to login',
      (WidgetTester tester) async {
    await tester.pumpWidget(const EduInsightApp());
    expect(find.text('EduInsight'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Login'), findsWidgets);
  });
}
