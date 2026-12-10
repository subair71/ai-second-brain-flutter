part of 'gym_app.dart';

enum VoicePhase { ready, opening, listening, processing, speaking, failed }

class VoiceSessionView extends StatelessWidget {
  const VoiceSessionView({
    super.key,
    required this.title,
    required this.phase,
    required this.seconds,
    required this.level,
    required this.transcript,
    required this.reply,
    required this.error,
    required this.review,
    this.handsFree=false,
    this.onToggleHandsFree,
    required this.speakReplies,
    required this.onClose,
    required this.onMic,
    required this.onDiscard,
    required this.onInterrupt,
    required this.onToggleSpeaker,
    required this.onConfirm,
    required this.onCancelReview,
    required this.onReport,
  });

  final String title, transcript, reply, error;
  final VoicePhase phase;
  final int seconds;
  final double level;
  final ({String title, String reference, String details})? review;
  final bool speakReplies,handsFree;
  final VoidCallback? onToggleHandsFree;
  final VoidCallback onClose, onMic, onDiscard, onInterrupt, onToggleSpeaker;
  final VoidCallback onConfirm, onCancelReview;
  final VoidCallback? onReport;

  static const _background = Color(0xff191816);
  static const _foreground = Color(0xfff6f5ff);
  static const _secondary = Color(0xffd6cbb9);

  String get _status => switch (phase) {
    VoicePhase.ready => review == null ? 'Your turn' : 'Review change',
    VoicePhase.opening => 'Starting microphone…',
    VoicePhase.listening => 'Listening',
    VoicePhase.processing => 'Thinking…',
    VoicePhase.speaking => 'Speaking',
    VoicePhase.failed => 'Voice paused',
  };

  Color get _accent => switch (phase) {
    VoicePhase.listening => const Color(0xffdfc28c),
    VoicePhase.speaking => const Color(0xffe4cfaa),
    VoicePhase.failed => const Color(0xffffbdad),
    _ => const Color(0xffd8ba81),
  };

  Widget _header() => Row(
    children: [
      IconButton(
        tooltip: 'End voice session',
        onPressed: onClose,
        icon: const Icon(Icons.close_rounded, color: _foreground),
      ),
      Expanded(
        child: txt(
          title,
          size: 16,
          bold: true,
          center: true,
          color: _foreground,
        ),
      ),
      if(onToggleHandsFree!=null)IconButton(
        tooltip:handsFree?'Switch to tap-to-talk':'Enable hands-free follow-ups',
        onPressed:onToggleHandsFree,
        icon:Icon(Icons.repeat_rounded,color:handsFree?_accent:_secondary),
      ),
      IconButton(
        tooltip: speakReplies ? 'Mute spoken replies' : 'Enable spoken replies',
        onPressed: onToggleSpeaker,
        icon: Icon(
          speakReplies ? Icons.volume_up_rounded : Icons.volume_off_rounded,
          color: speakReplies ? _foreground : _secondary,
        ),
      ),
    ],
  );

  Widget _hero(bool smallOrb, bool reduceMotion) {
    final listening = phase == VoicePhase.listening;
    final strength = listening && level.isFinite
        ? level.clamp(0.0, 1.0).toDouble()
        : 0.0;
    final double size = smallOrb ? 92 : 176;
    return Column(
      children: [
        ExcludeSemantics(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: strength),
            duration: Duration(milliseconds: reduceMotion ? 0 : 130),
            builder: (_, power, __) => CustomPaint(
              size: Size.square(size),
              painter: _VoiceOrbPainter(_accent, reduceMotion ? 0 : power),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          liveRegion: true,
          header: true,
          child: txt(
            _status,
            size: smallOrb ? 25 : 30,
            bold: true,
            center: true,
            color: _foreground,
          ),
        ),
        if (listening)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: txt(
              '${seconds}s / 30s  ·  Sends after a pause or at 30s',
              color: _secondary,
              size: 13,
              center: true,
            ),
          ),
        if (phase == VoicePhase.ready &&
            review == null &&
            reply.isEmpty &&
            transcript.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: txt(
              'Ask a question in Malayalam or English.',
              color: _secondary,
              size: 14,
              center: true,
            ),
          ),
      ],
    );
  }

  Widget _caption(String label, String text, {bool outgoing = false}) => Align(
    alignment: outgoing ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: outgoing ? const Color(0xff38332c) : const Color(0xff2d2923),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          txt(label, size: 12, bold: true, color: _secondary),
          const SizedBox(height: 4),
          SelectableText(
            text,
            style: const TextStyle(
              color: _foreground,
              fontSize: 16,
              height: 1.45,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _content(bool compact, bool reduceMotion) {
    final proposal = review;
    final canDecide =
        phase == VoicePhase.ready ||
        phase == VoicePhase.speaking ||
        phase == VoicePhase.failed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _hero(compact || proposal != null || reply.isNotEmpty, reduceMotion),
        const SizedBox(height: 20),
        if (transcript.isNotEmpty) ...[
          _caption('You', transcript, outgoing: true),
          const SizedBox(height: 10),
        ],
        if (reply.isNotEmpty) ...[
          _caption('Assistant', reply),
          if (onReport != null && canDecide && proposal == null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: _accent),
                onPressed: onReport,
                icon: const Icon(Icons.description_outlined, size: 18),
                label: const Text('Open report'),
              ),
            ),
        ],
        if (proposal != null)
          Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xff20263a),
              border: Border.all(color: const Color(0xff505574)),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_status != 'Review change')
                  txt('Review change', color: _accent, size: 13, bold: true),
                txt(proposal.title, size: 19, bold: true, color: _foreground),
                if (proposal.reference.isNotEmpty)
                  txt(proposal.reference, color: _secondary),
                const SizedBox(height: 6),
                txt(proposal.details, color: _foreground),
                if (canDecide) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    children: [
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xffc5d1fa),
                          foregroundColor: _background,
                        ),
                        onPressed: onConfirm,
                        child: const Text('Confirm'),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: _secondary,
                        ),
                        onPressed: onCancelReview,
                        child: const Text('Cancel'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        if (error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Semantics(
              liveRegion: true,
              child: txt(error, color: const Color(0xffffc4b6), center: true),
            ),
          ),
      ],
    );
  }

  Widget _controls() {
    final listening = phase == VoicePhase.listening;
    final speaking = phase == VoicePhase.speaking;
    final waiting =
        phase == VoicePhase.opening || phase == VoicePhase.processing;
    final label = switch (phase) {
      VoicePhase.listening => 'Stop & send',
      VoicePhase.speaking => 'Interrupt',
      VoicePhase.opening => 'Opening microphone…',
      VoicePhase.processing => 'Preparing reply…',
      VoicePhase.failed => 'Try speaking again',
      VoicePhase.ready =>
        review == null ? 'Tap to speak' : 'Speak confirmation',
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: waiting
              ? null
              : speaking
              ? onInterrupt
              : onMic,
          style: FilledButton.styleFrom(
            backgroundColor: _accent,
            foregroundColor: _background,
            disabledBackgroundColor: const Color(0xff292f44),
            disabledForegroundColor: _secondary,
            minimumSize: const Size(0, 54),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
          icon: Icon(
            listening || speaking
                ? Icons.stop_rounded
                : waiting
                ? Icons.more_horiz
                : Icons.mic_rounded,
          ),
          label: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        if (listening)
          TextButton(
            onPressed: onDiscard,
            style: TextButton.styleFrom(foregroundColor: _secondary),
            child: const Text('Discard recording'),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _background,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.38),
              radius: 1.08,
              colors: [Color(0xff463d30), _background],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compact =
                        constraints.maxHeight < 480 ||
                        media.textScaler.scale(16) > 24;
                    final body = _content(compact, media.disableAnimations);
                    if (compact) {
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                        children: [
                          _header(),
                          body,
                          const SizedBox(height: 16),
                          _controls(),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          child: _header(),
                        ),
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
                            children: [body],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 6, 22, 16),
                          child: _controls(),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VoiceOrbPainter extends CustomPainter {
  const _VoiceOrbPainter(this.accent, this.power);
  final Color accent;
  final double power;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * (.34 + .065 * power);
    final bounds = Rect.fromCircle(center: center, radius: radius);
    final halo = Rect.fromCircle(center: center, radius: radius * 1.36);
    canvas.drawOval(
      halo,
      Paint()
        ..shader = RadialGradient(
          colors: [
            accent.withAlpha(76),
            accent.withAlpha(30),
            accent.withAlpha(0),
          ],
          stops: const [.5, .75, 1],
        ).createShader(halo),
    );
    canvas.drawOval(
      bounds,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.45, -.55),
          radius: 1.12,
          colors: [
            const Color(0xfff0fcff),
            accent,
            const Color(0xff697dbc),
            const Color(0xff292246),
          ],
          stops: const [0, .38, .76, 1],
        ).createShader(bounds),
    );
    canvas.save();
    canvas.clipPath(Path()..addOval(bounds));
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-.36);
    canvas.scale(radius, radius);
    for (var i = 0; i < 17; i++) {
      final y = -.52 + i * .075;
      final ribbon = Path()
        ..moveTo(-1.15, y)
        ..cubicTo(-.32, y + .65, .23, y - .82 - power * .2, 1.18, y + .04);
      canvas.drawPath(
        ribbon,
        Paint()
          ..color = Colors.white.withAlpha(30 + (i % 4) * 9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .011,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_VoiceOrbPainter old) =>
      old.accent != accent || old.power != power;
}
