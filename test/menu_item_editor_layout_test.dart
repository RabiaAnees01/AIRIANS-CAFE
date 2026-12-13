import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aumc_cafeteria/models/food_item.dart';
import 'package:aumc_cafeteria/widgets/food_item_image.dart';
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

  testWidgets('cancel closes the editor and restores dashboard interaction', (
    tester,
  ) async {
    await tester.pumpWidget(_editorHost());
    await tester.tap(find.byKey(const Key('open-editor')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Add Menu Item'), findsNothing);
    await tester.tap(find.byKey(const Key('open-editor')));
    await tester.pumpAndSettle();
    expect(find.text('Add Menu Item'), findsOneWidget);
  });

  testWidgets('system back closes the editor', (tester) async {
    await tester.pumpWidget(_editorHost());
    await tester.tap(find.byKey(const Key('open-editor')));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Add Menu Item'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('editor fits above the on-screen keyboard', (tester) async {
    tester.view.physicalSize = const Size(390, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    await tester.pumpWidget(_editorHost());
    await tester.tap(find.byKey(const Key('open-editor')));
    await tester.pumpAndSettle();

    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('editor save button stays bounded in a narrow viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_editorHost());
    await tester.tap(find.byKey(const Key('open-editor')));
    await tester.pumpAndSettle();

    expect(find.text('Add Menu Item'), findsOneWidget);
    final saveButton = find.ancestor(
      of: find.text('Save'),
      matching: find.byType(ElevatedButton),
    );
    expect(
      tester.renderObject<RenderBox>(saveButton).constraints.maxWidth.isFinite,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('food images do not force infinite width in horizontal lists', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          height: 100,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [FoodItemImage(item: FoodItem.pizza)],
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}

Widget _editorHost() => MaterialApp(
  home: Scaffold(
    body: Builder(
      builder: (context) => Center(
        child: ElevatedButton(
          key: const Key('open-editor'),
          onPressed: () => showMenuItemEditor(context),
          child: const Text('Open editor'),
        ),
      ),
    ),
  ),
);
