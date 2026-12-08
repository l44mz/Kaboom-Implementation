import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kaboom_app/core/router/app_router.dart';
import 'package:kaboom_app/core/network/api_client.dart';
import 'package:kaboom_app/core/storage/token_storage.dart';
import 'package:kaboom_app/features/session/models/focus_session.dart';
import 'package:kaboom_app/features/session/models/focus_state.dart';
import 'package:kaboom_app/features/session/models/session_clock.dart';
import 'package:kaboom_app/features/session/models/session_result.dart';
import 'package:kaboom_app/features/session/models/session_update.dart';
import 'package:kaboom_app/features/session/screens/focus_session_screen.dart';
import 'package:kaboom_app/features/session/services/camera_session_service.dart';
import 'package:kaboom_app/features/session/services/session_service.dart';
import 'package:kaboom_app/features/session/widgets/kaboom_effects.dart';

/// A camera-mode service that never calls the network. It writes down every call
/// in order and can hold the pause call until the test lets it finish.
///
/// It plays the backend's KABOOM rule: the [warnOnAway]th Away starts the warning,
/// Focused cancels it, and the 3rd "still here" message during the warning
/// (the app sends one every second) is the explosion: 3 seconds went by.
class FakeCameraService extends CameraSessionService {
  FakeCameraService({this.warnOnAway = 99}) : super(ApiClient(TokenStorage()));

  final int warnOnAway;
  final calls = <String>[];
  Completer<void>? holdPause;
  int _awaySent = 0;
  bool _warning = false;
  int _warningChecks = 0;
  bool _exploded = false;

  /// The coins the backend gives when the session ends.
  static const coins = 7;

  @override
  Future<void> pauseSession(String sessionId) async {
    calls.add('pause start');
    await holdPause?.future;
    calls.add('pause done');
  }

  @override
  Future<void> resumeSession(String sessionId) async {
    calls.add('resume');
  }

  @override
  Future<int> endSession(String sessionId) async => 0;

  @override
  Future<SessionUpdate> getUpdate(String sessionId) async => SessionUpdate(
        exploded: _exploded,
        status: _exploded ? 'completed' : 'active',
        rewardEarned: _exploded ? coins : 0,
      );

  @override
  Future<SessionUpdate> sendState(
    String sessionId, {
    required FocusState state,
    required int sequence,
    bool heartbeat = false,
  }) async {
    calls.add(heartbeat ? 'heartbeat ${state.name}' : 'state ${state.name}');
    if (_exploded) {
      // The session is already over.
    } else if (_warning && heartbeat && state != FocusState.focused) {
      if (++_warningChecks >= 3) {
        _warning = false;
        _exploded = true; // 3 seconds went by: KABOOM
      }
    } else if (state == FocusState.focused) {
      _warning = false; // saved in time
    } else if (state == FocusState.away && !heartbeat) {
      _awaySent++;
      if (_awaySent >= warnOnAway) {
        _warning = true;
        _warningChecks = 0;
      }
    }
    return SessionUpdate(
      state: state,
      kaboomWarning: _warning,
      exploded: _exploded,
      status: 'active', // the coins come from getUpdate
    );
  }
}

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
        find.text('Show your face to start the timer'),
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
        find.text('Show your face to start the timer'),
        findsNothing,
      );
      expect(find.text(FocusState.focused.message), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
    });
  });

  group('camera session talks to the server', () {
    Future<(FakeCameraService, StreamController<FocusState>)> open(
        WidgetTester tester, FakeCameraService service) async {
      tester.view.physicalSize = const Size(402, 874);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final camera = StreamController<FocusState>();
      addTearDown(camera.close);
      await tester.pumpWidget(MaterialApp(
        home: FocusSessionScreen(
          session: FocusSession(
            id: 'cam-2',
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

    testWidgets('a fast face waits for the pause to finish before resuming',
        (tester) async {
      final service = FakeCameraService()..holdPause = Completer<void>();
      final (_, camera) = await open(tester, service);

      // The face is found while the pause call is still on its way.
      camera.add(FocusState.focused);
      await tester.pump();
      expect(service.calls, ['pause start']);

      service.holdPause!.complete();
      await tester.pump();
      // Pause first, then resume, then the first state: never the other way round.
      expect(service.calls, ['pause start', 'pause done', 'resume', 'state focused']);

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the 2nd Away starts a 3-2-1 warning; Focused saves Sparky',
        (tester) async {
      final (service, camera) = await open(tester, FakeCameraService(warnOnAway: 2));

      camera.add(FocusState.focused);
      await tester.pump();
      camera.add(FocusState.away);
      await tester.pump();
      expect(find.text('Focus now to save Sparky!'), findsNothing);

      camera.add(FocusState.focused);
      await tester.pump();
      camera.add(FocusState.away); // the 2nd Away
      await tester.pump();
      await tester.pump();
      expect(find.text('Focus now to save Sparky!'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1100));
      expect(find.text('2'), findsOneWidget);

      // Back in time: no KABOOM.
      camera.add(FocusState.focused);
      await tester.pump();
      await tester.pump();
      expect(find.text('Focus now to save Sparky!'), findsNothing);
      expect(find.byType(KaboomExplosion), findsNothing);

      await tester.pumpWidget(const SizedBox());
    });
  });

  group('KABOOM ends the session', () {
    /// Opens the session screen inside a router, so the summary can open after it.
    Future<void> openWithRouter(WidgetTester tester, Widget screen) async {
      tester.view.physicalSize = const Size(402, 874);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = GoRouter(
        initialLocation: '/session',
        routes: [
          GoRoute(path: '/session', builder: (_, _) => screen),
          GoRoute(
            path: AppRoutes.sessionComplete,
            builder: (_, state) {
              final result = state.extra! as SessionResult;
              return Text('summary: ${result.coinsEarned} coins, '
                  'exploded ${result.exploded}');
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pump();
    }

    /// Lets the explosion play to the end (about 5.5 seconds).
    Future<void> playExplosion(WidgetTester tester) async {
      for (var i = 0; i < 14; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
    }

    testWidgets('camera: still away after the warning, Sparky explodes',
        (tester) async {
      final service = FakeCameraService(warnOnAway: 2);
      final camera = StreamController<FocusState>();
      addTearDown(camera.close);
      await openWithRouter(
        tester,
        FocusSessionScreen(
          session: FocusSession(
            id: 'cam-3',
            plannedDurationSeconds: 900,
            startTime: DateTime.now(),
            status: 'active',
            source: FocusSession.cameraSource,
          ),
          states: camera.stream,
          service: service,
        ),
      );

      for (final state in [
        FocusState.focused,
        FocusState.away,
        FocusState.focused,
        FocusState.away,
      ]) {
        camera.add(state);
        await tester.pump();
      }
      await tester.pump();
      expect(find.text('Focus now to save Sparky!'), findsOneWidget);

      // Still away: the app asks the backend every second; after 3 seconds, KABOOM.
      for (var second = 0; second < 3; second++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pump();
      expect(service.calls, contains('heartbeat away'));
      expect(find.byType(KaboomExplosion), findsOneWidget);
      expect(find.text('Focus now to save Sparky!'), findsNothing);

      // The explosion plays, then the summary opens with the backend's coins.
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Sparky exploded! The session is over.'), findsOneWidget);
      await playExplosion(tester);
      expect(find.text('summary: ${FakeCameraService.coins} coins, exploded true'),
          findsOneWidget);
    });

    testWidgets('robot: the warning, then the explosion, then the summary',
        (tester) async {
      final updates = StreamController<SessionUpdate>();
      addTearDown(updates.close);
      await openWithRouter(
        tester,
        FocusSessionScreen(
          session: FocusSession(
            id: 'robot-1',
            plannedDurationSeconds: 1500,
            startTime: DateTime.now(),
            status: 'active',
          ),
          updates: updates.stream,
          service: FakeSessionService(),
        ),
      );

      updates.add(const SessionUpdate(state: FocusState.away, kaboomWarning: true));
      await tester.pump();
      await tester.pump();
      expect(find.text('Focus now to save Sparky!'), findsOneWidget);
      expect(find.text('Focus now or Sparky explodes!'), findsOneWidget);

      updates.add(const SessionUpdate(
        state: FocusState.away,
        exploded: true,
        status: 'completed',
        rewardEarned: 4,
      ));
      await tester.pump();
      await tester.pump();
      expect(find.byType(KaboomExplosion), findsOneWidget);

      await playExplosion(tester);
      expect(find.text('summary: 4 coins, exploded true'), findsOneWidget);
    });
  });
}
