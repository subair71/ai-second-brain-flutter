part of 'app.dart';

class GymVoiceConversation extends HookConsumerWidget {
  const GymVoiceConversation({
    super.key,
    required this.sector,
    required this.branch,
    required this.previous,
    required this.initialReview,
    required this.onReport,
    required this.onDecision,
  });

  final Sector sector;
  final GymBranch? branch;
  final GymRequest? previous;
  final Review? initialReview;
  final ValueChanged<GymReport> onReport;
  final void Function(Review, bool, String) onDecision;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final device = ref.read(deviceProvider);
    final microphone = device.sessionMic;
    final speaker = ref.read(gymSpeechProvider);
    final speechEnabled = ref.watch(gymVoiceProvider);
    final captureOwner = useRef<Object?>(null);
    final phase = useState(VoicePhase.ready);
    final seconds = useState(0);
    final level = useState(0.0);
    final transcript = useState(initialReview?.request.words ?? '');
    final reply = useState('');
    final error = useState('');
    final pending = useState(initialReview);
    final report = useState<GymReport?>(null);
    final prior = useRef(previous);
    final generation = useRef(0);
    final closed = useRef(false);
    final timer = useRef<Timer?>(null);
    final meter = useRef<StreamSubscription<double>?>(null);

    bool active(int turn) =>
        context.mounted &&
        !closed.value &&
        generation.value == turn &&
        ModalRoute.of(context)?.isCurrent == true &&
        (branch == null || ref.read(gymBranchProvider) == branch);

    void stopMeter() {
      timer.value?.cancel();
      timer.value = null;
      final subscription = meter.value;
      meter.value = null;
      if (subscription != null) unawaited(subscription.cancel());
    }

    void releaseAudio() {
      stopMeter();
      final owner = captureOwner.value;
      if (owner != null)
        unawaited(microphone.discard(owner).catchError((Object _) {}));
      unawaited(speaker.stop());
    }

    void end() {
      if (closed.value) return;
      closed.value = true;
      generation.value++;
      pending.value?.cancel();
      releaseAudio();
    }

    void pause() {
      if (closed.value || !context.mounted || phase.value == VoicePhase.ready)
        return;
      generation.value++;
      releaseAudio();
      phase.value = VoicePhase.ready;
      error.value = 'Voice paused. Tap the microphone when you are ready.';
    }

    void fail(Object problem) {
      error.value = problem
          .toString()
          .replaceFirst('Exception: ', '')
          .replaceFirst('Bad state: ', '');
      phase.value = VoicePhase.failed;
    }

    Future<void> announce(String message, bool malayalam, int turn) async {
      if (!active(turn)) return;
      if (!ref.read(gymVoiceProvider)) {
        phase.value = VoicePhase.ready;
        return;
      }
      phase.value = VoicePhase.speaking;
      try {
        await speaker.sayText(message, malayalam);
      } catch (_) {
        if (active(turn))
          error.value =
              'Audio playback is unavailable. You can read the reply here.';
      } finally {
        if (active(turn)) phase.value = VoicePhase.ready;
      }
    }

    Future<void> decide(Decision answer, int turn) async {
      final change = pending.value;
      if (!active(turn) || change == null) return;
      error.value = '';
      final ml = change.request.malayalam;
      if (answer == Decision.unclear) {
        reply.value = 'Nothing saved. Say “confirm” or “cancel” only.';
        await announce(
          ml ? 'സ്ഥിരീകരിക്കുക അല്ലെങ്കിൽ റദ്ദാക്കുക എന്ന് പറയൂ.' : reply.value,
          ml,
          turn,
        );
        return;
      }
      pending.value = null;
      if (answer == Decision.cancel) {
        change.cancel();
        reply.value = 'Cancelled · No changes made';
        onDecision(change, false, reply.value);
        await announce(ml ? 'റദ്ദാക്കി.' : reply.value, ml, turn);
        return;
      }
      try {
        change.confirm(DateTime.now());
      } catch (problem) {
        fail(
          'Not saved. ${problem.toString().replaceFirst('Exception: ', '')}',
        );
        return;
      }
      final id = RegExp(r'^#(\d+)').firstMatch(change.reference)?.group(1);
      const memberChanges = {
        'Add member',
        'Edit profile',
        'Check in',
        'Check out',
        'Renew 30 days',
        'Collect fees',
        'Change plan',
      };
      prior.value =
          sector == Sector.gym &&
              id != null &&
              memberChanges.contains(change.request.action)
          ? GymRequest(GymTopic.profile, 'Member', member: id)
          : null;
      reply.value =
          'Saved · ${change.title}\n${change.reference}\n${change.details}';
      onDecision(change, true, reply.value);
      await announce(
        ml
            ? 'മാറ്റം സേവ് ചെയ്തു. ${change.reference}'
            : 'Saved. ${change.title}. ${change.reference}',
        ml,
        turn,
      );
    }

    void stopSpeech() {
      generation.value++;
      unawaited(speaker.stop());
      phase.value = VoicePhase.ready;
    }

    void openReport() {
      final result = report.value;
      if (result == null) return;
      if (phase.value == VoicePhase.speaking) stopSpeech();
      go(50, (result, false));
    }

    Future<void> submit() async {
      if (phase.value != VoicePhase.listening) return;
      final turn = generation.value;
      phase.value = VoicePhase.processing;
      stopMeter();
      try {
        final audio = await microphone.finish(captureOwner.value!);
        if (!active(turn)) return;
        if (pending.value != null) {
          final answer = await ref.read(voiceDecision).read(audio);
          await decide(answer, turn);
          return;
        }
        final request = await ref
            .read(sectorAI(sector))
            .understand('', audio, prior.value);
        if (!active(turn)) return;
        transcript.value = request.words;
        reply.value = '';
        report.value = null;
        if (request is VoiceChange) {
          final change = ref
              .read(changeService(sector))
              .prepare(request, DateTime.now());
          pending.value = change;
          final prompt = request.malayalam
              ? 'സ്ഥിരീകരിക്കുക അല്ലെങ്കിൽ റദ്ദാക്കുക എന്ന് പറയൂ.'
              : 'Say confirm or cancel.';
          reply.value = prompt;
          await announce(
            '${change.title}. ${change.reference}. ${change.details}. $prompt',
            request.malayalam,
            turn,
          );
          return;
        }
        final result = ref
            .read(sectorData(sector))
            .report(request, DateTime.now());
        report.value = result;
        prior.value = request;
        reply.value = result.reply;
        onReport(result);
        if (request.pdf) {
          phase.value = VoicePhase.ready;
          go(50, (result, ref.read(gymVoiceProvider)));
        } else {
          await announce(result.reply, request.malayalam, turn);
        }
      } catch (problem) {
        if (active(turn)) fail(problem);
      }
    }

    Future<void> start() async {
      if (phase.value != VoicePhase.ready && phase.value != VoicePhase.failed)
        return;
      final turn = ++generation.value;
      phase.value = VoicePhase.opening;
      error.value = '';
      try {
        if (!ref.read(workspaceProvider).flag('voice', true)) {
          throw Exception(
            'Enable voice transcription in AI preferences to use the microphone.',
          );
        }
        final keys = ref.read(geminiKeysProvider);
        if ((await keys.read() ?? '').isEmpty) {
          if (!active(turn)) return;
          await showDialog<void>(
            context: context,
            builder: (_) => const GeminiDialog(),
          );
          if (!active(turn)) return;
          if ((await keys.read() ?? '').isEmpty)
            throw Exception('Connect Gemini to start speaking.');
        }
        if (!active(turn)) return;
        await speaker.stop();
        if (!active(turn)) return;
        final owner = Object();
        captureOwner.value = owner;
        await microphone.start(owner);
        if (!active(turn)) {
          await microphone.discard(owner);
          return;
        }
        seconds.value = 0;
        level.value = 0;
        phase.value = VoicePhase.listening;
        try {
          final detector = SpeechPauseDetector();
          final elapsed = Stopwatch()..start();
          meter.value = device.levels.listen((power) {
            if (!active(turn) || phase.value != VoicePhase.listening) return;
            level.value = power;
            if (detector.add(power, elapsed.elapsed)) unawaited(submit());
          }, onError: (Object _) {});
        } catch (_) {
          /* Capture is available on devices without an amplitude meter. */
        }
        timer.value = Timer.periodic(const Duration(seconds: 1), (tick) {
          if (!active(turn)) {
            tick.cancel();
            return;
          }
          seconds.value = tick.tick;
          if (tick.tick >= 30) unawaited(submit());
        });
      } catch (problem) {
        if (active(turn)) fail(problem);
      }
    }

    void discard() {
      generation.value++;
      releaseAudio();
      phase.value = VoicePhase.ready;
      error.value = 'Recording discarded.';
    }

    useEffect(() {
      final lifecycle = AppLifecycleListener(
        onHide: pause,
        onPause: pause,
        onDetach: pause,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && !closed.value) unawaited(start());
      });
      return () {
        lifecycle.dispose();
        end();
      };
    }, const []);

    if (branch != null) {
      ref.listen(gymBranchProvider, (_, next) {
        if (next != branch && !closed.value) {
          end();
          if (ModalRoute.of(context)?.isCurrent == true)
            Navigator.of(context).pop();
        }
      });
    }
    final change = pending.value;
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) end();
      },
      child: VoiceSessionView(
        title: branch?.title ?? sector.title,
        phase: phase.value,
        seconds: seconds.value,
        level: level.value,
        transcript: transcript.value,
        reply: reply.value,
        error: error.value,
        review: change == null
            ? null
            : (
                title: change.title,
                reference: change.reference,
                details: change.details,
              ),
        speakReplies: speechEnabled,
        onClose: () {
          end();
          Navigator.of(context).pop();
        },
        onMic: () => phase.value == VoicePhase.listening ? submit() : start(),
        onDiscard: discard,
        onInterrupt: stopSpeech,
        onToggleSpeaker: () {
          final current = ref.read(gymVoiceProvider);
          ref.read(gymVoiceProvider.notifier).state = !current;
          if (current && phase.value == VoicePhase.speaking) stopSpeech();
        },
        onConfirm: () {
          if (phase.value == VoicePhase.speaking) stopSpeech();
          unawaited(decide(Decision.confirm, generation.value));
        },
        onCancelReview: () {
          if (phase.value == VoicePhase.speaking) stopSpeech();
          unawaited(decide(Decision.cancel, generation.value));
        },
        onReport: report.value == null ? null : openReport,
      ),
    );
  }
}
