import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:second_brain/application/providers.dart';
import 'package:second_brain/application/gym_providers.dart';
import 'package:second_brain/domain/business.dart';
import 'package:second_brain/domain/models.dart';
import 'package:second_brain/domain/gym.dart';
import 'package:second_brain/data/device.dart';
import 'package:second_brain/data/gym_output.dart';
import 'package:second_brain/data/voice_ai.dart';
import 'package:second_brain/data/business_ai.dart';
import 'package:second_brain/data/business_store.dart';
import 'package:second_brain/presentation/app.dart';

class FakeDevice extends Device {
  @override
  Stream<double> get levels => const Stream<double>.empty();
  @override
  Future<void> discard() async {}
  @override
  Future<void> start() async {}
  @override
  Future<Attachment> stop() async =>
      Attachment('test', 'audio/wav', Uint8List(160));
}

class Silent extends GymSpeaker {
  @override
  Future<void> sayText(String words, bool ml) async {}
  @override
  Future<void> stop() async {}
}

class DelayedInterpreter implements GymInterpreter {
  final turns = <Completer<GymRequest>>[];
  final previous = <GymRequest?>[];
  @override
  Future<GymRequest> understand(
    String text,
    Attachment? voice,
    GymRequest? prior,
  ) {
    expect(voice, isNotNull);
    previous.add(prior);
    final reply = Completer<GymRequest>();
    turns.add(reply);
    return reply.future;
  }
}

class DelayedSpeaker extends Silent {
  Completer<void>? utterance;
  @override
  Future<void> sayText(String words, bool ml) {
    utterance = Completer<void>();
    return utterance!.future;
  }

  @override
  Future<void> stop() async {
    if (utterance?.isCompleted == false) utterance!.complete();
  }
}

class DemoReportData implements GymData {
  @override
  GymReport report(GymRequest request, DateTime day) =>
      GymReport(request, 'Today', [], '3', 'Three visits this week.', 'Visits');
}

void main() {
  testWidgets(
    'Voice answers stay in session, can be interrupted and ignore a late turn after exit',
    (t) async {
      FlutterSecureStorage.setMockInitialValues({
        'direct_gemini_key_v1': 'test',
      });
      final interpreter = DelayedInterpreter();
      final speaker = DelayedSpeaker();
      final results = <GymReport>[];
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            deviceProvider.overrideWithValue(FakeDevice()),
            gymSpeechProvider.overrideWithValue(speaker),
            sectorData(Sector.gym).overrideWithValue(DemoReportData()),
            sectorAI(Sector.gym).overrideWithValue(interpreter),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  child: const Text('Open voice'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => GymVoiceConversation(
                        sector: Sector.gym,
                        branch: GymBranch.dubaiMarina,
                        previous: null,
                        initialReview: null,
                        onReport: results.add,
                        onDecision: (_, __, ___) {},
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Open voice'));
      await t.pumpAndSettle();
      expect(find.text('Listening'), findsOneWidget);
      await t.tap(find.text('Discard recording'));
      await t.pumpAndSettle();
      expect(interpreter.turns, isEmpty);
      await t.tap(find.text('Tap to speak'));
      await t.pumpAndSettle();
      await t.tap(find.text('Stop & send'));
      await t.pumpAndSettle();
      expect(find.text('Thinking…'), findsOneWidget);
      const first = GymRequest(
        GymTopic.attendance,
        'How many visits for member 105?',
        member: '105',
      );
      interpreter.turns.single.complete(first);
      await t.pumpAndSettle();
      expect(find.text('Speaking'), findsOneWidget);
      expect(find.text('Three visits this week.'), findsOneWidget);
      expect(find.text(first.words), findsOneWidget);
      await t.tap(find.text('Interrupt'));
      await t.pumpAndSettle();
      expect(find.text('Tap to speak'), findsOneWidget);
      await t.tap(find.text('Tap to speak'));
      await t.pumpAndSettle();
      await t.tap(find.text('Stop & send'));
      await t.pumpAndSettle();
      expect(interpreter.previous.last, same(first));
      await t.tap(find.byTooltip('End voice session'));
      await t.pumpAndSettle();
      interpreter.turns.last.complete(first);
      await t.pumpAndSettle();
      expect(results, hasLength(1));
      expect(find.text('Open voice'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('Voice screen reviews, cancels, then confirms one stock change', (
    t,
  ) async {
    final font = FontLoader('BrainSans')
      ..addFont(rootBundle.load('assets/Regular.ttf'))
      ..addFont(rootBundle.load('assets/Semibold.ttf'));
    await font.load();
    t.view.physicalSize = const Size(375, 812);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    FlutterSecureStorage.setMockInitialValues({'direct_gemini_key_v1': 'mock'});
    final db = BusinessStore(Sector.grocery);
    addTearDown(db.close);
    int stock() => db.list(DateTime.now(), search: 'Rice').single['level'];
    final start = stock();
    final api = BusinessPlanner(
      Sector.grocery,
      () async => 'mock',
      send: (url, h, b) async => {
        'candidates': [
          {
            'content': {
              'parts': [
                {
                  'functionCall': {
                    'name': 'prepareChange',
                    'args': {
                      'action': 'Restock',
                      'quantity': 12,
                      'target': 'Rice',
                      'transcript': 'Restock rice by 12 units',
                      'ml': false,
                    },
                  },
                },
              ],
            },
          },
        ],
      },
    );
    var answer = 'cancel';
    final reader = GeminiDecision(
      () async => 'mock',
      send: (url, h, b) async => {
        'candidates': [
          {
            'finishReason': 'STOP',
            'content': {
              'parts': [
                {'text': answer},
              ],
            },
          },
        ],
      },
    );
    final key = GlobalKey();
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          deviceProvider.overrideWithValue(FakeDevice()),
          gymSpeechProvider.overrideWithValue(Silent()),
          sectorData(Sector.grocery).overrideWithValue(db),
          sectorAI(Sector.grocery).overrideWithValue(api),
          voiceDecision.overrideWithValue(reader),
        ],
        child: RepaintBoundary(
          key: key,
          child: MaterialApp(
            navigatorKey: router,
            scaffoldMessengerKey: messenger,
            theme: ThemeData(fontFamily: 'BrainSans'),
            home: screen(49, Sector.grocery),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    Future<void> speak(String button) async {
      await t.tap(find.text(button));
      await t.pumpAndSettle();
      await t.tap(find.text('Stop & send'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    }

    await speak('Tap to speak');
    expect(find.text('Review change'), findsOneWidget);
    expect(stock(), start);
    await t.runAsync(() async {
      final b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await b.toImage(pixelRatio: 1.5);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      Directory('build/screens').createSync(recursive: true);
      File(
        'build/screens/voice-review.png',
      ).writeAsBytesSync(data!.buffer.asUint8List());
      image.dispose();
    });
    await speak('Speak confirmation');
    expect(stock(), start);
    await speak('Tap to speak');
    answer = 'do not confirm';
    await speak('Speak confirmation');
    expect(stock(), start);
    answer = 'സ്ഥിരീകരിക്കുക';
    await speak('Speak confirmation');
    expect(stock(), start + 12);
    expect(find.textContaining('Saved · Restock'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
