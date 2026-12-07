import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaboom_app/shared/controllers/outfit_controller.dart';
import 'package:kaboom_app/shared/widgets/dressed_robot.dart';
import 'package:kaboom_app/shared/widgets/robot_face.dart';

// A real 1x1 PNG, so Image.memory has something it can draw.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

Widget _robot({WornItem? screen, WornItem? effect}) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: DressedRobot(
        expression: RobotExpression.ready,
        screen: screen,
        effect: effect,
      ),
    ),
  ),
);

void main() {
  testWidgets('a screen with a picture becomes Sparky\'s whole look', (tester) async {
    await tester.pumpWidget(
      _robot(screen: WornItem(productId: 'p1', category: 'screen', image: _png)),
    );

    expect(find.byKey(const ValueKey('robot-skin')), findsOneWidget);
    expect(find.byType(RobotFace), findsNothing);
    expect(find.byIcon(Icons.tv), findsNothing); // no badge on top of the look
  });

  testWidgets('a screen without a picture stays a small badge', (tester) async {
    await tester.pumpWidget(
      _robot(screen: const WornItem(productId: 'p1', category: 'screen')),
    );

    expect(find.byKey(const ValueKey('robot-skin')), findsNothing);
    expect(find.byType(RobotFace), findsOneWidget);
    expect(find.byIcon(Icons.tv), findsOneWidget);
  });

  testWidgets('nothing equipped shows the normal face', (tester) async {
    await tester.pumpWidget(_robot());

    expect(find.byType(RobotFace), findsOneWidget);
    expect(find.byKey(const ValueKey('robot-skin')), findsNothing);
  });

  testWidgets("a By Holberton design with a picture becomes Sparky's look too", (tester) async {
    await tester.pumpWidget(
      _robot(effect: WornItem(productId: 'p2', category: 'effect', image: _png)),
    );

    expect(find.byKey(const ValueKey('robot-skin')), findsOneWidget);
    expect(find.byType(RobotFace), findsNothing);
    expect(find.byIcon(Icons.auto_awesome), findsNothing); // no badge
  });

  testWidgets('a By Holberton item without a picture stays a badge', (tester) async {
    await tester.pumpWidget(
      _robot(effect: const WornItem(productId: 'p2', category: 'effect')),
    );

    expect(find.byKey(const ValueKey('robot-skin')), findsNothing);
    expect(find.byIcon(Icons.auto_awesome), findsOneWidget);
  });
}
