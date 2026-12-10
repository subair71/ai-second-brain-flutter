import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:second_brain/application/club_service.dart';
import 'package:second_brain/application/gym_providers.dart';
import 'package:second_brain/application/providers.dart';
import 'package:second_brain/data/device.dart';
import 'package:second_brain/data/gym_output.dart';
import 'package:second_brain/domain/club.dart';
import 'package:second_brain/domain/models.dart';
import 'package:second_brain/presentation/gym_app.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Capture extends Device {
  final meter = StreamController<double>.broadcast(sync: true);
  int starts = 0;
  @override
  Future<void> start() async {
    starts++;
  }

  @override
  Future<Attachment> stop() async =>
      Attachment('test', 'audio/wav', Uint8List(128));
  @override
  Future<void> discard() async {}
  @override
  Stream<double> get levels => meter.stream;
}

class _Output extends GymSpeaker {
  Completer<void>? playing;
  @override
  Future<void> speakLocale(String words, String lang) async {
    final playback = Completer<void>();
    playing = playback;
    await playback.future;
  }

  @override
  Future<void> stop() async {
    if (playing?.isCompleted == false) playing!.complete();
  }
}

class _Planner extends ClubBrain {
  _Planner() : super(() async => 'test');
  final requests = <RowData?>[];
  final turns = <Completer<RowData>>[];

  @override
  Future<RowData> plan(
    String words,
    Attachment? audio,
    RowData? prior,
    int branch,
    String date,
    String lang, {
    bool decision = false,
  }) {
    requests.add(prior);
    final answer = Completer<RowData>();
    turns.add(answer);
    return answer.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Spoken approval requires an unambiguous transcript matching the returned decision',
    () async {
      Future<RowData> classify(String words, String op) {
        final brain = ClubBrain(
          () async => 'test',
          send: (_, __, ___) async => {
            'candidates': [
              {
                'finishReason': 'STOP',
                'content': {
                  'parts': [
                    {
                      'text': jsonEncode({'op': op, 'transcript': words}),
                    },
                  ],
                },
              },
            ],
          },
        );
        return brain.plan(
          '',
          Attachment('test', 'audio/wav', Uint8List(64)),
          null,
          1,
          '2026-12-10',
          'English',
          decision: true,
        );
      }

      await expectLater(
        classify('do not confirm', 'Confirm'),
        throwsFormatException,
      );
      await expectLater(
        classify('റദ്ദാക്കുക', 'Confirm'),
        throwsFormatException,
      );
      expect((await classify('സ്ഥിരീകരിക്കുക', 'Confirm'))['op'], 'Confirm');
      expect((await classify('रद्द करें', 'Cancel'))['op'], 'Cancel');
    },
  );

  testWidgets(
    'Voice tab accepts typed local reports when voice and AI answers are off',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final scope = ProviderContainer();
      addTearDown(scope.dispose);
      scope
          .read(workspaceProvider.notifier)
          .hydrate(const Workspace(settings: {'voice': false, 'chat': false}));
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: scope,
          child: const MaterialApp(home: ClubPage()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ask about your gym'));
      await tester.pumpAndSettle();
      expect(find.text('Tap to speak'), findsNothing);
      await tester.enterText(find.byType(TextField), 'Inside now');
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      expect(find.text('Save PDF'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Pulse voice shows a spoken report in place and ignores a closed turn',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({
        'direct_gemini_key_v1': 'test',
      });
      final planner = _Planner(), capture = _Capture();
      addTearDown(capture.meter.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            deviceProvider.overrideWithValue(capture),
            gymSpeechProvider.overrideWithValue(_Output()),
            gymBrain.overrideWithValue(planner),
          ],
          child: const MaterialApp(home: ClubPage()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ask about your gym'));
      await tester.pumpAndSettle();

      Future<void> tap(String label) async {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      expect(find.text('Listening'), findsOneWidget);
      expect(capture.meter.hasListener, isTrue);
      capture.meter.add(0.02);
      await tester.pump(const Duration(seconds: 3));
      capture.meter.add(0.01);
      expect(planner.turns, isEmpty);
      await tap('Stop & send');
      expect(capture.meter.hasListener, isFalse);
      expect(find.text('Thinking…'), findsOneWidget);
      planner.turns.single.complete({
        'op': 'Inside now',
        'transcript': 'Who is inside?',
      });
      await tester.pumpAndSettle();
      expect(find.text('Who is inside?'), findsOneWidget);
      expect(capture.starts, 1);
      expect(find.text('Speaking'), findsOneWidget);
      await tap('Interrupt');
      expect(find.text('Open report'), findsOneWidget);
      await tap('Tap to speak');
      await tap('Stop & send');
      expect(planner.requests.last?['op'], 'Inside now');

      await tester.tap(find.byTooltip('End voice session'));
      await tester.pumpAndSettle();
      planner.turns.last.complete({
        'op': 'Renew',
        'member': 105,
        'months': 3,
        'transcript': 'Renew member 105',
      });
      await tester.pumpAndSettle();
      expect(find.text('Review change'), findsNothing);
      expect(find.text('Who is inside?'), findsOneWidget);
      expect(find.text('Renew member 105'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
