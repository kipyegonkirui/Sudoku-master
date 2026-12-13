import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku_app/widgets/jua_launch_screen.dart';

void main() {
  Widget app() => const MaterialApp(
        home: JuaLaunchScreen(next: Scaffold(body: Text('home'))),
      );

  testWidgets('moves to the next screen when the animation ends', (t) async {
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    expect(find.byType(JuaLaunchScreen), findsNothing);
  });

  testWidgets('tap skips the animation', (t) async {
    await t.pumpWidget(app());
    await t.tap(find.byType(JuaLaunchScreen));
    await t.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });
}
