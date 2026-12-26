import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:revenge_of_the_wookiees/game/widgets/game_overlays.dart';
import 'package:revenge_of_the_wookiees/main.dart';
import 'package:revenge_of_the_wookiees/models/game_types.dart';
import 'package:revenge_of_the_wookiees/ui/redwood_painter.dart';

void main() {
  testWidgets('menu renders its instructions and all difficulty choices', (
    tester,
  ) async {
    await tester.pumpWidget(const CanopyDefenseApp());

    expect(find.text('Wookiee revenge'), findsOneWidget);
    expect(find.textContaining('Retro forest corridor shooter.'), findsOneWidget);
    expect(find.textContaining('Left stick: move'), findsOneWidget);
    expect(find.text('START GAME'), findsOneWidget);
    expect(find.byType(GameDifficultyButton), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('menu fits a short viewport and scrolls to its controls', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const CanopyDefenseApp());
    expect(find.text('Wookiee revenge'), findsOneWidget);
    expect(find.byType(GameDifficultyButton), findsNWidgets(3));
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('START GAME'));
    await tester.pump();
    expect(find.text('START GAME'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('difficulty selection updates the selected menu option', (
    tester,
  ) async {
    await tester.pumpWidget(const CanopyDefenseApp());
    await tester.ensureVisible(find.text('Hard'));
    await tester.tap(find.text('Hard'));
    await tester.pump();

    final hardChoice = tester
        .widgetList<GameDifficultyButton>(find.byType(GameDifficultyButton))
        .singleWhere((choice) => choice.mode == DifficultyMode.hard);
    expect(hardChoice.selectedDifficulty, DifficultyMode.hard);
    expect(tester.takeException(), isNull);
  });

  testWidgets('start and pause/resume controls transition the game', (
    tester,
  ) async {
    await tester.pumpWidget(const CanopyDefenseApp());
    await tester.ensureVisible(find.text('START GAME'));
    await tester.tap(find.text('START GAME'));
    await tester.pump();

    expect(find.text('Wave: 1'), findsOneWidget);
    expect(find.text('START GAME'), findsNothing);

    await tester.tapAt(const Offset(770, 42));
    await tester.pump();
    expect(find.text('PAUSED'), findsOneWidget);

    await tester.tap(find.text('RESUME'));
    await tester.pump();
    expect(find.text('PAUSED'), findsNothing);
    expect(find.text('Wave: 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('portrait HUD keeps the difficulty indicator clear of pause', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const CanopyDefenseApp());
    await tester.ensureVisible(find.text('START GAME'));
    await tester.tap(find.text('START GAME'));
    await tester.pump();

    final difficultyRect =
        tester.getRect(find.byKey(const ValueKey('hud-difficulty')));
    final pauseRect = tester.getRect(find.byKey(const ValueKey('hud-pause')));
    expect(difficultyRect.overlaps(pauseRect), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('move stick updates player position passed to the painter', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const CanopyDefenseApp());
    await tester.ensureVisible(find.text('START GAME'));
    await tester.tap(find.text('START GAME'));
    await tester.pump();

    RedwoodPainter currentPainter() =>
        tester.widget<CustomPaint>(find.byType(CustomPaint)).painter!
            as RedwoodPainter;

    expect(currentPainter().playerX, 0);
    final gesture = await tester.startGesture(const Offset(85, 505));
    await tester.pump();
    await gesture.moveTo(const Offset(135, 505));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();

    expect(currentPainter().playerX, greaterThan(0));
    expect(tester.takeException(), isNull);
  });
}
