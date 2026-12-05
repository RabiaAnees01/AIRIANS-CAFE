import 'package:flutter_test/flutter_test.dart';

import 'package:aumc_cafeteria/main.dart';

void main() {
  testWidgets('login screen renders with the AUMC branding', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const AumcCafeteriaApp());

    expect(find.text('AUMC Cafeteria'), findsOneWidget);
    expect(find.text('Air University Multan Campus'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });
}
