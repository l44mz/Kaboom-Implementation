import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaboom_app/core/network/api_client.dart';
import 'package:kaboom_app/core/storage/token_storage.dart';
import 'package:kaboom_app/features/session/models/focus_session.dart';
import 'package:kaboom_app/features/session/models/focus_state.dart';
import 'package:kaboom_app/features/session/models/session_clock.dart';
import 'package:kaboom_app/features/session/screens/focus_session_screen.dart';
import 'package:kaboom_app/features/session/services/session_service.dart';

/// A SessionService that never calls the network, so taps on Pause / End
/// don't start real HTTP requests (and their timers) inside the tests.
class FakeSessionService extends SessionService {
  FakeSessionService() : super(ApiClient(TokenStorage()));

  int pauseCalls = 0;
  int resumeCalls = 0;
  int endCalls = 0;

  @override
  Future<void> pauseSession(String sessionId) async {
    pauseCalls++;
  }

  @override
  Future<void> resumeSession(String sessionId) async {
    resumeCalls++;
  }

  @override
  Future<int> endSession(String sessionId) async {
    endCalls++;
    return 0;
  }
}

void main() {
  final start = DateTime(2026, 10, 28, 14);

  group('SessionClock', () {
    test('counts down from the planned duration', () {
      final clock = SessionClock(startTime: start, plannedSeconds: 900);
      final later = start.add(const Duration(minutes: 1, seconds: 30));
      expect(clock.remainingSeconds(start), 900);
      expect(clock.remainingSeconds(later), 810);
      expect(SessionClock.format(clock.remainingSeconds(later)), '13:30');
    });

    test('paused time does not count', () {
      final clock = SessionClock(startTime: start, plannedSeconds: 900);
      clock.pause(start.add(const Duration(minutes: 1)));
      expect(clock.remainingSeconds(start.add(const Duration(minutes: 5))), 840);
      clock.resume(start.add(const Duration(minutes: 5)));
      expect(clock.remainingSeconds(start.add(const Duration(minutes: 6))), 780);
    });

    test('stops at zero and reports finished', () {
      final clock = SessionClock(startTime: start, plannedSeconds: 600);
      final after = start.add(const Duration(minutes: 20));
      expect(clock.remainingSeconds(after), 0);
      expect(clock.remainingFraction(after), 0);
      expect(clock.isFinished(after), isTrue);
    });

    test('format pads minutes and seconds', () {
      expect(SessionClock.format(3600), '60:00');
      expect(SessionClock.format(65), '01:05');
    });
  });

  test('FocusState.fromApi reads the backend values', () {
    expect(FocusState.fromApi('DISTRACTED'), FocusState.distracted);
    expect(FocusState.fromApi('away'), FocusState.away);
    expect(FocusState.fromApi('something else'), FocusState.focused);
  });

  testWidgets('shows the timer, state chip and state message', (tester) async {
    // A phone-sized screen, like the Figma frames (402 x 874).
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final session = FocusSession(
      id: 'abc',
      plannedDurationSeconds: 900,
      startTime: DateTime.now(),
      status: 'active',
    );
    final service = FakeSessionService();
    await tester.pumpWidget(MaterialApp(
      home: FocusSessionScreen(
        session: session,
        states: Stream.value(FocusState.distracted),
        service: service,
      ),
    ));
    await tester.pump();

    expect(find.textContaining(RegExp(r'^1[45]:\d\d$')), findsOneWidget);
    expect(find.text('Distracted'), findsOneWidget);
    expect(find.text(FocusState.distracted.message), findsOneWidget);
    expect(find.text('End Session'), findsOneWidget);

    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    expect(find.text('Session paused'), findsOneWidget);
    // Pausing also tells the backend.
    expect(service.pauseCalls, 1);

    // Remove the screen so its 1 second timer stops before the test ends.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('fits a small 360 px phone without overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: FocusSessionScreen(
        session: FocusSession(
          id: 'abc',
          plannedDurationSeconds: 3600,
          startTime: DateTime.now(),
          status: 'active',
        ),
        states: Stream.value(FocusState.distracted),
        service: FakeSessionService(),
      ),
    ));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('without a session it offers a way back to Home', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FocusSessionScreen()));
    expect(find.text('No session is running.'), findsOneWidget);
    expect(find.text('Back to Home'), findsOneWidget);
  });

  group('camera session waits for the face', () {
    Future<(FakeSessionService, StreamController<FocusState>)> openCameraSession(
        WidgetTester tester) async {
      tester.view.physicalSize = const Size(402, 874);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final service = FakeSessionService();
      final camera = StreamController<FocusState>();
      addTearDown(camera.close);
      await tester.pumpWidget(MaterialApp(
        home: FocusSessionScreen(
          session: FocusSession(
            id: 'cam-1',
            plannedDurationSeconds: 900,
            startTime: DateTime.now(),
            status: 'active',
            source: FocusSession.cameraSource,
          ),
          states: camera.stream,
          service: service,
        ),
      ));
      await tester.pump();
      return (service, camera);
    }

    testWidgets('the timer waits, paused, until the camera sees a face', (tester) async {
      final (service, _) = await openCameraSession(tester);

      expect(find.text('15:00'), findsOneWidget);
      expect(
        find.text('Looking for your face. The timer starts when the camera sees you.'),
        findsOneWidget,
      );
      // Paused on the server too, so the waiting time doesn't count there.
      expect(service.pauseCalls, 1);
      // The user can't start it by hand: it starts by itself.
      final resume = tester.widget<IconButton>(
          find.ancestor(of: find.byTooltip('Resume'), matching: find.byType(IconButton)));
      expect(resume.onPressed, isNull);

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('no face (away) keeps waiting; a face starts the timer', (tester) async {
      final (service, camera) = await openCameraSession(tester);

      camera.add(FocusState.away);
      await tester.pump();
      expect(service.resumeCalls, 0);

      camera.add(FocusState.focused);
      await tester.pump();
      expect(service.resumeCalls, 1);
      expect(
        find.text('Looking for your face. The timer starts when the camera sees you.'),
        findsNothing,
      );
      expect(find.text(FocusState.focused.message), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
    });
  });
}
