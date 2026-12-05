import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aumc_cafeteria/widgets/menu_item_editor.dart';

void main() {
  testWidgets('menu item editor lays out and preset images are tappable', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showMenuItemEditor(context),
                child: const Text('Open editor'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open editor'));
    await tester.pump();
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Quick-pick food photos'), findsOneWidget);

    final preset = find.text('Samosa');
    await tester.ensureVisible(preset);
    await tester.tap(preset);
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
