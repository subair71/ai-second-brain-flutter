import '../domain/models.dart';

abstract interface class MicrophoneInput {
  Future<void> start();
  Future<Attachment> stop();
  Future<void> discard();
}

/// Serializes capture and cleanup when a voice screen closes during mic setup.
class SessionMicrophone {
  final MicrophoneInput device;
  Object? _owner;
  Future<void> _pending = Future.value();

  SessionMicrophone(this.device);

  Future<T> _queue<T>(Future<T> Function() action) {
    final next = _pending.then((_) => action());
    _pending = next.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return next;
  }

  Future<void> start(Object owner) => _queue(() async {
    if (_owner != null) throw StateError('Microphone is in use.');
    await device.start();
    _owner = owner;
  });

  Future<Attachment> finish(Object owner) => _queue(() async {
    if (!identical(owner, _owner)) throw StateError('Recording has ended.');
    try {
      return await device.stop();
    } finally {
      _owner = null;
    }
  });

  Future<void> discard(Object owner) => _queue(() async {
    if (!identical(owner, _owner)) return;
    try {
      await device.discard();
    } finally {
      _owner = null;
    }
  });
}

/// End a turn only after sustained mic activity followed by sustained quiet.
/// Inputs use the same normalized -60-to-0 dB scale on the device and the web.
class SpeechPauseDetector {
  static const _voiceThreshold = 0.36;
  static const _quietThreshold = 0.26;
  static const _minimumVoice = Duration(milliseconds: 400);
  static const _minimumQuiet = Duration(milliseconds: 1600);
  static const _sampleGap = Duration(milliseconds: 600);

  Duration? _lastSample, _soundSince, _quietSince;
  double _level = 0;
  bool _heardVoice = false;
  bool _sent = false;

  bool add(double power, Duration elapsed) {
    if (_sent || !power.isFinite || elapsed.isNegative) return false;
    final previous = _lastSample;
    if (previous != null && elapsed <= previous) return false;
    _lastSample = elapsed;
    if (previous == null || elapsed - previous > _sampleGap) {
      // A suspended meter provides no evidence about the missing audio.
      _soundSince = null;
      _quietSince = null;
      _level = power;
    } else {
      _level = 0.65 * power + 0.35 * _level;
    }

    if (!_heardVoice) {
      if (_level >= _voiceThreshold) {
        _soundSince ??= elapsed;
        _heardVoice = elapsed - _soundSince! >= _minimumVoice;
      } else {
        _soundSince = null;
      }
      return false;
    }

    if (_level > _quietThreshold) {
      _quietSince = null;
      return false;
    }
    _quietSince ??= elapsed;
    _sent = elapsed - _quietSince! >= _minimumQuiet;
    return _sent;
  }
}
